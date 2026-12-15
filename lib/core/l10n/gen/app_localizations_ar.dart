// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'متجري';

  @override
  String get authConfirmationRequired =>
      'تم إنشاء الحساب. اكتب الرمز المكوّن من 6 أرقام اللي بعتناه لإيميلك.';

  @override
  String get authAccountReady => 'تم إنشاء الحساب. سجّل دخولك عشان تكمّل.';

  @override
  String get authEmailVerified => 'تم تأكيد إيميلك. سجّل دخولك عشان تكمّل.';

  @override
  String get authOtpCode => 'رمز التأكيد';

  @override
  String get authOtpCodeHint => '6 أرقام';

  @override
  String get authOtpInvalidLength => 'اكتب الرمز المكوّن من 6 أرقام.';

  @override
  String get authOtpResend => 'ابعت الرمز تاني';

  @override
  String authOtpResendIn(int seconds) {
    return 'تقدر تبعته تاني بعد $seconds ثانية';
  }

  @override
  String get authOtpResent => 'رمز جديد في الطريق لإيميلك.';

  @override
  String authOtpSubtitle(String email) {
    return 'بعتنا رمز مكوّن من 6 أرقام إلى $email. اكتبه هنا عشان تأكد حسابك.';
  }

  @override
  String get authOtpTitle => 'راجع إيميلك';

  @override
  String get authOtpVerify => 'تأكيد الإيميل';

  @override
  String get authForgotSubtitle =>
      'اكتب إيميل حسابك وهنبعتلك رمز من 6 أرقام تعيّن بيه كلمة سر جديدة.';

  @override
  String get authForgotTitle => 'نسيت كلمة السر';

  @override
  String get authLoginSubtitle => 'سجّل دخولك عشان تشوف مفضلاتك وسلتك وطلباتك.';

  @override
  String get authLoginTitle => 'أهلاً بعودتك';

  @override
  String get authPasswordUpdated =>
      'تم تحديث كلمة السر. سجّل دخولك بكلمة السر الجديدة.';

  @override
  String get authRegisterSubtitle =>
      'اعمل حساب عشان تحفظ مفضلاتك وسلتك وطلباتك.';

  @override
  String get authRegisterTitle => 'إنشاء حساب';

  @override
  String get authResetEmailSent =>
      'لو الإيميل ده ليه حساب، رمز الاستعادة المكوّن من 6 أرقام في الطريق. راجع بريدك.';

  @override
  String authResetSubtitle(String email) {
    return 'اكتب الرمز المكوّن من 6 أرقام اللي اتبعت لـ$email واختار كلمة سر جديدة.';
  }

  @override
  String get authResetTitle => 'تعيين كلمة سر جديدة';

  @override
  String get back => 'رجوع';

  @override
  String get backToHome => 'العودة للرئيسية';

  @override
  String get backToSignIn => 'العودة لتسجيل الدخول';

  @override
  String get cancel => 'إلغاء';

  @override
  String get cartAddToCart => 'ضيف للسلة';

  @override
  String get cartAdded => 'اتضاف للسلة';

  @override
  String get cartBrowseProducts => 'تصفح المنتجات';

  @override
  String get cartCheckout => 'إتمام الشراء';

  @override
  String get cartDiscount => 'الخصم';

  @override
  String get cartEmptyBody => 'ضيف منتجات من المتجر وهتستناك هنا.';

  @override
  String get cartEmptyTitle => 'سلتك فاضية';

  @override
  String cartItemsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منتج',
      many: '$count منتجًا',
      few: '$count منتجات',
      two: 'منتجان',
      one: 'منتج واحد',
      zero: 'لا منتجات',
    );
    return '$_temp0';
  }

  @override
  String get cartLoadErrorTitle => 'مقدرناش نحمل السلة';

  @override
  String get cartLoading => 'جاري تحميل السلة';

  @override
  String get cartPromoApply => 'تطبيق';

  @override
  String get cartPromoHint => 'مثال: WELCOME10';

  @override
  String get cartPromoInvalid => 'الكود ده مش صالح للسلة دي.';

  @override
  String get cartPromoLabel => 'كود الخصم';

  @override
  String get cartPromoRemove => 'إزالة الكود';

  @override
  String get cartQuantityDecrease => 'قلل الكمية';

  @override
  String get cartQuantityIncrease => 'زود الكمية';

  @override
  String get cartRemove => 'إزالة';

  @override
  String get cartRemoved => 'اتشال من السلة';

  @override
  String get cartSubtotal => 'المجموع الفرعي';

  @override
  String get cartTitle => 'السلة';

  @override
  String get cartTotal => 'الإجمالي';

  @override
  String get cartUndo => 'تراجع';

  @override
  String get cartViewCart => 'عرض السلة';

  @override
  String get catalogAllCategories => 'الكل';

  @override
  String get catalogClearFilters => 'مسح الفلاتر';

  @override
  String get catalogClearSearch => 'مسح البحث';

  @override
  String get catalogEmptyBody => 'جرّب كلمة بحث تانية أو قلّل الفلاتر.';

  @override
  String get catalogEmptyTitle => 'مفيش نتائج مطابقة';

  @override
  String get catalogFilterPrice => 'نطاق السعر';

  @override
  String get catalogFilters => 'الفلاتر';

  @override
  String get catalogInStockOnly => 'المتوفر فقط';

  @override
  String get catalogLoadErrorTitle => 'مقدرناش نحمّل المنتجات';

  @override
  String get catalogLoading => 'جاري تحميل المنتجات';

  @override
  String get catalogLoadingMore => 'جاري تحميل منتجات أكتر';

  @override
  String get catalogMinRating => 'التقييم';

  @override
  String get catalogPriceAny => 'أي سعر';

  @override
  String catalogPriceOver(String amount) {
    return 'أكثر من $amount';
  }

  @override
  String catalogPriceRange(String min, String max) {
    return '$min – $max';
  }

  @override
  String catalogPriceUpTo(String amount) {
    return 'حتى $amount';
  }

  @override
  String catalogRatingAndUp(String rating) {
    return '$rating فأعلى';
  }

  @override
  String get catalogRatingAny => 'أي تقييم';

  @override
  String catalogResultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منتج',
      many: '$count منتجًا',
      few: '$count منتجات',
      two: 'منتجان',
      one: 'منتج واحد',
      zero: 'لا منتجات',
    );
    return '$_temp0';
  }

  @override
  String get catalogShowResults => 'عرض النتائج';

  @override
  String get catalogSort => 'ترتيب';

  @override
  String get catalogSortNewest => 'الأحدث';

  @override
  String get catalogSortPriceHigh => 'السعر: من الأعلى';

  @override
  String get catalogSortPriceLow => 'السعر: من الأقل';

  @override
  String get catalogSortTopRated => 'الأعلى تقييمًا';

  @override
  String get catalogTitle => 'المنتجات';

  @override
  String get checkoutAddressTitle => 'عنوان التوصيل';

  @override
  String get checkoutApartment => 'شقة';

  @override
  String get checkoutBuilding => 'عمارة';

  @override
  String get checkoutCashOnDelivery => 'الدفع عند الاستلام';

  @override
  String get checkoutCashOnDeliveryBody => 'ادفع كاش لما طلبك يوصلك.';

  @override
  String get checkoutCity => 'المدينة / المنطقة';

  @override
  String get checkoutCityHint => 'مثال: مدينة نصر';

  @override
  String get checkoutContinueShopping => 'كمّل تسوق';

  @override
  String checkoutDeliveryDays(int min, int max) {
    return 'التوصيل خلال $min–$max أيام';
  }

  @override
  String get checkoutEmptyBody =>
      'ضيف منتجات لسلتك الأول، وبعدين ارجع كمّل الشراء.';

  @override
  String get checkoutEmptyTitle => 'مفيش حاجة تطلبها';

  @override
  String get checkoutFloor => 'الدور';

  @override
  String get checkoutGovernorate => 'المحافظة';

  @override
  String get checkoutItemsTitle => 'منتجاتك';

  @override
  String get checkoutLoadErrorTitle => 'مقدرناش نحمل صفحة الشراء';

  @override
  String get checkoutLoading => 'جاري تحميل صفحة الشراء';

  @override
  String get checkoutLocationOpenSettings => 'افتح الإعدادات';

  @override
  String get checkoutLocationPermissionDenied =>
      'رفضت إذن الموقع. لسه تقدر تحط الدبوس بنفسك على الخريطة.';

  @override
  String get checkoutLocationPermissionDeniedForever =>
      'إذن الموقع محظور. اسمح بيه من الإعدادات، أو حط الدبوس بنفسك على الخريطة.';

  @override
  String get checkoutLocationServiceOff =>
      'الموقع مقفول. شغّله، أو حط الدبوس بنفسك على الخريطة.';

  @override
  String get checkoutLocationUnavailable =>
      'مقدرناش نجيب موقعك. حاول تاني، أو حط الدبوس بنفسك على الخريطة.';

  @override
  String get checkoutMapAttribution => '© مساهمو OpenStreetMap';

  @override
  String get checkoutMapHint =>
      'حرّك الخريطة أو دوس عليها أو استخدم موقعي الحالي عشان تحط الدبوس على بابك.';

  @override
  String get checkoutMapMyLocation => 'موقعي الحالي';

  @override
  String get checkoutMapPinRequired => 'حط الدبوس على مكان التوصيل الأول.';

  @override
  String get checkoutMapTitle => 'حدد مكانك على الخريطة';

  @override
  String get checkoutMapZoomIn => 'تكبير';

  @override
  String get checkoutMapZoomOut => 'تصغير';

  @override
  String get checkoutNotes => 'ملاحظات التوصيل (اختياري)';

  @override
  String get checkoutNotesHint => 'أي حاجة المندوب لازم يعرفها';

  @override
  String checkoutOrderNumber(String number) {
    return 'رقم الطلب: $number';
  }

  @override
  String get checkoutPaymentTitle => 'الدفع';

  @override
  String get checkoutPhone => 'رقم التليفون';

  @override
  String get checkoutPlaceOrder => 'تأكيد الطلب';

  @override
  String get checkoutPlacingOrder => 'جاري تأكيد طلبك…';

  @override
  String get checkoutRecipientName => 'اسم المستلم';

  @override
  String get checkoutShipping => 'الشحن';

  @override
  String get checkoutStreet => 'الشارع';

  @override
  String get checkoutStreetHint => 'اسم الشارع ورقمه';

  @override
  String checkoutSuccessBody(String amount) {
    return 'طلبك اتأكد. ادفع $amount كاش لما يوصلك.';
  }

  @override
  String get checkoutSuccessTitle => 'تم تأكيد الطلب';

  @override
  String get checkoutSummaryTitle => 'ملخص الطلب';

  @override
  String get checkoutTitle => 'إتمام الشراء';

  @override
  String get checkoutTotalToPay => 'الإجمالي عند الاستلام';

  @override
  String get close => 'إغلاق';

  @override
  String get confirmPassword => 'تأكيد كلمة السر';

  @override
  String get createAccount => 'إنشاء الحساب';

  @override
  String get currencyEgp => 'ج.م.';

  @override
  String discountBadge(int percent) {
    return '-$percent%';
  }

  @override
  String get editProfile => 'تعديل البيانات';

  @override
  String get email => 'الإيميل';

  @override
  String get emailHint => 'you@example.com';

  @override
  String get failureAddressNotFound =>
      'عنوان التوصيل ده مبقاش محفوظ. اكتبه تاني وحاول مرة كمان.';

  @override
  String get failureConfiguration =>
      'النسخة دي مش متوصلة بالمتجر لسه. شغّلها بإعدادات المتجر عشان المنتجات وميزات الحساب تتحمل.';

  @override
  String get failureEmailAlreadyRegistered =>
      'الإيميل ده ليه حساب بالفعل. جرّب تسجّل دخولك بدل كده.';

  @override
  String get failureEmailNotConfirmed =>
      'أكّد إيميلك الأول بالرمز المكوّن من 6 أرقام، وبعدين سجّل دخولك.';

  @override
  String get failureInvalidOtp =>
      'الرمز ده غلط أو انتهت صلاحيته. راجعه وحاول تاني.';

  @override
  String get failureEmptyCart => 'سلتك فاضية، فمفيش حاجة تتطلب.';

  @override
  String get failureInsufficientStock =>
      'بعض المنتجات مبقاش متوفر منها كمية كفاية. راجع سلتك وحاول تاني.';

  @override
  String get failureInvalidCredentials => 'الإيميل أو كلمة السر غلط.';

  @override
  String get failureInvalidPromo =>
      'كود الخصم مبقاش صالح وتمت إزالته — أكّد الطلب تاني عشان تكمل من غيره.';

  @override
  String get failureNetwork => 'مفيش اتصال. راجع الإنترنت وحاول تاني.';

  @override
  String get failureNotFound => 'المنتج ده مش متاح دلوقتي.';

  @override
  String get failureProductUnavailable =>
      'منتج في سلتك مبقاش متاح. راجع سلتك وحاول تاني.';

  @override
  String get failureRateLimit => 'محاولات كتير. استنى شوية وحاول تاني.';

  @override
  String get failureServer =>
      'سيرفر المتجر مقدرش يكمّل العملية. حاول تاني بعد شوية.';

  @override
  String get failureSessionExpired => 'جلستك انتهت. سجّل دخولك تاني.';

  @override
  String get failureShippingUnavailable =>
      'التوصيل للمحافظة دي مش متاح دلوقتي.';

  @override
  String get failureStockLimit => 'مفيش قطع تانية متوفرة من المنتج ده.';

  @override
  String get failureUnexpected => 'حصلت مشكلة. حاول تاني.';

  @override
  String get failureWeakPassword =>
      'كلمة السر دي ضعيفة. استخدم 6 حروف على الأقل.';

  @override
  String get forgotPassword => 'نسيت كلمة السر؟';

  @override
  String get fullName => 'الاسم بالكامل';

  @override
  String get fullNameHint => 'اسمك';

  @override
  String get haveAccount => 'عندك حساب بالفعل؟';

  @override
  String get hidePassword => 'إخفاء كلمة السر';

  @override
  String get homeCategories => 'التصنيفات';

  @override
  String get homeEmptyBody => 'مفيش منتجات متاحة دلوقتي. ارجع قريب.';

  @override
  String get homeEmptyTitle => 'المتجر بيجهز';

  @override
  String get homeFeatured => 'منتجات مميزة';

  @override
  String get homeGreeting => 'أهلاً بيك';

  @override
  String get homeHeroEyebrow => 'عرض مميز';

  @override
  String get homeLoadErrorTitle => 'مقدرناش نحمّل المتجر';

  @override
  String get homeLoading => 'جاري تحميل المتجر';

  @override
  String get homeNewArrivals => 'وصل حديثاً';

  @override
  String get language => 'اللغة';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languageToggleTooltip => 'تبديل اللغة';

  @override
  String get navCart => 'السلة';

  @override
  String navTabWithCount(String label, int count) {
    return '$label، $count';
  }

  @override
  String get navCatalog => 'المنتجات';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navProfile => 'حسابي';

  @override
  String get navWishlist => 'المفضلة';

  @override
  String get newPassword => 'كلمة السر الجديدة';

  @override
  String get noAccountYet => 'جديد على متجري؟';

  @override
  String get outOfStock => 'غير متوفر';

  @override
  String variantOutOfStockSemantics(String label) {
    return '$label، غير متوفر';
  }

  @override
  String get password => 'كلمة السر';

  @override
  String get passwordHint => '6 حروف على الأقل';

  @override
  String get phone => 'رقم التليفون (اختياري)';

  @override
  String get phoneHint => '01xxxxxxxxx';

  @override
  String get productAvailability => 'التوفر';

  @override
  String productCardSemantics(String name, String price) {
    return '$name، $price';
  }

  @override
  String get productCategory => 'التصنيف';

  @override
  String get productDescription => 'الوصف';

  @override
  String get productDetailsTitle => 'تفاصيل المنتج';

  @override
  String productGallerySemantics(int current, int total) {
    return 'صورة $current من $total';
  }

  @override
  String productInStock(int count) {
    return 'متوفر: $count';
  }

  @override
  String get productLoadErrorTitle => 'مقدرناش نحمّل المنتج';

  @override
  String get productLoading => 'جاري تحميل المنتج';

  @override
  String productLowStock(int count) {
    return 'المتبقي: $count فقط';
  }

  @override
  String get productOptions => 'الخيارات';

  @override
  String productRatingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تقييم',
      many: '$count تقييمًا',
      few: '$count تقييمات',
      two: 'تقييمان',
      one: 'تقييم واحد',
      zero: 'لا تقييمات',
    );
    return '$_temp0';
  }

  @override
  String get productSimilar => 'منتجات مشابهة';

  @override
  String productYouSave(Object amount) {
    return 'هتوفر $amount';
  }

  @override
  String get profileGuestBody =>
      'سجّل دخولك عشان تحفظ مفضلاتك وسلتك وتطلب وتتابع طلباتك. التصفح مفتوح من غير حساب.';

  @override
  String get profileGuestTitle => 'انت بتتصفح كزائر';

  @override
  String get profileLoadError => 'مقدرناش نحمّل بياناتك.';

  @override
  String get profileLoading => 'جاري تحميل بياناتك';

  @override
  String get profileSaved => 'تم حفظ البيانات.';

  @override
  String get profileTitle => 'حسابي';

  @override
  String get resetPasswordAction => 'حفظ كلمة السر الجديدة';

  @override
  String get retry => 'حاول تاني';

  @override
  String get routeErrorBody => 'هذا الرابط لا يؤدي إلى أي مكان في متجري.';

  @override
  String get routeErrorTitle => 'الصفحة غير موجودة';

  @override
  String get saveChanges => 'حفظ التغييرات';

  @override
  String get searchHint => 'ابحث عن منتج';

  @override
  String get sendResetCode => 'إرسال رمز الاستعادة';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get showPassword => 'إظهار كلمة السر';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get signOutConfirmBody =>
      'تقدر ترجع تسجّل دخولك في أي وقت. مفضلاتك وسلتك وطلباتك محفوظة على حسابك.';

  @override
  String get signOutConfirmTitle => 'تسجيل الخروج؟';

  @override
  String get theme => 'المظهر';

  @override
  String get themeDark => 'داكن';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeSystem => 'النظام';

  @override
  String get themeToggleTooltip => 'تبديل الثيم';

  @override
  String get validationCityRequired => 'اكتب المدينة أو المنطقة.';

  @override
  String get validationConfirmRequired => 'كرّر كلمة السر.';

  @override
  String get validationEmailInvalid => 'اكتب إيميل صحيح.';

  @override
  String get validationEmailRequired => 'اكتب إيميلك.';

  @override
  String get validationGovernorateRequired => 'اختار المحافظة.';

  @override
  String get validationNameRequired => 'اكتب اسمك.';

  @override
  String get validationPasswordRequired => 'اكتب كلمة السر.';

  @override
  String get validationPasswordTooShort => 'استخدم 6 حروف على الأقل.';

  @override
  String get validationPasswordsDoNotMatch => 'كلمتا السر مش متطابقتين.';

  @override
  String get validationPhoneInvalid =>
      'اكتب رقم موبايل مصري صحيح، مثال: 01012345678.';

  @override
  String get validationPhoneRequired =>
      'اكتب رقم التليفون اللي المندوب يقدر يوصلك عليه.';

  @override
  String get validationStreetRequired => 'اكتب الشارع.';

  @override
  String get wishlistBrowseProducts => 'تصفح المنتجات';

  @override
  String wishlistCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منتج محفوظ',
      many: '$count منتجًا محفوظًا',
      few: '$count منتجات محفوظة',
      two: 'منتجان محفوظان',
      one: 'منتج محفوظ واحد',
      zero: 'لا منتجات محفوظة',
    );
    return '$_temp0';
  }

  @override
  String get wishlistEmptyBody =>
      'اضغط على القلب في أي منتج عشان تحفظه هنا لبعدين.';

  @override
  String get wishlistEmptyTitle => 'مفضلاتك فاضية';

  @override
  String get wishlistLoadErrorTitle => 'مقدرناش نحمّل مفضلاتك';

  @override
  String get wishlistLoading => 'جاري تحميل مفضلاتك';

  @override
  String get wishlistRemove => 'شيل من المفضلة';

  @override
  String get wishlistRemoved => 'اتشال من مفضلاتك';

  @override
  String get wishlistSave => 'احفظ في المفضلة';

  @override
  String get wishlistSaved => 'اتحفظ في مفضلاتك';

  @override
  String get wishlistTitle => 'المفضلة';

  @override
  String get failurePaymentUnavailable =>
      'الدفع الإلكتروني مش متاح دلوقتي. حاول مرة تانية بعد شوية، أو اخرج وحاجتك هترجع للسلة.';

  @override
  String get checkoutPayCard => 'كارت (فيزا / ماستركارد)';

  @override
  String get checkoutPayCardBody => 'ادفع أونلاين بأمان عن طريق Paymob.';

  @override
  String get checkoutPayWallet => 'محفظة موبايل';

  @override
  String get checkoutPayWalletBody =>
      'فودافون كاش وأورانج كاش وe& money وغيرها، عن طريق Paymob.';

  @override
  String get checkoutTotal => 'الإجمالي';

  @override
  String get paymentOpeningTitle => 'بنفتح الدفع الآمن…';

  @override
  String get paymentOpeningBody => 'خلي التطبيق مفتوح لحد ما Paymob يحمّل.';

  @override
  String get paymentVerifyingTitle => 'بنأكد الدفع…';

  @override
  String get paymentVerifyingBody =>
      'بنراجع مع Paymob، وده بياخد ثواني بسيطة عادة.';

  @override
  String get paymentFailedTitle => 'الدفع مكمّلش';

  @override
  String get paymentFailedBody =>
      'طلبك لسه مدفعتش. حاول مرة تانية، أو اخرج وحاجتك هترجع للسلة — ومش هتتحاسب مرتين على نفس الطلب.';

  @override
  String get paymentCancelledTitle => 'الدفع اتلغى';

  @override
  String get paymentCancelledBody =>
      'طلبك لسه مدفعتش. حاول مرة تانية وقت ما تكون جاهز، أو اخرج وحاجتك هترجع للسلة.';

  @override
  String get paymentPendingTitle => 'لسه بنأكد الدفع';

  @override
  String get paymentPendingBody =>
      'Paymob لسه مأكدش. راجع تاني بعد شوية قبل ما تدفع من جديد عشان متتحاسبش مرتين.';

  @override
  String get paymentUnavailableTitle => 'الدفع الإلكتروني مش متاح';

  @override
  String get paymentRetry => 'حاول مرة تانية';

  @override
  String get paymentCheckAgain => 'راجع تاني';

  @override
  String get paymentLeavePendingTitle => 'لسه بنأكد الدفع';

  @override
  String get paymentLeavePendingBody =>
      'Paymob لسه مأكدش الدفع ده، فالخروج مش هيلغي الطلب ولا هيرجّع حاجتك للسلة. لو الدفع كمّل، طلبك هيتجهز.';

  @override
  String get paymentLeaveAnyway => 'اخرج برضه';

  @override
  String get paymentStay => 'استنى وراجع';

  @override
  String get paymentRestoringCart => 'بنرجّع حاجتك للسلة…';

  @override
  String get failurePaymentAlreadyPaid => 'الطلب ده اتدفع خلاص.';

  @override
  String get failurePaymentStillConfirming =>
      'لسه بنأكد دفعك. راجع تاني بعد شوية.';

  @override
  String paymentPaidBody(String amount) {
    return 'دفعك $amount اتأكد. هنجهز طلبك على طول.';
  }

  @override
  String get ordersTitle => 'طلباتي';

  @override
  String get ordersLoading => 'جاري تحميل طلباتك';

  @override
  String get ordersEmptyTitle => 'لسه معملتش أي طلب';

  @override
  String get ordersEmptyBody =>
      'اطلب أول حاجة من المتجر وهتلاقي طلبك هنا، وتقدر تتابعه لحد ما يوصلك.';

  @override
  String get ordersLoadErrorTitle => 'مقدرناش نحمل طلباتك';

  @override
  String get ordersTrack => 'تتبع الطلب';

  @override
  String get ordersViewDetails => 'عرض تفاصيل الطلب';

  @override
  String orderPlacedOn(String date) {
    return 'طلبته $date';
  }

  @override
  String get orderStatusPending => 'بانتظار التأكيد';

  @override
  String get orderStatusConfirmed => 'اتأكد';

  @override
  String get orderStatusPreparing => 'بيتحضّر';

  @override
  String get orderStatusShipped => 'خرج للتوصيل';

  @override
  String get orderStatusDelivered => 'اتسلّم';

  @override
  String get orderStatusCancelled => 'اتلغى';

  @override
  String get orderPaymentCard => 'كارت';

  @override
  String get orderPaymentWallet => 'محفظة موبايل';

  @override
  String get orderPaymentStatusPending => 'الدفع قيد الانتظار';

  @override
  String get orderPaymentStatusPaid => 'مدفوع';

  @override
  String get orderPaymentStatusFailed => 'الدفع فشل';

  @override
  String get orderPaymentStatusCancelled => 'الدفع اتلغى';

  @override
  String get orderPaymentStatusRefunded => 'اتردّ المبلغ';

  @override
  String get orderDetailsTitle => 'تفاصيل الطلب';

  @override
  String get orderDetailsLoading => 'جاري تحميل تفاصيل الطلب';

  @override
  String get orderNotFoundTitle => 'الطلب ده مش موجود';

  @override
  String get orderNotFoundBody =>
      'ممكن يكون الطلب ده من حساب تاني أو الرابط مش صح. ارجع لطلباتك واختار طلب من هناك.';

  @override
  String get orderTimelineTitle => 'حالة الطلب';

  @override
  String get orderItemsTitle => 'منتجات الطلب';

  @override
  String orderPromoApplied(String code) {
    return 'كود الخصم $code';
  }

  @override
  String orderDeliveryNotes(String notes) {
    return 'ملاحظات التوصيل: $notes';
  }

  @override
  String get orderCancelledBanner => 'الطلب ده اتلغى، والمنتجات رجعت للمخزون.';

  @override
  String get orderDeliveredBanner => 'طلبك وصل. استمتع بمشترياتك!';

  @override
  String get orderCancelButton => 'إلغاء الطلب';

  @override
  String get orderCancelConfirmTitle => 'تلغي الطلب ده؟';

  @override
  String get orderCancelConfirmBody =>
      'الطلب لسه متأكدش، فإلغاؤه هيرجّع المنتجات للمخزون ومش هتتحاسب على حاجة.';

  @override
  String get orderKeepButton => 'الاحتفاظ بالطلب';

  @override
  String get orderCancelledSuccess => 'اتلغى طلبك.';

  @override
  String get orderTrackingTitle => 'تتبع التوصيل';

  @override
  String orderCourierName(String name) {
    return 'المندوب: $name';
  }

  @override
  String orderCourierPhone(String phone) {
    return 'تليفون المندوب: $phone';
  }

  @override
  String orderEta(String time) {
    return 'الوصول المتوقع: $time';
  }

  @override
  String get orderTrackingWaiting =>
      'المندوب لسه متعيّنش. أول ما الطلب يتحضّر هيظهر مكانه هنا على الخريطة.';

  @override
  String get orderTrackingNoPin =>
      'معندناش دبوس لعنوان التوصيل ده، فمش هنقدر نرسم الخريطة. حالة الطلب فوق هتتحدث أول بأول.';

  @override
  String get orderDeliveryPin => 'مكان التوصيل';

  @override
  String get orderCourierPin => 'مكان المندوب';

  @override
  String get orderSimulateButton => 'جرّب محاكاة التوصيل';

  @override
  String get orderSimulateBody =>
      'دي محاكاة تجريبية للمندوب: الطلب هيتأكد ويتحضّر، والمندوب هيتحرك على الخريطة لحد ما يوصلك.';

  @override
  String get orderSimulateStop => 'وقّف المحاكاة';

  @override
  String get orderSimulating => 'المحاكاة شغالة… المندوب بيتحرك';

  @override
  String get profileOrders => 'طلباتي';

  @override
  String get profileOrdersBody => 'تابع طلباتك وحالة التوصيل لحظة بلحظة';

  @override
  String get failureOrderNotCancellable =>
      'الطلب ده مينفعش يتلغي دلوقتي لأنه اتأكد أو بدأ يتحضّر.';

  @override
  String get failureSimulationUnavailable =>
      'محاكاة التوصيل مش متاحة للطلب ده دلوقتي.';

  @override
  String get profileAddresses => 'عناويني';

  @override
  String get profileAddressesBody => 'عناوين التوصيل المحفوظة بتاعتك';

  @override
  String get addressesEmptyTitle => 'لسه مفيش عناوين محفوظة';

  @override
  String get addressesLoading => 'جاري تحميل عناوينك';

  @override
  String get addressesEmptyBody =>
      'ضيف أول عنوان توصيل، وإتمام الطلب هيبقى أسرع المرة الجاية.';

  @override
  String get addressesAdd => 'إضافة عنوان';

  @override
  String get addressesEdit => 'تعديل العنوان';

  @override
  String get addressDiscardTitle => 'تخرج من غير حفظ؟';

  @override
  String get addressDiscardBody =>
      'في تغييرات لسه متحفظتش، لو خرجت دلوقتي هتضيع.';

  @override
  String get addressDiscardConfirm => 'اخرج من غير حفظ';

  @override
  String get addressDiscardStay => 'كمّل تعديل';

  @override
  String get addressesDelete => 'حذف العنوان';

  @override
  String get addressesDeleteConfirmTitle => 'تحذف العنوان ده؟';

  @override
  String get addressesDeleteConfirmBody =>
      'العنوان ده هيتشال من حسابك. الطلبات القديمة هتفضل ببيانات توصيلها زي ما هي.';

  @override
  String get addressesDefault => 'الافتراضي';

  @override
  String get addressesSetDefault => 'تعيين كافتراضي';

  @override
  String get addressesMakeDefault => 'خليه العنوان الافتراضي';

  @override
  String get addressesSaved => 'اتحفظ العنوان.';

  @override
  String get addressesDeleted => 'اتحذف العنوان.';

  @override
  String get addressesDefaultUpdated => 'اتحدّث العنوان الافتراضي.';

  @override
  String get addressesLoadErrorTitle => 'مقدرناش نحمّل عناوينك';

  @override
  String get addressLabel => 'اسم العنوان (اختياري)';

  @override
  String get addressLabelHint => 'مثال: البيت، الشغل';

  @override
  String get checkoutSavedAddresses => 'العناوين المحفوظة';

  @override
  String get checkoutUseNewAddress => 'إضافة عنوان جديد';

  @override
  String get checkoutAddressFromProfile => 'الاسم والتليفون من بيانات حسابك.';

  @override
  String get profileEmailHint => 'الإيميل مبيتغيرش من هنا.';

  @override
  String get edit => 'تعديل';

  @override
  String get delete => 'حذف';
}
