import {
  BadRequestException,
  Body,
  ConflictException,
  Get,
  HttpCode,
  Inject,
  HttpStatus,
  NotFoundException,
  Param,
  Post,
  Query,
  Req,
  UnprocessableEntityException,
} from '@nestjs/common';
import type { FastifyRequest } from 'fastify';
import { createZodDto, ZodResponse } from 'nestjs-zod';
import { z } from 'zod';
import { GENERIC_CUSTOMER_TEXT, NOTE_MAX } from '../content/index.js';
import { AppSignedIn, CurrentAppSession } from '../../http/access.js';
import { Idempotent, IdempotencyKey } from '../../http/idempotency.js';
import { DATABASE } from '../../database/database.module.js';
import type { Database } from '../../database/database.js';
import { requestContext } from '../../http/request-context.js';
import { CustomerController } from '../../http/route-groups.js';
import { FilesRefusedError } from '../files/index.js';
import {
  type CustomerReport,
  type CustomerReportView,
  type ReportedOrder,
  SupportService,
  ticketAnswered,
} from '../support/index.js';
import { UNTIL_ENDED } from './active-orders.js';
import { lockOrder } from './order-events.js';
import { type Captain, CaptainsService } from '../captains/index.js';
import { CustomersService, unsavedAddressFields, withRecipient } from '../customers/index.js';
import type { AppSession } from '../identity/index.js';
import { MerchantsService, seenByCustomer } from '../merchants/index.js';
import { SettingsService } from '../settings/index.js';
import {
  appVersion,
  cartLines,
  minor,
  noPhone,
  payInCurrency,
  payWithAmount,
  payWithShown,
  promoCodeInput,
  quoteBody,
} from './customer-quote.controller.js';
import { OrderCommandRefusedError, OrderCommands } from './order-commands.js';
import { type OrderView, payWithBody } from './order-views.js';
import { ORDER_HISTORY_PAGE, OrderRefusedError, OrdersService } from './orders.service.js';
import {
  type Compensation,
  CompensationsService,
  type LateCode,
  LateCodesService,
} from '../marketing/index.js';
import {
  RATING_COMMENT_MAX,
  RatingRefusedError,
  RatingsService,
  type RatingView,
} from './ratings.js';
import { addressLabels, orderStatuses } from './schema.js';
import { timeline } from './customer-timeline.js';

// A personal code with its value (CU §11.6, §11.9): a compensation's or the
// late code.
const personalCode = z.object({
  code: z.string(),
  kind: z.enum(['fixed_amount', 'percentage']),
  amount: z
    .object({ amount: z.string(), currency: z.string() })
    .nullable()
    .describe('A fixed amount; null for a percentage.'),
  percentBp: z.number().int().nullable().describe('A percentage in basis points.'),
  maxDiscount: z
    .object({ amount: z.string(), currency: z.string() })
    .nullable()
    .describe("A percentage's maximum; null for the late code's without one."),
  validTo: z.iso.datetime(),
});

// A sent part of a rating, as the customer wrote it (CU §12.1).
const sentRating = z.object({
  stars: z.int().min(1).max(5),
  reasons: z.array(z.object({ code: z.string(), label: z.string() })),
  comment: z.string().nullable(),
  at: z.iso.datetime(),
});

// A part to send: the stars, the reason chips of Content's list for them
// (AP Appendix B) and an optional comment.
const ratingPart = z.object({
  stars: z.int().min(1).max(5),
  reasons: z
    .array(z.string().min(1).max(64))
    .max(10)
    .describe(
      "Codes of Content's list for the stars: restaurant_rating_low (1–2), _mid (3), _high (4–5), or captain_rating_* for the captain.",
    ),
  comment: z
    .string()
    .trim()
    // Counted in code points, as the database's length() and the app count.
    .refine((value) => [...value].length <= RATING_COMMENT_MAX, 'up to 300 characters')
    .nullable()
    .transform((value) => (value === '' ? null : value))
    .describe('Up to 300 characters, counted in code points; null without one.'),
});

class CustomerRateOrderDto extends createZodDto(
  z
    .object({
      restaurant: ratingPart.nullable().describe('«قيّم المطعم», or null to skip it.'),
      captain: ratingPart.nullable().describe('«قيّم الكابتن», or null to skip it.'),
    })
    .refine((body) => body.restaurant !== null || body.captain !== null, {
      message: 'at least one part',
      path: ['restaurant'],
    }),
) {}

class CustomerPlaceOrderDto extends createZodDto(
  z
    .object({
      restaurantId: z.uuid(),
      lines: cartLines,
      payIn: payInCurrency,
      payWith: payWithAmount,
      appVersion,
      code: promoCodeInput,
      quoteVersion: z
        .string()
        .min(1)
        .max(64)
        .describe('The version of the quote the customer confirmed (CU §10.7).'),
      // The order keeps a copy of the address (Q6); its pin is the delivery
      // point. Exactly one of the two.
      addressId: z.uuid().nullable().describe('A saved address (CU §7.3), or null.'),
      unsavedAddress: withRecipient(unsavedAddressFields)
        .nullable()
        .describe('«التوصيل إلى موقعي الحالي»: an address for this order only (CU §7.4), or null.'),
      note: z
        .string()
        .trim()
        .min(1)
        .max(200)
        .refine(noPhone, 'no phone numbers in a note (Q25)')
        .nullable()
        .describe('To the restaurant and the captain, up to 200 characters; no phone number.'),
    })
    .refine((body) => (body.addressId === null) !== (body.unsavedAddress === null), {
      message: 'either a saved address or an unsaved one',
      path: ['addressId'],
    })
    .refine((body) => body.payWith === null || body.payIn !== null, {
      message: 'an amount needs its currency',
      path: ['payWith'],
    }),
) {}

