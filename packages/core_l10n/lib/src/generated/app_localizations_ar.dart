// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get customerAppName => 'تطبيق الزبون';

  @override
  String get captainAppName => 'تطبيق الكابتن';

  @override
  String get merchantAppName => 'تطبيق المطعم';

  @override
  String get statusLoading => 'جارٍ الاتصال بالخادم…';

  @override
  String get statusOk => 'الخادم يعمل';

  @override
  String get statusError => 'تعذّر الاتصال بالخادم';

  @override
  String get notFound => 'الصفحة غير موجودة';

  @override
  String get signInTitle => 'تسجيل الدخول';

  @override
  String get signInPhoneLabel => 'رقم الهاتف';

  @override
  String get signInInvalidPhone => 'رقم الهاتف غير صحيح';

  @override
  String get phoneEmpty => 'أدخل رقم هاتفك.';

  @override
  String phoneMissingDigits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ينقص $count أرقام.',
      two: 'ينقص رقمان.',
      one: 'ينقص رقم واحد.',
    );
    return '$_temp0';
  }

  @override
  String get phoneTooLong => 'الرقم أطول من المعتاد. تأكّد منه.';

  @override
  String get phoneLandline => 'هذا رقم أرضي. أدخل رقم جوال عليه واتساب.';

  @override
  String phoneNotMobilePrefix(String prefix) {
    return 'أدخل رقم جوال يبدأ بـ $prefix.';
  }

  @override
  String get phoneUnknownCode => 'رمز الدولة غير معروف.';

  @override
  String phoneSwitchedCountry(String country) {
    return 'عرفنا الدولة من رمزها: $country.';
  }

  @override
  String phoneCountryChip(String country, String code) {
    return 'الدولة: $country، $code. اضغط لتغييرها';
  }

  @override
  String get countrySheetTitle => 'اختر الدولة';

  @override
  String get countrySheetClose => 'إغلاق';

  @override
  String get countrySearch => 'ابحث باسم الدولة أو رمزها';

  @override
  String get countryPinned => 'الأكثر استعمالاً';

  @override
  String get countryAll => 'كل الدول';

  @override
  String get countryNone =>
      'لا دولة بهذا الاسم أو الرمز. جرّب جزءاً من اسمها بالعربية أو الإنجليزية، أو رمز الاتصال مثل 963.';

  @override
  String get signInSendCode => 'إرسال الرمز';

  @override
  String signInCodeSent(String phone) {
    return 'أرسلنا الرمز إلى واتساب على الرقم $phone';
  }

  @override
  String signInOperationsCodeHint(String phone) {
    return 'أدخل رمز الدخول الذي أعطتك إياه العمليات للرقم $phone';
  }

  @override
  String get signInCodeLabel => 'الرمز';

  @override
  String signInPasteCode(String code) {
    return 'لصق الرمز $code';
  }

  @override
  String get signInResend => 'إعادة الإرسال';

  @override
  String signInResendIn(int seconds) {
    return 'إعادة الإرسال بعد $seconds ث';
  }

  @override
  String signInResendInSpoken(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'يمكنك طلب رمز جديد بعد $seconds ثانية',
      few: 'يمكنك طلب رمز جديد بعد $seconds ثوانٍ',
      two: 'يمكنك طلب رمز جديد بعد ثانيتين',
      one: 'يمكنك طلب رمز جديد بعد ثانية واحدة',
    );
    return '$_temp0';
  }

  @override
  String get signInEditPhone => 'تعديل الرقم';

  @override
  String get signInNotOnWhatsapp => 'هذا الرقم غير مسجّل على واتساب';

  @override
  String get signInWriteAnotherNumber =>
      'هذا الرقم غير مسجّل على واتساب، اكتب رقماً آخر';

  @override
  String get signInDailyLimit =>
      'تجاوزت عدد المحاولات المسموح، حاول غداً أو تواصل مع الدعم';

  @override
  String get signInAbroadLimit =>
      'بلغنا حدّ الرموز اليومي للأرقام خارج سوريا وتركيا. حاول غداً، أو استعمل رقماً سورياً أو تركياً.';

  @override
  String signInTryLater(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'طلبات كثيرة، حاول بعد $minutes دقيقة',
      few: 'طلبات كثيرة، حاول بعد $minutes دقائق',
      two: 'طلبات كثيرة، حاول بعد دقيقتين',
      one: 'طلبات كثيرة، حاول بعد دقيقة واحدة',
    );
    return '$_temp0';
  }

  @override
  String signInResendWait(int seconds) {
    return 'انتظر $seconds ث قبل طلب رمز جديد';
  }

  @override
  String get signInUnavailable => 'تعذّر إرسال الرمز الآن، حاول بعد قليل.';

  @override
  String get signInUnavailableOperations =>
      'تعذّر إرسال الرمز الآن. اتصل بالعمليات ليعطوك رمز دخول، أو حاول بعد قليل.';

  @override
  String get signInOperationsCode => 'لديّ رمز من العمليات';

  @override
  String get signInCallOperations => 'اتصال بالعمليات';

  @override
  String get signInWhatsappOperations => 'واتساب العمليات';

  @override
  String signInWrongCode(int attempts) {
    return 'الرمز غير صحيح. المحاولات المتبقية: $attempts';
  }

  @override
  String get signInCodeExpired => 'انتهت صلاحية الرمز، اطلب رمزاً جديداً';

  @override
  String get signInError => 'تعذّر الاتصال بالخادم، حاول مرة أخرى';

  @override
  String get signInCheckFailed =>
      'تعذّر التحقق الآن بسبب عطل عندنا، وليس في رمزك. حاول مرة أخرى.';

  @override
  String get signInRetryCheck => 'إعادة المحاولة';

  @override
  String get signInPhoneHint => 'سنرسل لك رمزاً على واتساب';

  @override
  String get signInSending => 'جارٍ الإرسال';

  @override
  String get signInClose => 'إغلاق';

  @override
  String get signInAttemptsUsed =>
      'استنفدت محاولات هذا الرمز، اطلب رمزاً جديداً';

  @override
  String signInAttemptsUsedAnd(String reason) {
    return 'استنفدت محاولات هذا الرمز. $reason';
  }

  @override
  String get signInAppCheckFailed =>
      'تعذّر التحقق من هذا التطبيق. حدّثه من المتجر وحاول مرة أخرى، أو تواصل مع الدعم.';

  @override
  String get signInStatusChecking => 'جارٍ التحقق…';

  @override
  String get signInStatusLate =>
      'لم يصل بعد؟ تأكد أن واتساب يعمل على هذا الرقم';

  @override
  String get fieldOptional => 'اختياري';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get signedIn => 'تم تسجيل الدخول';

  @override
  String get save => 'حفظ';

  @override
  String get merchantNotRegistered =>
      'هذا الرقم غير مسجّل لدى أي مطعم في FOX DROP';

  @override
  String get merchantRestaurantDraft =>
      'حساب مطعمك قيد الإعداد. سنتواصل معك عند جاهزيته.';

  @override
  String get merchantRestaurantTerminated =>
      'انتهى تعاقد مطعمك مع FOX DROP، ولا يمكن للكاشير الدخول.';

  @override
  String get merchantDeviceNameTitle => 'سمِّ هذا الجهاز';

  @override
  String get merchantDeviceNameHint => 'مثل «كاشير 1» أو «تابلت المطبخ»';

  @override
  String get captainSignedInElsewhere => 'سُجّل دخولك من جهاز آخر';

  @override
  String get captainActiveOrderElsewhere =>
      'لديك طلب نشط على جهاز آخر. اتصل بالعمليات لتحرير جهازك القديم.';

  @override
  String get captainContractEnded => 'انتهى تعاقدك مع FOX DROP.';

  @override
  String get captainNotRegistered => 'هذا الرقم غير مسجّل ككابتن في FOX DROP';

  @override
  String money(String amount, String symbol) {
    return '$amount $symbol';
  }

  @override
  String timeMorning(String clock) {
    return '$clock ص';
  }

  @override
  String timeEvening(String clock) {
    return '$clock م';
  }

  @override
  String durationMinutes(int count) {
    return '$count د';
  }

  @override
  String distanceMetres(int count) {
    return '$count م';
  }

  @override
  String distanceKilometres(String count) {
    return '$count كم';
  }

  @override
  String get weekdaySunday => 'الأحد';

  @override
  String get weekdayMonday => 'الاثنين';

  @override
  String get weekdayTuesday => 'الثلاثاء';

  @override
  String get weekdayWednesday => 'الأربعاء';

  @override
  String get weekdayThursday => 'الخميس';

  @override
  String get weekdayFriday => 'الجمعة';

  @override
  String get weekdaySaturday => 'السبت';

  @override
  String get customerProfileTitle => 'أكمل بياناتك';

  @override
  String get customerProfileFirstName => 'الاسم';

  @override
  String get customerProfileLastName => 'الكنية';

  @override
  String get customerProfileOptional => '(اختياري)';

  @override
  String get customerProfileNoName => 'اكتب اسمك';

  @override
  String get customerProfileInvalidFirstName => 'الاسم: حروف فقط، من 2 إلى 30';

  @override
  String get customerProfileInvalidLastName => 'الكنية: حروف فقط، من 2 إلى 30';

  @override
  String get customerProfileBoardAsk => 'اسمك؟';

  @override
  String get customerProfileGender => 'الجنس';

  @override
  String get customerProfileMale => 'ذكر';

  @override
  String get customerProfileFemale => 'أنثى';

  @override
  String get customerProfileGenderRequired => 'اختر الجنس';

  @override
  String get customerProfileBirthday => 'تاريخ الميلاد';

  @override
  String get customerProfileTerms => 'أوافق على الشروط وسياسة الخصوصية';

  @override
  String get customerProfileTermsRequired => 'وافق على الشروط لتتابع';

  @override
  String get customerProfileReadTerms => 'اقرأها';

  @override
  String get customerProfileReadTermsSpoken => 'اقرأ الشروط وسياسة الخصوصية';

  @override
  String get customerProfileIntro => 'خطوة أخيرة، ليصل طلبك باسمك';

  @override
  String get customerProfileIntroAccount => 'خطوة أخيرة ليكتمل حسابك';

  @override
  String get customerProfileHint =>
      'الجنس وتاريخ الميلاد لا يظهران للمطعم ولا للكابتن';

  @override
  String get customerProfileSaveReturn => 'حفظ والعودة إلى الطلب';

  @override
  String get customerProfileSaving => 'جارٍ الحفظ';

  @override
  String get customerProfileNoAnswer => 'تعذّر الاتصال بالخادم، حاول مرة أخرى';

  @override
  String get customerProfileFailed =>
      'لم تُحفظ بياناتك بسبب عطل عندنا. حاول مرة أخرى.';

  @override
  String get customerProfileBirthdayHint => 'اختر التاريخ';

  @override
  String get customerProfileInvalidBirthday => 'اختر تاريخاً قبل اليوم';

  @override
  String get customerBirthdayDay => 'اليوم';

  @override
  String get customerBirthdayMonth => 'الشهر';

  @override
  String get customerBirthdayYear => 'السنة';

  @override
  String customerBirthdayChoose(String left) {
    return 'اختر $left';
  }

  @override
  String customerBirthdayAnd(String first, String second) {
    return '$first و$second';
  }

  @override
  String customerBirthdayMonthNumbered(String number, String name) {
    return '$number · $name';
  }

  @override
  String customerBirthdayChosen(String day, String month, String year) {
    return '$day $month $year';
  }

  @override
  String customerBirthdayNoSuchDay(String day, String month, String year) {
    return 'لا يوجد يوم $day في $month $year';
  }

  @override
  String get customerBirthdayRemove => 'إزالة التاريخ';

  @override
  String monthName(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      '1': 'كانون الثاني',
      '2': 'شباط',
      '3': 'آذار',
      '4': 'نيسان',
      '5': 'أيار',
      '6': 'حزيران',
      '7': 'تموز',
      '8': 'آب',
      '9': 'أيلول',
      '10': 'تشرين الأول',
      '11': 'تشرين الثاني',
      'other': 'كانون الأول',
    });
    return '$_temp0';
  }

  @override
  String get customerDatePickerDone => 'تم';

  @override
  String get customerCodesSignIn => 'سجّل الدخول لاستخدام الأكواد';

  @override
  String get customerGuestOrders => 'سجّل الدخول لترى طلباتك';

  @override
  String get customerGuestAccount =>
      'سجّل الدخول لتحفظ عناوينك وأكوادك ومفضلتك';

  @override
  String get customerSignInReasonCheckout => 'أكّد رقمك وبياناتك ليكتمل طلبك';

  @override
  String get customerSignInReturnCheckout => 'سنعيدك إلى طلبك فوراً';

  @override
  String get customerSignInReturnBack => 'سنعيدك إلى حيث كنت';

  @override
  String get customerSignInPhoneVerified => 'تم التحقق من رقمك';

  @override
  String get customerSignInNextDetails => 'بقيت بياناتك، ثم نعيدك إلى طلبك';

  @override
  String get customerSignInNextDetailsBack =>
      'بقيت بياناتك، ثم نعيدك إلى حيث كنت';

  @override
  String get customerSignInReasonAddresses => 'سجّل الدخول لتحفظ عناوينك';

  @override
  String get customerSignInReasonCodes => 'سجّل الدخول لترى أكوادك';

  @override
  String get customerSignInReasonNotifications => 'سجّل الدخول لترى إشعاراتك';

  @override
  String customerSignInReasonFavourite(String restaurant) {
    return 'سجّل الدخول لتحفظ $restaurant في مفضلتك';
  }

  @override
  String customerSignInReasonBannerCode(String code) {
    return 'سجّل الدخول لتستخدم الكود $code';
  }

  @override
  String get customerSignInReasonPriceReport =>
      'سجّل الدخول لتبلغ عن سعر مختلف';

  @override
  String get customerSave => 'حفظ';

  @override
  String get customerSaveFailed => 'تعذّر الحفظ، حاول مجدداً';

  @override
  String get customerWhereToDeliver => 'أين نوصل طلبك؟';

  @override
  String get customerUseMyLocation => 'استخدم موقعي الحالي';

  @override
  String get customerChooseOnMap => 'اختر على الخريطة';

  @override
  String get customerConfirmLocation => 'تأكيد الموقع';

  @override
  String get customerZoomInToConfirm => 'قرّب الخريطة لتحديد موقعك بدقة';

  @override
  String get customerNoRestaurantsHere => 'لا توجد مطاعم توصل إلى موقعك حالياً';

  @override
  String get customerComingSoon => 'قريباً في منطقتك';

  @override
  String get customerVote => 'صوّت لمنطقتك';

  @override
  String get customerVoteThanks => 'شكراً، وصلنا صوتك';

  @override
  String get customerLocationServiceOff => 'خدمة الموقع متوقفة';

  @override
  String get customerLocationDenied => 'لم تسمح للتطبيق بمعرفة موقعك';

  @override
  String get customerLocationFailed => 'تعذّر تحديد موقعك الآن. حاول مجدداً.';

  @override
  String get customerWhereToDeliverLine => 'لنعرض لك المطاعم التي توصل إليك.';

  @override
  String get customerLocationDeniedLine =>
      'لا مشكلة، اختر مكان التوصيل على الخريطة.';

  @override
  String get customerLocationServiceOffLine =>
      'شغّلها بالزر أدناه، أو اختر مكان التوصيل على الخريطة.';

  @override
  String get customerLocationServiceOn => 'تشغيل خدمة الموقع';

  @override
  String get customerLocationFailedTitle => 'تعذّر تحديد موقعك الآن';

  @override
  String get customerLocationFailedLine =>
      'قد تكون الإشارة ضعيفة داخل المبنى. اقترب من نافذة وحاول مرة أخرى، أو اختر على الخريطة.';

  @override
  String get customerServerFailed => 'تعذّر الاتصال بالخادم';

  @override
  String get customerServerFailedLine =>
      'تأكد من اتصالك بالإنترنت ثم حاول مرة أخرى.';

  @override
  String get customerPlaceServerFailed =>
      'تعذّر الاتصال بالخادم. تأكد من اتصالك بالإنترنت ثم حاول مرة أخرى.';

  @override
  String get customerRestaurantsFailed => 'تعذّر تحميل المطاعم';

  @override
  String get customerRestaurantsFailedLine =>
      'عنوانك محفوظ. تأكد من اتصالك بالإنترنت ثم حاول مرة أخرى.';

  @override
  String get customerOutsideLine =>
      'لا نوصل إلى هذا المكان بعد. صوتك يساعدنا أن نعرف أين نصل أولاً.';

  @override
  String get customerOutsideShort => 'لا نوصل إلى هذا المكان بعد.';

  @override
  String get customerVoteFailed =>
      'لم يصل صوتك. تأكد من اتصالك وحاول مرة أخرى.';

  @override
  String get customerNoRestaurantsTryPlace => 'جرّب مكاناً آخر قريباً منك.';

  @override
  String get customerNoRestaurantsTryAddress => 'جرّب عنواناً آخر من عناوينك.';

  @override
  String get customerPickAddress => 'اختر من عناوينك';

  @override
  String get customerHaveAccount => 'لديك حساب؟';

  @override
  String get customerHaveSavedAddress => 'لديك عنوان محفوظ في حسابك؟';

  @override
  String get customerDeliverTo => 'التوصيل إلى';

  @override
  String get customerHere => 'موقعك الحالي';

  @override
  String get customerChosenPoint => 'النقطة المختارة';

  @override
  String get customerPlaceJoin => '، ';

  @override
  String get customerSignInReasonPlace => 'سجّل الدخول لتختار من عناوينك';

  @override
  String get customerAddressesFailed => 'تعذّر تحميل عناوينك';

  @override
  String get customerOpenAppSettings => 'فتح إعدادات التطبيق';

  @override
  String get customerPlaceLocating => 'جارٍ تحديد موقعك';

  @override
  String get customerPlaceChecking => 'جارٍ التحقق من المكان';

  @override
  String get customerVoteSending => 'جارٍ إرسال صوتك';

  @override
  String get customerRestaurantsLoading => 'جارٍ تحميل المطاعم';

  @override
  String get customerAddressesLoading => 'جارٍ تحميل عناوينك';

  @override
  String get customerTabHome => 'الرئيسية';

  @override
  String get customerNoOrdersLine => 'ستجد طلباتك هنا، وتعيد ما أعجبك بضغطة.';

  @override
  String get customerBrowseRestaurants => 'تصفّح المطاعم';

  @override
  String get customerSearchNoPlaceLine =>
      'حدّد مكان التوصيل أولاً، لنبحث في المطاعم التي توصل إليك.';

  @override
  String get customerSetPlace => 'تحديد المكان';

  @override
  String customerChangePlace(String place) {
    return 'التوصيل إلى $place. تغيير المكان';
  }

  @override
  String get customerTryAgain => 'حاول مجدداً';

  @override
  String get customerOffline => 'لا يوجد اتصال بالإنترنت';

  @override
  String get customerOfflineKept => 'لا يوجد اتصال. هذا آخر ما حُفظ في هاتفك.';

  @override
  String get customerHomeNearest => 'الأقرب إليك';

  @override
  String get customerHomeMostOrdered => 'الأكثر طلباً';

  @override
  String get customerHomeNew => 'جديد على FOX DROP';

  @override
  String get customerHomeOffers => 'العروض';

  @override
  String get customerHomeAll => 'كل المطاعم';

  @override
  String get customerHomeNearestLine => 'أقرب المطاعم إلى مكان التوصيل';

  @override
  String get customerHomeMostOrderedLine => 'الأكثر طلباً هذا الشهر';

  @override
  String get customerHomeNewLine => 'انضمت إلينا هذا الشهر';

  @override
  String get customerHomeOffersLine => 'مطاعم عليها كود خصم الآن';

  @override
  String get customerSeeAll => 'عرض الكل';

  @override
  String customerSeeAllOf(String section) {
    return 'عرض الكل: $section';
  }

  @override
  String get customerBack => 'رجوع';

  @override
  String customerRestaurantsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مطعم يوصل إليك',
      many: '$count مطعماً يوصل إليك',
      few: '$count مطاعم توصل إليك',
      two: 'مطعمان يوصلان إليك',
      one: 'مطعم واحد يوصل إليك',
      zero: 'لا نتائج',
    );
    return '$_temp0';
  }

  @override
  String get customerFilters => 'تصفية';

  @override
  String get customerFilterOpen => 'مفتوح الآن';

  @override
  String get customerFilterOffers => 'عروض';

  @override
  String get customerNoFiltered => 'لا يوجد مطعم بهذه التصفية الآن';

  @override
  String get customerNoFilteredLine => 'أزل التصفية لترى كل ما يوصل إليك.';

  @override
  String get customerClearFilters => 'إزالة التصفية';

  @override
  String customerNoCategory(String category) {
    return 'لا يوجد مطعم «$category» يوصل إليك الآن';
  }

  @override
  String get customerNoCategoryLine => 'جرّب تصنيفاً آخر.';

  @override
  String get customerShowAllRestaurants => 'عرض كل المطاعم';

  @override
  String get customerCategories => 'التصنيفات';

  @override
  String get customerCategoryAll => 'الكل';

  @override
  String get customerRefreshed => 'حُدّثت القائمة';

  @override
  String get customerCategory => 'التصنيف';

  @override
  String get customerNew => 'جديد';

  @override
  String customerRating(String rating, int count) {
    return '$rating ($count)';
  }

  @override
  String customerEstimate(int from, int to) {
    return '$from–$to د';
  }

  @override
  String get customerFreeDelivery => 'توصيل مجاني';

  @override
  String customerDeliveryFeeValue(String amount) {
    return 'رسوم التوصيل $amount';
  }

  @override
  String customerDeliveryFeeShort(String amount) {
    return 'توصيل $amount';
  }

  @override
  String get customerDeliveryWord => 'توصيل';

  @override
  String customerRatingSpoken(String rating) {
    return 'التقييم $rating';
  }

  @override
  String customerMinimumOrder(String amount) {
    return 'الحد الأدنى للطلب $amount';
  }

  @override
  String customerFreeDeliveryFrom(String amount) {
    return 'توصيل مجاني للطلبات من $amount فأكثر';
  }

  @override
  String get customerRestaurantBusyMode => 'قد يستغرق الطلب وقتاً أطول قليلاً';

  @override
  String get customerRestaurantBusy => 'المطعم مشغول حالياً، جرّب بعد قليل';

  @override
  String customerRestaurantPausedFor(String duration) {
    return 'المطعم متوقف مؤقتاً، يعود خلال $duration';
  }

  @override
  String get customerRestaurantPausedSoon => 'المطعم متوقف مؤقتاً، يعود قريباً';

  @override
  String customerRestaurantOpensAt(String day, String time) {
    return 'مغلق — يفتح $day $time';
  }

  @override
  String customerRestaurantClosedUntil(String date) {
    return 'مغلق حتى $date';
  }

  @override
  String get customerRestaurantClosed => 'مغلق';

  @override
  String get customerBadgeBusy => 'مشغول';

  @override
  String get customerBadgePaused => 'متوقف مؤقتاً';

  @override
  String get customerNotCovered => 'هذا المطعم لا يوصل إلى هذا العنوان';

  @override
  String get customerSamePrices => 'نفس أسعار المحل';

  @override
  String get customerSamePricesExplained =>
      'أسعار هذا المطعم في التطبيق هي نفس أسعاره في المحل. إن وجدت فرقاً فأخبرنا.';

  @override
  String get customerOk => 'موافق';

  @override
  String get customerOpeningHours => 'أوقات العمل';

  @override
  String customerHoursRange(String opens, String closes) {
    return '$opens – $closes';
  }

  @override
  String get customerMenuCategories => 'أقسام القائمة';

  @override
  String customerMenuWindow(String opens, String closes) {
    return 'من $opens إلى $closes';
  }

  @override
  String customerRatingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تقييم',
      many: '$count تقييماً',
      few: '$count تقييمات',
      two: 'تقييمان',
      one: 'تقييم واحد',
    );
    return '$_temp0';
  }

  @override
  String get customerRatingLabel => 'التقييم';

  @override
  String get customerDeliveryTimeLabel => 'وقت التوصيل';

  @override
  String get customerDeliveryLabel => 'التوصيل';

  @override
  String get customerMinimumLabel => 'الحد الأدنى للطلب';

  @override
  String get customerHoursToday => '(اليوم)';

  @override
  String get customerHoursClosedAllDay => 'مغلق طوال اليوم';

  @override
  String get customerMenuLoading => 'جارٍ تحميل القائمة';

  @override
  String get customerMenuFailed => 'تعذّر تحميل قائمة المطعم';

  @override
  String get customerMenuFailedLine =>
      'تأكد من اتصالك بالإنترنت ثم حاول مرة أخرى.';

  @override
  String get customerRestaurantGoneLine =>
      'لا يستقبل الطلبات عبر التطبيق الآن. تصفّح المطاعم التي توصل إليك.';

  @override
  String get customerRestaurantNoPlaceLine =>
      'حدّد مكان التوصيل أولاً، لنعرض لك القائمة والرسوم ووقت التوصيل.';

  @override
  String get customerMenuSearchClose => 'إغلاق البحث';

  @override
  String customerMenuCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صنف',
      many: '$count صنفاً',
      few: '$count أصناف',
      two: 'صنفان',
      one: 'صنف واحد',
    );
    return '$_temp0';
  }

  @override
  String customerMenuNoResults(String query) {
    return 'لا يوجد «$query» في هذه القائمة';
  }

  @override
  String get customerMenuNoResultsLine =>
      'جرّب كلمة أقصر، أو تصفّح القائمة كلها.';

  @override
  String get customerMenuShowAll => 'عرض كل القائمة';

  @override
  String get customerMenuSearch => 'ابحث في القائمة';

  @override
  String customerFromPrice(String amount) {
    return 'من $amount';
  }

  @override
  String get customerAvailableTomorrow => 'يتوفر غداً';

  @override
  String customerAvailableFrom(String time) {
    return 'متوفر من $time';
  }

  @override
  String get customerUnavailable => 'غير متوفر حالياً';

  @override
  String customerCartCount(int count) {
    return 'السلة ($count)';
  }

  @override
  String get customerRequired => 'إجباري';

  @override
  String customerChoose(int count) {
    return 'اختر $count';
  }

  @override
  String customerChooseUpTo(int count) {
    return 'اختر حتى $count';
  }

  @override
  String customerChooseBetween(int min, int max) {
    return 'اختر من $min إلى $max';
  }

  @override
  String customerChooseAtLeast(int count) {
    return 'اختر $count على الأقل';
  }

  @override
  String get customerItemNoteHint => 'مثلاً: بدون بصل';

  @override
  String customerChooseAtLeastLeft(int count, int left) {
    return 'اختر $count على الأقل، بقي $left';
  }

  @override
  String customerChosenOf(String rule, int count) {
    return '$rule، اخترت $count';
  }

  @override
  String customerChosenMost(int count) {
    return 'اخترت $count، وهذا أقصى عدد. أزل واحداً لتختار غيره.';
  }

  @override
  String get customerGroupDone => 'تم';

  @override
  String get customerItemNote => 'ملاحظة للمطعم';

  @override
  String customerNoteLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقي $count حرف',
      many: 'بقي $count حرفاً',
      few: 'بقيت $count أحرف',
      two: 'بقي حرفان',
      one: 'بقي حرف واحد',
    );
    return '$_temp0';
  }

  @override
  String customerNoteFull(int count) {
    return 'وصلت إلى $count حرف';
  }

  @override
  String customerItemMost(int count) {
    return 'الحد $count للصنف الواحد';
  }

  @override
  String customerItemMostHeld(int held, int count) {
    return 'في سلتك $held منه، والحد $count للصنف الواحد';
  }

  @override
  String get customerLess => 'أنقص الكمية';

  @override
  String get customerMore => 'زد الكمية';

  @override
  String customerQuantity(int count) {
    return 'الكمية $count';
  }

  @override
  String get customerTagNew => 'جديد';

  @override
  String get customerTagMostOrdered => 'الأكثر طلباً';

  @override
  String get customerTagSpicy => 'حار';

  @override
  String customerOptionExtra(String amount) {
    return '+$amount';
  }

  @override
  String get customerAdd => 'أضف';

  @override
  String customerSaveFor(String amount) {
    return 'حفظ — $amount';
  }

  @override
  String customerAddedToCart(String item) {
    return 'أُضيف $item إلى السلة';
  }

  @override
  String customerSavedInCart(String item) {
    return 'حُفظ $item في السلة';
  }

  @override
  String get customerItemLoading => 'يُحمَّل الصنف';

  @override
  String get customerItemFailed => 'تعذّر تحميل الصنف';

  @override
  String get customerItemFailedLine => 'تحقق من الإنترنت ثم أعد المحاولة.';

  @override
  String get customerItemGoneLine => 'اختر غيره من القائمة.';

  @override
  String get customerShowMenu => 'عرض القائمة';

  @override
  String customerNoteTooLong(int count) {
    return 'الملاحظة أطول من $count حرفاً';
  }

  @override
  String get customerNoPhoneInNote =>
      'لا تكتب أرقام هواتف في الملاحظة. رقم التواصل يصل إلى الكابتن تلقائياً.';

  @override
  String customerAddFor(String amount) {
    return 'أضف — $amount';
  }

  @override
  String get customerNewCart => 'سلة جديدة';

  @override
  String get customerCancel => 'إلغاء';

  @override
  String get customerCart => 'السلة';

  @override
  String customerCartOf(String restaurant) {
    return 'سلة $restaurant';
  }

  @override
  String customerCartOfSpoken(String restaurant, int count, String value) {
    return 'سلة $restaurant، العدد $count، القيمة $value';
  }

  @override
  String customerBlockedHere(String restaurant, String reason) {
    return '$restaurant: $reason';
  }

  @override
  String customerRowAdd(String item) {
    return 'أضف $item';
  }

  @override
  String customerRowAddMore(String item, int count) {
    return 'أضف $item، في السلة $count';
  }

  @override
  String customerRowAddOff(String item, String reason) {
    return 'أضف $item. $reason';
  }

  @override
  String customerRowMore(String item) {
    return 'زد $item';
  }

  @override
  String customerRowLess(String item) {
    return 'أنقص $item';
  }

  @override
  String customerRowRemove(String item) {
    return 'احذف $item';
  }

  @override
  String get customerCartEmpty => 'سلتك فارغة';

  @override
  String get customerCartExpired => 'انتهت صلاحية سلتك';

  @override
  String get customerCartEmptyLine => 'أضف ما تشتهيه من أي مطعم، وستجده هنا.';

  @override
  String get customerCartExpiredLine =>
      'نحفظ السلة 24 ساعة بعد آخر تغيير. ابدأ سلة جديدة متى شئت.';

  @override
  String get customerCartGoneLine =>
      'لا يستقبل الطلبات عبر التطبيق الآن، فلا يمكن إكمال هذه السلة.';

  @override
  String get customerCartLoading => 'جارٍ فتح السلة';

  @override
  String get customerCartCounting => 'نحسب المجموع';

  @override
  String get customerCartUndo => 'تراجع';

  @override
  String get customerCartUndoLast => 'تراجع عن الحذف';

  @override
  String customerCartRemoved(String item) {
    return 'حذفت $item';
  }

  @override
  String customerCartRemovedSpoken(String item) {
    return 'حذفت $item. يمكنك التراجع.';
  }

  @override
  String get customerCartAddMore => 'أضف أصنافاً أخرى';

  @override
  String customerCartAddMoreFrom(String restaurant) {
    return 'من قائمة $restaurant';
  }

  @override
  String customerCartNote(String note) {
    return 'ملاحظة: $note';
  }

  @override
  String customerCartEach(String price) {
    return '$price للواحد';
  }

  @override
  String customerCartEditItem(String item) {
    return 'تعديل $item';
  }

  @override
  String customerCartOptionGone(String option) {
    return '«$option» لم يعد متوفراً';
  }

  @override
  String get customerCartChooseAnother => 'اختر غيره';

  @override
  String customerCartChoicesChanged(String item) {
    return 'تغيّرت خيارات $item';
  }

  @override
  String customerCartWaits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صنف في سلتك تحتاج إلى قرارك',
      many: '$count صنفاً في سلتك تحتاج إلى قرارك',
      few: '$count أصناف في سلتك تحتاج إلى قرارك',
      two: 'صنفان في سلتك يحتاجان إلى قرارك',
      one: 'صنف في سلتك يحتاج إلى قرارك',
    );
    return '$_temp0';
  }

  @override
  String customerCartPricesChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تغيّرت أسعار $count صنف في سلتك',
      many: 'تغيّرت أسعار $count صنفاً في سلتك',
      few: 'تغيّرت أسعار $count أصناف في سلتك',
      two: 'تغيّرت أسعار صنفين في سلتك',
      one: 'تغيّر سعر صنف في سلتك',
    );
    return '$_temp0';
  }

  @override
  String customerCartReview(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'راجع $count صنف',
      many: 'راجع $count صنفاً',
      few: 'راجع $count أصناف',
      two: 'راجع صنفين',
      one: 'راجع الصنف',
    );
    return '$_temp0';
  }

  @override
  String get customerCartOffline =>
      'لا يوجد اتصال بالإنترنت، ولم نحسب المجموع بعد';

  @override
  String get customerCartSumFailed => 'تعذّر حساب المجموع، وسلتك كما هي';

  @override
  String get customerCartNoPlace => 'أين نوصل طلبك؟ حدّد المكان لنحسب التوصيل';

  @override
  String get customerCartOtherRestaurants => 'مطاعم أخرى';

  @override
  String customerCartUnpriced(String restaurant) {
    return 'لا يمكن الطلب من $restaurant الآن';
  }

  @override
  String get customerCartUnpricedLine =>
      'نعمل على إصلاح ذلك. جرّب مطعماً آخر أو عُد بعد قليل.';

  @override
  String get customerCartNoRates => 'تعذّر حساب المبلغ بالعملات الأخرى الآن';

  @override
  String get customerCartNoRatesLine => 'سنحاول مرة أخرى بعد قليل.';

  @override
  String customerCartLeftToMinimum(String amount) {
    return 'بقي $amount للحد الأدنى';
  }

  @override
  String customerCartLeftToFree(String amount) {
    return 'بقي $amount للتوصيل المجاني';
  }

  @override
  String get customerCartFeeAfterPlace => 'بعد تحديد المكان';

  @override
  String get customerCartFeeUnknown => 'لم تُحسب بعد';

  @override
  String customerCartFeeWas(String fee) {
    return 'بدلاً من $fee';
  }

  @override
  String get customerCartTotalBeforeCode => 'المجموع قبل الخصم';

  @override
  String customerCartCodeLater(String code) {
    return 'خصم الكود $code يظهر في الخطوة التالية';
  }

  @override
  String get customerCartWithoutWaiting => 'من دون الأصناف التي تنتظر قرارك';

  @override
  String customerCartIncludes(String fee) {
    return 'يشمل $fee للتوصيل';
  }

  @override
  String get customerCartBeforeCode => 'قبل خصم الكود';

  @override
  String customerCartNextSpoken(String word, int count, String total) {
    return '$word، العدد $count، المجموع $total';
  }

  @override
  String customerCartNextCount(String word, int count) {
    return '$word، العدد $count';
  }

  @override
  String get customerEdit => 'تعديل';

  @override
  String get customerRemove => 'حذف';

  @override
  String get customerContinue => 'متابعة';

  @override
  String customerBelowMinimumProgress(String amount, String minimum) {
    return 'أضف $amount لتصل إلى الحد الأدنى ($minimum)';
  }

  @override
  String customerFreeDeliveryProgress(String amount) {
    return 'أضف $amount لتحصل على توصيل مجاني';
  }

  @override
  String get customerFreeDeliveryReached => 'توصيلك مجاني';

  @override
  String get customerUpdateRequired => 'حدّث التطبيق لتتمكن من الطلب';

  @override
  String get customerMaintenance => 'FOX DROP في صيانة الآن، حاول بعد قليل';

  @override
  String customerPlatformClosed(String time) {
    return 'FOX DROP يستقبل الطلبات من الساعة $time';
  }

  @override
  String get customerPlatformClosedNow => 'FOX DROP لا يستقبل الطلبات الآن';

  @override
  String customerHoursFrom(String time) {
    return 'نستقبل الطلبات من الساعة $time';
  }

  @override
  String customerHoursFromDay(String day, String time) {
    return 'نستقبل الطلبات من $day الساعة $time';
  }

  @override
  String get customerHoursClosed => 'لا نستقبل الطلبات الآن';

  @override
  String customerBelowMinimum(String amount) {
    return 'أضف $amount لتصل إلى الحد الأدنى';
  }

  @override
  String customerAboveMaximum(String maximum, String excess) {
    return 'الحد الأعلى للطلب $maximum. احذف أصنافاً بقيمة $excess.';
  }

  @override
  String get customerOneOrderAtATime =>
      'يمكنك طلب واحد في كل مرة حتى يكتمل طلبك الحالي';

  @override
  String get customerActiveOrderLimit => 'وصلت إلى الحد الأقصى للطلبات الجارية';

  @override
  String get customerNoCaptain => 'الضغط عالٍ الآن، جرّب بعد دقائق';

  @override
  String customerPriceChanged(String item, String oldPrice, String newPrice) {
    return 'تغيّر سعر $item من $oldPrice إلى $newPrice';
  }

  @override
  String customerItemGone(String item) {
    return '$item لم يعد متوفراً';
  }

  @override
  String get customerAddItems => 'أضف أصنافاً';

  @override
  String get customerEditCart => 'تعديل السلة';

  @override
  String get customerChangeAddress => 'تغيير العنوان';

  @override
  String get customerRetry => 'إعادة المحاولة';

  @override
  String get customerCheckoutTitle => 'إتمام الطلب';

  @override
  String get customerPlaceSeeking => 'نحدّد موقعك…';

  @override
  String get customerPlaceUnchecked => 'لم نتحقق من المكان بعد';

  @override
  String get customerPlaceUnknown => 'لم نعرف موقعك';

  @override
  String get customerPlaceFromMap => 'النقطة التي اخترتها على الخريطة';

  @override
  String get customerPlaceChange => 'تغيير';

  @override
  String customerRecipientLine(String name, String phone) {
    return 'يستلم: $name، $phone';
  }

  @override
  String get customerPlaceLost => 'تعذّر تحديد موقعك الآن';

  @override
  String get customerPlaceLostWhat => 'حاول مرة أخرى، أو اختر عنواناً آخر.';

  @override
  String get customerLabelHome => 'البيت';

  @override
  String get customerLabelWork => 'العمل';

  @override
  String get customerLabelOther => 'آخر';

  @override
  String get customerLabelFamily => 'الأهل';

  @override
  String get customerCustomLabel => 'اسم العنوان';

  @override
  String get customerCustomLabelOwn => 'الاسم الذي تريده';

  @override
  String get customerCustomLabelHint => 'مثلاً: بيت خالتي';

  @override
  String get customerCustomLabelRequired => 'اكتب اسماً للعنوان';

  @override
  String get customerOutsideZoneNow => 'خارج منطقة التوصيل حالياً';

  @override
  String get customerDeliverToCurrentLocation => 'التوصيل إلى موقعي الحالي';

  @override
  String get customerAdjustPin => 'عدّل الدبوس';

  @override
  String customerAccuracy(String distance) {
    return 'دقة موقعك $distance';
  }

  @override
  String customerAccuracyAmong(String distance) {
    return 'موقعك غير دقيق ($distance)';
  }

  @override
  String get customerAccuracyWhat =>
      'عدّل الدبوس على الخريطة ليكون العنوان دقيقاً.';

  @override
  String get customerNeighbourhood => 'الحي';

  @override
  String get customerStreet => 'الشارع والبناء';

  @override
  String get customerStreetHint => 'مثلاً: شارع الجلاء، بناء 12';

  @override
  String get customerStreetRequired => 'اكتب الشارع والبناء';

  @override
  String get customerFloor => 'الطابق والشقة';

  @override
  String get customerLandmark => 'بالقرب من';

  @override
  String get customerLandmarkHint => 'مثلاً: قرب جامع النور';

  @override
  String get customerLandmarkRequired => 'اكتب علامة قريبة يعرفها الكابتن';

  @override
  String get customerLengthAtLeast3 => 'اكتب 3 أحرف على الأقل';

  @override
  String get customerContactPhone => 'رقم التواصل';

  @override
  String get customerContactPhoneRequired => 'اكتب رقم المستلم';

  @override
  String get customerContactPhoneHint => 'رقم حسابك إن تركته فارغاً';

  @override
  String get customerRecipientName => 'اسم المستلم';

  @override
  String get customerOtherReceives => 'شخص آخر يستلم';

  @override
  String get customerOtherReceivesRemove => 'إزالة';

  @override
  String get customerRecipientRequired => 'اكتب اسم المستلم';

  @override
  String get customerRecipientInvalid => 'الاسم: حروف فقط، من 2 إلى 60';

  @override
  String get customerDirections => 'توجيهات للكابتن';

  @override
  String get customerDirectionsHint => 'مثلاً: الباب الأزرق بجانب الصيدلية';

  @override
  String get customerSaveAddress => 'احفظ هذا العنوان';

  @override
  String customerLengthBetween(int min, int max) {
    return 'اكتب من $min إلى $max حرفاً';
  }

  @override
  String customerLengthUpTo(int max) {
    return '$max حرفاً على الأكثر';
  }

  @override
  String get customerOrderNote => 'ملاحظة للمطعم والكابتن';

  @override
  String get customerNoteWrite => 'اكتب ملاحظة';

  @override
  String get customerOrderNoteHint => 'مثلاً: الجرس لا يعمل';

  @override
  String get customerPayIn => 'سأدفع بـ';

  @override
  String get customerPayInUnset => 'لم أحدد';

  @override
  String customerPayAbout(String amount) {
    return 'ستدفع حوالي $amount';
  }

  @override
  String get customerCashOnDelivery => 'نقداً عند الاستلام';

  @override
  String customerArrivesWithin(String time) {
    return 'يصل خلال $time';
  }

  @override
  String get customerItemsValue => 'قيمة الأصناف';

  @override
  String get customerDeliveryFee => 'رسوم التوصيل';

  @override
  String get customerFree => 'مجاني';

  @override
  String get customerDiscount => 'الخصم';

  @override
  String customerDiscountWithCode(String code) {
    return 'الخصم ($code)';
  }

  @override
  String get customerCodeEnter => 'أدخل الكود';

  @override
  String get customerCodeApply => 'تطبيق';

  @override
  String get customerCodeRemove => 'إزالة';

  @override
  String get customerCodeAboveItems =>
      'قيمة الكود أكبر من قيمة الأصناف، ولا يُستعاد الفرق';

  @override
  String get customerCodeUnknown => 'الكود غير صحيح';

  @override
  String get customerCodeNotValidNow => 'الكود غير صالح الآن';

  @override
  String customerCodeBelowMinimum(String amount) {
    return 'أضف $amount لاستخدام هذا الكود';
  }

  @override
  String get customerCodeNotForRestaurant => 'هذا الكود لا يعمل مع هذا المطعم';

  @override
  String get customerCodeFirstOrderOnly => 'هذا الكود للطلب الأول فقط';

  @override
  String get customerCodeUsedBefore => 'استخدمت هذا الكود من قبل';

  @override
  String get customerCodeUsesEnded => 'انتهت استخدامات هذا الكود';

  @override
  String get customerCodeBudgetReached => 'الكود غير متاح اليوم';

  @override
  String get customerCodesAvailable => 'الأكواد المتاحة لك';

  @override
  String customerCodeSaves(String amount) {
    return 'يوفر عليك $amount';
  }

  @override
  String customerCodePercent(String percent) {
    return 'خصم $percent%';
  }

  @override
  String customerCodePercentCapped(String percent, String amount) {
    return 'خصم $percent% بحد أقصى $amount';
  }

  @override
  String customerCodeFixed(String amount) {
    return 'خصم $amount';
  }

  @override
  String get customerCodeFreeDelivery => 'توصيل مجاني';

  @override
  String customerCodeMinimum(String amount) {
    return 'للطلبات من $amount';
  }

  @override
  String customerCodeExpires(String date) {
    return 'ينتهي $date';
  }

  @override
  String customerCompensationCode(String value, String code) {
    return 'لك كود تعويض $value: $code';
  }

  @override
  String customerCompensationPercent(String percent, String amount) {
    return '$percent% بحد أقصى $amount';
  }

  @override
  String customerPersonalPercent(String percent) {
    return '$percent%';
  }

  @override
  String customerLateCode(String value, String code) {
    return 'تأخر طلبك، وهذا كود خصم $value لطلبك القادم: $code';
  }

  @override
  String customerCodeReplaceAsk(String current, String code) {
    return 'طلبك يحمل الكود $current. هل تستبدله بالكود $code؟';
  }

  @override
  String get listSeparator => '، ';

  @override
  String get customerMyCodesTitle => 'أكوادي';

  @override
  String get customerCodesTabAvailable => 'متاحة';

  @override
  String get customerCodesTabEnded => 'منتهية';

  @override
  String get customerCodesEmpty => 'لا توجد أكواد هنا الآن';

  @override
  String get customerCodesNoPoint => 'حدّد موقعك لعرض أكوادك';

  @override
  String customerCodeRestaurants(String names) {
    return 'في: $names';
  }

  @override
  String customerCodeZones(String names) {
    return 'في مناطق: $names';
  }

  @override
  String customerCodeHours(String from, String to) {
    return 'من $from إلى $to';
  }

  @override
  String customerCodeUsesLeft(int count) {
    return 'متبقٍ لك: $count';
  }

  @override
  String get customerCodeUse => 'استخدم';

  @override
  String customerCodeUsedOn(String date) {
    return 'استُخدم $date';
  }

  @override
  String customerCodeExpiredOn(String date) {
    return 'انتهى $date';
  }

  @override
  String customerCodeNotAvailable(String code) {
    return 'الكود $code غير متاح لك الآن';
  }

  @override
  String get customerBanners => 'البانرات';

  @override
  String get customerCodeReplace => 'استبدال';

  @override
  String get customerRounding => 'تقريب';

  @override
  String get customerTotal => 'المجموع';

  @override
  String get customerConfirm => 'تأكيد الطلب';

  @override
  String get customerSending => 'جارٍ إرسال طلبك…';

  @override
  String get customerFarPinTitle => 'هل أنت متأكد من العنوان؟';

  @override
  String customerFarPinBody(String distance) {
    return 'النقطة تبعد $distance عن موقعك الحالي.';
  }

  @override
  String get customerFarPinSend => 'نعم، أرسل إلى هذا العنوان';

  @override
  String get customerSumOfflineLine =>
      'ما كتبته محفوظ. نحسب المجموع حين يعود الاتصال.';

  @override
  String get customerSumFailed => 'تعذّر حساب المجموع';

  @override
  String get customerSumFailedLine => 'ما كتبته محفوظ. حاول مرة أخرى.';

  @override
  String customerDecisions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count أمر يحتاج إلى قرارك',
      many: '$count أمراً يحتاج إلى قرارك',
      few: '$count أمور تحتاج إلى قرارك',
      two: 'أمران يحتاجان إلى قرارك',
      one: 'أمر يحتاج إلى قرارك',
    );
    return '$_temp0';
  }

  @override
  String get customerDecisionsReview => 'راجعها';

  @override
  String get customerPriceAccept => 'موافق على السعر';

  @override
  String get customerItemRemove => 'حذف الصنف';

  @override
  String get customerCannotConfirm => 'تعذّر تأكيد طلبك الآن';

  @override
  String get customerCannotConfirmLine =>
      'حاول مرة أخرى بعد قليل، أو تواصل مع الدعم إن تكرر ذلك.';

  @override
  String get customerOfficeWhere => 'موقع المكتب';

  @override
  String get customerUpdateApp => 'تحديث التطبيق';

  @override
  String get customerSendLost => 'لم يصلنا رد، وربما وصل طلبك';

  @override
  String get customerSendLostLine => 'أعد المحاولة كما هو، ولن يُرسل مرتين.';

  @override
  String get customerSendUnsaved => 'أرسل من دون حفظ';

  @override
  String get customerSaveAddressFailedLine =>
      'أعد المحاولة، أو أرسل الطلب من دون حفظ العنوان.';

  @override
  String get customerSendIncomplete => 'لم يُرسل الطلب، لأن العنوان ناقص';

  @override
  String get customerSendLandmark => 'أضف علامة قريبة يعرفها الكابتن.';

  @override
  String get customerSendField => 'راجع خانات العنوان وصحّح الخانة المحددة.';

  @override
  String get customerAddressComplete => 'إكمال العنوان';

  @override
  String get customerNotSent => 'لم يُرسل الطلب';

  @override
  String get customerNotSentLine => 'سلتك وما كتبته كما هي. حاول مرة أخرى.';

  @override
  String get customerAddressGone => 'لم يعد هذا العنوان محفوظاً';

  @override
  String get customerAddressOther =>
      'لم يُرسل الطلب. اختر عنواناً آخر، ثم أكّد.';

  @override
  String customerFeeChanged(String old, String now) {
    return 'تغيّرت رسوم التوصيل من $old إلى $now';
  }

  @override
  String customerDiscountChanged(String old, String now) {
    return 'تغيّر الخصم من $old إلى $now';
  }

  @override
  String customerTotalChanged(String old, String now) {
    return 'تغيّر المجموع من $old إلى $now';
  }

  @override
  String get customerCheckTotal =>
      'لم يُرسل الطلب. راجع المجموع الجديد، ثم أكّد.';

  @override
  String customerCheckTotalWhy(String why) {
    return 'لم يُرسل الطلب. $why راجع المجموع الجديد، ثم أكّد.';
  }

  @override
  String get customerCashChanged => 'تغيّرت المبالغ بالعملات الأخرى';

  @override
  String customerCashChangedLine(String total) {
    return 'لم يُرسل الطلب. المجموع $total كما هو. راجعها، ثم أكّد.';
  }

  @override
  String get customerQuoteChanged => 'تغيّر شيء في طلبك';

  @override
  String get customerQuoteChangedLine =>
      'لم يُرسل الطلب. راجع التفاصيل، ثم أكّد.';

  @override
  String get customerSendingSlow =>
      'الاتصال بطيء، وما زلنا نرسل. خروجك من هنا لا يلغي الطلب.';

  @override
  String get customerGuestNext => 'نطلب رقمك بعد هذا، ثم تعود إلى هنا لتؤكد';

  @override
  String get customerPaysCash => 'تدفع نقداً عند الاستلام';

  @override
  String customerGoesTo(String place, String time) {
    return '$place، خلال $time';
  }

  @override
  String customerPieces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count قطعة',
      many: '$count قطعة',
      few: '$count قطع',
      two: 'قطعتان',
      one: 'قطعة واحدة',
    );
    return '$_temp0';
  }

  @override
  String customerCurrencyName(String currency) {
    String _temp0 = intl.Intl.selectLogic(currency, {
      'TRY': 'ليرة تركية',
      'USD': 'دولار أمريكي',
      'SYP': 'ليرة سورية',
      'other': '$currency',
    });
    return '$_temp0';
  }

  @override
  String get customerPayInWhy =>
      'اختر العملة ليجهّز الكابتن الباقي. اختيارك لا يُلزمك.';

  @override
  String get customerHaveAsk => 'كم سيكون معك؟';

  @override
  String get customerHaveExact => 'المبلغ تماماً';

  @override
  String customerWillPay(String amount) {
    return 'ستدفع $amount';
  }

  @override
  String customerPayFree(String pay) {
    return '$pay. اختيارك لا يُلزمك.';
  }

  @override
  String customerPayExact(String pay) {
    return '$pay. لن تحتاج إلى باقٍ.';
  }

  @override
  String customerPayNear(String amount) {
    return 'حوالي $amount';
  }

  @override
  String customerPayChange(String pay, String change) {
    return '$pay. نطلب من الكابتن تجهيز الباقي: $change';
  }

  @override
  String get customerCodeTitle => 'كود الخصم';

  @override
  String customerCodesHave(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لديك $count كود متاح',
      many: 'لديك $count كوداً متاحاً',
      few: 'لديك $count أكواد متاحة',
      two: 'لديك كودان متاحان',
      one: 'لديك كود متاح',
    );
    return '$_temp0';
  }

  @override
  String get customerCodeOwn => 'أدخل الكود إن كان لديك';

  @override
  String customerCodeCouldSave(String amount) {
    return 'لديك كود يوفر عليك $amount';
  }

  @override
  String customerCodeSaved(String amount) {
    return 'وفّرت $amount';
  }

  @override
  String customerCodeWith(String code) {
    return 'بالكود $code';
  }

  @override
  String get customerCodeEmpty => 'اكتب الكود أولاً';

  @override
  String get customerCodeUnchecked => 'تعذّر التحقق من الكود. حاول مرة أخرى.';

  @override
  String get customerCodesNone => 'حين يصلك كود من FOX DROP ستجده هنا.';

  @override
  String get customerCodeSwap => 'تبديل الكود';

  @override
  String get customerCodeApplied => 'مطبّق';

  @override
  String get customerCodePersonal => 'كودك الشخصي';

  @override
  String customerCodeRefused(String reason, String code) {
    return '$reason: $code';
  }

  @override
  String get customerCodeRefusedLine =>
      'أزله لترسل الطلب من دونه، أو اختر كوداً آخر.';

  @override
  String customerCodeNeeds(String amount, String code) {
    return 'أضف $amount لاستخدام الكود $code';
  }

  @override
  String get customerCodeDrop => 'إزالة الكود';

  @override
  String get customerSamplePush => 'الكابتن عند الباب';

  @override
  String customerSamplePushLine(String restaurant) {
    return 'طلبك من $restaurant وصل';
  }

  @override
  String get customerSamplePushNow => 'الآن';

  @override
  String get customerAddressOutside => 'العنوان خارج منطقة التوصيل';

  @override
  String get customerSaveAddressFailed => 'تعذّر حفظ العنوان، ولم يُرسل الطلب';

  @override
  String customerOrderNumber(String number) {
    return '#$number';
  }

  @override
  String customerOrderSent(String restaurant) {
    return 'أرسلنا طلبك إلى $restaurant';
  }

  @override
  String get customerOrderLoading => 'جارٍ فتح طلبك';

  @override
  String get customerOrderUnread =>
      'تعذّر تحميل تفاصيل طلبك. تحقق من اتصالك وحاول مجدداً.';

  @override
  String get customerSentWaits => 'بانتظار تأكيد المطعم.';

  @override
  String get customerStatusPlaced => 'بانتظار تأكيد المطعم';

  @override
  String get customerStatusAccepted => 'المطعم يحضّر طلبك';

  @override
  String get customerStatusReady => 'طلبك جاهز';

  @override
  String get customerStatusPickedUp => 'في الطريق إليك';

  @override
  String get customerStatusArrived => 'الكابتن عند الباب';

  @override
  String get customerStatusDelivered => 'تم التسليم';

  @override
  String customerArrivesAbout(String time) {
    return 'يصل حوالي $time';
  }

  @override
  String durationSeconds(int seconds) {
    return '$seconds ث';
  }

  @override
  String get vehicleWalking => 'سيراً على الأقدام';

  @override
  String get vehicleBicycle => 'دراجة';

  @override
  String get vehicleMotorbike => 'دراجة نارية';

  @override
  String get vehicleCar => 'سيارة';

  @override
  String get merchantColumnIncoming => 'جديدة';

  @override
  String get merchantColumnPreparing => 'قيد التحضير';

  @override
  String get merchantColumnReady => 'جاهزة';

  @override
  String get merchantColumnWithCaptain => 'مع الكابتن';

  @override
  String merchantColumnCount(String column, int count) {
    return '$column ($count)';
  }

  @override
  String merchantColumnLate(String column, int count, int late) {
    return '$column ($count) — متأخرة: $late';
  }

  @override
  String get merchantBoardEmpty => 'لا توجد طلبات الآن';

  @override
  String merchantSincePlaced(int minutes) {
    return 'منذ $minutes د';
  }

  @override
  String merchantItemCount(int count) {
    return 'الأصناف: $count';
  }

  @override
  String get merchantWaitingForCaptain => 'بانتظار كابتن';

  @override
  String merchantCaptainOnTheWay(String name) {
    return 'الكابتن $name في الطريق';
  }

  @override
  String merchantCaptainWaiting(int minutes) {
    return 'وصل الكابتن — ينتظر منذ $minutes د';
  }

  @override
  String get merchantCaptainAsksPickup => 'الكابتن يطلب تأكيد الاستلام';

  @override
  String merchantWithCaptain(String name) {
    return 'مع الكابتن $name';
  }

  @override
  String merchantAutoCancelIn(String time) {
    return 'يُلغى تلقائياً خلال $time';
  }

  @override
  String merchantPrepLeft(String time) {
    return 'متبقٍ $time';
  }

  @override
  String merchantPrepLate(int minutes) {
    return 'متأخر $minutes د';
  }

  @override
  String merchantPickedUpSince(int minutes) {
    return 'استُلم منذ $minutes د';
  }

  @override
  String merchantAccept(int minutes) {
    return 'قبول — $minutes د';
  }

  @override
  String get merchantReady => 'الطلب جاهز';

  @override
  String get merchantWhyReady => 'لماذا أضغط «الطلب جاهز»؟';

  @override
  String get merchantWhyReadyText =>
      'يُبلَّغ الكابتن فوراً، ويرى الزبون «طلبك جاهز». الضغط في الوقت يُبقي نسبة تأخر مطعمك منخفضة.';

  @override
  String get merchantNeedMoreTime => 'تحتاج وقتاً أطول؟ اتصل بالعمليات';

  @override
  String get merchantConfirmPickup => 'تأكيد الاستلام';

  @override
  String get merchantAmountIncorrect => 'المبلغ غير صحيح';

  @override
  String get merchantOrderIncomplete => 'الطلب غير مكتمل';

  @override
  String get merchantSending => 'جارٍ الإرسال…';

  @override
  String merchantNewOrder(String number) {
    return 'طلب جديد #$number';
  }

  @override
  String merchantItemsValueOnPickup(String amount) {
    return '$amount — يدفعها لك الكابتن عند الاستلام';
  }

  @override
  String merchantItemsValue(String amount) {
    return 'قيمة الأصناف — يدفعها لك الكابتن نقداً عند الاستلام: $amount';
  }

  @override
  String get merchantLateReply => 'تأخرتم في الرد — سيتصل بكم فريق العمليات';

  @override
  String merchantPromptCount(int index, int count) {
    return '$index من $count';
  }

  @override
  String merchantPickupPrompt(String name, String amount, String number) {
    return 'الكابتن $name يؤكد أنه دفع لك $amount واستلم الطلب #$number';
  }

  @override
  String merchantBaseEquivalent(String amount) {
    return 'يعادل $amount';
  }

  @override
  String merchantAutoConfirmIn(int seconds) {
    return 'يُؤكَّد تلقائياً خلال $seconds ث';
  }

  @override
  String get merchantOffline =>
      'لا يوجد اتصال بالإنترنت — لن تصلك الطلبات الجديدة حتى يعود الاتصال';

  @override
  String merchantAutoCancelled(String number) {
    return 'أُلغي الطلب #$number لعدم الرد';
  }

  @override
  String merchantCustomerCancelled(String number) {
    return 'ألغى الزبون الطلب #$number';
  }

  @override
  String merchantCancelled(String number) {
    return 'أُلغي الطلب #$number';
  }

  @override
  String merchantPrepLateChime(String number) {
    return 'تحضير متأخر #$number — اضغط «الطلب جاهز» فور الانتهاء';
  }

  @override
  String merchantCaptainArrived(String name, String number) {
    return 'وصل الكابتن $name لاستلام الطلب #$number';
  }

  @override
  String merchantCaptainKeptWaiting(String number, int minutes) {
    return 'الكابتن ينتظر الطلب #$number منذ $minutes دقائق';
  }

  @override
  String merchantPickupConfirmedBy(String name) {
    return 'أكّد $name الاستلام';
  }

  @override
  String merchantPickupDisputedBy(String name) {
    return 'أبلغ $name أن المبلغ غير صحيح';
  }

  @override
  String merchantPickupIncompleteBy(String name) {
    return 'أبلغ $name أن الطلب غير مكتمل';
  }

  @override
  String merchantPickupAutoConfirmed(String number) {
    return 'تأكيد تلقائي — الطلب #$number';
  }

  @override
  String merchantPickupByOperations(String number) {
    return 'أكّدت العمليات الاستلام — الطلب #$number';
  }

  @override
  String merchantPickupClosed(String number) {
    return 'أُغلق طلب الاستلام — الطلب #$number';
  }

  @override
  String merchantAcceptedOnDevice(String device) {
    return 'قُبل الطلب من جهاز $device';
  }

  @override
  String get merchantAcceptedElsewhere => 'قُبل الطلب من جهاز آخر';

  @override
  String get merchantCancelledFirst => 'أُلغي الطلب قبل وصول قبولك';

  @override
  String get merchantStateChanged => 'تغيّرت حالة الطلب قبل وصول طلبك';

  @override
  String get merchantLinesRefused =>
      'المبالغ لا تطابق قيمة الأصناف أو بعملة لا يقبلها المطعم';

  @override
  String get merchantAlreadyDisputed => 'سبق الإبلاغ عن مبلغ هذا الطلب';

  @override
  String get merchantCommandFailed => 'تعذّر الإرسال، حاول مجدداً';

  @override
  String merchantCustomer(String name, String neighbourhood) {
    return '$name — $neighbourhood';
  }

  @override
  String merchantCustomerNote(String note) {
    return 'ملاحظة الزبون: $note';
  }

  @override
  String get merchantReadyNotPressed => 'لم يُضغط جاهز';

  @override
  String get merchantPickedUp => 'تم الاستلام';

  @override
  String get merchantDelivered => 'تم التسليم';

  @override
  String get merchantDisputeTitle => 'ما المبلغ الذي استلمته فعلاً؟';

  @override
  String merchantDisputeAmount(String currency) {
    return 'المبلغ بـ $currency';
  }

  @override
  String get merchantSend => 'إرسال';

  @override
  String get merchantClose => 'إغلاق';

  @override
  String get customerStepConfirm => 'تأكيد المطعم';

  @override
  String get customerStepPreparing => 'التحضير';

  @override
  String get customerStepOnTheWay => 'في الطريق';

  @override
  String get customerStepAtDoor => 'عند الباب';

  @override
  String get customerStepDelivered => 'التسليم';

  @override
  String customerCaptainToRestaurant(String name) {
    return 'الكابتن $name في طريقه إلى المطعم';
  }

  @override
  String customerCaptainAtRestaurant(String name) {
    return 'الكابتن $name وصل إلى المطعم';
  }

  @override
  String get customerAwaitingCaptain => 'ينتظر الكابتن';

  @override
  String get customerCaptainCollecting => 'الكابتن يستلم طلبك الآن';

  @override
  String customerCaptainPickedUp(String name) {
    return 'الكابتن $name استلم طلبك';
  }

  @override
  String customerPrepareAmount(String amount) {
    return 'جهّز $amount';
  }

  @override
  String get customerEnjoy => 'بالعافية!';

  @override
  String get customerRejected => 'نعتذر، لم يقبل المطعم طلبك';

  @override
  String get customerNoRestaurantResponse => 'لم يرد المطعم على طلبك، نعتذر';

  @override
  String get customerSimilarRestaurants => 'مطاعم مشابهة';

  @override
  String get customerOrderWithoutUnavailable =>
      'اطلب بدون الأصناف غير المتوفرة';

  @override
  String customerReplaceCart(String current) {
    return 'ستُستبدل سلتك الحالية من $current. هل تتابع؟';
  }

  @override
  String customerNotAdded(String items) {
    return 'لم نضف: $items لأنها غير متوفرة';
  }

  @override
  String get customerCancelledByYou => 'ألغيت طلبك';

  @override
  String get customerHelp => 'مساعدة';

  @override
  String get customerCallSupport => 'اتصال بالدعم';

  @override
  String get customerWhatsappSupport => 'واتساب الدعم';

  @override
  String customerWhatsappOrderMessage(String number) {
    return 'بخصوص الطلب #$number';
  }

  @override
  String get customerCancelOrder => 'إلغاء الطلب';

  @override
  String get customerCancelConfirm => 'نعم، ألغِ الطلب';

  @override
  String get customerCancelReasonNote => 'اكتب السبب';

  @override
  String get customerCancelViaSupport => 'لإلغاء الطلب تواصل مع الدعم';

  @override
  String get customerLateCancelWarning =>
      'الإلغاء بعد قبول المطعم يُحتسب عليك، وتكراره قد يوقف حسابك مؤقتاً.';

  @override
  String get customerCancelTooLate =>
      'قبل المطعم طلبك قبل لحظات. لإلغائه تواصل مع الدعم.';

  @override
  String get customerCancelReasonsChanged =>
      'تغيّرت قائمة الأسباب، اختر السبب مرة أخرى';

  @override
  String get customerCancelFailed => 'تعذّر الإلغاء، حاول مرة أخرى';

  @override
  String get customerCancelled => 'أُلغي طلبك';

  @override
  String get customerDeliveryFailed => 'تعذّر التسليم';

  @override
  String customerActiveOrder(String restaurant, String status) {
    return 'طلبك من $restaurant: $status';
  }

  @override
  String customerActiveOrders(int count) {
    return 'طلباتك النشطة: $count';
  }

  @override
  String customerOrderFrom(String restaurant) {
    return 'طلبك من $restaurant';
  }

  @override
  String get customerArrivesAboutLabel => 'يصل حوالي';

  @override
  String get customerArrivesWithinLabel => 'يصل خلال';

  @override
  String get customerPrepareCash => 'جهّز نقداً';

  @override
  String get customerCashDue => 'المبلغ نقداً';

  @override
  String get customerNothingDue => 'لن تدفع شيئاً';

  @override
  String get customerTrackOrder => 'تتبع الطلب';

  @override
  String customerOrderStep(int step, int count) {
    return 'المرحلة $step من $count';
  }

  @override
  String get customerRunningOrders => 'طلباتك الجارية';

  @override
  String customerRunningOrdersSpoken(int count) {
    return 'طلباتك الجارية: $count';
  }

  @override
  String customerCartSpoken(int count, String value) {
    return 'السلة، العدد $count، القيمة $value';
  }

  @override
  String get customerOrderAgainAction => 'أعد الطلب';

  @override
  String customerOrderAgainFrom(String restaurant) {
    return 'أعد الطلب من $restaurant';
  }

  @override
  String get customerOrderingAgain => 'جارٍ إضافة طلبك إلى السلة';

  @override
  String get customerInCart => 'في السلة';

  @override
  String get customerOrderAgainAdded => 'أُضيفت أصناف طلبك إلى السلة';

  @override
  String get customerOrderAgainFailed =>
      'تعذّرت إعادة الطلب، وسلتك كما هي. حاول مرة أخرى.';

  @override
  String get customerOrderAgainNothing =>
      'كل أصناف هذا الطلب غير متوفرة الآن، وسلتك كما هي.';

  @override
  String customerCartHolds(int count, String restaurant) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'سلتك فيها $count صنف من $restaurant',
      many: 'سلتك فيها $count صنفاً من $restaurant',
      few: 'سلتك فيها $count أصناف من $restaurant',
      two: 'سلتك فيها صنفان من $restaurant',
      one: 'سلتك فيها صنف واحد من $restaurant',
    );
    return '$_temp0';
  }

  @override
  String customerCartStartNew(String restaurant) {
    return 'هل تفرغها وتبدأ سلة جديدة من $restaurant؟';
  }

  @override
  String get customerCartReplaceSame => 'هل تفرغها وتضع طلبك السابق مكانها؟';

  @override
  String customerItemsMore(String items, int count) {
    return '$items +$count';
  }

  @override
  String customerDaysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'منذ $days يوم',
      many: 'منذ $days يوماً',
      few: 'منذ $days أيام',
      two: 'منذ يومين',
      one: 'أمس',
      zero: 'اليوم',
    );
    return '$_temp0';
  }

  @override
  String get captainStateOffline => 'غير متصل';

  @override
  String get captainStateAvailable => 'متصل متاح';

  @override
  String get captainStateBusy => 'مشغول';

  @override
  String get captainStateLastOrder => 'آخر طلب';

  @override
  String get captainLastOrderSwitch => 'لا أريد طلبات جديدة';

  @override
  String get captainLastOrderOn => 'ستصبح غير متصل بعد هذا الطلب.';

  @override
  String captainLastOrderForced(String reason) {
    return 'فصلتك العمليات من الاتصال: $reason. ستصبح غير متصل بعد هذا الطلب.';
  }

  @override
  String captainOffersExpiredOffline(String count) {
    return 'لم ترد على $count عروض متتالية، فأصبحت غير متصل. اضغط «متصل» عندما تكون جاهزاً.';
  }

  @override
  String captainLastOrderSuspended(String reason) {
    return 'حسابك موقوف: $reason. أكمل هذا الطلب ثم تصبح غير متصل.';
  }

  @override
  String get captainLastOrderTerminated =>
      'انتهى تعاقدك مع FOX DROP. أكمل هذا الطلب ثم تصبح غير متصل.';

  @override
  String get captainLastOrderNotYours =>
      'لا يمكنك إلغاء هذا الوضع: وضعته العمليات.';

  @override
  String get captainStateNoOffers => 'لا تصلك عروض';

  @override
  String get captainStateSuspended => 'موقوف';

  @override
  String get captainOnlineSwitch => 'متصل';

  @override
  String captainOwes(String amount) {
    return 'عليك تسليم $amount';
  }

  @override
  String captainNoOffersCashLimit(String amount) {
    return 'بلغت حد العهدة ($amount). سلّم النقد في المكتب لتصلك العروض.';
  }

  @override
  String captainNoOffersClosedDue(String amount) {
    return 'لديك نقد غير مسلّم: $amount. سلّمه في المكتب لتصلك العروض.';
  }

  @override
  String get captainCustodyWarning => 'اقتربت من حد العهدة. سلّم النقد قريباً.';

  @override
  String captainRemitBy(String time) {
    return 'سلّم نقد أمس قبل $time لتستمر العروض';
  }

  @override
  String captainHandInGrace(String time) {
    return 'مُنحت مهلة حتى $time';
  }

  @override
  String get captainStopMockLocation =>
      'أوقف تطبيقات تغيير الموقع لتتمكن من الاتصال.';

  @override
  String captainBlockClosedDue(String date, String amount) {
    return 'لديك نقد غير مسلّم من يوم $date: $amount. سلّمه في المكتب لتتمكن من الاتصال.';
  }

  @override
  String captainBlockSuspendedUntil(String date, String reason) {
    return 'حسابك موقوف حتى $date: $reason';
  }

  @override
  String captainBlockSuspended(String reason) {
    return 'حسابك موقوف: $reason';
  }

  @override
  String captainBlockVersion(String version) {
    return 'حدّث التطبيق إلى الإصدار $version لتتمكن من الاتصال.';
  }

  @override
  String get captainTrackingNotice =>
      'أنت متصل — FOX DROP يتابع موقعك لتصلك العروض';

  @override
  String get captainLocationOff => 'شغّل الموقع في هاتفك لتتمكن من الاتصال.';

  @override
  String get captainLocationDenied =>
      'اسمح لتطبيق الكابتن بالوصول إلى موقعك لتتمكن من الاتصال.';

  @override
  String get captainLocationFailed => 'تعذّر تحديد موقعك، حاول مرة أخرى.';

  @override
  String get captainNoConnection =>
      'لا يوجد اتصال بالإنترنت — لن تصلك العروض حتى يعود الاتصال';

  @override
  String get captainOk => 'حسناً';

  @override
  String get captainSending => 'جارٍ الإرسال…';

  @override
  String get captainCommandFailed => 'تعذّر الإرسال، حاول مرة أخرى.';

  @override
  String get captainStateChanged => 'تغيّرت حالة الطلب قبل وصول طلبك.';

  @override
  String get captainNotOnline => 'أنت غير متصل.';

  @override
  String get captainStaleLocation => 'لم يتحدّد موقعك بعد، حاول بعد لحظات.';

  @override
  String get captainOfflineWithOrder => 'لا يمكنك قطع الاتصال أثناء طلب.';

  @override
  String get captainNewOffer => 'عرض جديد';

  @override
  String get captainOfferFromOperations => 'تعيين من العمليات';

  @override
  String captainOfferRestaurant(String restaurant, String distance) {
    return '$restaurant · $distance';
  }

  @override
  String captainOfferCustomer(String neighbourhood, String distance) {
    return '$neighbourhood · $distance';
  }

  @override
  String captainPayToRestaurant(String amount) {
    return 'تدفع للمطعم: $amount';
  }

  @override
  String captainCollectFromCustomer(String amount) {
    return 'تقبض من الزبون: $amount';
  }

  @override
  String captainOfferPreparing(int minutes) {
    return 'قيد التحضير — جاهز بعد $minutes د تقريباً';
  }

  @override
  String captainPreparing(int minutes) {
    return 'قيد التحضير — جاهز بعد $minutes د';
  }

  @override
  String get captainReady => 'جاهز';

  @override
  String get captainWaitingPayMayApply => 'قد يُضاف أجر انتظار';

  @override
  String get captainOfferNoPay => 'الأجر غير محدد';

  @override
  String get captainDeviceCheck => 'فحص الجهاز';

  @override
  String get captainDeviceCheckBanner =>
      'هاتفك قد لا يرن عند وصول عرض — أكمل فحص الجهاز';

  @override
  String get captainDeviceCheckIntro =>
      'يتأكد هذا الفحص أن هاتفك يرن ويتابع موقعك عند وصول عرض حتى والشاشة مقفلة. أكمل كل خطوة حتى تظهر «تم». يمكنك الاتصال قبل أن تكمله.';

  @override
  String get captainCheckNotifications => 'الإشعارات مسموحة';

  @override
  String get captainCheckNotificationsHow =>
      'افتح الإعدادات واسمح بإشعارات التطبيق.';

  @override
  String get captainCheckNotificationsHowIos =>
      'افتح الإعدادات واسمح بإشعارات التطبيق وبـ«الإشعارات الحساسة للوقت»، لتصلك العروض في وضع التركيز.';

  @override
  String get captainCheckBackgroundRefresh => 'تحديث التطبيق في الخلفية مفعّل';

  @override
  String get captainCheckBackgroundRefreshHow =>
      'افتح الإعدادات وفعّل «تحديث التطبيق في الخلفية» لتطبيق الكابتن.';

  @override
  String get captainCheckLowPowerMode => 'وضع الطاقة المنخفضة متوقف';

  @override
  String get captainCheckLowPowerModeHow =>
      'أوقف «وضع الطاقة المنخفضة» من الإعدادات › البطارية، فهو يبطئ التطبيق والشاشة مقفلة.';

  @override
  String get captainCheckRingSwitch =>
      'مفتاح الرنين على الصوت ووضع التركيز لا يمنع التطبيق';

  @override
  String get captainCheckRingSwitchHow =>
      'أبقِ مفتاح الرنين على جانب الصوت، واسمح لتطبيق الكابتن في وضع التركيز إن استعملته، ثم اضغط «فعّلته». لا يسمح الآيفون للتطبيق بقراءتهما.';

  @override
  String get captainCheckLocation => 'الموقع مسموح «دائماً» وبدقة';

  @override
  String get captainCheckLocationHow =>
      'اختر «السماح دائماً» واترك «الموقع الدقيق» مفعّلاً، ليصل موقعك والشاشة مقفلة.';

  @override
  String get captainCheckBattery => 'توفير البطارية متوقف للتطبيق';

  @override
  String get captainCheckBatteryHow =>
      'اختر «السماح» أو «غير مقيّد» حتى لا يوقف الهاتف التطبيق والشاشة مقفلة.';

  @override
  String get captainCheckAutostart => 'التشغيل التلقائي مسموح';

  @override
  String get captainCheckAutostartHow =>
      'افتح صفحة التشغيل التلقائي في هاتفك وفعّله لتطبيق الكابتن، ثم اضغط «فعّلته».';

  @override
  String get captainCheckAutostartDone => 'فعّلته';

  @override
  String get captainCheckFullScreen => 'إشعارات ملء الشاشة مسموحة';

  @override
  String get captainCheckFullScreenHow =>
      'اسمح للتطبيق بعرض الإشعارات بملء الشاشة، ليظهر العرض فوق شاشة القفل.';

  @override
  String get captainCheckAlarm =>
      'صوت المنبّه 70% على الأقل ووضع «عدم الإزعاج» لا يمنعه';

  @override
  String get captainCheckAlarmHow =>
      'ارفع صوت المنبّه، واسمح بالمنبّهات في وضع «عدم الإزعاج» أو أوقفه.';

  @override
  String get captainCheckTestOffer => 'عرض تجريبي والشاشة مقفلة';

  @override
  String get captainCheckTestOfferHow =>
      'اضغط «تشغيل عرض تجريبي» ثم أقفل الشاشة. إن سمعت الصوت افتح الهاتف واضغط «سمعت الصوت».';

  @override
  String get captainCheckTestOfferPlay => 'تشغيل عرض تجريبي';

  @override
  String get captainCheckTestOfferRing => 'عرض تجريبي — فحص الجهاز';

  @override
  String get captainCheckTestOfferHeard => 'سمعت الصوت';

  @override
  String get captainCheckTestOfferNotHeard => 'لم أسمع';

  @override
  String get captainCheckConnection => 'الاتصال بالخادم ودقة الموقع';

  @override
  String get captainCheckConnectionFailed =>
      'تعذّر الاتصال بالخادم أو تحديد موقعك بدقة. اخرج إلى مكان مفتوح وحاول مرة أخرى.';

  @override
  String get captainCheckCall => 'إذن الاتصال لزر «طوارئ»';

  @override
  String get captainCheckCallHow =>
      'اسمح للتطبيق بإجراء المكالمات، ليتصل زر «طوارئ» بالعمليات مباشرة.';

  @override
  String get captainCheckAllow => 'السماح';

  @override
  String get captainCheckDone => 'تم';

  @override
  String get captainCheckNotDone => 'لم يكتمل';

  @override
  String get captainCheckOpenSettings => 'فتح الإعدادات';

  @override
  String get captainCheckSave => 'حفظ نتيجة الفحص';

  @override
  String get captainCheckSaved => 'حُفظت نتيجة الفحص.';

  @override
  String get captainCheckSaveFailed => 'تعذّر حفظ النتيجة، حاول مرة أخرى';

  @override
  String get captainCheckPassedAll => 'اجتاز هاتفك الفحص.';

  @override
  String get captainCheckNotPassed =>
      'لم يجتز هاتفك الفحص بعد: أكمل الخطوات الناقصة. يمكنك الاتصال، لكن قد لا يرن هاتفك عند وصول عرض.';

  @override
  String get captainCheckReadFailed =>
      'تعذّرت قراءة إعدادات الهاتف، اضغط لإعادة المحاولة';

  @override
  String get captainCheckUnavailable =>
      'فحص الجهاز على آيفون يأتي مع تطبيق آيفون.';

  @override
  String captainCheckAlarmVolume(int percent) {
    return 'صوت المنبّه الآن $percent%';
  }

  @override
  String get captainCheckDoNotDisturb =>
      'وضع «عدم الإزعاج» يمنع المنبّهات الآن.';

  @override
  String captainCheckConnectionResult(int ms, int metres) {
    return 'متصل — التأخر $ms ملي ثانية، دقة الموقع $metres م';
  }

  @override
  String captainOfferRing(String pay, String restaurant) {
    return 'عرض جديد: $pay — $restaurant';
  }

  @override
  String get captainAccept => 'قبول';

  @override
  String get captainDecline => 'رفض';

  @override
  String get captainOfferExpired => 'انتهت المهلة';

  @override
  String get captainOfferUnavailable => 'لم يعد العرض متاحاً';

  @override
  String captainOpsAssigned(String number) {
    return 'عيّنتك العمليات على طلب #$number';
  }

  @override
  String captainStep(int step, String name) {
    return 'الخطوة $step من 4: $name';
  }

  @override
  String get captainStepToRestaurant => 'إلى المطعم';

  @override
  String get captainStepAtRestaurant => 'عند المطعم';

  @override
  String get captainStepToCustomer => 'إلى الزبون';

  @override
  String get captainStepAtCustomer => 'عند الزبون';

  @override
  String captainOrderItems(String number, int count) {
    return 'الطلب #$number · الأصناف: $count';
  }

  @override
  String get captainStartNavigation => 'ابدأ الملاحة';

  @override
  String get captainCallRestaurant => 'اتصال بالمطعم';

  @override
  String get captainArrivedAtRestaurant => 'وصلت إلى المطعم';

  @override
  String get captainArrivedQuestion => 'هل وصلت إلى المطعم؟';

  @override
  String get captainGetCloser => 'اقترب من المطعم لتأكيد الوصول';

  @override
  String get captainWeakGps =>
      'إشارة الموقع ضعيفة — اتصل بالعمليات لتسجيل وصولك';

  @override
  String captainDistanceAway(String distance) {
    return 'على بعد $distance';
  }

  @override
  String captainEta(String time) {
    return 'الوصول حوالي $time';
  }

  @override
  String captainWaitingSince(String duration) {
    return 'تنتظر منذ $duration';
  }

  @override
  String get captainOrderReadyNow => 'الطلب جاهز';

  @override
  String captainOrderReadyChime(String number) {
    return 'الطلب #$number جاهز';
  }

  @override
  String get captainItemsResponsibility =>
      'بعد تأكيد الأصناف يصبح أي نقص من مسؤوليتك';

  @override
  String captainLine(int quantity, String name) {
    return '$quantity × $name';
  }

  @override
  String captainPayRestaurant(String amount) {
    return 'ادفع للمطعم: $amount';
  }

  @override
  String get captainPaidAndPickedUp => 'دفعت للمطعم واستلمت الطلب';

  @override
  String get captainAwaitingRestaurant => 'بانتظار تأكيد المطعم';

  @override
  String get captainAmountMismatch => 'المبلغ لا يطابق المطلوب';

  @override
  String captainRestaurantReceived(String amount) {
    return 'المطعم يفيد بأنه استلم $amount. أكمل المبلغ ثم أعد التأكيد.';
  }

  @override
  String get captainRestaurantIncomplete =>
      'المطعم يفيد بأن الطلب غير مكتمل. راجع الأصناف معه.';

  @override
  String get captainPickedUp => 'تم الاستلام — توجّه إلى الزبون';

  @override
  String get captainOpsConfirmedPickup => 'أكّدت العمليات الاستلام';

  @override
  String get captainPickupDisputed =>
      'فتح المطعم بلاغاً عن مبلغ الاستلام — ستتواصل معك العمليات';

  @override
  String captainFloor(String floor) {
    return 'الطابق: $floor';
  }

  @override
  String captainNote(String note) {
    return 'ملاحظة: $note';
  }

  @override
  String captainPayIn(String currency) {
    return 'الزبون سيدفع بـ $currency';
  }

  @override
  String captainPayWith(String amount, String change) {
    return 'مع الزبون $amount. جهّز الباقي: $change';
  }

  @override
  String captainPayWithExact(String amount) {
    return 'مع الزبون المبلغ تماماً: $amount';
  }

  @override
  String captainPromisedBefore(String time) {
    return 'التسليم المتوقع قبل $time';
  }

  @override
  String get captainCallCustomer => 'اتصال بالزبون';

  @override
  String get captainWhatsAppCustomer => 'واتساب الزبون';

  @override
  String get captainWaitingPayStarted => 'بدأ احتساب أجر الانتظار';

  @override
  String get merchantCallCaptain => 'اتصال بالكابتن';

  @override
  String merchantCaptainNumber(String phone) {
    return 'رقم الكابتن: $phone';
  }

  @override
  String get customerLateApology => 'نعتذر، طلبك متأخر قليلاً. نتابعه الآن.';

  @override
  String get captainArrivedAtCustomer => 'وصلت';

  @override
  String get captainAwayTitle => 'أنت بعيد عن موقع الزبون. اختر السبب:';

  @override
  String get captainProblem => 'مشكلة';

  @override
  String get captainCannotComplete => 'لا أستطيع إكمال الطلب';

  @override
  String get captainCannotCompleteTitle => 'لماذا لا تستطيع إكمال الطلب؟';

  @override
  String get captainAwaitingOperations => 'بانتظار العمليات';

  @override
  String captainCannotCompleteSent(String reason) {
    return 'أبلغت العمليات أنك لا تستطيع إكمال الطلب: $reason. أكمل حتى تتصرف العمليات.';
  }

  @override
  String get captainWithdrawRequest => 'تراجع';

  @override
  String get captainEmergency => 'طوارئ';

  @override
  String get captainEmergencyHold =>
      'اضغط مطوّلاً ثانيتين للاتصال بالعمليات وإرسال موقعك';

  @override
  String get captainEmergencySent =>
      'أُبلغت العمليات بالطوارئ وموقعك. ابقَ في مكان آمن.';

  @override
  String get captainEmergencySentNoLocation =>
      'أُبلغت العمليات بالطوارئ، ولم يصل موقعك. ابقَ في مكان آمن.';

  @override
  String get captainEmergencyNoNumber =>
      'لم يصل رقم العمليات إلى هاتفك بعد، فلم يتصل. أُبلغت العمليات بالطوارئ.';

  @override
  String get captainOtherHint => 'اكتب السبب';

  @override
  String get captainSend => 'إرسال';

  @override
  String get captainAmountDue => 'المبلغ المطلوب';

  @override
  String get captainAmountReceived => 'المبلغ المقبوض';

  @override
  String get captainChange => 'الباقي للزبون';

  @override
  String captainChangeDue(String amount) {
    return 'الباقي: $amount';
  }

  @override
  String captainShortBy(String amount) {
    return 'المبلغ المقبوض أقل من المطلوب بـ $amount';
  }

  @override
  String get captainOverpaid => 'سجّل الباقي الذي أعدته للزبون';

  @override
  String captainAmountDueChanged(String amount) {
    return 'تغيّر المبلغ المطلوب إلى $amount';
  }

  @override
  String get captainTip =>
      'إذا ترك لك الزبون الباقي إكرامية فهو لك، سجّله كأنك أعدته';

  @override
  String get captainSettings => 'الإعدادات';

  @override
  String get captainCarriedCurrencies => 'العملات التي أحملها';

  @override
  String get captainCarriedCurrenciesExplain =>
      'يُقترح عليك دفع المطعم بعملة تحملها ويقبلها المطعم.';

  @override
  String get captainBaseCurrency => 'العملة الأساسية';

  @override
  String get captainMaxPickup => 'أقصى مبلغ أحمله';

  @override
  String get captainMaxPickupExplain =>
      'لن تصلك العروض الآلية التي تدفع فيها للمطعم أكثر من هذا المبلغ.';

  @override
  String get captainMaxPickupNone => 'بلا حد الآن';

  @override
  String captainMaxPickupCurrent(String amount) {
    return 'الحد الآن: $amount';
  }

  @override
  String get captainMaxPickupField => 'المبلغ';

  @override
  String get captainMaxPickupInvalid => 'اكتب مبلغاً أكبر من صفر.';

  @override
  String get captainMaxPickupNoLimit => 'بلا حد';

  @override
  String get captainOfferAboveMaxPickup =>
      'المبلغ أكبر من الحد الذي حددته — اقبل فقط إذا كان معك ما يكفي';

  @override
  String get captainSaveFailed => 'لم يُحفظ التغيير، حاول مرة أخرى';

  @override
  String get captainRetry => 'إعادة المحاولة';

  @override
  String get captainSplitPickup => 'تقسيم المبلغ أو تعديله';

  @override
  String captainPickupIn(String currency, String amount) {
    return 'بـ $currency (المطلوب كاملاً $amount)';
  }

  @override
  String get captainInvalidAmount => 'أدخل مبلغاً صحيحاً';

  @override
  String get captainDelivered => 'تم التسليم';

  @override
  String captainEarned(String amount) {
    return 'ربحت من هذا الطلب: $amount';
  }

  @override
  String captainPayBase(String amount) {
    return 'الأجر الأساسي: $amount';
  }

  @override
  String captainPayDistance(String amount) {
    return 'أجر المسافة: $amount';
  }

  @override
  String captainPayTopUp(String amount) {
    return 'إكمال للحد الأدنى: $amount';
  }

  @override
  String captainPayWaiting(String amount) {
    return 'أجر الانتظار: $amount';
  }

  @override
  String captainCustodyChanged(String amount) {
    return 'تغيّرت عهدتك: $amount';
  }

  @override
  String captainHandInToday(String amount) {
    return 'عليك تسليم اليوم: $amount';
  }

  @override
  String get captainEndWork => 'إنهاء العمل';

  @override
  String get captainKeepWorking => 'متابعة العمل';

  @override
  String get captainChooseReason => 'اختر السبب';

  @override
  String get faqTitle => 'الأسئلة الشائعة';

  @override
  String get faqEmpty => 'لا توجد أسئلة بعد';

  @override
  String get contentFailed => 'تعذّر التحميل، اضغط لإعادة المحاولة';

  @override
  String get captainWorkRules => 'قواعد العمل';

  @override
  String get captainReasonChanged => 'تغيّرت قائمة الأسباب، اختر السبب من جديد';

  @override
  String get customerNotificationsAsk => 'اسمح بالإشعارات لتعرف متى يصل طلبك';

  @override
  String get customerNotificationsAllow => 'سماح';

  @override
  String get customerNotificationsNotNow => 'ليس الآن';

  @override
  String get customerNotificationsOff =>
      'الإشعارات متوقفة. فعّلها لتعرف متى يصل طلبك';

  @override
  String get customerNotificationsOpenSettings => 'الإعدادات';

  @override
  String get customerNotificationsTitle => 'الإشعارات';

  @override
  String get customerNotificationsEmpty => 'لا إشعارات بعد';

  @override
  String get customerNotificationsEmptyLine =>
      'سنخبرك هنا عن طلباتك والعروض القريبة منك.';

  @override
  String customerNotificationsNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الإشعارات، $count إشعار جديد',
      many: 'الإشعارات، $count إشعاراً جديداً',
      few: 'الإشعارات، $count إشعارات جديدة',
      two: 'الإشعارات، إشعاران جديدان',
      one: 'الإشعارات، إشعار جديد',
    );
    return '$_temp0';
  }

  @override
  String get platformUpdateRequiredTitle => 'يلزم تحديث التطبيق';

  @override
  String get platformUpdateRequiredMessage =>
      'هذا الإصدار لم يعد يعمل. حدّث التطبيق لتتابع.';

  @override
  String get platformUpdateSuggested => 'يتوفر إصدار أحدث من التطبيق.';

  @override
  String get platformUpdate => 'تحديث';

  @override
  String get platformLater => 'لاحقاً';

  @override
  String get platformMaintenanceTitle => 'التطبيق في صيانة';

  @override
  String get platformMaintenanceMessage =>
      'نعمل على تحسين الخدمة ونعود قريباً.';

  @override
  String get termsTitle => 'الشروط والخصوصية';

  @override
  String get termsNewVersion =>
      'نشرت FOX DROP نسخة جديدة من الشروط وسياسة الخصوصية. اقرأها ووافق عليها لتتابع.';

  @override
  String get termsAccept => 'أوافق على الشروط وسياسة الخصوصية';

  @override
  String get termsOutdated => 'نُشرت نسخة أحدث بينما كنت تقرأ. اقرأها ثم وافق.';

  @override
  String get termsFailed => 'تعذّر الاتصال بالخادم، حاول مرة أخرى';

  @override
  String get customerDetailsMissing => 'أكمل بياناتك لتتمكن من الطلب';

  @override
  String get customerDetailsComplete => 'إكمال البيانات';

  @override
  String get customerTermsPending => 'وافق على الشروط الجديدة لتتمكن من الطلب';

  @override
  String get customerTermsShow => 'عرض الشروط';

  @override
  String get customerTermsOpen => 'عرض';

  @override
  String get captainTermsPendingBanner =>
      'وافق على الشروط الجديدة لتتمكن من الاتصال';

  @override
  String get merchantTermsPendingBanner =>
      'وافق على الشروط الجديدة لتستخدم شاشات المطعم الأخرى. الطلبات تصل كالمعتاد.';

  @override
  String get emergencyStopBanner =>
      'المنصة متوقفة مؤقتاً عن استقبال طلبات جديدة. أكملوا الطلبات الحالية.';

  @override
  String get customerCannotOrderNow => 'لا يمكن استقبال الطلبات الآن';

  @override
  String get merchantStatusOpen => 'مفتوح';

  @override
  String merchantStatusBusyMode(int minutes) {
    return 'وضع الضغط +$minutes د';
  }

  @override
  String merchantStatusBusyExtra(int minutes) {
    return '+$minutes د';
  }

  @override
  String get merchantStatusBusy => 'مشغول';

  @override
  String get merchantStatusPaused => 'موقوف مؤقتاً';

  @override
  String get merchantStatusPausedByOperations => 'أوقفته العمليات';

  @override
  String get merchantStatusAutoPaused => 'أُوقف تلقائياً';

  @override
  String get merchantStatusClosed => 'مغلق';

  @override
  String merchantStatusHoliday(String date) {
    return 'إجازة حتى $date';
  }

  @override
  String get merchantStatusSuspended => 'معلّق';

  @override
  String get merchantStatusInactive => 'غير مفعّل';

  @override
  String merchantStatusPauseFirst(int minutes) {
    return 'إيقاف $minutes د';
  }

  @override
  String merchantStatusMinutes(int minutes) {
    return '$minutes د';
  }

  @override
  String get merchantStatusPauseUntilReopening => 'حتى أعيد الفتح';

  @override
  String get merchantStatusBusyModeOff => 'إلغاء وضع الضغط';

  @override
  String get merchantStatusResume => 'استئناف الاستقبال';

  @override
  String get merchantStatusLockedByOperations =>
      'أوقفت العمليات مطعمك — اتصل بهم لإعادة التشغيل';

  @override
  String get merchantStatusToday => 'اليوم';

  @override
  String merchantStatusClosesAt(String when) {
    return 'يغلق $when';
  }

  @override
  String merchantStatusOpensAt(String when) {
    return 'يفتح $when';
  }

  @override
  String merchantStatusPauseEnds(String when) {
    return 'ينتهي الإيقاف $when';
  }

  @override
  String merchantStatusLimitBanner(int count) {
    return 'وصلت إلى الحد الأقصى ($count طلبات جارية). لن تصلك طلبات جديدة حتى يُستلم أحدها.';
  }

  @override
  String merchantStatusBusyModeBanner(int minutes) {
    return 'وضع الضغط مفعّل: +$minutes د على وقت الطلبات الجديدة';
  }

  @override
  String get merchantStatusRefusedClosed => 'المطعم ليس مفتوحاً الآن';

  @override
  String get merchantStatusRefusedOther => 'تعذّر التنفيذ، حاول مرة أخرى';

  @override
  String merchantNoticeAutoPaused(int count) {
    return 'أُوقف مطعمك تلقائياً بعد $count طلبات دون رد. تواصل مع العمليات لإعادة التشغيل.';
  }

  @override
  String get merchantNoticePauseEnded =>
      'انتهى الإيقاف المؤقت — مطعمك يستقبل الطلبات';

  @override
  String merchantNoticeBusyReminder(int minutes) {
    return 'وضع الضغط ما زال مفعّلاً (+$minutes د)';
  }

  @override
  String merchantNoticePausedByOperations(String reason) {
    return 'أوقفت العمليات مطعمك مؤقتاً: $reason';
  }

  @override
  String get merchantNoticeResumedByOperations => 'أعادت العمليات تشغيل مطعمك';

  @override
  String get merchantNoticeBusyEndedByOperations => 'أنهت العمليات وضع الضغط';

  @override
  String get merchantStatusAndHours => 'الحالة والأوقات';

  @override
  String get merchantHoursSchedule => 'جدول الأسبوع';

  @override
  String get merchantHoursClosedAllDay => 'مغلق طوال اليوم';

  @override
  String get merchantHoursAddPeriod => 'إضافة فترة';

  @override
  String get merchantHoursTo => 'إلى';

  @override
  String get merchantHoursRemovePeriod => 'حذف الفترة';

  @override
  String get merchantHoursSaved => 'حُفظ التعديل';

  @override
  String get merchantHoursInvalidSchedule =>
      'الفترات متداخلة أو أقصر من 30 دقيقة';

  @override
  String get merchantHoursInvalidHoliday => 'اختر موعد انتهاء بعد موعد البداية';

  @override
  String get merchantHoursInvalidSettings => 'القيمة خارج الحدود المسموحة';

  @override
  String get merchantHoursHoliday => 'إغلاق لعدة أيام';

  @override
  String merchantHoursHolidayFromTo(String from, String to) {
    return 'مغلق من $from حتى $to';
  }

  @override
  String get merchantHoursEndHoliday => 'إنهاء الإغلاق';

  @override
  String get merchantHoursFromNow => 'من الآن';

  @override
  String merchantHoursFrom(String when) {
    return 'من $when';
  }

  @override
  String get merchantHoursUntilPick => 'حتى… اختر التاريخ والساعة';

  @override
  String merchantHoursUntil(String when) {
    return 'حتى $when';
  }

  @override
  String get merchantHoursHolidayMessage => 'رسالة للزبائن (اختياري)';

  @override
  String get merchantHoursCloseHoliday => 'إغلاق المطعم';

  @override
  String get merchantHoursDefaultPrep => 'وقت التحضير الافتراضي';

  @override
  String get merchantHoursMaxActiveOrders => 'الحد الأقصى للطلبات الجارية';

  @override
  String get merchantHoursNoLimit => 'بلا حد';

  @override
  String get merchantHoursSetByFoxDrop => 'تحددها FOX DROP';

  @override
  String get merchantHoursMinimumOrder => 'الحد الأدنى للطلب';

  @override
  String get merchantHoursCoverage => 'منطقة التوصيل';

  @override
  String merchantHoursCoverageRadius(String distance) {
    return 'حتى $distance من المطعم';
  }

  @override
  String merchantHoursCoverageZones(int count) {
    return '$count مناطق';
  }

  @override
  String get merchantHoursCommission => 'العمولة';

  @override
  String merchantHoursPercent(String value) {
    return '$value%';
  }

  @override
  String get merchantHoursSettlementDay => 'يوم التسوية';

  @override
  String get merchantReject => 'رفض';

  @override
  String merchantRejectTitle(String number) {
    return 'رفض الطلب #$number';
  }

  @override
  String get merchantRejectItemUnavailable => 'صنف غير متوفر';

  @override
  String get merchantRejectRestaurantClosed => 'المطعم مغلق';

  @override
  String get merchantRejectTooBusy => 'ضغط طلبات';

  @override
  String get merchantRejectPickItems => 'اختر الأصناف غير المتوفرة';

  @override
  String get merchantRejectUntilTomorrow => 'حتى الغد';

  @override
  String get merchantRejectUntilTurnedBackOn => 'حتى أعيده';

  @override
  String get merchantRejectClosedNote =>
      'سيتوقف مطعمك عن استقبال الطلبات حتى تعيد الفتح';

  @override
  String get merchantRejectNothingElse => 'الرفض فقط';

  @override
  String merchantRejectBusyMode(int minutes) {
    return 'تفعيل وضع الضغط +$minutes د';
  }

  @override
  String merchantRejectPause(int minutes) {
    return 'إيقاف $minutes د';
  }

  @override
  String get merchantRejectConfirm => 'تأكيد الرفض';

  @override
  String get merchantRejectRefused =>
      'تعذّر الرفض بهذه الاختيارات، راجعها ثم أعد المحاولة';

  @override
  String get merchantRejectedFirst => 'رُفض الطلب قبل وصول طلبك';

  @override
  String merchantAcceptedByOperations(String number, int minutes) {
    return 'قبلت العمليات الطلب #$number نيابة عنكم — وقت التحضير $minutes د';
  }

  @override
  String merchantRejectedByOperations(String number, String reason) {
    return 'رفضت العمليات الطلب #$number: $reason';
  }

  @override
  String get merchantBadgeByOperations => 'قبلته العمليات';

  @override
  String get merchantBadgeTestOrder => 'طلب تجريبي';

  @override
  String merchantCancelledByOperations(String number, String reason) {
    return 'أوقف التحضير — أُلغي الطلب #$number: $reason';
  }

  @override
  String get merchantOk => 'حسناً';

  @override
  String captainTaskCancelled(String reason) {
    return 'أُلغيت المهمة: $reason';
  }

  @override
  String captainOrderWithdrawn(String reason) {
    return 'سُحب منك الطلب: $reason';
  }

  @override
  String get captainHandoverOffer => 'استلام من كابتن';

  @override
  String get captainPayNothing => 'لا تدفع شيئاً';

  @override
  String captainHandoverFrom(String name, String distance) {
    return 'من الكابتن $name — $distance';
  }

  @override
  String captainHandoverFromName(String name) {
    return 'من الكابتن $name';
  }

  @override
  String captainReceivedFromCaptain(String name) {
    return 'استلمت الطلب من الكابتن $name';
  }

  @override
  String get captainGetCloserToCaptain => 'اقترب من الكابتن لتأكيد الاستلام';

  @override
  String get captainCaptainLocationUnknown =>
      'موقع الكابتن غير متاح الآن — اتصل به';

  @override
  String captainHandoverWait(String name) {
    return 'سيستلم الكابتن $name الطلب منك. انتظره في موقعك.';
  }

  @override
  String get captainHandoverOffered =>
      'تبحث العمليات عن كابتن يستلم الطلب منك. انتظر في موقعك.';

  @override
  String get captainCallCaptain => 'اتصال بالكابتن';

  @override
  String captainOtherCaptainAway(String name, String distance) {
    return 'الكابتن $name على بعد $distance';
  }

  @override
  String captainHandedOver(String name) {
    return 'سلّمت الطلب للكابتن $name';
  }

  @override
  String get captainCashTakeBack => 'استرجع المبلغ من المطعم';

  @override
  String get captainCashKeepWithRestaurant =>
      'لا تسترجع المبلغ، يُخصم من المطعم في التسوية';

  @override
  String captainCompensation(String amount) {
    return 'تعويض: $amount';
  }

  @override
  String customerDuesUnpaid(String amount) {
    return 'عليك $amount لـ FOX DROP. ادفعه في المكتب ليُفك الحظر تلقائياً.';
  }

  @override
  String customerDuesBlocked(String amount) {
    return 'حسابك محظور لأن عليك $amount لـ FOX DROP';
  }

  @override
  String get customerDuesDetails => 'التفاصيل';

  @override
  String get customerPaidNothing => 'لم تدفع شيئاً لهذا الطلب';

  @override
  String captainOutcomeSet(String outcome) {
    return 'أنهت العمليات الطلب: $outcome.';
  }

  @override
  String captainOutcomeCollect(String outcome, String amount) {
    return 'أنهت العمليات الطلب: $outcome. اقبض $amount.';
  }

  @override
  String get captainAwaitingCollection => 'بانتظار تسجيل التحصيل';

  @override
  String customerAmountDueNow(String amount) {
    return 'المبلغ المطلوب الآن: $amount';
  }

  @override
  String get captainOutcomeFree => 'مجاني';

  @override
  String get captainOutcomeFake => 'وهمي';

  @override
  String get captainOutcomeDamaged => 'تالف';

  @override
  String get captainOutcomeWrongRefused => 'خطأ ورفضه الزبون';

  @override
  String get captainOutcomeFailedOther => 'تعذّر التسليم';

  @override
  String get captainFoodKept => 'الطعام يبقى معك';

  @override
  String get captainFoodReturned => 'أعِد الطعام إلى المطعم';

  @override
  String get captainFoodDestroyed => 'أتلف الطعام';

  @override
  String captainOutcomePay(String amount) {
    return 'أجرك من الطلب: $amount';
  }

  @override
  String captainOutcomeCharge(String amount, String reason) {
    return 'خُصم من مستحقاتك $amount: $reason';
  }

  @override
  String customerBlockedUntil(String date, String reason) {
    return 'حسابك محظور حتى $date: $reason';
  }

  @override
  String customerBlockedIndefinite(String reason) {
    return 'حسابك محظور: $reason. تواصل مع الدعم.';
  }

  @override
  String get customerOfficeTitle => 'المكتب';

  @override
  String customerOfficeOpenUntil(String time) {
    return 'المكتب مفتوح حتى $time';
  }

  @override
  String customerOfficeClosed(String day, String time) {
    return 'المكتب مغلق الآن، يفتح $day $time.';
  }

  @override
  String get customerOfficeClosedAlways => 'المكتب مغلق الآن.';

  @override
  String get customerOfficeUnset =>
      'لم يُحدَّد موقع المكتب بعد. تواصل مع الدعم.';

  @override
  String customerOfficeDay(String day, String from, String to) {
    return '$day: من $from إلى $to';
  }

  @override
  String customerOfficeDayClosed(String day) {
    return '$day: مغلق';
  }

  @override
  String get customerOfficeMap => 'موقع المكتب على الخريطة';

  @override
  String get customerReviewStop => 'حسابك موقوف حتى مراجعة فريق الدعم';

  @override
  String get merchantItemReportButton => 'صنف غير متوفر — اتصلوا بالزبون';

  @override
  String merchantItemReportTitle(String number) {
    return 'صنف غير متوفر في الطلب #$number';
  }

  @override
  String get merchantItemReportNote => 'ملاحظة (اختياري)';

  @override
  String get merchantItemReportSimilar => 'يوجد بديل مشابه';

  @override
  String get merchantItemReportNotEnough => 'الكمية غير كافية';

  @override
  String get merchantItemReportSend => 'إرسال البلاغ';

  @override
  String get merchantItemReportBadge => 'صنف نفد — بانتظار العمليات';

  @override
  String get merchantItemReportOperationsCalling => 'العمليات تتواصل مع الزبون';

  @override
  String get merchantItemReportWithdraw => 'تراجع — الصنف متوفر';

  @override
  String get merchantItemReportRefused =>
      'تعذّر إرسال البلاغ بهذه الاختيارات، راجعها ثم أعد المحاولة';

  @override
  String get merchantItemReportPickupOpen =>
      'الكابتن يطلب تأكيد الاستلام، أجب على طلبه أولاً';

  @override
  String get merchantItemReportOpenFirst =>
      'أُبلغ عن صنف غير متوفر في هذا الطلب من جهاز آخر';

  @override
  String get merchantItemReportClosedFirst =>
      'أُغلق بلاغ الصنف قبل وصول تراجعك';

  @override
  String merchantPrepTimeChanged(String number, int minutes) {
    return 'عدّلت العمليات وقت تحضير #$number إلى $minutes د';
  }

  @override
  String merchantItemReportClosed(String number, String reason) {
    return 'أغلقت العمليات بلاغ الصنف في الطلب #$number: $reason';
  }

  @override
  String get captainWaitingForOrderEdit => 'بانتظار تعديل الطلب من العمليات';

  @override
  String redeliveryOf(String number) {
    return 'إعادة توصيل مجانية لطلب #$number';
  }

  @override
  String get customerItemReportBanner =>
      'المطعم أبلغ أن صنفاً في طلبك غير متوفر. سيتصل بك فريق FOX DROP الآن.';

  @override
  String merchantOrderEditedItemsAdded(String number) {
    return 'تم تعديل الطلب #$number — أُضيفت أصناف';
  }

  @override
  String merchantOrderEdited(String number) {
    return 'تم تعديل الطلب #$number';
  }

  @override
  String get merchantAcknowledgeEdit => 'اطلعت على التعديل';

  @override
  String merchantEditItemsValue(String amount) {
    return 'قيمة الأصناف الجديدة: $amount';
  }

  @override
  String merchantEditBackToPreparing(int minutes) {
    return 'عاد الطلب إلى «قيد التحضير»: $minutes د إضافية';
  }

  @override
  String orderEditAdded(int quantity, String name) {
    return 'أُضيف: $quantity × $name';
  }

  @override
  String orderEditRemoved(int quantity, String name) {
    return 'حُذف: $quantity × $name';
  }

  @override
  String orderEditQuantity(String name, int before, int after) {
    return '$name: $before ← $after';
  }

  @override
  String get captainWaitingForEditAcknowledgement =>
      'بانتظار تأكيد المطعم للتعديل';

  @override
  String captainOrderEdited(String pay, String collect) {
    return 'تم تعديل الطلب — المبلغ الجديد للمطعم $pay، للتحصيل $collect';
  }

  @override
  String captainItemsRemovedAfterPickup(String collect) {
    return 'حُذفت أصناف من الطلب — المبلغ الجديد للتحصيل $collect';
  }

  @override
  String captainCollectLowered(String collect) {
    return 'المبلغ الجديد للتحصيل: $collect';
  }

  @override
  String get customerLineAdded => 'أُضيف';

  @override
  String get customerLineRemoved => 'حُذف';

  @override
  String customerOrderEditedBanner(String amount) {
    return 'عدّلت FOX DROP طلبك. المجموع الجديد: $amount';
  }

  @override
  String get customerDoorRing => 'الكابتن عند الباب ويحاول الوصول إليك';

  @override
  String customerDoorRingRecipient(String recipient) {
    return 'الكابتن عند الباب ويحاول الوصول إلى $recipient';
  }

  @override
  String get customerComing => 'أنا قادم';

  @override
  String get customerCallingRecipient => 'سأتصل بالمستلم';

  @override
  String get customerMapOpen => 'تكبير الخريطة';

  @override
  String get customerMapClose => 'تصغير الخريطة';

  @override
  String get customerMapToCaptain => 'العودة إلى الكابتن';

  @override
  String customerCaptainAway(String distance) {
    return 'الكابتن على بُعد $distance';
  }

  @override
  String get customerCaptainOnMap => 'خريطة طريق الكابتن إليك';

  @override
  String customerCaptainLastSeen(int minutes) {
    return 'آخر موقع قبل $minutes د';
  }

  @override
  String get customerCallCaptain => 'اتصال بالكابتن';

  @override
  String get captainPingCustomer => 'تنبيه الزبون';

  @override
  String captainPingsLeft(String count) {
    return 'التنبيهات المتبقية: $count';
  }

  @override
  String captainNextPingAt(String time) {
    return 'يمكنك التنبيه مرة أخرى الساعة $time';
  }

  @override
  String get captainCustomerComing => 'الزبون رأى التنبيه وهو قادم';

  @override
  String get captainCustomerContactingRecipient => 'الزبون يتواصل مع المستلم';

  @override
  String get captainCustomerNotAnswering => 'الزبون لا يستجيب';

  @override
  String captainNoAnswerAt(String time) {
    return 'يظهر «الزبون لا يستجيب» الساعة $time';
  }

  @override
  String get captainOperationsReviewing =>
      'العمليات تراجع الطلب — انتظر تعليماتهم';

  @override
  String captainOperationsWait(String message) {
    return 'العمليات: انتظر الزبون. $message';
  }

  @override
  String get merchantSettings => 'الإعدادات';

  @override
  String get merchantPickupCurrencies => 'العملات التي تقبلها من الكابتن';

  @override
  String get merchantPickupCurrenciesExplain =>
      'يُطبَّق التغيير على طلبات الاستلام بعده.';

  @override
  String get merchantBaseCurrencyAlways => 'العملة الأساسية، مقبولة دائماً';

  @override
  String get merchantNoOtherCurrencies => 'لا عملات أخرى مفعّلة في المدينة.';

  @override
  String get merchantSaveFailed => 'لم يُحفظ التغيير، حاول مرة أخرى';

  @override
  String get merchantSettingsFailed => 'تعذّر تحميل الإعدادات، حاول مرة أخرى';

  @override
  String get merchantSettingsNotAllowed => 'هذه الإعدادات لمالكي المطعم فقط.';

  @override
  String get merchantRetry => 'إعادة المحاولة';

  @override
  String captainOfferPeakBonus(String amount) {
    return 'يشمل مكافأة الذروة +$amount';
  }

  @override
  String captainPayPeak(String amount) {
    return 'مكافأة الذروة: $amount';
  }

  @override
  String captainPeakNow(String amount, String time) {
    return 'مكافأة الذروة الآن: +$amount لكل طلب حتى $time';
  }

  @override
  String get captainPeakWindows => 'أوقات مكافأة الذروة';

  @override
  String get captainPeakExplain =>
      'يُضاف المبلغ إلى أجرك عن كل طلب تسلّمه داخل النافذة، بحسب منطقة المطعم.';

  @override
  String get captainPeakOff => 'لا مكافأة ذروة الآن.';

  @override
  String captainPeakWindow(
    String days,
    String start,
    String end,
    String amount,
  ) {
    return '$days من $start إلى $end: +$amount لكل طلب';
  }

  @override
  String get captainPeakNextDay => '(تنتهي في اليوم التالي)';

  @override
  String get captainPeakAllZones => 'كل المناطق';

  @override
  String captainPeakZones(String zones) {
    return 'في: $zones';
  }

  @override
  String get captainPeakDayMonday => 'الإثنين';

  @override
  String get captainPeakDayTuesday => 'الثلاثاء';

  @override
  String get captainPeakDayWednesday => 'الأربعاء';

  @override
  String get captainPeakDayThursday => 'الخميس';

  @override
  String get captainPeakDayFriday => 'الجمعة';

  @override
  String get captainPeakDaySaturday => 'السبت';

  @override
  String get captainPeakDaySunday => 'الأحد';

  @override
  String get captainCustodyTitle => 'عهدتي';

  @override
  String captainCustodyOwed(String amount) {
    return 'لك عند المكتب $amount';
  }

  @override
  String get captainCustodyNothing => 'لا نقد معك للمنصة الآن.';

  @override
  String captainCustodyCurrency(String amount, String base) {
    return '$amount (بالعملة الأساسية $base)';
  }

  @override
  String captainCustodyPrevious(String amount) {
    return 'من أيام سابقة: $amount';
  }

  @override
  String captainCustodyToday(String amount) {
    return 'من اليوم: $amount';
  }

  @override
  String captainCustodyLimit(String usage, String limit) {
    return 'حد العهدة: $usage من $limit';
  }

  @override
  String get captainCustodyEntries => 'الحركات';

  @override
  String get captainCustodyNoEntries => 'لا حركات بعد.';

  @override
  String get captainCustodyEntryPayMerchant => 'دفع للمطعم';

  @override
  String get captainCustodyEntryCollect => 'تحصيل من الزبون';

  @override
  String get captainCustodyEntryChange => 'باقٍ للزبون';

  @override
  String get captainCustodyEntryHandIn => 'تسليم نقد';

  @override
  String get captainCustodyEntryReimburse => 'صرف للكابتن';

  @override
  String get captainCustodyEntryConversion => 'تحويل عملة';

  @override
  String get captainCustodyEntryCorrection => 'تصحيح';

  @override
  String get captainCustodyEntryOther => 'حركة';

  @override
  String captainCustodyEntryOrder(String kind, String number, String amount) {
    return '$kind — الطلب #$number: $amount';
  }

  @override
  String captainCustodyEntryReceipt(
    String kind,
    String receipt,
    String amount,
  ) {
    return '$kind — $receipt: $amount';
  }

  @override
  String captainCustodyEntryPlain(String kind, String amount) {
    return '$kind: $amount';
  }

  @override
  String get captainCustodyReceipts => 'الإيصالات';

  @override
  String get captainCustodyNoReceipts => 'لا إيصالات بعد.';

  @override
  String captainCustodyReceipt(
    String number,
    String type,
    String date,
    String time,
  ) {
    return '$number — $type — $date $time';
  }

  @override
  String captainCustodyReceiptCashier(String name) {
    return 'أمين الصندوق: $name';
  }

  @override
  String captainCustodyReceiptConversion(String amount, String converted) {
    return 'تحويل $amount من العهدة إلى $converted';
  }

  @override
  String get captainOffice => 'المكتب';

  @override
  String captainOfficeOpenUntil(String time) {
    return 'المكتب مفتوح حتى $time';
  }

  @override
  String captainOfficeClosed(String day, String time) {
    return 'المكتب مغلق الآن، يفتح $day $time.';
  }

  @override
  String get captainOfficeClosedAlways => 'المكتب مغلق الآن.';

  @override
  String get captainOfficeUnset => 'لم يُحدَّد موقع المكتب بعد.';

  @override
  String captainOfficeDay(String day, String from, String to) {
    return '$day: من $from إلى $to';
  }

  @override
  String captainOfficeDayClosed(String day) {
    return '$day: مغلق';
  }

  @override
  String get captainOfficeMap => 'موقع المكتب على الخريطة';

  @override
  String captainHandInOpen(String amount, String time) {
    return 'عليك تسليم $amount. المكتب مفتوح حتى $time.';
  }

  @override
  String captainHandInClosed(String amount, String day, String time) {
    return 'عليك تسليم $amount. المكتب مغلق الآن، يفتح $day $time.';
  }

  @override
  String captainHandInClosedAlways(String amount) {
    return 'عليك تسليم $amount. المكتب مغلق الآن.';
  }

  @override
  String get captainHomeTab => 'الرئيسية';

  @override
  String get captainEarningsTitle => 'أرباحي';

  @override
  String get captainMoreTab => 'المزيد';

  @override
  String get captainActiveOrderBar => 'الطلب الجاري';

  @override
  String get captainEarningsToday => 'اليوم';

  @override
  String get captainEarningsWeek => 'هذا الأسبوع';

  @override
  String captainEarningsSoFar(String amount) {
    return 'الأرباح: $amount';
  }

  @override
  String captainEarningsOrderCount(int count) {
    return 'الطلبات: $count';
  }

  @override
  String captainEarningsOnline(int hours, int minutes) {
    return 'ساعات الاتصال: $hours س $minutes د';
  }

  @override
  String captainEarningsBalance(String amount) {
    return 'رصيدك المستحق: $amount';
  }

  @override
  String captainEarningsPayoutDate(String day, String date) {
    return 'موعد القبض: $day $date';
  }

  @override
  String get captainEarningsNegativeCarry =>
      'رصيدك سالب، ويُخصم من أرباحك في الأسبوع القادم.';

  @override
  String get captainEarningsNegativeCollect =>
      'رصيدك سالب، وتسدّده نقداً في المكتب يوم القبض.';

  @override
  String get captainEarningsOrders => 'طلبات هذا الأسبوع';

  @override
  String captainEarningsOrder(String number, String amount) {
    return 'الطلب #$number: $amount';
  }

  @override
  String captainEarningsOrderUnnumbered(String amount) {
    return 'طلب: $amount';
  }

  @override
  String get captainEarningsOther => 'حركات أخرى';

  @override
  String get captainEarningsNothing => 'لا حركات هذا الأسبوع بعد.';

  @override
  String get captainEarningsBonus => 'مكافأة';

  @override
  String get captainEarningsCharge => 'خصم';

  @override
  String get captainEarningsInstalment => 'قسط تأمين العدة';

  @override
  String get captainEarningsPayout => 'صرف المستحقات';

  @override
  String get captainEarningsCollection => 'تحصيل رصيد سالب';

  @override
  String get captainEarningsAdjustment => 'تصحيح';

  @override
  String captainEarningsLine(String kind, String amount) {
    return '$kind: $amount';
  }

  @override
  String captainEarningsLineOrder(String number) {
    return 'الطلب #$number';
  }

  @override
  String captainEarningsLineReceipt(String number) {
    return 'إيصال $number';
  }

  @override
  String get captainStatementTitle => 'كشف الأسبوع';

  @override
  String get captainStatementsTitle => 'كشوف الأسبوع';

  @override
  String get captainStatementsNone => 'لا كشوف بعد.';

  @override
  String captainStatementPaid(String amount) {
    return 'قبضت $amount';
  }

  @override
  String captainStatementCarried(String amount) {
    return 'لم تقبض شيئاً، يُرحَّل $amount';
  }

  @override
  String captainStatementCaptain(String name) {
    return 'الكابتن: $name';
  }

  @override
  String captainStatementPeriod(String from, String to) {
    return 'من $from إلى $to';
  }

  @override
  String captainStatementPeriodFirst(String to) {
    return 'حتى $to';
  }

  @override
  String captainStatementOrders(int count) {
    return 'عدد الطلبات: $count';
  }

  @override
  String get captainStatementCarriedIn => 'رصيد مُرحَّل';

  @override
  String get captainStatementBasePay => 'الأجر الأساسي';

  @override
  String get captainStatementDistancePay => 'أجر المسافة';

  @override
  String get captainStatementWaitingPay => 'أجر الانتظار';

  @override
  String get captainStatementPeakBonus => 'مكافأة الذروة';

  @override
  String get captainStatementBonuses => 'المكافآت';

  @override
  String get captainStatementCharges => 'الخصومات';

  @override
  String get captainStatementInstalments => 'أقساط التأمين';

  @override
  String get captainStatementAdjustments => 'قيود تصحيحية';

  @override
  String get captainStatementBalance => 'الرصيد قبل الصرف';

  @override
  String get captainStatementPaidLine => 'المبلغ المصروف';

  @override
  String get captainStatementCollected => 'المحصَّل من رصيد سالب';

  @override
  String get captainStatementCarriedOut => 'يُرحَّل إلى الأسبوع التالي';

  @override
  String captainStatementLine(String label, String amount) {
    return '$label: $amount';
  }

  @override
  String get captainStatementShare => 'مشاركة كصورة';

  @override
  String get captainStatementShareFailed => 'تعذّرت مشاركة الكشف.';

  @override
  String captainStatementCollectedSummary(String amount) {
    return 'سدّدت $amount من رصيد سالب';
  }

  @override
  String get captainStatementNotFound => 'لم يُعثر على هذا الكشف.';

  @override
  String get merchantAccount => 'الحساب';

  @override
  String merchantAccountOwed(String amount) {
    return 'المستحق عليك حتى الآن: $amount';
  }

  @override
  String merchantAccountCredit(String amount) {
    return 'لك عند FOX DROP: $amount';
  }

  @override
  String get merchantAccountSettled => 'لا مستحقات عليك الآن.';

  @override
  String merchantAccountSettlement(String weekday, String date) {
    return 'موعد التسوية: $weekday $date';
  }

  @override
  String merchantAccountOverdue(String amount, String date) {
    return 'متأخر: $amount من كشف $date';
  }

  @override
  String merchantOverdueBanner(String amount) {
    return 'لديك مبلغ متأخر: $amount. يرجى التسوية في أقرب وقت.';
  }

  @override
  String merchantAccountCommission(String rate) {
    return 'عمولتك الحالية: $rate%';
  }

  @override
  String merchantAccountCommissionChange(String rate, String date) {
    return 'تتغيّر عمولتك إلى $rate% اعتباراً من $date';
  }

  @override
  String merchantAccountToday(String amount, String count) {
    return 'قبضت اليوم من الكباتن: $amount ($count طلباً)';
  }

  @override
  String merchantAccountPickup(String number, String time, String captain) {
    return '#$number · $time · $captain';
  }

  @override
  String get merchantAccountWeek => 'هذا الأسبوع';

  @override
  String get merchantAccountWeekEmpty => 'لا قيود منذ آخر كشف.';

  @override
  String merchantAccountOrder(String number, String amount) {
    return '#$number: العمولة $amount';
  }

  @override
  String merchantAccountOrderDiscount(String amount) {
    return 'خصم يموّله المطعم: $amount';
  }

  @override
  String merchantAccountPayment(String amount) {
    return 'دفعة مسدّدة: $amount';
  }

  @override
  String merchantAccountPayout(String amount) {
    return 'صُرف لك: $amount';
  }

  @override
  String merchantAccountException(String label, String amount) {
    return '$label: $amount';
  }

  @override
  String merchantAccountExceptionOrder(String number) {
    return 'الطلب #$number';
  }

  @override
  String get merchantAccountRaises => 'يزيد المستحق عليك';

  @override
  String get merchantAccountLowers => 'يُنقص المستحق عليك';

  @override
  String get merchantAccountFailed => 'تعذّر تحميل الحساب.';

  @override
  String get merchantAccountNotAllowed => 'الحساب للمالكين فقط.';

  @override
  String get merchantCauseFoodCredit => 'تعويض عن طلب أُلغي بعد التحضير';

  @override
  String get merchantCauseCredit => 'تصحيح مبلغ الاستلام';

  @override
  String get merchantCausePickupRefund => 'استرداد مبلغ الاستلام';

  @override
  String get merchantCausePickupKept => 'مبلغ استلام لطلب لم يكتمل';

  @override
  String get merchantCauseItemsRemoved => 'أصناف حُذفت بعد الاستلام';

  @override
  String get merchantCauseFeeLowered => 'خُفّضت أجرة التوصيل بعد الاستلام';

  @override
  String get merchantCauseFeeCutReturned => 'إلغاء خصم أجرة التوصيل';

  @override
  String get merchantCauseDebit => 'مشكلة بعد التسليم';

  @override
  String get merchantCauseCommissionReversal => 'إلغاء عمولة';

  @override
  String get merchantCauseCommissionRestored => 'إلغاء استرداد العمولة';

  @override
  String get merchantCauseDiscountReversal => 'إلغاء خصم يموّله المطعم';

  @override
  String get merchantCauseOutcomeChanged => 'تغيير النتيجة';

  @override
  String merchantCauseAdjustment(String reason) {
    return 'تسوية يدوية: $reason';
  }

  @override
  String merchantOrderCommission(String rate, String amount) {
    return 'العمولة $rate% — تُسدَّد يوم السبت: $amount';
  }

  @override
  String merchantOrderNet(String amount) {
    return 'صافيك من الطلب: $amount';
  }

  @override
  String get merchantOrderTestNoCommission => 'طلب تجريبي — لا عمولة';

  @override
  String get merchantStatements => 'الكشوف';

  @override
  String get merchantStatementsNone => 'لا كشوف بعد.';

  @override
  String merchantStatementSummary(String date, String amount) {
    return 'كشف $date: المستحق $amount';
  }

  @override
  String get merchantStatementUnpaid => 'غير مسدّد';

  @override
  String get merchantStatementPartlyPaid => 'مسدّد جزئياً';

  @override
  String get merchantStatementPaid => 'مسدّد';

  @override
  String get merchantStatementTitle => 'كشف الأسبوع';

  @override
  String merchantStatementPeriod(String from, String to) {
    return 'من $from إلى $to';
  }

  @override
  String merchantStatementPeriodFirst(String to) {
    return 'حتى $to';
  }

  @override
  String merchantStatementOrders(int count) {
    return 'الطلبات: $count';
  }

  @override
  String merchantStatementOrderLine(String number, String commission) {
    return '#$number: العمولة $commission';
  }

  @override
  String merchantStatementPickup(String amount, String lines) {
    return 'قيمة الأصناف $amount ($lines)';
  }

  @override
  String get merchantStatementExceptionsTitle => 'الاستثناءات';

  @override
  String get merchantStatementNoExceptions => 'لا استثناءات.';

  @override
  String merchantStatementDecidedBy(String who) {
    return 'من قرّر: $who';
  }

  @override
  String get merchantDeciderPlatform => 'FOX DROP';

  @override
  String get merchantDeciderSystem => 'تلقائياً';

  @override
  String get merchantDeciderRestaurant => 'المطعم';

  @override
  String get merchantDeciderCaptain => 'الكابتن';

  @override
  String get merchantDeciderCustomer => 'الزبون';

  @override
  String get merchantStatementPaymentsTitle => 'الدفعات منذ الكشف السابق';

  @override
  String get merchantStatementItemsValue => 'قيمة الأصناف المقبوضة من الكباتن';

  @override
  String get merchantStatementCommission => 'العمولة';

  @override
  String get merchantStatementDiscountShare => 'خصم يموّله المطعم';

  @override
  String get merchantStatementExceptions => 'صافي الاستثناءات';

  @override
  String get merchantStatementWeekTotal => 'مستحق هذا الأسبوع';

  @override
  String get merchantStatementPreviousDue => 'المستحق في الكشف السابق';

  @override
  String get merchantStatementPaidSince => 'المدفوع منذ الكشف السابق';

  @override
  String get merchantStatementEarlierUnpaid => 'الرصيد السابق غير المسدّد';

  @override
  String get merchantStatementTotalDue => 'المجموع المستحق';

  @override
  String merchantStatementLine(String label, String amount) {
    return '$label: $amount';
  }

  @override
  String merchantStatementStatus(String status) {
    return 'الحالة: $status';
  }

  @override
  String merchantStatementUnpaidPart(String amount) {
    return 'غير المسدّد منه: $amount';
  }

  @override
  String get merchantStatementShare => 'مشاركة كصورة';

  @override
  String get merchantStatementShareFailed => 'تعذّرت مشاركة الكشف.';

  @override
  String get merchantStatementNotFound => 'لم يُعثر على هذا الكشف.';

  @override
  String get merchantReceiptNotFound => 'لم يُعثر على هذا الإيصال.';

  @override
  String get merchantReceipts => 'الإيصالات';

  @override
  String get merchantReceiptsNone => 'لا إيصالات بعد.';

  @override
  String get merchantReceiptsSafety =>
      'لا تسلّم المبلغ إلا لموظف FOX DROP معروف لديك، وتأكد من وصول الإيصال إلى التطبيق.';

  @override
  String merchantReceiptPayment(String number, String amount) {
    return 'إيصال $number: استلمنا منك $amount';
  }

  @override
  String merchantReceiptPayout(String number, String amount) {
    return 'إيصال $number: صُرف لك $amount';
  }

  @override
  String get merchantReceiptTitle => 'الإيصال';

  @override
  String merchantReceiptNumber(String number) {
    return 'إيصال $number';
  }

  @override
  String merchantReceiptMethod(String method) {
    return 'طريقة التسوية: $method';
  }

  @override
  String get merchantReceiptMethodOffice => 'في المكتب';

  @override
  String get merchantReceiptMethodField => 'زيارة ميدانية';

  @override
  String merchantReceiptStaff(String name) {
    return 'الموظف: $name';
  }

  @override
  String merchantReceiptLineBase(String amount, String base) {
    return '$amount (القيمة بالعملة الأساسية $base)';
  }

  @override
  String merchantReceiptTotal(String amount) {
    return 'المجموع: $amount';
  }

  @override
  String merchantReceiptDueBefore(String due) {
    return 'الرصيد قبل: $due';
  }

  @override
  String merchantReceiptDueAfter(String due) {
    return 'الرصيد بعد: $due';
  }

  @override
  String merchantReceiptDueOwed(String amount) {
    return 'عليك $amount';
  }

  @override
  String get merchantReceiptDueNone => 'لا رصيد';

  @override
  String get merchantRecordsNotAllowed => 'الكشوف والإيصالات للمالكين فقط.';

  @override
  String get merchantRecordsFailed => 'تعذّر التحميل.';

  @override
  String get customerReportProblem => 'الإبلاغ عن مشكلة';

  @override
  String get customerReportType => 'نوع المشكلة';

  @override
  String get customerReportItems => 'الأصناف المتأثرة';

  @override
  String get customerReportNote => 'ملاحظة (اختياري)';

  @override
  String get customerReportNoteRequired => 'اكتب المشكلة';

  @override
  String get customerReportPhotos => 'الصور (حتى 3)';

  @override
  String get customerReportPhoto => 'صورة (اختياري)';

  @override
  String get photoCamera => 'التقاط صورة';

  @override
  String get photoGallery => 'من المعرض';

  @override
  String get photoRemove => 'حذف الصورة';

  @override
  String get photoTooLarge => 'الصورة كبيرة جداً، اختر صورة أصغر.';

  @override
  String get customerReportSend => 'إرسال البلاغ';

  @override
  String get customerReportClosed =>
      'انتهت مهلة الإبلاغ عن هذا الطلب. تواصل مع الدعم.';

  @override
  String get customerReportAlready => 'أرسلت بلاغاً عن هذا الطلب من قبل.';

  @override
  String get customerReportPhotoFailed => 'تعذّر رفع الصورة. حاول مجدداً.';

  @override
  String get customerContactSupport => 'تواصل مع الدعم';

  @override
  String get customerReportPrice => 'أبلغ عن سعر مختلف';

  @override
  String get customerPriceItem => 'الصنف (اختياري)';

  @override
  String get customerPriceNoItem => 'بدون تحديد صنف';

  @override
  String get customerShopPrice => 'السعر في المحل (اختياري)';

  @override
  String get customerShopPriceInvalid => 'اكتب السعر بالأرقام';

  @override
  String get customerPriceThanks => 'شكراً، سنتحقق من السعر';

  @override
  String get customerPriceToday => 'أرسلت بلاغاً عن هذا المطعم اليوم';

  @override
  String get ticketNew => 'جديدة';

  @override
  String get ticketInProgress => 'قيد المعالجة';

  @override
  String get ticketWaiting => 'بانتظار رد';

  @override
  String get ticketResolved => 'محلولة';

  @override
  String get ticketClosed => 'مغلقة';

  @override
  String customerReportSent(String number, String within) {
    return 'استلمنا بلاغك T-$number. سنرد عليك خلال $within.';
  }

  @override
  String customerReportStatus(String number, String status) {
    return 'بلاغك T-$number: $status';
  }

  @override
  String customerReportLine(String name, String quantity) {
    return '$name × $quantity';
  }

  @override
  String customerRedeliveryOrder(String number) {
    return 'إعادة التوصيل: الطلب #$number';
  }

  @override
  String replyWithinHours(int count) {
    return '$count ساعة';
  }

  @override
  String replyWithinMinutes(int count) {
    return '$count دقيقة';
  }

  @override
  String get merchantSupport => 'الدعم';

  @override
  String get merchantCallOperations => 'اتصال بالعمليات';

  @override
  String get merchantWhatsappOperations => 'واتساب العمليات';

  @override
  String get merchantReportProblem => 'إبلاغ عن مشكلة';

  @override
  String get merchantMyReports => 'بلاغاتي';

  @override
  String get merchantMyReportsEmpty => 'لا بلاغات بعد.';

  @override
  String get merchantReportsFailed => 'تعذّر تحميل التقارير.';

  @override
  String get merchantReportsRetry => 'إعادة المحاولة';

  @override
  String get merchantReportType => 'نوع المشكلة';

  @override
  String get merchantReportTypesFailed => 'تعذّر تحميل أنواع البلاغات.';

  @override
  String get merchantReportOrder => 'الطلب (اختياري)';

  @override
  String get merchantReportNoOrder => 'بدون طلب';

  @override
  String get merchantReportSubject => 'المطلوب تعديله';

  @override
  String get merchantSubjectMinOrder => 'الحد الأدنى للطلب';

  @override
  String get merchantSubjectCoverage => 'منطقة التوصيل';

  @override
  String get merchantSubjectOwners => 'إضافة مالك أو إزالته';

  @override
  String get merchantSubjectOwnerPhone => 'رقم هاتف المالك';

  @override
  String get merchantReportNote => 'ملاحظة';

  @override
  String get merchantReportSend => 'إرسال البلاغ';

  @override
  String get merchantReportFailed => 'لم يُرسل البلاغ، حاول مرة أخرى.';

  @override
  String get merchantReportTypeChanged =>
      'تغيّرت أنواع البلاغات، اختر مرة أخرى.';

  @override
  String get merchantReportPhotoFailed => 'تعذّر رفع الصورة، حاول مرة أخرى.';

  @override
  String get merchantReportOrderGone => 'لم يُعثر على الطلب.';

  @override
  String get merchantReportBy => 'من مستخدم آخر';

  @override
  String get merchantOrderProblem => 'مشكلة في الطلب';

  @override
  String get merchantOrderProblemHint => 'أو أبلغ العمليات بسبب سريع:';

  @override
  String merchantReportSent(String number, String within) {
    return 'استلمنا بلاغك T-$number. سنرد عليك خلال $within.';
  }

  @override
  String merchantReportTitle(String number, String type) {
    return 'T-$number · $type';
  }

  @override
  String merchantReportOrderLine(String number) {
    return 'الطلب #$number';
  }

  @override
  String merchantReportReply(String message) {
    return 'الرد: $message';
  }

  @override
  String merchantWhatsappOrderMessage(String number) {
    return 'بخصوص الطلب #$number';
  }

  @override
  String get merchantReportByOperations => 'من العمليات';

  @override
  String get captainSupport => 'الدعم';

  @override
  String get captainReportProblem => 'إبلاغ عن مشكلة';

  @override
  String get captainMyReports => 'بلاغاتي';

  @override
  String get captainMyReportsEmpty => 'لا بلاغات بعد.';

  @override
  String get captainReportsFailed => 'تعذّر تحميل البلاغات.';

  @override
  String get captainReportsRetry => 'إعادة المحاولة';

  @override
  String get captainReportType => 'نوع المشكلة';

  @override
  String get captainReportTypesFailed => 'تعذّر تحميل أنواع البلاغات.';

  @override
  String captainReportAboutOrder(String number) {
    return 'عن الطلب الجاري #$number';
  }

  @override
  String get captainReportNote => 'ملاحظة';

  @override
  String get captainReportSend => 'إرسال البلاغ';

  @override
  String get captainReportFailed => 'لم يُرسل البلاغ، حاول مرة أخرى.';

  @override
  String get captainReportTypeChanged =>
      'تغيّرت أنواع البلاغات، اختر مرة أخرى.';

  @override
  String get captainReportPhotoFailed => 'تعذّر رفع الصورة، حاول مرة أخرى.';

  @override
  String get captainReportOrderGone => 'لم يعد الطلب طلبك.';

  @override
  String captainReportSent(String number, String within) {
    return 'استلمنا بلاغك T-$number. سنرد عليك خلال $within.';
  }

  @override
  String captainReportTitle(String number, String type) {
    return 'T-$number · $type';
  }

  @override
  String captainReportOrderLine(String number) {
    return 'الطلب #$number';
  }

  @override
  String captainReportReply(String message) {
    return 'الرد: $message';
  }

  @override
  String get captainReportByOperations => 'من العمليات';

  @override
  String get captainProblemQuickReason => 'إبلاغ العمليات بسبب سريع';

  @override
  String get captainPickupAmountTitle => 'مشكلة في مبلغ الاستلام';

  @override
  String get captainPickupAmountHint => 'اكتب ما دفعته للمطعم فعلاً بكل عملة.';

  @override
  String captainPickupAmountRecorded(String lines) {
    return 'المسجّل عند الاستلام: $lines';
  }

  @override
  String get captainPickupAmountInvalid => 'اكتب ما دفعته بأرقام صحيحة.';

  @override
  String get captainPickupAmountSame => 'ما كتبته يطابق المسجّل عند الاستلام.';

  @override
  String get captainPickupAmountDisputed =>
      'سبق الإبلاغ عن مبلغ استلام هذا الطلب.';

  @override
  String get captainProblemClosed => 'لم يعد هذا البلاغ متاحاً لهذا الطلب.';

  @override
  String get customerMyAccountTitle => 'حسابي';

  @override
  String get customerAccountProfile => 'بياناتي';

  @override
  String get customerAccountPhone => 'رقم الهاتف';

  @override
  String get customerAccountPhoneHint => 'لتغيير رقمك تواصل مع الدعم';

  @override
  String get customerAccountHelp => 'المساعدة';

  @override
  String get customerJoinUs => 'انضم إلينا';

  @override
  String get customerJoinAsCaptain => 'انضم ككابتن';

  @override
  String get customerAddRestaurant => 'أضف مطعمك';

  @override
  String get customerAddRestaurantMessage => 'أريد إضافة مطعمي إلى FOX DROP';

  @override
  String get customerTermsAndPrivacy => 'الشروط والخصوصية';

  @override
  String get customerAbout => 'عن التطبيق';

  @override
  String customerAppVersion(String version) {
    return 'الإصدار $version';
  }

  @override
  String get customerSignOutEverywhere => 'تسجيل الخروج من كل الأجهزة';

  @override
  String get customerSignOutEverywhereConfirm =>
      'سيُسجَّل خروجك من كل الأجهزة، ومنها هذا الجهاز. لا تتأثر طلباتك الجارية.';

  @override
  String get customerSignOutEverywhereFailed =>
      'تعذّر تسجيل الخروج من كل الأجهزة. حاول مرة أخرى.';

  @override
  String get customerTestMode => 'تجريبي';

  @override
  String get customerDeleteAccount => 'حذف الحساب';

  @override
  String get customerDeleteAccountNoSignIn =>
      'لن تتمكن من تسجيل الدخول إلى هذا الحساب.';

  @override
  String get customerDeleteAccountLoses => 'ستفقد أكوادك ومفضلتك.';

  @override
  String get customerDeleteAccountPrivacy =>
      'تُعامل بياناتك كما تنص سياسة الخصوصية.';

  @override
  String get customerDeleteAccountSendCode => 'إرسال رمز التحقق';

  @override
  String get customerDeleteAccountCodeSent =>
      'أرسلنا رمزاً إلى رقمك على واتساب. أدخله لتأكيد حذف الحساب.';

  @override
  String get customerDeleteAccountConfirm => 'تأكيد حذف الحساب';

  @override
  String get customerDeleteAccountActiveOrder =>
      'لا يمكن حذف الحساب أثناء وجود طلب جارٍ';

  @override
  String get customerDeleteAccountFailed => 'تعذّر حذف الحساب. حاول مرة أخرى.';

  @override
  String get customerRateOrder => 'قيّم طلبك';

  @override
  String get customerRateRestaurant => 'قيّم المطعم';

  @override
  String get customerRateCaptain => 'قيّم الكابتن';

  @override
  String customerRatingStar(int stars) {
    return '$stars من 5';
  }

  @override
  String get customerRatingComment => 'تعليق (اختياري)';

  @override
  String get customerRatingSend => 'إرسال التقييم';

  @override
  String get customerRatingThanks => 'شكراً لتقييمك';

  @override
  String get customerRatingRefused => 'لم يعد بالإمكان إرسال هذا التقييم';

  @override
  String get customerRatingReasonsChanged => 'تغيّرت الأسباب، اخترها من جديد';

  @override
  String customerYourRestaurantRating(int stars) {
    return 'تقييمك للمطعم: $stars من 5';
  }

  @override
  String customerYourCaptainRating(int stars) {
    return 'تقييمك للكابتن: $stars من 5';
  }

  @override
  String get merchantRatings => 'التقييمات';

  @override
  String merchantRatingsAverage(String average) {
    return '$average من 5';
  }

  @override
  String merchantRatingsCount(int count) {
    return 'عدد التقييمات: $count';
  }

  @override
  String get merchantRatingsNone => 'لا تقييم بعد';

  @override
  String merchantRatingsStarsRow(int stars) {
    return '$stars ★';
  }

  @override
  String get merchantRatingsAllStars => 'كل النجوم';

  @override
  String get merchantRatingsPeriodAll => 'الكل';

  @override
  String get merchantRatingsPeriodToday => 'اليوم';

  @override
  String get merchantRatingsPeriodYesterday => 'أمس';

  @override
  String get merchantRatingsPeriodLast7Days => 'آخر 7 أيام';

  @override
  String get merchantRatingsPeriodLast30Days => 'آخر 30 يوماً';

  @override
  String get merchantRatingsEmpty => 'لا تقييمات في هذه الفترة.';

  @override
  String get merchantRatingsMore => 'عرض المزيد';

  @override
  String get merchantRatingsMoreFailed => 'تعذّر التحميل، حاول مرة أخرى';

  @override
  String get merchantRatingsFailed => 'تعذّر تحميل التقييمات.';

  @override
  String get merchantRatingsNotAllowed => 'التقييمات للمالكين فقط.';

  @override
  String get merchantRatingsTerminated =>
      'انتهى حساب مطعمك، والتقييمات لم تعد متاحة.';

  @override
  String merchantRatingStars(int stars) {
    return '$stars من 5';
  }

  @override
  String merchantRatingComment(String comment) {
    return '«$comment»';
  }

  @override
  String get merchantRatingsReasonSeparator => '، ';

  @override
  String get captainRating => 'تقييمي';

  @override
  String captainRatingAverage(String average) {
    return '$average من 5';
  }

  @override
  String captainRatingCount(int count) {
    return 'عدد التقييمات: $count';
  }

  @override
  String get captainRatingNone => 'لا تقييم بعد';

  @override
  String get captainRatingReasons => 'ما اختاره الزبائن';

  @override
  String captainRatingReason(String reason, int count) {
    return '$reason: $count';
  }

  @override
  String get captainRatingPrivate => 'لا تظهر هنا أسماء الزبائن ولا تعليقاتهم.';

  @override
  String get customerSearchTitle => 'البحث';

  @override
  String get customerSearchHint => 'ابحث عن مطعم أو صنف';

  @override
  String get customerSearchRecent => 'عمليات البحث الأخيرة';

  @override
  String get customerSearchClear => 'مسح';

  @override
  String get customerSearchRestaurants => 'المطاعم';

  @override
  String get customerSearchItems => 'الأصناف';

  @override
  String customerSearchNoResults(String query) {
    return 'لا توجد نتائج لـ «$query»';
  }

  @override
  String get customerSearchNothingHere => 'لا توجد نتائج في هذا القسم';

  @override
  String customerSearchItemLine(String restaurant, String price) {
    return '$restaurant · $price';
  }

  @override
  String get customerSuggestOpen => 'لم تجده؟ أخبرنا';

  @override
  String get customerSuggestName => 'اسم المطعم';

  @override
  String get customerSuggestNote => 'ملاحظة (اختياري)';

  @override
  String get customerSuggestSend => 'إرسال';

  @override
  String get customerSuggestThanks => 'شكراً، سنحاول إضافته';

  @override
  String get customerMyAddressesTitle => 'عناويني';

  @override
  String get customerAddAddress => 'إضافة عنوان';

  @override
  String get customerEditAddress => 'تعديل العنوان';

  @override
  String get customerDefaultAddress => 'العنوان الافتراضي';

  @override
  String get customerMakeDefault => 'اجعله الافتراضي';

  @override
  String get customerDeleteAddressConfirm => 'تأكيد حذف العنوان';

  @override
  String get customerNoAddresses => 'لا توجد عناوين محفوظة';

  @override
  String customerAddressLimit(int count) {
    return 'يمكنك حفظ $count عناوين كحد أقصى';
  }

  @override
  String get customerPinOnMap => 'الموقع على الخريطة';

  @override
  String get customerPinRequired => 'حدّد الموقع على الخريطة';

  @override
  String get customerFavouritesTitle => 'المفضلة';

  @override
  String get customerNoFavourites => 'لا توجد مطاعم مفضلة توصل إلى هذا العنوان';

  @override
  String get customerAddFavourite => 'أضف إلى المفضلة';

  @override
  String get customerRemoveFavourite => 'إزالة من المفضلة';

  @override
  String customerAddFavouriteOf(String restaurant) {
    return 'أضف إلى المفضلة: $restaurant';
  }

  @override
  String customerRemoveFavouriteOf(String restaurant) {
    return 'إزالة من المفضلة: $restaurant';
  }

  @override
  String get customerFavouriteAdded => 'أُضيف إلى المفضلة';

  @override
  String get customerFavouriteRemoved => 'أُزيل من المفضلة';

  @override
  String get customerFavouriteFailed => 'تعذّر حفظ المفضلة. حاول مرة أخرى.';

  @override
  String get customerMyOrdersTitle => 'طلباتي';

  @override
  String get customerNoOrders => 'لم تطلب شيئاً بعد';

  @override
  String get customerActiveOrdersTitle => 'الطلبات الجارية';

  @override
  String get customerPastOrdersTitle => 'الطلبات السابقة';

  @override
  String get customerShowMore => 'عرض المزيد';

  @override
  String get customerOrderAgain => 'اطلب مرة أخرى';

  @override
  String get customerRestaurantUnavailable => 'المطعم غير متاح حالياً';

  @override
  String customerCaptainReceived(String amounts) {
    return 'استلم الكابتن: $amounts';
  }

  @override
  String customerChangeGiven(String amounts) {
    return 'أعاد لك: $amounts';
  }

  @override
  String customerCaptainFirstName(String name) {
    return 'الكابتن: $name';
  }

  @override
  String get customerTimelineTitle => 'مراحل الطلب';

  @override
  String get customerTimelinePlaced => 'أُرسل الطلب';

  @override
  String get customerTimelineAccepted => 'قبل المطعم الطلب';

  @override
  String get customerTimelinePickedUp => 'استلم الكابتن الطلب';

  @override
  String get customerTimelineArrived => 'وصل الكابتن إلى الباب';

  @override
  String get customerTimelineDelivered => 'تم التسليم';

  @override
  String get customerTimelineFailed => 'تعذّر التسليم';

  @override
  String get customerTimelineRejected => 'لم يقبل المطعم الطلب';

  @override
  String get customerTimelineCancelled => 'أُلغي الطلب';

  @override
  String get merchantMenu => 'القائمة';

  @override
  String get merchantMenuFailed => 'تعذّر تحميل القائمة.';

  @override
  String get merchantMenuEmpty => 'لا أصناف في القائمة بعد.';

  @override
  String get merchantMenuTerminated =>
      'انتهى حساب مطعمك، والقائمة لم تعد متاحة.';

  @override
  String get merchantMenuAvailable => 'متوفر';

  @override
  String get merchantMenuOffTomorrow => 'متوقف حتى الغد';

  @override
  String get merchantMenuOffUntilBack => 'متوقف حتى أعيده';

  @override
  String get merchantMenuUnavailableToCustomers => 'غير متوفر للزبائن';

  @override
  String get merchantMenuOffFor => 'إيقاف حتى متى؟';

  @override
  String get merchantMenuHidden => 'مخفي عن الزبائن';

  @override
  String get merchantMenuHide => 'إخفاء';

  @override
  String get merchantMenuShow => 'إظهار';

  @override
  String get merchantMenuMoveUp => 'تحريك للأعلى';

  @override
  String get merchantMenuMoveDown => 'تحريك للأسفل';

  @override
  String get merchantMenuWindowAllDay => 'متوفر طوال اليوم';

  @override
  String merchantMenuWindowShown(String from, String to) {
    return 'متوفر من $from إلى $to';
  }

  @override
  String get merchantMenuSetWindow => 'فترة التوفر';

  @override
  String get merchantMenuWindowFrom => 'من';

  @override
  String get merchantMenuWindowTo => 'إلى';

  @override
  String get merchantMenuWindowClear => 'طوال اليوم';

  @override
  String get merchantMenuEditPrice => 'تعديل السعر';

  @override
  String get merchantMenuParityReminder =>
      'تذكير: سعر التطبيق يجب ألا يزيد على سعر المحل';

  @override
  String get merchantMenuPrice => 'السعر';

  @override
  String get merchantMenuPriceDelta => 'فرق السعر';

  @override
  String get merchantMenuInvalidPrice => 'أدخل سعراً صحيحاً';

  @override
  String get merchantMenuCancel => 'إلغاء';

  @override
  String get merchantMenuQuickEdit => 'تعديل سريع';

  @override
  String get merchantMenuSearch => 'بحث بالاسم';

  @override
  String get merchantMenuAllCategories => 'كل التصنيفات';

  @override
  String get merchantMenuNoMatch => 'لا نتائج.';

  @override
  String merchantMenuOptionOf(String item) {
    return 'خيار في $item';
  }

  @override
  String get merchantMenuBulk => 'تعديل جماعي للأسعار';

  @override
  String get merchantMenuBulkPercent => 'نسبة مئوية';

  @override
  String get merchantMenuBulkAmount => 'مبلغ ثابت';

  @override
  String get merchantMenuBulkUp => 'رفع';

  @override
  String get merchantMenuBulkDown => 'تخفيض';

  @override
  String get merchantMenuBulkValue => 'القيمة';

  @override
  String get merchantMenuBulkPreview => 'معاينة قبل وبعد';

  @override
  String get merchantMenuBulkConfirm => 'تأكيد التعديل';

  @override
  String merchantMenuBulkRow(String before, String after) {
    return '$before ← $after';
  }

  @override
  String get merchantMenuBulkReachesZero => 'يصل بالسعر إلى 0';

  @override
  String get merchantMenuBulkRefused =>
      'لا يمكن تطبيق التعديل: بعض الأسعار ستصل إلى 0.';

  @override
  String merchantMenuBulkRounding(String unit) {
    return 'يُقرَّب كل سعر جديد إلى $unit.';
  }

  @override
  String merchantMenuBulkDone(int count) {
    return 'عُدّلت أسعار $count من الأصناف.';
  }

  @override
  String get merchantMenuPriceLog => 'سجل الأسعار';

  @override
  String get merchantMenuPriceLogEmpty => 'لا تغييرات في الأسعار بعد.';

  @override
  String merchantMenuPriceLogChange(String before, String after) {
    return '$before ← $after';
  }

  @override
  String merchantMenuPriceLogBy(String name, String time) {
    return '$name · $time';
  }

  @override
  String get merchantMenuFoxDrop => 'FOX DROP';

  @override
  String get merchantMenuUnknownUser => 'مستخدم سابق';

  @override
  String get merchantMenuCustomerPreview => 'معاينة كما يراها الزبون';

  @override
  String get merchantMenuPreviewTomorrow => 'يتوفر غداً';

  @override
  String merchantMenuPreviewFrom(String time) {
    return 'متوفر من $time';
  }

  @override
  String get merchantMenuPreviewUnavailable => 'غير متوفر حالياً';

  @override
  String get merchantMenuInvalidWindow => 'اختر وقتين مختلفين لفترة التوفر.';

  @override
  String get merchantMenuPendingReview => 'بانتظار المراجعة';

  @override
  String get merchantMenuPendingNew => 'جديد — لا يراه الزبائن قبل الموافقة';

  @override
  String merchantMenuPendingName(String name) {
    return 'الاسم المطلوب: $name';
  }

  @override
  String merchantMenuPendingDescription(String description) {
    return 'الوصف المطلوب: $description';
  }

  @override
  String get merchantMenuPendingNoDescription => 'الوصف المطلوب: بلا وصف';

  @override
  String get merchantMenuPendingPhoto =>
      'صورة جديدة بانتظار المراجعة؛ تبقى الصورة الحالية حتى الموافقة';

  @override
  String merchantMenuPendingChoices(String min, String max) {
    return 'الاختيارات المطلوبة: من $min إلى $max';
  }

  @override
  String merchantMenuPendingItems(String items) {
    return 'الأصناف المطلوبة: $items';
  }

  @override
  String get merchantMenuPendingNoItems => 'الأصناف المطلوبة: لا أصناف';

  @override
  String get merchantMenuWithdraw => 'سحب الطلب';

  @override
  String get merchantMenuRequestGone => 'قُرّر هذا الطلب أو سُحب.';

  @override
  String get merchantMenuPhotoFailed => 'تعذّر رفع الصورة، حاول مرة أخرى.';

  @override
  String get merchantMenuRequestInvalid => 'تحقق من الحقول وحاول مرة أخرى.';

  @override
  String get merchantMenuReviewNote =>
      'تظهر هذه التعديلات للزبائن بعد موافقة FOX DROP.';

  @override
  String get merchantMenuAddCategory => 'إضافة تصنيف';

  @override
  String get merchantMenuAddItem => 'إضافة صنف';

  @override
  String get merchantMenuRename => 'تعديل الاسم';

  @override
  String get merchantMenuEditText => 'تعديل الاسم والوصف';

  @override
  String get merchantMenuChangePhoto => 'تغيير الصورة';

  @override
  String get merchantMenuEditRequest => 'تعديل الطلب';

  @override
  String get merchantMenuName => 'الاسم';

  @override
  String get merchantMenuDescription => 'الوصف (اختياري)';

  @override
  String get merchantMenuChoosePhoto => 'اختيار صورة';

  @override
  String get merchantMenuPhotoChosen => 'تم اختيار صورة';

  @override
  String get merchantMenuPhotoCamera => 'الكاميرا';

  @override
  String get merchantMenuPhotoGallery => 'المعرض';

  @override
  String get merchantMenuSendForReview => 'إرسال للمراجعة';

  @override
  String get merchantMenuGroups => 'مجموعات الخيارات';

  @override
  String get merchantMenuAddGroup => 'إضافة مجموعة خيارات';

  @override
  String get merchantMenuEditGroup => 'تعديل المجموعة';

  @override
  String merchantMenuGroupChoices(String min, String max) {
    return 'من $min إلى $max اختيار';
  }

  @override
  String get merchantMenuMinChoices => 'الحد الأدنى';

  @override
  String get merchantMenuMaxChoices => 'الحد الأقصى';

  @override
  String get merchantMenuGroupItems => 'الأصناف المرتبطة';

  @override
  String get merchantMenuAddOption => 'إضافة خيار';

  @override
  String get merchantMenuOptionName => 'اسم الخيار';

  @override
  String get merchantStaff => 'الموظفون';

  @override
  String get merchantDevices => 'الأجهزة';

  @override
  String get merchantRoleOwner => 'مالك';

  @override
  String get merchantRoleCashier => 'كاشير';

  @override
  String get merchantOwnersNote => 'لإضافة مالك أو إزالته تواصل مع FOX DROP';

  @override
  String merchantStaffDevices(int count) {
    return 'الأجهزة: $count';
  }

  @override
  String merchantLastActive(String date, String time) {
    return 'آخر نشاط: $date $time';
  }

  @override
  String get merchantNeverActive => 'لم يسجّل الدخول بعد';

  @override
  String get merchantAddCashier => 'إضافة كاشير';

  @override
  String get merchantCashierName => 'الاسم';

  @override
  String get merchantAdd => 'إضافة';

  @override
  String get merchantRemove => 'حذف';

  @override
  String merchantRemoveCashierConfirm(String name) {
    return 'حذف $name؟ سيُسجَّل خروجه من كل أجهزته فوراً.';
  }

  @override
  String get merchantPhoneTaken => 'هذا الرقم مسجّل لدى مطعم آخر أو موظف آخر';

  @override
  String get merchantDeviceSignedIn => 'مسجّل الدخول';

  @override
  String get merchantDeviceSignedOut => 'غير مسجّل الدخول';

  @override
  String merchantDeviceUser(String name, String role) {
    return '$name ($role)';
  }

  @override
  String merchantDeviceDetails(String platform, String version) {
    return '$platform · الإصدار $version';
  }

  @override
  String get merchantThisDevice => 'هذا الجهاز';

  @override
  String get merchantRenameDevice => 'إعادة تسمية';

  @override
  String get merchantSignOutDevice => 'تسجيل خروج الجهاز';

  @override
  String merchantSignOutDeviceConfirm(String name) {
    return 'تسجيل خروج «$name»؟ يبقى المستخدم في الموظفين.';
  }

  @override
  String get merchantNoDevices => 'لا أجهزة بعد';

  @override
  String get merchantPlatformAndroid => 'أندرويد';

  @override
  String get merchantPlatformIos => 'iOS';

  @override
  String get merchantPlatformWindows => 'ويندوز';

  @override
  String get captainJoin => 'انضم ككابتن';

  @override
  String get captainApplicationTitle => 'طلب الانضمام';

  @override
  String get captainApplicationStepPersonal => 'البيانات الشخصية';

  @override
  String get captainApplicationStepVehicle => 'المركبة';

  @override
  String get captainApplicationStepDocuments => 'المستندات';

  @override
  String get captainApplicationStepTerms => 'الشروط';

  @override
  String get captainApplicationStepReview => 'المراجعة والإرسال';

  @override
  String get captainApplicationFullName => 'الاسم الثلاثي';

  @override
  String get captainApplicationBirthDate => 'تاريخ الميلاد';

  @override
  String get captainApplicationChooseDate => 'اختر التاريخ';

  @override
  String get captainApplicationNeighbourhood => 'الحي';

  @override
  String get captainApplicationSaveAndContinue => 'حفظ ومتابعة';

  @override
  String get captainApplicationPrevious => 'السابق';

  @override
  String get captainApplicationVehicleMotorbike => 'دراجة نارية';

  @override
  String get captainApplicationVehicleCar => 'سيارة';

  @override
  String get captainApplicationVehicleBicycle => 'دراجة هوائية أو كهربائية';

  @override
  String get captainApplicationVehicleWalking => 'مشياً';

  @override
  String get captainApplicationPlate => 'رقم اللوحة';

  @override
  String get captainApplicationLicensedOnly => 'نقبل المركبات المرخّصة فقط';

  @override
  String get captainDocumentNationalId => 'الهوية';

  @override
  String get captainDocumentPersonalPhoto => 'صورة شخصية';

  @override
  String get captainDocumentCivilRegistry => 'إخراج قيد';

  @override
  String get captainDocumentCriminalRecord => 'لا حكم عليه';

  @override
  String get captainDocumentVehiclePapers => 'أوراق المركبة';

  @override
  String get captainDocumentDrivingLicence => 'شهادة قيادة';

  @override
  String get captainDocumentOptional => 'اختياري';

  @override
  String get captainDocumentPending => 'بانتظار التحقق';

  @override
  String get captainDocumentAccepted => 'مقبول';

  @override
  String captainDocumentRejected(String reason) {
    return 'مرفوض: $reason';
  }

  @override
  String get captainDocumentNotUploaded => 'لم يُرفع بعد';

  @override
  String get captainDocumentUpload => 'رفع';

  @override
  String get captainDocumentUploadAgain => 'رفع نسخة جديدة';

  @override
  String get captainDocumentIdFront => 'الوجه الأمامي';

  @override
  String get captainDocumentIdBack => 'الوجه الخلفي';

  @override
  String get captainDocumentIdNumber => 'الرقم الوطني';

  @override
  String get captainDocumentPhotoHint => 'بخلفية سادة ومن دون نظارات شمسية';

  @override
  String get captainDocumentIssueDate => 'تاريخ الإصدار';

  @override
  String captainDocumentExpiresOn(String date) {
    return 'صالحة حتى $date';
  }

  @override
  String captainDocumentPage(String number) {
    return 'صفحة $number';
  }

  @override
  String get captainDocumentTakePhoto => 'التقاط صورة';

  @override
  String get captainDocumentPickFile => 'اختيار ملف';

  @override
  String get captainDocumentAddPage => 'إضافة صفحة ثانية';

  @override
  String get captainDocumentSave => 'حفظ المستند';

  @override
  String get captainPhotoBlurry => 'الصورة غير واضحة. أعد التصوير.';

  @override
  String get captainPhotoDark =>
      'الصورة مظلمة. أعد التصوير في مكان أكثر إضاءة.';

  @override
  String get captainPhotoUnreadable => 'تعذّرت قراءة الصورة. اختر صورة أخرى.';

  @override
  String get captainApplicationTermsRead => 'قراءة الشروط والموافقة';

  @override
  String get captainApplicationTermsAccepted => 'وافقت على الشروط';

  @override
  String get captainApplicationSubmit => 'إرسال الطلب';

  @override
  String get captainApplicationMissingTitle => 'أكمل قبل الإرسال:';

  @override
  String get captainApplicationStageNew => 'أُرسل طلبك. سنراجعه قريباً.';

  @override
  String get captainApplicationStageUnderReview => 'طلبك قيد المراجعة.';

  @override
  String captainApplicationInterviewAt(String day, String time, String place) {
    return 'موعد المقابلة والتدريب: $day $time في $place';
  }

  @override
  String get captainApplicationStageAwaitingKit =>
      'اجتزت التدريب. استلم العدة ووقّع العقد في المكتب.';

  @override
  String get captainApplicationStageActive => 'مرحباً بك في FOX DROP!';

  @override
  String get captainApplicationStageWaitlist =>
      'لا نحتاج كباتن جدداً حالياً. طلبك محفوظ وسنتواصل معك.';

  @override
  String captainApplicationRejectedBecause(String reason, String date) {
    return 'نعتذر، لم يُقبل طلبك: $reason. يمكنك التقديم مجدداً بعد $date.';
  }

  @override
  String captainApplicationDocumentRequested(String document, String reason) {
    return 'يرجى رفع $document: $reason';
  }

  @override
  String get captainApplicationReapply => 'تقديم طلب جديد';

  @override
  String get captainApplicationReapplyWait => 'لم يحن موعد التقديم من جديد.';

  @override
  String get captainApplicationHistory => 'مراحل الطلب';

  @override
  String get captainApplicationStageNameDraft => 'مسودة';

  @override
  String get captainApplicationStageNameNew => 'جديد';

  @override
  String get captainApplicationStageNameUnderReview => 'قيد المراجعة';

  @override
  String get captainApplicationStageNameInterview => 'مقابلة وتدريب';

  @override
  String get captainApplicationStageNameAwaitingKit => 'بانتظار العدة';

  @override
  String get captainApplicationStageNameActive => 'مفعّل';

  @override
  String get captainApplicationStageNameWaitlist => 'قائمة انتظار';

  @override
  String get captainApplicationStageNameRejected => 'مرفوض';

  @override
  String get captainApplicationInvalidName => 'اكتب اسمك الثلاثي.';

  @override
  String get captainApplicationTooYoung => 'عمرك أقل من الحد الأدنى للتقديم.';

  @override
  String get captainApplicationUnknownZone => 'اختر الحي من القائمة.';

  @override
  String get captainApplicationPlateRequired => 'اكتب رقم اللوحة.';

  @override
  String get captainApplicationIdNumberRequired =>
      'اكتب الرقم الوطني كما في الهوية.';

  @override
  String get captainApplicationTwoSides => 'صوّر وجهَي الهوية.';

  @override
  String get captainApplicationIssueDateRequired => 'اختر تاريخ إصدار الوثيقة.';

  @override
  String get captainApplicationIssueDateFuture => 'تاريخ الإصدار بعد اليوم.';

  @override
  String get captainApplicationDocumentExpired =>
      'انتهت صلاحية الوثيقة. استخرج وثيقة حديثة.';

  @override
  String get captainApplicationSubmitted => 'أُرسل طلبك ولا يمكن تعديله الآن.';

  @override
  String get captainApplicationTooManyUploads =>
      'رفعت صوراً كثيرة. حاول بعد ساعة.';

  @override
  String get captainApplicationFailed => 'تعذّر الحفظ. حاول مرة أخرى.';

  @override
  String captainBlockDocumentExpired(String documents) {
    return 'انتهت صلاحية $documents. ارفع نسخة جديدة من «المستندات» لتعود للعمل.';
  }

  @override
  String get captainProfileDocuments => 'المستندات';

  @override
  String get captainProfileContract => 'العقد والعدة';

  @override
  String get captainDocumentValid => 'ساري';

  @override
  String get captainDocumentExpiring => 'ينتهي قريباً';

  @override
  String get captainDocumentExpired => 'منتهي';

  @override
  String get captainDocumentReplacementPending => 'نسخة جديدة بانتظار التحقق';

  @override
  String captainDocumentExpiringBanner(String document, String date) {
    return 'تنتهي صلاحية $document في $date';
  }

  @override
  String captainDocumentExpiredBanner(String document) {
    return 'انتهت صلاحية $document';
  }

  @override
  String captainContractPhase(String phase) {
    return 'المرحلة: $phase';
  }

  @override
  String get captainContractProbation => 'فترة تجربة';

  @override
  String get captainContractCommitment => 'فترة التزام';

  @override
  String get captainContractOpen => 'مفتوح';

  @override
  String captainContractStart(String date) {
    return 'تاريخ البدء: $date';
  }

  @override
  String captainContractProbationEnd(String date) {
    return 'نهاية فترة التجربة: $date';
  }

  @override
  String captainContractCommitmentEnd(String date) {
    return 'نهاية فترة الالتزام: $date';
  }

  @override
  String get captainContractNone => 'لا يوجد عقد مسجّل.';

  @override
  String get captainEarlyExitTitle => 'الخروج المبكر';

  @override
  String get captainEarlyExitNoPenalty => 'لا توجد غرامة مالية.';

  @override
  String get captainEarlyExitKit => 'يجب إعادة العدة، وإلا يُحتجز التأمين.';

  @override
  String get captainEarlyExitFlag =>
      'يُسجَّل في ملفك «خروج مبكر»، وإعادة التوظيف تحتاج موافقة المالك.';

  @override
  String get captainContractEndViaSupport =>
      'لإنهاء العقد اطلب ذلك عبر «الدعم».';

  @override
  String get captainKitTitle => 'العدة والتأمين';

  @override
  String captainKitLine(String label, String quantity) {
    return '$label × $quantity';
  }

  @override
  String captainKitLineSized(String label, String size, String quantity) {
    return '$label ($size) × $quantity';
  }

  @override
  String get captainKitNone => 'لم تُسلَّم عدة.';

  @override
  String captainDepositLine(String amount, String paid) {
    return 'التأمين: $amount، المدفوع: $paid';
  }

  @override
  String captainDepositInstalment(String amount) {
    return 'القسط الأسبوعي: $amount، يُخصم كل خميس';
  }

  @override
  String get captainDepositRefund =>
      'يُعاد التأمين عند إنهاء العقد إذا أُعيدت العدة سليمة.';

  @override
  String get captainTourTitle => 'مرحباً بك في FOX DROP!';

  @override
  String get captainTourOnline =>
      'اضغط «متصل» لتبدأ استقبال العروض، و«غير متصل» عندما تنتهي.';

  @override
  String get captainTourOffer =>
      'يصلك العرض برنين: اقبله أو ارفضه قبل انتهاء وقته.';

  @override
  String get captainTourOrder =>
      'اتبع خطوات الطلب من المطعم إلى الزبون، وسجّل كل خطوة في وقتها.';

  @override
  String get captainTourCustody =>
      'النقد الذي تحصّله عهدة عليك: سلّمه في المكتب كل يوم.';

  @override
  String get captainTourEarnings => 'أجرك يُجمع في «أرباحي» وتقبضه كل خميس.';

  @override
  String get captainTourNext => 'التالي';

  @override
  String get captainTourSettings =>
      'قبل أن تبدأ: حدّد «أقصى مبلغ أحمله» و«العملات التي أحملها».';

  @override
  String get captainTourDone => 'ابدأ العمل';

  @override
  String captainDepositLeft(String amount) {
    return 'المتبقي من التأمين: $amount';
  }

  @override
  String get captainPerformance => 'أدائي';

  @override
  String captainAcceptanceRate(int rate) {
    return 'نسبة القبول: $rate%';
  }

  @override
  String captainAcceptanceCounts(int accepted, int answered, int window) {
    return 'قبلت $accepted من $answered (آخر $window عرضاً)';
  }

  @override
  String get captainAcceptanceNone => 'لا عروض بعد';

  @override
  String captainAcceptanceWarning(int rate) {
    return 'نسبة قبولك منخفضة ($rate%). حاول قبول العروض المناسبة لك.';
  }

  @override
  String get captainLastOffers => 'آخر العروض';

  @override
  String captainOfferLine(String time, String restaurant, String response) {
    return '$time — $restaurant — $response';
  }

  @override
  String get captainOfferAccepted => 'قُبل';

  @override
  String get captainOfferDeclined => 'رُفض';

  @override
  String captainOnTime(int onTime, int counted) {
    return 'في الوقت: $onTime من $counted';
  }

  @override
  String get captainOnTimeNone => 'لا طلبات مسلّمة بعد';

  @override
  String captainCancellations(int days, int count) {
    return 'إلغاءاتك خلال $days يوماً: $count';
  }

  @override
  String captainOnlineHours(String today, String week) {
    return 'ساعات الاتصال: اليوم $today س، هذا الأسبوع $week س';
  }

  @override
  String get captainViolations => 'المخالفات';

  @override
  String get captainViolationsNone => 'لا مخالفات';

  @override
  String captainViolationLine(String date, String type, String step) {
    return '$date: $type — $step';
  }

  @override
  String get captainStepWarning => 'تنبيه';

  @override
  String get captainStepSuspension1d => 'إيقاف يوم';

  @override
  String get captainStepSuspension7d => 'إيقاف 7 أيام';

  @override
  String get captainStepTermination => 'إنهاء التعاقد';

  @override
  String captainViolationOrder(String number) {
    return 'الطلب #$number';
  }

  @override
  String captainViolationSuspendedUntil(String time) {
    return 'موقوف حتى $time';
  }

  @override
  String get captainAppeal => 'اعتراض';

  @override
  String get captainAppealOpen => 'اعتراضك قيد المراجعة';

  @override
  String get captainAppealAccepted => 'قُبل اعتراضك وأُلغيت المخالفة';

  @override
  String get captainAppealRejected => 'رُفض اعتراضك';

  @override
  String get captainAppealText => 'اشرح سبب اعتراضك';

  @override
  String get captainAppealSend => 'إرسال الاعتراض';

  @override
  String captainAppealSent(String number) {
    return 'استلمنا اعتراضك T-$number. تابعه في «الدعم».';
  }

  @override
  String get captainAppealAlready => 'سبق أن اعترضت على هذه المخالفة.';

  @override
  String get captainMyProfile => 'ملفي';

  @override
  String get captainProfileData => 'بياناتي';

  @override
  String captainProfileId(String id) {
    return 'رقم الهوية في FOX DROP: $id';
  }

  @override
  String captainProfileName(String name) {
    return 'الاسم: $name';
  }

  @override
  String get captainProfilePhone => 'الهاتف';

  @override
  String captainProfileNeighbourhood(String name) {
    return 'الحي: $name';
  }

  @override
  String captainProfileVehicle(String vehicle) {
    return 'المركبة: $vehicle';
  }

  @override
  String captainProfilePlate(String plate) {
    return 'رقم اللوحة: $plate';
  }

  @override
  String get captainProfileChangeViaSupport =>
      'لتعديل الهاتف أو المركبة أو الحي اطلب ذلك عبر «الدعم».';

  @override
  String get captainProfileRequestChange => 'طلب تعديل';

  @override
  String get captainPayTable => 'جدول الأجور';

  @override
  String get captainPayTableNone => 'لم يُحدَّد جدول الأجور بعد.';

  @override
  String captainPayTableBase(String amount, String distance) {
    return 'الأجر الأساسي: $amount يشمل أول $distance';
  }

  @override
  String captainPayTablePerKm(String amount) {
    return 'لكل كم إضافي: $amount';
  }

  @override
  String captainPayTableWaiting(String amount, String duration) {
    return 'الانتظار: $amount لكل دقيقة بعد $duration';
  }

  @override
  String captainPayTableMinimum(String amount) {
    return 'الحد الأدنى للأجر: $amount';
  }

  @override
  String captainPayTableAnnounced(String date, String time) {
    return 'الجدول الجديد من $date $time';
  }

  @override
  String get captainPayCalculator => 'احسب أجري';

  @override
  String get captainPayDistanceField => 'المسافة (كم)';

  @override
  String get captainPayWaitedField => 'دقائق الانتظار بعد موعد جاهزية الطلب';

  @override
  String get captainPayCalculate => 'احسب';

  @override
  String get captainPayInvalidDistance =>
      'اكتب المسافة بالكيلومتر، حتى 100 كم.';

  @override
  String get captainPayInvalidWaited => 'اكتب الدقائق رقماً صحيحاً حتى 1440.';

  @override
  String captainPayTotal(String amount) {
    return 'المجموع: $amount';
  }

  @override
  String captainPayByAnnounced(String date, String time) {
    return 'بالجدول الجديد من $date $time:';
  }

  @override
  String get captainPayCalculateFailed => 'تعذّر الحساب، حاول مجدداً.';

  @override
  String get merchantHistory => 'السجل';

  @override
  String get merchantHistoryFailed => 'تعذّر تحميل السجل.';

  @override
  String get merchantHistoryEmpty => 'لا طلبات في هذه الفترة.';

  @override
  String get merchantHistoryMore => 'عرض المزيد';

  @override
  String get merchantHistoryMoreFailed => 'تعذّر التحميل، حاول مرة أخرى';

  @override
  String get merchantHistoryCashierWindow => 'اليوم وآخر 7 أيام';

  @override
  String get merchantHistoryPresetToday => 'اليوم';

  @override
  String get merchantHistoryPreset30 => 'آخر 30 يوماً';

  @override
  String get merchantHistoryPresetCustom => 'فترة أخرى';

  @override
  String get merchantHistoryAllStatuses => 'كل الحالات';

  @override
  String get merchantHistoryNumber => 'رقم الطلب';

  @override
  String get merchantHistorySearch => 'بحث';

  @override
  String get merchantHistoryStatusPlaced => 'جديد';

  @override
  String get merchantHistoryStatusAccepted => 'قيد التحضير';

  @override
  String get merchantHistoryStatusReady => 'جاهز';

  @override
  String get merchantHistoryStatusPickedUp => 'مع الكابتن';

  @override
  String get merchantHistoryStatusArrived => 'عند الزبون';

  @override
  String get merchantHistoryStatusDelivered => 'تم التسليم';

  @override
  String get merchantHistoryStatusFailed => 'لم يُسلَّم';

  @override
  String get merchantHistoryStatusRejected => 'مرفوض';

  @override
  String get merchantHistoryStatusCancelled => 'ملغى';

  @override
  String get merchantHistoryTimeline => 'مراحل الطلب';

  @override
  String get merchantTimelinePlaced => 'وصل الطلب';

  @override
  String get merchantTimelineAccepted => 'قُبل الطلب';

  @override
  String get merchantTimelinePickedUp => 'استلم الكابتن الطلب';

  @override
  String get merchantTimelineArrived => 'وصل الكابتن إلى الزبون';

  @override
  String get merchantTimelineDelivered => 'تم التسليم';

  @override
  String get merchantTimelineFailed => 'لم يُسلَّم';

  @override
  String get merchantTimelineRejected => 'رُفض الطلب';

  @override
  String get merchantTimelineCancelled => 'أُلغي الطلب';

  @override
  String get merchantHistoryOrderFailed => 'تعذّر تحميل الطلب.';

  @override
  String get merchantHistoryOrderMissing => 'لم يُعثر على هذا الطلب.';

  @override
  String get captainHistory => 'السجل';

  @override
  String get captainHistoryFailed => 'تعذّر تحميل السجل.';

  @override
  String get captainHistoryEmpty => 'لا طلبات في هذه الفترة.';

  @override
  String get captainHistoryMore => 'عرض المزيد';

  @override
  String get captainHistoryMoreFailed => 'تعذّر التحميل، حاول مرة أخرى';

  @override
  String get captainHistoryAll => 'كل الطلبات';

  @override
  String get captainHistoryPickRange => 'اختر فترة';

  @override
  String get captainHistoryHandedOver => 'سلّمته لكابتن آخر';

  @override
  String get captainHistoryNoPay => 'بلا أجر';

  @override
  String get captainHistoryStatusDelivered => 'تم التسليم';

  @override
  String get captainHistoryStatusFailed => 'لم يُسلَّم';

  @override
  String get captainHistoryStatusCancelled => 'أُلغي';

  @override
  String get captainHistoryStepAssigned => 'أُسند إليك';

  @override
  String get captainHistoryStepReceivedHandover => 'استلمته من كابتن آخر';

  @override
  String get captainHistoryStepArrivedAtRestaurant => 'وصلت إلى المطعم';

  @override
  String get captainHistoryStepPickedUp => 'استلمت الطلب';

  @override
  String get captainHistoryStepHandedOver => 'سلّمته لكابتن آخر';

  @override
  String get captainHistoryStepArrivedAtCustomer => 'وصلت إلى الزبون';

  @override
  String get captainHistoryStepDelivered => 'سلّمت الطلب';

  @override
  String get captainHistoryStepFailed => 'لم يُسلَّم';

  @override
  String get captainHistoryStepCancelled => 'أُلغي الطلب';

  @override
  String get captainHistorySteps => 'خطواتك';

  @override
  String merchantHistoryItemCount(int count) {
    return '$count أصناف';
  }

  @override
  String merchantHistoryOwnerLine(String commission, String net) {
    return 'العمولة $commission · الصافي $net';
  }

  @override
  String merchantHistoryRange(String from, String to) {
    return 'من $from إلى $to';
  }

  @override
  String merchantHistoryCaptain(String name) {
    return 'الكابتن: $name';
  }

  @override
  String captainHistoryRange(String from, String to) {
    return 'من $from إلى $to';
  }

  @override
  String captainHistoryPay(String amount) {
    return 'أجرك: $amount';
  }

  @override
  String captainHistoryPaidToRestaurant(String amount) {
    return 'دفعت للمطعم: $amount';
  }

  @override
  String captainHistoryCollected(String amount) {
    return 'قبضت من الزبون: $amount';
  }

  @override
  String captainHistoryChange(String amount) {
    return 'أعدت الباقي: $amount';
  }

  @override
  String captainHistoryRestaurant(String restaurant, String neighbourhood) {
    return '$restaurant · $neighbourhood';
  }

  @override
  String get merchantReports => 'التقارير';

  @override
  String get merchantReportsNotAllowed => 'التقارير للمالكين فقط.';

  @override
  String get merchantReportsTerminated =>
      'انتهى حساب مطعمك، والتقارير لم تعد متاحة.';

  @override
  String get merchantReportsCompared =>
      '↑ ↓ مقارنة بالفترة السابقة بالطول نفسه. الطلبات التجريبية مستبعدة.';

  @override
  String merchantReportsChangeUp(String percent) {
    return '↑ $percent%';
  }

  @override
  String merchantReportsChangeDown(String percent) {
    return '↓ $percent%';
  }

  @override
  String get merchantReportsChangeNew => '↑';

  @override
  String get merchantReportsChangeSame => '=';

  @override
  String merchantReportsPrevious(String value) {
    return 'السابق: $value';
  }

  @override
  String get merchantReportsNoValue => '—';

  @override
  String merchantReportsMinutes(String value) {
    return '$value د';
  }

  @override
  String merchantReportsPercent(String value) {
    return '$value%';
  }

  @override
  String merchantReportsRating(String average, int count) {
    return '$average من 5 ($count)';
  }

  @override
  String merchantReportsInfo(String metric) {
    return 'ما معنى «$metric»؟';
  }

  @override
  String get merchantReportsInfoClose => 'حسناً';

  @override
  String get merchantReportsMetricReceived => 'الطلبات المستلمة';

  @override
  String get merchantReportsInfoReceived =>
      'الطلبات التي وصلت إلى مطعمك في الفترة.';

  @override
  String get merchantReportsMetricAcceptedByYou => 'قبلتموها';

  @override
  String get merchantReportsInfoAcceptedByYou =>
      'الطلبات التي قبلها أحد مستخدمي المطعم.';

  @override
  String get merchantReportsMetricAcceptedByOperations => 'قبلتها العمليات';

  @override
  String get merchantReportsInfoAcceptedByOperations =>
      'الطلبات التي قبلتها العمليات نيابة عنكم.';

  @override
  String get merchantReportsMetricRejected => 'المرفوضة';

  @override
  String get merchantReportsInfoRejected =>
      'الطلبات المرفوضة منكم أو من العمليات، وأسبابها أدناه.';

  @override
  String get merchantReportsMetricUnanswered => 'بلا رد';

  @override
  String get merchantReportsInfoUnanswered =>
      'الطلبات التي أُلغيت تلقائياً لأن أحداً لم يرد عليها.';

  @override
  String get merchantReportsMetricAcceptance => 'نسبة القبول';

  @override
  String get merchantReportsInfoAcceptance =>
      'ما قبلتموه ÷ (الطلبات المستلمة − ما ألغاه الزبون قبل أي رد).';

  @override
  String get merchantReportsMetricDelivered => 'المسلّمة';

  @override
  String get merchantReportsInfoDelivered => 'الطلبات التي وصلت إلى الزبون.';

  @override
  String get merchantReportsMetricSales => 'المبيعات';

  @override
  String get merchantReportsInfoSales =>
      'قيمة أصناف الطلبات المسلّمة بعد أي تعديل.';

  @override
  String get merchantReportsMetricAverageOrder => 'متوسط الطلب';

  @override
  String get merchantReportsInfoAverageOrder => 'المبيعات ÷ الطلبات المسلّمة.';

  @override
  String get merchantReportsMetricCommission => 'العمولة';

  @override
  String get merchantReportsInfoCommission =>
      'العمولة المقيّدة على حسابكم في الفترة.';

  @override
  String get merchantReportsMetricDiscounts => 'خصومات على حسابكم';

  @override
  String get merchantReportsInfoDiscounts =>
      'حصتكم من الخصومات المقيّدة على حسابكم في الفترة.';

  @override
  String get merchantReportsMetricNet => 'الصافي';

  @override
  String get merchantReportsInfoNet =>
      'المبيعات ناقص العمولة وحصتكم من الخصومات.';

  @override
  String get merchantReportsMetricAcceptTime => 'متوسط وقت القبول';

  @override
  String get merchantReportsInfoAcceptTime =>
      'من وصول الطلب حتى قبوله، لمستخدمي المطعم فقط.';

  @override
  String get merchantReportsMetricPrepTime => 'متوسط التحضير الفعلي';

  @override
  String get merchantReportsInfoPrepTime =>
      'من القبول حتى «الطلب جاهز»، أو حتى الاستلام إن لم يُضغط «جاهز»، مقارنة بمتوسط الوقت المختار.';

  @override
  String get merchantReportsMetricChosenTime => 'متوسط الوقت المختار';

  @override
  String get merchantReportsInfoChosenTime =>
      'وقت التحضير الذي اخترتموه عند القبول، بعد أي تعديل.';

  @override
  String get merchantReportsMetricLate => 'نسبة التأخير';

  @override
  String get merchantReportsInfoLate =>
      'الطلبات الجاهزة (أو المستلمة دون ضغط «جاهز») بعد وقت التحضير المختار ÷ المقبولة.';

  @override
  String get merchantReportsMetricReadyNotPressed => 'لم يُضغط «جاهز»';

  @override
  String get merchantReportsInfoReadyNotPressed =>
      'طلبات استلمها الكابتن دون ضغط «الطلب جاهز».';

  @override
  String get merchantReportsMetricCaptainWait => 'متوسط انتظار الكابتن';

  @override
  String get merchantReportsInfoCaptainWait =>
      'من وصول الكابتن إلى المطعم حتى الاستلام.';

  @override
  String get merchantReportsMetricRating => 'التقييم';

  @override
  String get merchantReportsInfoRating =>
      'متوسط النجوم وعدد التقييمات في الفترة.';

  @override
  String get merchantReportsRejections => 'الرفض حسب السبب';

  @override
  String merchantReportsRejectionRow(String reason, int count) {
    return '$reason: $count';
  }

  @override
  String merchantReportsRejectionByOperations(String reason, int count) {
    return '$reason (العمليات): $count';
  }

  @override
  String get merchantReportsTopByQuantity => 'الأكثر طلباً بالكمية';

  @override
  String get merchantReportsTopBySales => 'الأكثر مبيعاً بالقيمة';

  @override
  String merchantReportsItemRow(String name, int quantity, String sales) {
    return '$name: $quantity — $sales';
  }

  @override
  String get merchantReportsHours => 'الطلبات المسلّمة حسب الساعة';

  @override
  String merchantReportsHourRow(String hour, int count) {
    return '$hour:00 — $count';
  }

  @override
  String get merchantReportsPauses => 'الإيقاف ووضع الانشغال';

  @override
  String merchantReportsPauseRestaurant(int minutes) {
    return 'إيقافكم: $minutes د';
  }

  @override
  String merchantReportsPauseOps(int minutes) {
    return 'إيقاف العمليات: $minutes د';
  }

  @override
  String merchantReportsPauseAuto(int minutes) {
    return 'إيقاف تلقائي: $minutes د';
  }

  @override
  String get merchantReportsBusyNotYet =>
      'دقائق وضع الانشغال أو بلوغ الحد: غير متاحة بعد';

  @override
  String get merchantReportsEmpty => 'لا شيء في هذه الفترة.';

  @override
  String get merchantReportsOpenSummary => 'الملخص اليومي';

  @override
  String merchantReportsSummaryTitle(String date) {
    return 'ملخص يوم $date';
  }

  @override
  String get merchantReportsSummaryPickDay => 'اختيار يوم آخر';

  @override
  String get merchantReportsSummaryCompared => 'مقارنة باليوم السابق';

  @override
  String get merchantReportsShare => 'مشاركة كصورة';

  @override
  String get merchantReportsShareFailed =>
      'تعذّرت مشاركة الصورة، حاول مرة أخرى';

  @override
  String get merchantRingOnThisDevice => 'الرنين على هذا الجهاز';

  @override
  String get merchantRingOnThisDeviceExplain =>
      'عند إيقافه تظهر الطلبات الجديدة على هذا الجهاز بإشعار صامت. أجهزة الاستقبال الأخرى ترن كالمعتاد.';

  @override
  String get merchantCashierAlwaysRings => 'جهاز الكاشير يرن دائماً.';

  @override
  String get merchantDeviceCheck => 'فحص الجهاز';

  @override
  String get merchantDeviceCheckBanner =>
      'هذا الجهاز قد لا يرن عند وصول طلب — أكمل فحص الجهاز';

  @override
  String get merchantDeviceCheckIntro =>
      'يتأكد هذا الفحص أن الجهاز يرن عند وصول طلب حتى والشاشة مطفأة. أكمل كل خطوة حتى تظهر «تم».';

  @override
  String get merchantCheckNotifications => 'الإشعارات مسموحة';

  @override
  String get merchantCheckNotificationsHow =>
      'افتح الإعدادات واسمح بإشعارات التطبيق.';

  @override
  String get merchantCheckBattery => 'توفير البطارية متوقف للتطبيق';

  @override
  String get merchantCheckBatteryHow =>
      'اختر «السماح» أو «غير مقيّد» حتى لا يوقف الهاتف التطبيق والشاشة مطفأة.';

  @override
  String get merchantCheckAutostart => 'التشغيل التلقائي مسموح';

  @override
  String get merchantCheckAutostartHow =>
      'افتح صفحة التشغيل التلقائي في هاتفك وفعّله لتطبيق المطعم، ثم اضغط «فعّلته».';

  @override
  String get merchantCheckAutostartDone => 'فعّلته';

  @override
  String get merchantCheckFullScreen => 'إشعارات ملء الشاشة مسموحة';

  @override
  String get merchantCheckFullScreenHow =>
      'اسمح للتطبيق بعرض الإشعارات بملء الشاشة، ليظهر الطلب الجديد فوق شاشة القفل.';

  @override
  String get merchantCheckAlarm =>
      'صوت المنبّه 70% على الأقل ووضع «عدم الإزعاج» لا يمنعه';

  @override
  String get merchantCheckAlarmHow =>
      'ارفع صوت المنبّه، واسمح بالمنبّهات في وضع «عدم الإزعاج» أو أوقفه.';

  @override
  String merchantCheckAlarmVolume(int percent) {
    return 'صوت المنبّه الآن $percent%';
  }

  @override
  String get merchantCheckDoNotDisturb =>
      'وضع «عدم الإزعاج» يمنع المنبّهات الآن.';

  @override
  String get merchantCheckTestRing => 'رنين تجريبي';

  @override
  String get merchantCheckTestRingHow =>
      'شغّل الرنين، ثم اضغط «سمعت الصوت» إن سمعته.';

  @override
  String get merchantCheckTestRingPlay => 'تشغيل رنين تجريبي';

  @override
  String get merchantCheckTestRingHeard => 'سمعت الصوت';

  @override
  String get merchantCheckTestRingNotHeard => 'لم أسمع';

  @override
  String get merchantCheckConnection => 'الاتصال بالخادم';

  @override
  String merchantCheckConnectionDelay(int ms) {
    return 'متصل — التأخر $ms ملي ثانية';
  }

  @override
  String get merchantCheckConnectionFailed => 'تعذّر الاتصال بالخادم';

  @override
  String get merchantCheckDone => 'تم';

  @override
  String get merchantCheckNotDone => 'لم يكتمل';

  @override
  String get merchantCheckOpenSettings => 'فتح الإعدادات';

  @override
  String get merchantCheckSave => 'حفظ نتيجة الفحص';

  @override
  String get merchantCheckSaved => 'حُفظت نتيجة الفحص.';

  @override
  String get merchantCheckSaveFailed => 'تعذّر حفظ النتيجة، حاول مرة أخرى';

  @override
  String get merchantCheckPassedAll => 'اجتاز هذا الجهاز الفحص.';

  @override
  String get merchantCheckNotPassed =>
      'لم يجتز هذا الجهاز الفحص بعد: أكمل الخطوات الناقصة.';

  @override
  String merchantCheckLast(String time) {
    return 'آخر فحص: $time';
  }

  @override
  String get merchantCheckNone => 'لم يُفحص هذا الجهاز بعد.';

  @override
  String get merchantDeviceRinging => 'يرن';

  @override
  String get merchantDeviceSilent => 'صامت';

  @override
  String get merchantDeviceConnected => 'متصل الآن';

  @override
  String get merchantDeviceNotConnected => 'غير متصل';

  @override
  String get merchantDeviceCheckOk => 'اجتاز فحص الجهاز';

  @override
  String get merchantDeviceCheckNotOk => 'لم يجتز فحص الجهاز';

  @override
  String get merchantNoReceivingDevice =>
      'لا يوجد جهاز يستقبل الطلبات في مطعمك الآن';

  @override
  String get merchantDeviceNotChecked => 'لم يُفحص بعد';

  @override
  String get merchantCheckReadFailed =>
      'تعذّرت قراءة إعدادات الجهاز، اضغط لإعادة المحاولة';

  @override
  String get merchantPairThisPc => 'ربط هذا الكمبيوتر';

  @override
  String get merchantPairThisPcIntro =>
      'قبل تسجيل الدخول على هذا الكمبيوتر، اطلب من مالك المطعم رمز الربط من تطبيق المطعم: الإعدادات ← الأجهزة ← ربط كمبيوتر بويندوز.';

  @override
  String get merchantPairingCode => 'رمز الربط';

  @override
  String get merchantPair => 'ربط';

  @override
  String get merchantPairingInvalid =>
      'الرمز غير صحيح أو انتهت صلاحيته. اطلب رمزاً جديداً من المالك.';

  @override
  String get merchantPairingTooMany => 'محاولات كثيرة. حاول مرة أخرى بعد ساعة.';

  @override
  String get merchantPairingTerminated => 'انتهى حساب هذا المطعم.';

  @override
  String get merchantPairingFailed =>
      'تعذّر الربط. تحقق من الاتصال وحاول مرة أخرى.';

  @override
  String get merchantPairWindows => 'ربط كمبيوتر بويندوز';

  @override
  String get merchantPairWindowsHow =>
      'اكتب هذا الرمز في تطبيق FOX DROP على الكمبيوتر خلال 10 دقائق. يُستخدم مرة واحدة.';

  @override
  String get merchantPairWindowsFailed =>
      'تعذّر إنشاء رمز الربط، حاول مرة أخرى.';

  @override
  String get merchantTrayTooltip => 'FOX DROP يستقبل طلباتك';

  @override
  String get merchantTrayOpen => 'فتح التطبيق';

  @override
  String get merchantTrayQuit => 'إغلاق التطبيق';

  @override
  String get merchantQuitConfirm =>
      'إغلاق التطبيق يوقف استقبال الطلبات على هذا الجهاز. هل أنت متأكد؟';

  @override
  String get merchantCheckWindowsNotifications => 'إشعارات ويندوز مسموحة';

  @override
  String get merchantCheckWindowsNotificationsHow =>
      'شغّل الإشعارات لتطبيق المطعم من إعدادات ويندوز.';

  @override
  String get merchantCheckStartup => 'التشغيل مع ويندوز';

  @override
  String get merchantCheckStartupHow =>
      'يبدأ التطبيق مع تشغيل الكمبيوتر، فلا تفوتك الطلبات بعد إعادة التشغيل.';

  @override
  String get merchantCheckStartupTurnOn => 'تفعيل التشغيل مع ويندوز';

  @override
  String get merchantCheckOutput => 'صوت الكمبيوتر غير مكتوم';

  @override
  String get merchantCheckOutputHow =>
      'ألغِ كتم الصوت وارفعه، وتأكد من توصيل السماعات.';

  @override
  String merchantCheckOutputVolume(int percent) {
    return 'مستوى الصوت الآن $percent%';
  }

  @override
  String get merchantCheckSleep => 'الكمبيوتر لا ينام أثناء ساعات العمل';

  @override
  String get merchantCheckSleepHow =>
      'اجعل «السكون» عند التوصيل بالكهرباء «أبداً»، فالكمبيوتر النائم لا يرن.';

  @override
  String merchantCheckSleepAfter(int minutes) {
    return 'ينام الكمبيوتر الآن بعد $minutes د دون استخدام.';
  }

  @override
  String get merchantPairingOtherRestaurant =>
      'هذا الكمبيوتر مربوط بمطعم آخر. تواصل مع FOX DROP.';
}
