import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Matjary'**
  String get appTitle;

  /// No description provided for @backToHome.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get backToHome;

  /// No description provided for @cartPlaceholderBody.
  ///
  /// In en, this message translates to:
  /// **'The shell is ready. Cart items and promo codes land in S10.'**
  String get cartPlaceholderBody;

  /// No description provided for @cartPlaceholderTitle.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get cartPlaceholderTitle;

  /// No description provided for @catalogPlaceholderBody.
  ///
  /// In en, this message translates to:
  /// **'The shell is ready. Products, search and filters land in S6 and S7.'**
  String get catalogPlaceholderBody;

  /// No description provided for @catalogPlaceholderTitle.
  ///
  /// In en, this message translates to:
  /// **'Catalog'**
  String get catalogPlaceholderTitle;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageToggleTooltip.
  ///
  /// In en, this message translates to:
  /// **'Switch language'**
  String get languageToggleTooltip;

  /// No description provided for @navCart.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get navCart;

  /// No description provided for @navCatalog.
  ///
  /// In en, this message translates to:
  /// **'Catalog'**
  String get navCatalog;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @navWishlist.
  ///
  /// In en, this message translates to:
  /// **'Wishlist'**
  String get navWishlist;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @routeErrorBody.
  ///
  /// In en, this message translates to:
  /// **'This link does not lead anywhere in Matjary.'**
  String get routeErrorBody;

  /// No description provided for @routeErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get routeErrorTitle;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search products'**
  String get searchHint;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @showcaseAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get showcaseAll;

  /// No description provided for @showcaseBody.
  ///
  /// In en, this message translates to:
  /// **'Original products and fast delivery to every governorate.'**
  String get showcaseBody;

  /// No description provided for @showcaseButtons.
  ///
  /// In en, this message translates to:
  /// **'Buttons & chips'**
  String get showcaseButtons;

  /// No description provided for @showcaseCaption.
  ///
  /// In en, this message translates to:
  /// **'Caption / secondary text'**
  String get showcaseCaption;

  /// No description provided for @showcaseColors.
  ///
  /// In en, this message translates to:
  /// **'Colors'**
  String get showcaseColors;

  /// No description provided for @showcaseElectronics.
  ///
  /// In en, this message translates to:
  /// **'Electronics'**
  String get showcaseElectronics;

  /// No description provided for @showcaseFashion.
  ///
  /// In en, this message translates to:
  /// **'Fashion'**
  String get showcaseFashion;

  /// No description provided for @showcaseGlass.
  ///
  /// In en, this message translates to:
  /// **'Glass surface'**
  String get showcaseGlass;

  /// No description provided for @showcaseGlassBar.
  ///
  /// In en, this message translates to:
  /// **'Floating glass bar'**
  String get showcaseGlassBar;

  /// No description provided for @showcaseHeadline.
  ///
  /// In en, this message translates to:
  /// **'Shop everything you need'**
  String get showcaseHeadline;

  /// No description provided for @showcaseInput.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get showcaseInput;

  /// No description provided for @showcaseNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get showcaseNone;

  /// No description provided for @showcaseOffer.
  ///
  /// In en, this message translates to:
  /// **'Offer'**
  String get showcaseOffer;

  /// No description provided for @showcaseOpenSheet.
  ///
  /// In en, this message translates to:
  /// **'Open glass sheet'**
  String get showcaseOpenSheet;

  /// No description provided for @showcasePressed.
  ///
  /// In en, this message translates to:
  /// **'Pressed: {button}'**
  String showcasePressed(String button);

  /// No description provided for @showcasePrimary.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get showcasePrimary;

  /// No description provided for @showcaseProductCard.
  ///
  /// In en, this message translates to:
  /// **'Product card (placeholder)'**
  String get showcaseProductCard;

  /// No description provided for @showcaseProductName.
  ///
  /// In en, this message translates to:
  /// **'Product placeholder'**
  String get showcaseProductName;

  /// No description provided for @showcaseSecondary.
  ///
  /// In en, this message translates to:
  /// **'Secondary'**
  String get showcaseSecondary;

  /// No description provided for @showcaseSheetBody.
  ///
  /// In en, this message translates to:
  /// **'Same frosted glass as Evolo: half tint over a light barrier, page blurred behind.'**
  String get showcaseSheetBody;

  /// No description provided for @showcaseSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Glass sheet'**
  String get showcaseSheetTitle;

  /// No description provided for @showcaseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Temporary home page for the S3 visual test. Switch the language or theme from the top corner and watch the direction flip.'**
  String get showcaseSubtitle;

  /// No description provided for @showcaseTitle.
  ///
  /// In en, this message translates to:
  /// **'Design showcase'**
  String get showcaseTitle;

  /// No description provided for @showcaseTypography.
  ///
  /// In en, this message translates to:
  /// **'Typography'**
  String get showcaseTypography;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeToggleTooltip.
  ///
  /// In en, this message translates to:
  /// **'Switch theme'**
  String get themeToggleTooltip;

  /// No description provided for @wishlistPlaceholderBody.
  ///
  /// In en, this message translates to:
  /// **'The shell is ready. Saved products land in S9.'**
  String get wishlistPlaceholderBody;

  /// No description provided for @wishlistPlaceholderTitle.
  ///
  /// In en, this message translates to:
  /// **'Wishlist'**
  String get wishlistPlaceholderTitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
