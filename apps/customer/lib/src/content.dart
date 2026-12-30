import 'package:core_auth/core_auth.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api.dart';

/// A reason of a Content list (AP §9.13): the code goes back to the server,
/// the label is shown, and the note is `none`, `optional` or `required`.
class ReasonChoice {
  const ReasonChoice(this.code, this.label, {this.note = 'none'});

  final String code;
  final String label;
  final String note;

  bool get takesNote => note != 'none';
  bool get needsNote => note == 'required';
}

/// What the customer app reads from Content (`GET /v1/customer/content`, AP
/// §9.13): «الملاحظات الجاهزة» at checkout (CU §10.3), the self-cancel
/// reasons (CU §11.4, AP Appendix B), the problem report's types (CU §12.2),
/// the rating reasons by stars (CU §12.1) and the customer FAQ set (CU §13). The
/// other lists come with their screens.
class CustomerContent {
  const CustomerContent({
    required this.orderNotes,
    required this.cancelReasons,
    required this.problemTypes,
    required this.ratingReasons,
    required this.faq,
  });

  final List<ReasonChoice> orderNotes;
  final List<ReasonChoice> cancelReasons;

  /// «الإبلاغ عن مشكلة»'s types (CU §12.2, AP Appendix B).
  final List<ReasonChoice> problemTypes;

  /// The rating's reason chips (CU §12.1, AP Appendix B), by Content's list
  /// name: `restaurant_rating_low` (1–2 stars), `_mid` (3), `_high` (4–5),
  /// and the same for `captain_rating_*`.
  final Map<String, List<ReasonChoice>> ratingReasons;
  final List<({String question, String answer})> faq;
}

/// Read once and kept. A failed read shows a retry in the FAQ and the reason
/// lists, but nothing at checkout and in the rating, so it is read again.
final contentProvider = FutureProvider<CustomerContent>(
  (ref) => ref.readAgainOnFailure(() => _readContent(ref)),
);

Future<CustomerContent> _readContent(Ref ref) async {
  final answer = await ref
      .watch(coreApiProvider)
      .getCustomerApi()
      .customerContentGet();
  final body = answer.data!;
  return CustomerContent(
    orderNotes: [
      for (final note in body.reasons.orderNote)
        ReasonChoice(note.code, note.label),
    ],
    cancelReasons: [
      for (final reason in body.reasons.customerCancel)
        ReasonChoice(reason.code, reason.label, note: reason.note.name),
    ],
    problemTypes: [
      for (final reason in body.reasons.customerProblem)
        ReasonChoice(reason.code, reason.label, note: reason.note.name),
    ],
    ratingReasons: {
      for (final (name, list) in [
        ('restaurant_rating_low', body.reasons.restaurantRatingLow),
        ('restaurant_rating_mid', body.reasons.restaurantRatingMid),
        ('restaurant_rating_high', body.reasons.restaurantRatingHigh),
        ('captain_rating_low', body.reasons.captainRatingLow),
        ('captain_rating_mid', body.reasons.captainRatingMid),
        ('captain_rating_high', body.reasons.captainRatingHigh),
      ])
        name: [
          for (final reason in list) ReasonChoice(reason.code, reason.label),
        ],
    },
    faq: [
      for (final item in body.faq)
        (question: item.question, answer: item.answer),
    ],
  );
}

/// CU §13 «المساعدة»: the customer FAQ set. Unstyled.
class FaqScreen extends ConsumerWidget {
  const FaqScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.faqTitle)),
      body: switch (ref.watch(contentProvider)) {
        AsyncData(:final value) when value.faq.isEmpty => Center(
          child: Text(l10n.faqEmpty),
        ),
        AsyncData(:final value) => ListView(
          children: [
            for (final item in value.faq)
              ExpansionTile(
                title: Text(item.question),
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.all(16),
                    child: Text(item.answer),
                  ),
                ],
              ),
          ],
        ),
        AsyncError() => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(contentProvider),
            child: Text(l10n.contentFailed),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
