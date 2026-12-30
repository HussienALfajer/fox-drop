import 'dart:convert';
import 'dart:io';

import 'package:core_l10n/core_l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

// Arabic-Indic (U+0660-0669) and Extended Arabic-Indic (U+06F0-06F9) digits.
final _easternDigits = RegExp('[٠-٩۰-۹]');

void main() {
  // AP §4.7: the apps show Western digits everywhere.
  test('no Arabic string is written with Eastern digits', () {
    final arb = File('lib/src/arb/app_ar.arb').readAsStringSync();
    final strings = (jsonDecode(arb) as Map<String, dynamic>).entries
        .where((entry) => !entry.key.startsWith('@'))
        .map((entry) => '${entry.key}: ${entry.value}');
    expect(strings.where(_easternDigits.hasMatch), isEmpty);
  });

  // The generated code formats placeholders with intl in the locale's name,
  // so a number or date placeholder must come out in Western digits too.
  test('numbers and dates in the app locale use Western digits', () async {
    final localeName = lookupAppLocalizations(const Locale('ar')).localeName;
    await initializeDateFormatting(localeName);

    final number = NumberFormat.decimalPattern(localeName).format(1234567.5);
    final date = DateFormat.yMd(
      localeName,
    ).add_Hm().format(DateTime(2026, 11, 5, 18, 30));

    expect(number, isNot(matches(_easternDigits)));
    expect(number, contains('1,234,567'));
    expect(date, isNot(matches(_easternDigits)));
    expect(date, contains('2026'));
  });

  // The int placeholders of the sign-in, the address limit and the home.
  test('the counts use Western digits', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));
    for (final text in [
      l10n.signInResendIn(45),
      l10n.signInResendInSpoken(60),
      l10n.signInResendInSpoken(5),
      l10n.signInTryLater(12),
      l10n.signInResendWait(30),
      l10n.signInWrongCode(3),
      l10n.customerAddressLimit(10),
      l10n.customerRestaurantsCount(5),
      l10n.customerRestaurantsCount(24),
      l10n.customerRestaurantsCount(100),
      l10n.customerNotificationsNew(7),
      l10n.customerNotificationsNew(30),
      l10n.customerOrderStep(2, 5),
      l10n.customerRunningOrdersSpoken(3),
      l10n.customerCartSpoken(12, '410 ₺'),
      l10n.customerItemsMore('شاورما', 4),
      l10n.customerDaysAgo(5),
      l10n.customerDaysAgo(20),
      l10n.customerCartHolds(3, 'برغر الساحة'),
      l10n.customerCartHolds(12, 'برغر الساحة'),
      l10n.customerChooseAtLeastLeft(3, 2),
      l10n.customerChosenOf('اختر حتى 3', 2),
      l10n.customerChosenMost(3),
      l10n.customerDecisions(3),
      l10n.customerGoesTo('البيت', l10n.customerEstimate(30, 40)),
      l10n.customerPieces(4),
      l10n.customerCodesHave(3),
      l10n.customerNoteLeft(5),
      l10n.customerNoteLeft(30),
      l10n.customerNoteFull(100),
      l10n.customerItemMost(20),
      l10n.customerItemMostHeld(15, 20),
      l10n.customerQuantity(2),
      l10n.customerCartWaits(3),
      l10n.customerCartWaits(12),
      l10n.customerCartPricesChanged(4),
      l10n.customerCartReview(5),
      l10n.customerCartReview(20),
      l10n.customerCartNextSpoken('متابعة', 12, '410 ₺'),
      l10n.customerCartNextCount('متابعة', 12),
    ]) {
      expect(text, isNot(matches(_easternDigits)));
      expect(text, matches(RegExp(r'\d')));
    }
  });

  // CU §8.1: a number beside a title follows the Arabic plural.
  test('the count of restaurants uses the Arabic plural', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));
    expect(l10n.customerRestaurantsCount(0), 'لا نتائج');
    expect(l10n.customerRestaurantsCount(1), 'مطعم واحد يوصل إليك');
    expect(l10n.customerRestaurantsCount(2), 'مطعمان يوصلان إليك');
    expect(l10n.customerRestaurantsCount(10), '10 مطاعم توصل إليك');
    expect(l10n.customerRestaurantsCount(11), '11 مطعماً يوصل إليك');
    expect(l10n.customerRestaurantsCount(100), '100 مطعم يوصل إليك');
  });

  // CU §9.1: under the rating, and over what the search in the menu found.
  test('ratings and items use the Arabic plural', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));
    for (final (count, ratings, items) in [
      (1, 'تقييم واحد', 'صنف واحد'),
      (2, 'تقييمان', 'صنفان'),
      (10, '10 تقييمات', '10 أصناف'),
      (11, '11 تقييماً', '11 صنفاً'),
      (100, '100 تقييم', '100 صنف'),
    ]) {
      expect(l10n.customerRatingsCount(count), ratings);
      expect(l10n.customerMenuCount(count), items);
    }
  });

  // CU §8.1: when a past order was placed, in days of the city's calendar.
  test('the days since an order use the Arabic plural', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));
    expect(l10n.customerDaysAgo(0), 'اليوم');
    expect(l10n.customerDaysAgo(1), 'أمس');
    expect(l10n.customerDaysAgo(2), 'منذ يومين');
    expect(l10n.customerDaysAgo(3), 'منذ 3 أيام');
    expect(l10n.customerDaysAgo(11), 'منذ 11 يوماً');
    expect(l10n.customerDaysAgo(30), 'منذ 30 يوماً');
  });

  // The screen reader's countdown says the seconds in words for 1 and 2,
  // and the plural noun of Arabic otherwise (customer sign-in annotations).
  test('the spoken countdown uses the Arabic plural', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));
    expect(l10n.signInResendInSpoken(1), 'يمكنك طلب رمز جديد بعد ثانية واحدة');
    expect(l10n.signInResendInSpoken(2), 'يمكنك طلب رمز جديد بعد ثانيتين');
    expect(l10n.signInResendInSpoken(5), 'يمكنك طلب رمز جديد بعد 5 ثوانٍ');
    expect(l10n.signInResendInSpoken(60), 'يمكنك طلب رمز جديد بعد 60 ثانية');
  });

  test('the wait after a limit uses the Arabic plural', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));
    expect(l10n.signInTryLater(1), 'طلبات كثيرة، حاول بعد دقيقة واحدة');
    expect(l10n.signInTryLater(2), 'طلبات كثيرة، حاول بعد دقيقتين');
    expect(l10n.signInTryLater(5), 'طلبات كثيرة، حاول بعد 5 دقائق');
    expect(l10n.signInTryLater(12), 'طلبات كثيرة، حاول بعد 12 دقيقة');
  });

  // The sign-in's reasons (customer sign-in, owner 2026-11-28).
  test('the sign-in names what it is asked for', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));
    expect(
      l10n.customerSignInReasonFavourite('مطعم بيت الشام'),
      'سجّل الدخول لتحفظ مطعم بيت الشام في مفضلتك',
    );
    expect(
      l10n.customerSignInReasonBannerCode('FOX20'),
      'سجّل الدخول لتستخدم الكود FOX20',
    );
  });

  // The formatters of AP §4.7 and CU §4.6.
  test('an average of stars drops a needless «.0»', () {
    expect(formatAverage(3.7), '3.7');
    expect(formatAverage(4), '4');
    expect(formatAverage(4.0), '4');
    expect(formatAverage(2.25), '2.3');
  });

  test('money, times, dates, durations and distances', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));
    expect(l10n.formatMoney('41000', 'TRY'), '410 ₺');
    expect(l10n.formatMoney('1050', 'USD'), r'10.50 $');
    expect(l10n.formatMoney('5', 'SYP'), '0.05 ل.س');
    expect(l10n.formatMoney('-250', 'TRY'), '-2.50 ₺');
    expect(l10n.formatMoney('100', 'EUR'), '1 EUR');
    expect(l10n.currencySymbol('USD'), r'$');
    expect(l10n.currencySymbol('EUR'), 'EUR');
    expect(l10n.formatMinuteOfDay(0), '12:00 ص');
    expect(l10n.formatMinuteOfDay(9 * 60 + 5), '9:05 ص');
    expect(l10n.formatMinuteOfDay(12 * 60), '12:00 م');
    expect(l10n.formatMinuteOfDay(23 * 60 + 30), '11:30 م');
    expect(l10n.formatDate(DateTime.utc(2026, 3, 6, 22)), '07/03/2026');
    // Moments are on the city's clock (UTC+3), whatever the phone's zone.
    expect(l10n.formatTime(DateTime.utc(2026, 11, 5, 15, 30)), '6:30 م');
    expect(l10n.weekdayOf(DateTime.utc(2026, 11, 7, 22)), 'الأحد');
    expect(l10n.weekdayName(0), 'الأحد');
    expect(l10n.weekdayName(6), 'السبت');
    expect(l10n.durationMinutes(12), '12 د');
    expect(l10n.formatReplyWithin(24 * 60), '24 ساعة');
    expect(l10n.formatReplyWithin(15), '15 دقيقة');
    expect(l10n.customerCodeUsesLeft(12), 'متبقٍ لك: 12');
    expect(l10n.customerRatingStar(4), '4 من 5');
    expect(l10n.customerYourRestaurantRating(5), 'تقييمك للمطعم: 5 من 5');
    expect(l10n.customerYourCaptainRating(3), 'تقييمك للكابتن: 3 من 5');
    expect(l10n.durationSeconds(45), '45 ث');
    expect(
      l10n.formatCountdown(const Duration(minutes: 6, seconds: 59)),
      '6:59',
    );
    expect(l10n.formatCountdown(const Duration(seconds: -3)), '0:00');
    expect(l10n.merchantAccept(20), 'قبول — 20 د');
    expect(l10n.merchantAutoConfirmIn(60), 'يُؤكَّد تلقائياً خلال 60 ث');
    // RA §4.5 (slice 2.42): the device check's alarm volume and delay.
    expect(l10n.merchantCheckAlarmVolume(70), 'صوت المنبّه الآن 70%');
    expect(l10n.merchantCheckOutputVolume(45), 'مستوى الصوت الآن 45%');
    expect(
      l10n.merchantCheckSleepAfter(30),
      'ينام الكمبيوتر الآن بعد 30 د دون استخدام.',
    );
    expect(l10n.captainCheckAlarmVolume(70), 'صوت المنبّه الآن 70%');
    expect(
      l10n.captainCheckConnectionResult(120, 15),
      'متصل — التأخر 120 ملي ثانية، دقة الموقع 15 م',
    );
    expect(
      l10n.merchantCheckConnectionDelay(120),
      'متصل — التأخر 120 ملي ثانية',
    );
    expect(l10n.captainOfferPreparing(8), 'قيد التحضير — جاهز بعد 8 د تقريباً');
    expect(l10n.captainPreparing(12), 'قيد التحضير — جاهز بعد 12 د');
    expect(l10n.captainStep(2, 'عند المطعم'), 'الخطوة 2 من 4: عند المطعم');
    expect(l10n.captainOrderItems('10423', 3), 'الطلب #10423 · الأصناف: 3');
    expect(l10n.captainLine(2, 'شاورما'), '2 × شاورما');
    expect(l10n.captainEarningsOrderCount(12), 'الطلبات: 12');
    expect(l10n.captainEarningsOnline(3, 25), 'ساعات الاتصال: 3 س 25 د');
    expect(l10n.captainStatementOrders(12), 'عدد الطلبات: 12');
    expect(l10n.formatDistance(850), '850 م');
    expect(l10n.formatDistance(2400), '2.4 كم');
    expect(
      l10n.customerCaptainAway(l10n.formatDistance(450)),
      'الكابتن على بُعد 450 م',
    );
    expect(l10n.customerCaptainLastSeen(4), 'آخر موقع قبل 4 د');
    for (final text in [
      l10n.formatMoney('123456789', 'SYP'),
      l10n.formatTime(DateTime(2026, 11, 5, 18, 30)),
      l10n.formatDate(DateTime(2026, 11, 5)),
      l10n.formatDistance(1234),
    ]) {
      expect(text, isNot(matches(_easternDigits)));
    }
  });
}