const customerOrder = z.object({
  id: z.uuid(),
  number: z.string().describe('Shown as #10423 (AP §4.8).'),
  redeliveryOf: z
    .object({ orderId: z.uuid(), number: z.string() })
    .nullable()
    .describe(
      'CU §11.2: «إعادة توصيل مجانية لطلب #{رقم}» (AP §9.9.3): the order whose items it re-delivers; a total of 0, never cancelled or rated.',
    ),
  status: z.enum(orderStatuses).describe('AP §8.1.'),
  version: z
    .int()
    .describe(
      'Increases with every change (architecture §5.3); ignore a real-time event not newer than the version shown (RA §4.3).',
    ),
  placedAt: z.iso.datetime(),
  report: z
    .object({
      ticketId: z.uuid(),
      number: z.string().describe('«بلاغك T-{رقم}: {الحالة}» (CU §12.2).'),
      status: z
        .enum(['new', 'in_progress', 'waiting', 'resolved', 'closed'])
        .describe('AP Appendix C: «جديدة», «قيد المعالجة», «بانتظار رد», «محلولة», «مغلقة».'),
      message: z.string().nullable().describe('The resolution message, once resolved.'),
      resolvedAt: z.iso.datetime().nullable(),
      replyWithinMinutes: z
        .int()
        .describe(
          "«سنرد عليك خلال {المدة}»: the ticket's timer from its opening (support.resolution_post_delivery_hours then).",
        ),
    })
    .nullable()
    .describe(
      "CU §12.2, Q17 (slice 2.24a): the customer's one report on the order; null without one.",
    ),
  reportUntil: z.iso
    .datetime()
    .nullable()
    .describe(
      '«الإبلاغ عن مشكلة» until then, on a delivered order without a report (CU §12.2: customer.report_problem_window_hours after the delivery); null otherwise, when the detail offers «تواصل مع الدعم».',
    ),
  redeliveries: z
    .array(z.object({ orderId: z.uuid(), number: z.string() }))
    .describe('CU §12.3: the free re-deliveries placed for this order, newest first.'),
  rating: z
    .object({
      until: z.iso
        .datetime()
        .nullable()
        .describe(
          '«قيّم طلبك» until then (CU §12.1: customer.rating_window_days after the delivery), while a part is left to send; null once both are sent, past the window, or for an order that cannot be rated (not delivered, or a free re-delivery).',
        ),
      captainRatable: z
        .boolean()
        .describe(
          '«قيّم الكابتن» is offered: a captain delivered the order (after a handover, the second).',
        ),
      restaurant: sentRating.nullable().describe('«قيّم المطعم» as sent; never edited (Q16).'),
      captain: sentRating.nullable().describe('«قيّم الكابتن» as sent; never edited (Q16).'),
    })
    .nullable()
    .describe(
      "CU §12.1 (slice 2.26a): the order's ratings; the app opens the sheet once after the delivery, then offers it on the detail until `until`. Null in the list of active orders.",
    ),
  lateCode: personalCode
    .extend({ issuedAt: z.iso.datetime() })
    .nullable()
    .describe(
      'CU §11.6, AP §8.3 (slice 2.22c): the late code the order earned, still not delivered at the promised time + order.delivery_late_compensation_min; it is also in «أكوادي». Null without one, and in the list of active orders.',
    ),
  promisedAt: z.iso
    .datetime()
    .nullable()
    .describe(
      '«يصل حوالي {الساعة}» from acceptance (CU §11.1–11.2, docs/domain/03); null while placed, when the estimate range shows.',
    ),
  lateApologyAt: z.iso
    .datetime()
    .nullable()
    .describe(
      'CU §11.6, §14 #14 (slice L.1b): the moment of «نعتذر، طلبك متأخر قليلاً. نتابعه الآن.», the promised time + order.delivery_late_alert_min; the banner shows from it (by the server clock) while the order is not delivered. Null before acceptance, once the order ended, and in the list of active orders.',
    ),
  doorPing: z
    .object({
      at: z.iso.datetime(),
      answer: z
        .enum(['coming', 'contacting_recipient'])
        .nullable()
        .describe(
          '«أنا قادم», or «سأتصل بالمستلم» for an order with a recipient; null unanswered.',
        ),
      answeredAt: z.iso.datetime().nullable(),
    })
    .nullable()
    .describe(
      "CU §11.7 (slice 2.13d): the captain's latest «تنبيه الزبون» while at the door. Unanswered and under 30 seconds old, the open app rings full screen «الكابتن عند الباب ويحاول الوصول إليك» (or «… إلى {المستلم}») with «أنا قادم» (or «سأتصل بالمستلم») and «اتصال بالكابتن». Null without one.",
    ),
  itemReport: z
    .object({ at: z.iso.datetime() })
    .nullable()
    .describe(
      'CU §11.6: the restaurant reported an item unavailable; the banner «المطعم أبلغ أن صنفاً في طلبك غير متوفر. سيتصل بك فريق FOX DROP الآن.» shows until the report is closed, withdrawn, or the order edited or cancelled. Null otherwise.',
    ),
  cancellation: z
    .object({
      at: z.iso.datetime(),
      reason: z.string().describe('The code, such as merchant_auto_cancel (CU §11.9).'),
      text: z
        .string()
        .describe(
          'What the customer sees (CU Appendix C), from Content as it was at the cancellation.',
        ),
      byCustomer: z
        .boolean()
        .describe(
          'The customer cancelled it themselves while placed: «ألغيت طلبك» instead of the text (CU §11.4, §11.9).',
        ),
      compensation: personalCode
        .nullable()
        .describe(
          "CU §11.9 (slice 2.22b): the compensation code given on this order, the latest issued, shown on «أُلغي طلبك»; it is also in «أكوادي». Null without one, and while OWN's approval waits.",
        ),
    })
    .nullable()
    .describe('While cancelled (CU §11.9).'),
  rejection: z
    .object({
      at: z.iso.datetime(),
      reason: z
        .string()
        .describe('The code: item_unavailable, restaurant_closed or too_busy (RA §8.6).'),
      text: z
        .string()
        .describe(
          "After «نعتذر، لم يقبل المطعم طلبك»: the reason's customer text (CU Appendix C) as it was at the rejection, with the items filled in.",
        ),
      unavailableItemIds: z
        .array(z.uuid())
        .describe(
          '«اطلب بدون الأصناف غير المتوفرة» rebuilds the cart without these items (CU §11.9, Q22); empty for the other reasons.',
        ),
    })
    .nullable()
    .describe('While rejected (CU §11.9).'),
  outcome: z
    .object({
      at: z.iso.datetime(),
      outcome: z.enum(['free', 'fake', 'damaged', 'wrong_refused', 'failed_other']),
      status: z.enum(['delivered', 'failed']),
      text: z
        .string()
        .nullable()
        .describe('A failed order: «تعذّر التسليم» with this reason (CU §11.9, Appendix C).'),
      amountToCollect: z
        .object({ amount: minor, currency: z.string().length(3) })
        .describe('CU §11.6: «المبلغ المطلوب الآن: {المبلغ}», or «لن تدفع شيئاً لهذا الطلب» at 0.'),
      awaitingCollection: z
        .boolean()
        .describe(
          'The captain has yet to collect the amount (K9): the order is still on its way or at the door.',
        ),
    })
    .nullable()
    .describe('Once operations set an outcome other than normal (AP §8.9).'),
  delivery: z
    .object({
      at: z.iso.datetime().describe('«تم التسليم».'),
      received: z
        .array(z.object({ amount: minor, currency: z.string().length(3) }))
        .describe('«استلم الكابتن: {المبالغ}» (CU §11.8, Q23).'),
      change: z
        .array(z.object({ amount: minor, currency: z.string().length(3) }))
        .describe('«أعاد لك: {المبالغ}».'),
    })
    .nullable()
    .describe('Once delivered; the order screen opens the rating sheet (CU §12.1).'),
  orderAgain: z
    .boolean()
    .describe(
      'CU §12.3 «اطلب مرة أخرى»: delivered, rejected or cancelled, not a free re-delivery, while customers see the restaurant; false in the list of active orders.',
    ),
  timeline: z
    .array(
      z.object({
        step: z
          .enum([
            'placed',
            'accepted',
            'picked_up',
            'arrived',
            'delivered',
            'failed',
            'rejected',
            'cancelled',
          ])
          .describe(
            '«تم الطلب», «قبل المطعم», «استلم الكابتن», «الكابتن عند الباب», «تم التسليم», «تعذّر التسليم», «رفض المطعم», «أُلغي».',
          ),
        at: z.iso.datetime(),
      }),
    )
    .describe("CU §12.3: the order's short timeline, oldest first; only the steps it reached."),
  restaurant: z.object({ id: z.uuid(), nameAr: z.string(), nameEn: z.string().nullable() }),
  captain: z
    .object({
      firstName: z.string(),
      vehicle: z
        .enum(['walking', 'bicycle', 'motorbike', 'car'])
        .describe('«سيراً على الأقدام», «دراجة», «دراجة نارية» or «سيارة» (CU §11.3).'),
      atRestaurant: z
        .boolean()
        .describe(
          'Before the pickup: «الكابتن {الاسم} وصل إلى المطعم», or «الكابتن يستلم طلبك الآن» once ready (CU §11.2).',
        ),
      canCall: z
        .boolean()
        .describe(
          '«اتصال بالكابتن» (CU §11.3, §11.7, U12): shown from the pickup until the order ends; a tap asks POST …/captain-call for the number, which the app dials and never prints.',
        ),
    })
    .nullable()
    .describe(
      'The captain card from assignment (CU §11.3, Q14): «الكابتن {الاسم} في طريقه إلى المطعم»; never the captain track (CU §11.2). The photo comes with the object storage.',
    ),
  currency: z.string().length(3),
  money: z.object({
    itemsValue: minor,
    deliveryFee: minor,
    deliveryFree: z.boolean(),
    discount: minor.describe('«الخصم»; 0 without a code.'),
    rounding: minor,
    total: minor,
  }),
  promoCode: z.string().nullable().describe('The code of «الخصم» (CU §10.4); null without one.'),
  equivalents: z
    .array(z.object({ currency: z.string().length(3), amount: minor }))
    .describe("The total in the city's other currencies, by the order's own rates (CU §11.1)."),
  lines: z.array(
    z.object({
      position: z.int().describe("The line's place in the order, for a report's items (CU §12.2)."),
      itemId: z.uuid(),
      name: z.string(),
      quantity: z.int(),
      note: z.string().nullable(),
      options: z.array(z.object({ id: z.uuid(), name: z.string(), priceDelta: minor })),
      unitPrice: minor,
      lineTotal: minor,
      added: z.boolean().describe('Added by an edit of FOX DROP: marked «أُضيف» (CU §11.6).'),
      quantityBefore: z
        .int()
        .nullable()
        .describe('The quantity before an edit changed it, shown beside the new one (CU §11.6).'),
    }),
  ),
  removedLines: z
    .array(
      z.object({
        name: z.string(),
        quantity: z.int(),
        options: z.array(z.object({ name: z.string() })),
      }),
    )
    .describe('Lines an edit of FOX DROP removed, struck through as «حُذف» (CU §11.6).'),
  edited: z
    .boolean()
    .describe(
      'FOX DROP edited the order: the banner «عدّلت FOX DROP طلبك. المجموع الجديد: {المبلغ}» (CU §11.6).',
    ),
  payIn: z.string().length(3).nullable().describe('«سأدفع بـ»; null for «لم أحدد».'),
  payWith: payWithShown,
  note: z.string().nullable(),
  estimate: z
    .object({ fromMin: z.int(), toMin: z.int() })
    .describe('The range shown while placed (CU §11.1).'),
  address: z.object({
    location: z.object({ latitude: z.number(), longitude: z.number() }),
    neighbourhood: z.string().describe('«الحي» at placing.'),
    label: z.enum(addressLabels).nullable().describe('Null for an unsaved one.'),
    customLabel: z.string().nullable(),
    street: z.string(),
    floor: z.string().nullable(),
    landmark: z.string(),
    recipientName: z.string().nullable(),
    directions: z.string().nullable(),
  }),
});

