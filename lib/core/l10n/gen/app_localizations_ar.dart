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
      'تم إنشاء الحساب. راجع إيميلك وافتح رابط التأكيد، وبعدين سجّل دخولك.';

  @override
  String get authForgotSubtitle =>
      'اكتب إيميل حسابك وهنبعتلك رابط تعيّن منه كلمة سر جديدة.';

  @override
  String get authForgotTitle => 'نسيت كلمة السر';

  @override
  String get authLoginSubtitle => 'سجّل دخولك عشان تشوف مفضلتك وسلتك وطلباتك.';

  @override
  String get authLoginTitle => 'أهلاً بعودتك';

  @override
  String get authPasswordUpdated => 'تم تحديث كلمة السر، وانت مسجّل دخولك.';

  @override
  String get authRegisterSubtitle =>
      'اعمل حساب عشان تحفظ مفضلتك وسلتك وطلباتك.';

  @override
  String get authRegisterTitle => 'إنشاء حساب';

  @override
  String get authResetEmailSent =>
      'لو الإيميل ده ليه حساب، رابط استعادة كلمة السر في الطريق. راجع بريدك.';

  @override
  String get authResetSubtitle => 'اختار كلمة سر جديدة لحسابك.';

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
  String get close => 'إغلاق';

  @override
  String get confirmPassword => 'تأكيد كلمة السر';

  @override
  String get createAccount => 'إنشاء الحساب';

  @override
  String get currencyEgp => 'ج.م.';

  @override
  String get demoHint => 'بضغطة واحدة، من غير تسجيل.';

  @override
  String get demoSignIn => 'جرّب الحساب التجريبي';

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
  String get failureConfiguration =>
      'النسخة دي مش متوصلة بالمتجر لسه. شغّلها بإعدادات المتجر عشان المنتجات وميزات الحساب تتحمل.';

  @override
  String get failureEmailAlreadyRegistered =>
      'الإيميل ده ليه حساب بالفعل. جرّب تسجّل دخولك بدل كده.';

  @override
  String get failureEmailNotConfirmed =>
      'أكّد إيميلك الأول: افتح الرابط اللي بعتناهولك، وبعدين سجّل دخولك.';

  @override
  String get failureInvalidCredentials => 'الإيميل أو كلمة السر غلط.';

  @override
  String get failureNetwork => 'مفيش اتصال. راجع الإنترنت وحاول تاني.';

  @override
  String get failureNotFound => 'المنتج ده مش متاح دلوقتي.';

  @override
  String get failureRateLimit => 'محاولات كتير. استنى شوية وحاول تاني.';

  @override
  String get failureServer =>
      'سيرفر المتجر مقدرش يكمّل العملية. حاول تاني بعد شوية.';

  @override
  String get failureSessionExpired => 'جلستك انتهت. سجّل دخولك تاني.';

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
  String get homeHeroEyebrow => 'عرض مميز';

  @override
  String get homeLoadErrorTitle => 'مقدرناش نحمّل المتجر';

  @override
  String get homeLoading => 'جاري تحميل المتجر';

  @override
  String get homeNewArrivals => 'وصل حديثاً';

  @override
  String get homeGreeting => 'أهلاً بيك';

  @override
  String get language => 'اللغة';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageToggleTooltip => 'تبديل اللغة';

  @override
  String get navCart => 'السلة';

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
      'سجّل دخولك عشان تحفظ مفضلتك وسلتك وتطلب وتتابع طلباتك. التصفح مفتوح من غير حساب.';

  @override
  String get profileGuestTitle => 'انت بتتصفح كزائر';

  @override
  String get profileLoadError => 'مقدرناش نحمّل بياناتك.';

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
  String get sendResetLink => 'إرسال رابط الاستعادة';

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
      'تقدر ترجع تسجّل دخولك في أي وقت. مفضلتك وسلتك وطلباتك محفوظة على حسابك.';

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
  String get validationConfirmRequired => 'كرّر كلمة السر.';

  @override
  String get validationEmailInvalid => 'اكتب إيميل صحيح.';

  @override
  String get validationEmailRequired => 'اكتب إيميلك.';

  @override
  String get validationNameRequired => 'اكتب اسمك.';

  @override
  String get validationPasswordRequired => 'اكتب كلمة السر.';

  @override
  String get validationPasswordTooShort => 'استخدم 6 حروف على الأقل.';

  @override
  String get validationPasswordsDoNotMatch => 'كلمتا السر مش متطابقتين.';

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
  String get wishlistEmptyTitle => 'مفضلتك فاضية';

  @override
  String get wishlistLoadErrorTitle => 'مقدرناش نحمّل مفضلتك';

  @override
  String get wishlistLoading => 'جاري تحميل مفضلتك';

  @override
  String get wishlistRemove => 'شيل من المفضلة';

  @override
  String get wishlistRemoved => 'اتشال من مفضلتك';

  @override
  String get wishlistSave => 'احفظ في المفضلة';

  @override
  String get wishlistSaved => 'اتحفظ في مفضلتك';

  @override
  String get wishlistTitle => 'المفضلة';
}