class CustomerOrderDto extends createZodDto(z.object({ order: customerOrder })) {}

class CustomerActiveOrdersDto extends createZodDto(
  z.object({
    orders: z
      .array(customerOrder)
      .describe('Until each ends, newest first: the active-order bar (CU §6).'),
  }),
) {}

class CustomerOrderParamsDto extends createZodDto(z.object({ orderId: z.uuid() })) {}

// A page's cursor: the placing time and id of the last past order shown.
const CURSOR = /^(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z)_([0-9a-f-]{36})$/;

class CustomerOrderHistoryQueryDto extends createZodDto(
  z.object({
    cursor: z
      .string()
      .regex(CURSOR)
      .refine((cursor) => !Number.isNaN(Date.parse(cursor.split('_')[0]!)), 'a real moment')
      .optional()
      .describe('The `next` of the page before; none for the first page.'),
  }),
) {}

class CustomerOrderHistoryDto extends createZodDto(
  z.object({
    orders: z
      .array(
        z.object({
          id: z.uuid(),
          number: z.string(),
          restaurant: z.object({
            id: z.uuid(),
            nameAr: z.string(),
            nameEn: z.string().nullable(),
          }),
          placedAt: z.iso.datetime(),
          status: z.enum(orderStatuses),
          active: z.boolean().describe('Placed to arrived: listed first.'),
          total: z.object({ amount: minor, currency: z.string().length(3) }),
          redelivery: z.boolean().describe('A free re-delivery (AP §9.9.3): no «اطلب مرة أخرى».'),
          lines: z
            .array(z.object({ name: z.string(), quantity: z.int() }))
            .describe(
              "The order's lines in their order, without the ones an edit of FOX DROP removed.",
            ),
          orderAgain: z
            .boolean()
            .describe(
              "«اطلب مرة أخرى» is offered, by the rule of the order's own answer (GET orders/{orderId}).",
            ),
        }),
      )
      .describe(
        'CU §12.3 «طلباتي»: the first page holds every active order, then the past ones; each group newest first.',
      ),
    next: z
      .string()
      .nullable()
      .describe(
        `The cursor of the next page of ${ORDER_HISTORY_PAGE} past orders; null at the end.`,
      ),
  }),
) {}

class CustomerReportOrderDto extends createZodDto(
  z.object({
    typeCode: z
      .string()
      .min(1)
      .max(64)
      .describe("A code of Content's customer_problem list (AP Appendix B)."),
    note: z
      .string()
      .max(NOTE_MAX)
      .nullable()
      .describe('Optional, up to 300 characters; required for «أخرى» (CU §12.2).'),
    items: z
      .array(z.object({ position: z.int().min(0), quantity: z.int().min(1).max(99) }))
      .max(50)
      .describe(
        "The order's lines by position with how many: required for «صنف ناقص», «صنف خطأ» and «الطلب تالف», empty for the others.",
      ),
    photoUploadIds: z
      .array(z.uuid())
      .max(3)
      .refine((ids) => new Set(ids).size === ids.length, 'each photo once')
      .describe('Up to 3 photos, each from POST /v1/customer/uploads/report-photo once uploaded.'),
  }),
) {}

class CustomerCancelOrderDto extends createZodDto(
  z.object({
    reason: z
      .string()
      .min(1)
      .max(64)
      .describe("A code of Content's customer_cancel list (AP Appendix B)."),
    note: z
      .string()
      .max(NOTE_MAX)
      .nullable()
      .describe('The optional text of «سبب آخر»; null for the other reasons.'),
  }),
) {}

// CU §10.7: placing the order. A repeat of the command with its
// Idempotency-Key answers the order it placed. CU §4.3, §11: the order
// screen's reads, which the app fetches on opening, after every reconnect
// and every 30 seconds while the socket is down.
@CustomerController()
export class CustomerOrdersController {
  constructor(
    private readonly orders: OrdersService,
    private readonly merchants: MerchantsService,
    private readonly captains: CaptainsService,
    private readonly commands: OrderCommands,
    private readonly compensations: CompensationsService,
    private readonly lateCodes: LateCodesService,
    private readonly support: SupportService,
    private readonly ratings: RatingsService,
    private readonly customers: CustomersService,
    private readonly settings: SettingsService,
    @Inject(DATABASE) private readonly database: Database,
  ) {}

  @Get('orders/active')
  @AppSignedIn()
  @ZodResponse({ status: 200, type: CustomerActiveOrdersDto })
  async active(@CurrentAppSession() session: AppSession) {
    const orders = await this.orders.customerActiveOrders(session.accountId);
    const [names, captains] = await Promise.all([
      this.merchants.names([...new Set(orders.map((order) => order.restaurantId))]),
      this.captainsOf(orders),
    ]);
    return { orders: orders.map((order) => orderBody(order, names, captains)) };
  }

  // CU §12.3 «طلباتي» (slice 2.28b).
  @Get('orders')
  @AppSignedIn()
  @ZodResponse({ status: 200, type: CustomerOrderHistoryDto })
  async history(
    @CurrentAppSession() session: AppSession,
    @Query() query: CustomerOrderHistoryQueryDto,
  ) {
    const match = query.cursor === undefined ? null : CURSOR.exec(query.cursor);
    const { orders, more } = await this.orders.customerOrderHistory(
      session.accountId,
      match ? { placedAt: new Date(match[1]!), id: match[2]! } : null,
    );
    const [names, again] = await Promise.all([
      this.merchants.names([...new Set(orders.map((order) => order.restaurantId))]),
      this.orderAgain(
        session.accountId,
        orders.map((order) => ({ ...order, redelivery: order.redeliveryOfId !== null })),
      ),
    ]);
    const last = orders.at(-1);
    return {
      orders: orders.map((order) => {
        const restaurant = names.get(order.restaurantId);
        if (!restaurant) throw new Error(`order ${order.id} has an unknown restaurant`);
        return {
          id: order.id,
          number: text(order.number),
          restaurant: { id: order.restaurantId, ...restaurant },
          placedAt: order.placedAt.toISOString(),
          status: order.status,
          active: order.active,
          total: { amount: text(order.total), currency: order.currency },
          redelivery: order.redeliveryOfId !== null,
          lines: order.lines,
          orderAgain: again.has(order.id),
        };
      }),
      next: more && last ? `${last.placedAt.toISOString()}_${last.id}` : null,
    };
  }

  // 404 unknown_order for another customer's order.
  @Get('orders/:orderId')
  @AppSignedIn()
  @ZodResponse({ status: 200, type: CustomerOrderDto })
  async order(@CurrentAppSession() session: AppSession, @Param() params: CustomerOrderParamsDto) {
    const order = await this.orders.customerOrder(session.accountId, params.orderId);
    if (!order) {
      throw new NotFoundException({ statusCode: HttpStatus.NOT_FOUND, error: 'unknown_order' });
    }
    return { order: await this.withNames(order) };
  }

  // 409 quote_changed or order_blocked with the new quote, which shows the
  // restaurant busy or the customer at the limit (CU §5.5); 404 unknown_restaurant or
  // unknown_address; 409 outside_zones; 422 idempotency_key_reused.
  @Post('orders')
  @AppSignedIn()
  @Idempotent()
  @HttpCode(201)
  @ZodResponse({ status: 201, type: CustomerOrderDto })
  async place(
    @CurrentAppSession() session: AppSession,
    @IdempotencyKey() idempotencyKey: string,
    @Body() body: CustomerPlaceOrderDto,
  ) {
    try {
      const order = await this.orders.place(
        {
          accountId: session.accountId,
          idempotencyKey,
          quoteVersion: body.quoteVersion,
          request: {
            restaurantId: body.restaurantId,
            lines: body.lines.map((line) => ({
              ...line,
              knownUnitPrice: BigInt(line.knownUnitPrice),
            })),
            payIn: body.payIn,
            appVersion: body.appVersion,
            code: body.code,
            deviceId: session.deviceId,
          },
          address:
            body.addressId === null
              ? { fields: body.unsavedAddress! }
              : { addressId: body.addressId },
          note: body.note,
          payWith: body.payWith === null ? null : BigInt(body.payWith),
        },
        new Date(),
      );
      return { order: await this.withNames(order) };
    } catch (error) {
      if (!(error instanceof OrderRefusedError)) throw error;
      const { refusal, quote } = error;
      if (refusal === 'unknown_restaurant' || refusal === 'unknown_address') {
        throw new NotFoundException({ statusCode: HttpStatus.NOT_FOUND, error: refusal });
      }
      if (refusal === 'idempotency_key_reused') {
        throw new UnprocessableEntityException({
          statusCode: HttpStatus.UNPROCESSABLE_ENTITY,
          error: refusal,
        });
      }
      throw new ConflictException({
        statusCode: HttpStatus.CONFLICT,
        error: refusal,
        ...(quote ? { quote: quoteBody(quote) } : {}),
      });
    }
  }

  // CU §11.4: «إلغاء الطلب» while the restaurant has not answered. 409
  // order_state_changed with the order as it is now: accepted in the
  // meantime, «قبل المطعم طلبك قبل لحظات. لإلغائه تواصل مع الدعم.»; 404
  // unknown_order; 400 unknown_reason, reason_note_required,
  // reason_note_not_allowed; 422 idempotency_key_reused.
  @Post('orders/:orderId/cancel')
  @AppSignedIn()
  @Idempotent()
  @HttpCode(200)
  @ZodResponse({ status: 200, type: CustomerOrderDto })
  async cancel(
    @CurrentAppSession() session: AppSession,
    @IdempotencyKey() idempotencyKey: string,
    @Param() params: CustomerOrderParamsDto,
    @Body() body: CustomerCancelOrderDto,
  ) {
    try {
      const order = await this.commands.cancelByCustomer(
        {
          accountId: session.accountId,
          idempotencyKey,
          orderId: params.orderId,
          reason: body.reason,
          note: body.note,
        },
        new Date(),
      );
      return { order: await this.withNames(order) };
    } catch (error) {
      if (!(error instanceof OrderCommandRefusedError)) throw error;
      const { refusal } = error;
      if (refusal === 'unknown_order') {
        throw new NotFoundException({ statusCode: HttpStatus.NOT_FOUND, error: refusal });
      }
      if (refusal === 'idempotency_key_reused') {
        throw new UnprocessableEntityException({
          statusCode: HttpStatus.UNPROCESSABLE_ENTITY,
          error: refusal,
        });
      }
      if (refusal === 'order_state_changed' && error.order !== null) {
        throw new ConflictException({
          statusCode: HttpStatus.CONFLICT,
          error: refusal,
          order: await this.withNames(error.order),
        });
      }
      throw new BadRequestException({
        statusCode: HttpStatus.BAD_REQUEST,
        error: refusal,
        message: error.message,
      });
    }
  }

  // CU §11.7, CA §9.9 (slice 2.13d): «أنا قادم», or «سأتصل بالمستلم» for an
  // order with a recipient, to the captain's latest ping; the captain hears a
  // chime. 409 order_state_changed with the order (no ping waiting: answered
  // from another device, or the captain left the door); 404 unknown_order;
  // 422 idempotency_key_reused.
  @Post('orders/:orderId/answer-ping')
  @AppSignedIn()
  @Idempotent()
  @HttpCode(200)
  @ZodResponse({ status: 200, type: CustomerOrderDto })
  async answerPing(
    @CurrentAppSession() session: AppSession,
    @IdempotencyKey() idempotencyKey: string,
    @Param() params: CustomerOrderParamsDto,
  ) {
    try {
      const order = await this.commands.answerPing(
        { accountId: session.accountId, idempotencyKey, orderId: params.orderId },
        new Date(),
      );
      return { order: await this.withNames(order) };
    } catch (error) {
      if (!(error instanceof OrderCommandRefusedError)) throw error;
      const { refusal } = error;
      if (refusal === 'unknown_order') {
        throw new NotFoundException({ statusCode: HttpStatus.NOT_FOUND, error: refusal });
      }
      if (refusal === 'idempotency_key_reused') {
        throw new UnprocessableEntityException({
          statusCode: HttpStatus.UNPROCESSABLE_ENTITY,
          error: refusal,
        });
      }
      if (refusal === 'order_state_changed' && error.order !== null) {
        throw new ConflictException({
          statusCode: HttpStatus.CONFLICT,
          error: refusal,
          order: await this.withNames(error.order),
        });
      }
      throw error;
    }
  }

  // CU §12.2, AP §9.9.1 (slice 2.24a): «الإبلاغ عن مشكلة» on a delivered
  // order within customer.report_problem_window_hours, once (Q17). Answers
  // the order with its `report`; the app says «استلمنا بلاغك T-{رقم}…».
  // 404 unknown_order; 409 report_closed, already_reported, upload_used;
  // 400 unknown_reason, reason_note_required, items_required,
  // invalid_items, too_many_photos and the photo's upload_not_found,
  // upload_expired, upload_missing, upload_invalid; 422
  // idempotency_key_reused.
  @Post('orders/:orderId/report')
  @AppSignedIn()
  @Idempotent()
  @HttpCode(200)
  @ZodResponse({ status: 200, type: CustomerOrderDto })
  async report(
    @CurrentAppSession() session: AppSession,
    @IdempotencyKey() idempotencyKey: string,
    @Param() params: CustomerOrderParamsDto,
    @Body() body: CustomerReportOrderDto,
    @Req() request: FastifyRequest,
  ) {
    const order = await this.orders.customerOrder(session.accountId, params.orderId);
    if (!order) {
      throw new NotFoundException({ statusCode: HttpStatus.NOT_FOUND, error: 'unknown_order' });
    }
    const report: CustomerReport = {
      typeCode: body.typeCode,
      note: body.note,
      items: body.items,
      photoUploadIds: body.photoUploadIds,
    };
    const now = new Date();
    const facts = async (status: string, deliveredAt: Date | null): Promise<ReportedOrder> => ({
      id: order.id,
      cityId: order.cityId,
      number: order.number,
      active: false,
      customerId: session.accountId,
      restaurantId: order.restaurantId,
      captainId: order.captainId,
      status,
      deliveredAt,
      lines: order.lines.map(({ position, name, quantity }) => ({ position, name, quantity })),
    });
    await reportAnswered(async () => {
      // A repeat answers the order before any refusal.
      const replayed = await this.support.replayed(
        session.accountId,
        idempotencyKey,
        this.support.reportHash(order.id, report),
      );
      if (replayed !== null) return;
      const ready = await this.support.prepareReport(
        await facts(order.status, await this.orders.deliveredAt(order.id, order.placedAt)),
        report,
        now,
      );
      await this.database.db.transaction(async (tx) => {
        const locked = await lockOrder(tx, order.id, order.placedAt);
        if (!locked) {
          throw new NotFoundException({ statusCode: HttpStatus.NOT_FOUND, error: 'unknown_order' });
        }
        const deliveredAt = await this.orders.deliveredAt(order.id, order.placedAt, tx);
        await this.support.openReportIn(
          tx,
          ready,
          await facts(locked.status, deliveredAt),
          { accountId: session.accountId, context: requestContext(request) },
          idempotencyKey,
          now,
        );
      });
    });
    const after = await this.orders.customerOrder(session.accountId, order.id);
    return { order: await this.withNames(after!) };
  }

  // CU §12.1, U15, Q16 (slice 2.26a): «قيّم المطعم» and «قيّم الكابتن»,
  // either or both, on a delivered order within customer.rating_window_days.
  // A sent part is never edited, so no Idempotency-Key: a repeat is
  // 409 already_rated, and the order it answers shows the part. Answers the
  // order with its `rating`. 404 unknown_order; 409 not_ratable (not
  // delivered, a free re-delivery, or the captain's part without a captain),
  // rating_closed, already_rated; 400 unknown_reason, invalid_rating.
  @Post('orders/:orderId/rating')
  @AppSignedIn()
  @HttpCode(200)
  @ZodResponse({ status: 200, type: CustomerOrderDto })
  async rate(
    @CurrentAppSession() session: AppSession,
    @Param() params: CustomerOrderParamsDto,
    @Body() body: CustomerRateOrderDto,
  ) {
    try {
      await this.ratings.rate(
        session.accountId,
        params.orderId,
        {
          ...(body.restaurant === null ? {} : { restaurant: body.restaurant }),
          ...(body.captain === null ? {} : { captain: body.captain }),
        },
        new Date(),
      );
    } catch (error) {
      if (!(error instanceof RatingRefusedError)) throw error;
      const { refusal } = error;
      if (refusal === 'unknown_order') {
        throw new NotFoundException({ statusCode: HttpStatus.NOT_FOUND, error: refusal });
      }
      if (refusal === 'unknown_reason' || refusal === 'invalid_rating') {
        throw new BadRequestException({ statusCode: HttpStatus.BAD_REQUEST, error: refusal });
      }
      throw new ConflictException({ statusCode: HttpStatus.CONFLICT, error: refusal });
    }
    const order = await this.orders.customerOrder(session.accountId, params.orderId);
    return { order: await this.withNames(order!) };
  }

  private async withNames(order: OrderView) {
    const delivered = order.status === 'delivered';
    // A report stays on its order whatever the order became since (an
    // outcome changed to failed included); only its window needs delivered.
    const ended = !UNTIL_ENDED.includes(order.status);
    const [names, captains, compensation, lateCode, report, deliveredAt, redeliveries, ratings] =
      await Promise.all([
        this.merchants.names([order.restaurantId]),
        this.captainsOf([order]),
        order.cancellation === null ? null : this.compensations.issuedCode(order.id),
        order.acceptance === null ? null : this.lateCodes.forOrder(order.id),
        ended ? this.support.reportOn(order.id) : null,
        delivered ? this.orders.deliveredAt(order.id, order.placedAt) : null,
        this.orders.redeliveriesOf(order.id),
        this.ratings.ofOrder(order.id),
      ]);
    const again = await this.orderAgain(order.customerAccountId, [
      { ...order, redelivery: order.redelivery !== null },
    ]);
    const ratingUntil = await this.ratings.until(order, deliveredAt);
    const captainRatable = order.captainId !== null && ratingUntil !== null;
    const left = ratings.length < (captainRatable ? 2 : 1);
    const until =
      report === null
        ? await this.support.reportUntil({
            cityId: order.cityId,
            status: order.status,
            deliveredAt,
          })
        : null;
    return orderBody(order, names, captains, compensation, lateCode, {
      report,
      // Past its end the window is closed: the detail offers «تواصل مع الدعم».
      reportUntil: until !== null && until.getTime() > Date.now() ? until : null,
      redeliveries,
      rating: {
        until:
          left && ratingUntil !== null && ratingUntil.getTime() > Date.now() ? ratingUntil : null,
        captainRatable,
        restaurant: ratings.find((each) => each.party === 'restaurant') ?? null,
        captain: ratings.find((each) => each.party === 'captain') ?? null,
      },
      orderAgain: again.has(order.id),
      lateApologyAt: await this.lateApologyAt(order, ended),
    });
  }

  // CU §11.6, docs/domain/03: the promised time + order.delivery_late_alert_min,
  // while the order is not delivered.
  private async lateApologyAt(order: OrderView, ended: boolean): Promise<Date | null> {
    if (ended || order.acceptance === null) return null;
    const lateMin = await this.settings.get('order.delivery_late_alert_min', {
      cityId: order.cityId,
    });
    return new Date(order.acceptance.promisedAt.getTime() + lateMin * MINUTE_MS);
  }

  // CU §12.3: which of a customer's orders have «اطلب مرة أخرى»: delivered,
  // rejected or cancelled, never a free re-delivery, while customers (or this
  // admin test account) see the restaurant. The one rule of an order's own
  // answer and of «طلباتي», in the same reads for one order or a page.
  private async orderAgain(
    customerAccountId: string,
    orders: {
      id: string;
      restaurantId: string;
      status: OrderView['status'];
      redelivery: boolean;
    }[],
  ): Promise<Set<string>> {
    const ended = orders.filter((order) => !order.redelivery && ORDER_AGAIN.includes(order.status));
    if (ended.length === 0) return new Set();
    const [restaurants, testAccount] = await Promise.all([
      this.merchants.restaurantsById([...new Set(ended.map((order) => order.restaurantId))]),
      this.customers.isTestAccount(customerAccountId),
    ]);
    return new Set(
      ended.flatMap((order) => {
        const restaurant = restaurants.get(order.restaurantId);
        return restaurant && seenByCustomer(restaurant, testAccount) ? [order.id] : [];
      }),
    );
  }

  // The captains of these orders, without their number: «اتصال بالكابتن»
  // reveals it per tap (CU §11.3, §15).
  private async captainsOf(orders: OrderView[]): Promise<Map<string, Captain>> {
    const ids = [...new Set(orders.flatMap((order) => order.captainId ?? []))];
    const now = new Date();
    const found = await Promise.all(ids.map((id) => this.captains.captain(id, now)));
    return new Map(found.flatMap((captain) => (captain ? [[captain.id, captain] as const] : [])));
  }
}

const MINUTE_MS = 60_000;

// CU §12.3: the orders «اطلب مرة أخرى» follows.
const ORDER_AGAIN: readonly OrderView['status'][] = ['delivered', 'rejected', 'cancelled'];

// CU §11.3, U12: «اتصال بالكابتن» from the pickup until the order ends.
const CALL_CAPTAIN: readonly OrderView['status'][] = ['picked_up', 'arrived'];

// What the customer sees of the order: never the commission or the
// captain's pay (CU §11.1).
function orderBody(
  order: OrderView,
  names: Map<string, { nameAr: string; nameEn: string | null }>,
  captains: Map<string, Captain>,
  // CU §11.9: the compensation code on a cancelled order (slice 2.22b).
  compensation: Compensation | null = null,
  // CU §11.6: the order's late code (slice 2.22c).
  lateCode: LateCode | null = null,
  // CU §12.2, §12.3 (slice 2.24a): its report, the report's window and its
  // re-deliveries; the active orders' list reads none.
  after: {
    report: CustomerReportView | null;
    reportUntil: Date | null;
    redeliveries: { orderId: string; number: bigint }[];
    // CU §12.1 (slice 2.26a): its ratings and their window.
    rating: {
      until: Date | null;
      captainRatable: boolean;
      restaurant: RatingView | null;
      captain: RatingView | null;
    } | null;
    // CU §12.3 (slice 2.28b): «اطلب مرة أخرى» is offered.
    orderAgain: boolean;
    // CU §11.6 (slice L.1b): the late apology's moment.
    lateApologyAt: Date | null;
  } = {
    report: null,
    reportUntil: null,
    redeliveries: [],
    rating: null,
    orderAgain: false,
    lateApologyAt: null,
  },
) {
  const captain = order.captainId === null ? undefined : captains.get(order.captainId);
  const restaurant = names.get(order.restaurantId);
  if (!restaurant) throw new Error(`order ${order.id} has an unknown restaurant`);
  return {
    id: order.id,
    number: text(order.number),
    redeliveryOf:
      order.redelivery === null
        ? null
        : { orderId: order.redelivery.ofOrderId, number: text(order.redelivery.ofNumber) },
    status: order.status,
    version: order.version,
    placedAt: order.placedAt.toISOString(),
    report: after.report && {
      ticketId: after.report.ticketId,
      number: text(after.report.number),
      status: after.report.status,
      message: after.report.message,
      resolvedAt: after.report.resolvedAt?.toISOString() ?? null,
      replyWithinMinutes: after.report.replyWithinMinutes,
    },
    reportUntil: after.reportUntil?.toISOString() ?? null,
    rating: after.rating && {
      until: after.rating.until?.toISOString() ?? null,
      captainRatable: after.rating.captainRatable,
      restaurant: after.rating.restaurant && sentBody(after.rating.restaurant),
      captain: after.rating.captain && sentBody(after.rating.captain),
    },
    redeliveries: after.redeliveries.map((each) => ({
      orderId: each.orderId,
      number: text(each.number),
    })),
    promisedAt: order.acceptance?.promisedAt.toISOString() ?? null,
    lateApologyAt: after.lateApologyAt?.toISOString() ?? null,
    lateCode: lateCode && {
      ...personalCodeBody(lateCode),
      issuedAt: lateCode.issuedAt.toISOString(),
    },
    doorPing: order.doorPing && {
      at: order.doorPing.at.toISOString(),
      answer: order.doorPing.answer,
      answeredAt: order.doorPing.answeredAt?.toISOString() ?? null,
    },
    itemReport: order.itemReport && { at: order.itemReport.at.toISOString() },
    rejection: order.rejection && {
      at: order.rejection.at.toISOString(),
      reason: order.rejection.reason,
      text: order.rejection.customerText,
      unavailableItemIds: order.rejection.itemIds,
    },
    cancellation: order.cancellation && {
      at: order.cancellation.at.toISOString(),
      reason: order.cancellation.reason,
      text: order.cancellation.customerText ?? GENERIC_CUSTOMER_TEXT,
      byCustomer: order.cancellation.byCustomer,
      compensation:
        compensation === null || compensation.code === null
          ? null
          : personalCodeBody({
              ...compensation,
              code: compensation.code,
              validTo: compensation.codeValidTo!,
            }),
    },
    outcome: order.outcome && {
      at: order.outcome.at.toISOString(),
      outcome: order.outcome.outcome,
      status: order.outcome.status,
      text: order.outcome.customerText,
      amountToCollect: {
        amount: text(order.outcome.amountToCollect),
        currency: order.outcome.currency,
      },
      awaitingCollection: order.outcome.awaitingCollection,
    },
    delivery: order.delivery && {
      at: order.delivery.at.toISOString(),
      received: order.delivery.received.map((line) => ({
        amount: text(line.amount),
        currency: line.currency,
      })),
      change: order.delivery.change.map((line) => ({
        amount: text(line.amount),
        currency: line.currency,
      })),
    },
    orderAgain: after.orderAgain,
    timeline: timeline(order),
    restaurant: { id: order.restaurantId, ...restaurant },
    captain: captain
      ? {
          firstName: captain.name.split(' ')[0]!,
          vehicle: captain.vehicle,
          atRestaurant:
            order.captainTrack === 'at_merchant' || order.captainTrack === 'pickup_pending',
          canCall: CALL_CAPTAIN.includes(order.status),
        }
      : null,
    currency: order.currency,
    money: {
      itemsValue: text(order.money.itemsValue),
      deliveryFee: text(order.money.deliveryFee),
      deliveryFree: order.deliveryFree,
      discount: text(order.money.discount),
      rounding: text(order.money.rounding),
      total: text(order.money.total),
    },
    promoCode: order.promoCode,
    equivalents: order.equivalents.map((entry) => ({
      currency: entry.currency,
      amount: text(entry.amount),
    })),
    lines: order.lines.map((line) => ({
      ...line,
      options: line.options.map((option) => ({ ...option, priceDelta: text(option.priceDelta) })),
      unitPrice: text(line.unitPrice),
      lineTotal: text(line.lineTotal),
    })),
    removedLines: order.removedLines,
    edited: order.edited,
    payIn: order.payIn,
    payWith: payWithBody(order.payWith),
    note: order.note,
    estimate: order.estimate,
    address: order.address,
  };
}

const text = (value: bigint) => value.toString();

function sentBody(rating: RatingView) {
  return {
    stars: rating.stars,
    reasons: rating.reasons,
    comment: rating.comment,
    at: rating.at.toISOString(),
  };
}

function personalCodeBody(value: {
  code: string;
  kind: 'fixed_amount' | 'percentage';
  amount: bigint | null;
  percentBp: number | null;
  maxDiscount: bigint | null;
  currency: string;
  validTo: Date;
}) {
  return {
    code: value.code,
    kind: value.kind,
    amount: value.amount === null ? null : { amount: text(value.amount), currency: value.currency },
    percentBp: value.percentBp,
    maxDiscount:
      value.maxDiscount === null
        ? null
        : { amount: text(value.maxDiscount), currency: value.currency },
    validTo: value.validTo.toISOString(),
  };
}

// The report's refusals as HTTP answers: the tickets' and the photos'.
async function reportAnswered(run: () => Promise<void>): Promise<void> {
  try {
    await ticketAnswered(run);
  } catch (error) {
    if (error instanceof FilesRefusedError) {
      throw new BadRequestException({ statusCode: HttpStatus.BAD_REQUEST, error: error.refusal });
    }
    throw error;
  }
}
