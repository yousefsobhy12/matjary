import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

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
    Locale('es'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Matjary'**
  String get appTitle;

  /// No description provided for @authConfirmationRequired.
  ///
  /// In en, this message translates to:
  /// **'Account created. Enter the 6-digit code we sent to your email.'**
  String get authConfirmationRequired;

  /// No description provided for @authAccountReady.
  ///
  /// In en, this message translates to:
  /// **'Account created. Sign in to continue.'**
  String get authAccountReady;

  /// No description provided for @authEmailVerified.
  ///
  /// In en, this message translates to:
  /// **'Email verified. Sign in to continue.'**
  String get authEmailVerified;

  /// No description provided for @authOtpCode.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get authOtpCode;

  /// No description provided for @authOtpCodeHint.
  ///
  /// In en, this message translates to:
  /// **'6 digits'**
  String get authOtpCodeHint;

  /// No description provided for @authOtpInvalidLength.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code.'**
  String get authOtpInvalidLength;

  /// No description provided for @authOtpResend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get authOtpResend;

  /// No description provided for @authOtpResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds}s'**
  String authOtpResendIn(int seconds);

  /// No description provided for @authOtpResent.
  ///
  /// In en, this message translates to:
  /// **'A new code is on its way to your email.'**
  String get authOtpResent;

  /// No description provided for @authOtpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {email}. Enter it here to confirm your account.'**
  String authOtpSubtitle(String email);

  /// No description provided for @authOtpTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get authOtpTitle;

  /// No description provided for @authOtpVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify email'**
  String get authOtpVerify;

  /// No description provided for @authForgotSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your account email and we will send you a 6-digit code to set a new password.'**
  String get authForgotSubtitle;

  /// No description provided for @authForgotTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot password'**
  String get authForgotTitle;

  /// No description provided for @authLoginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see your wishlist, cart and orders.'**
  String get authLoginSubtitle;

  /// No description provided for @authLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get authLoginTitle;

  /// No description provided for @authPasswordUpdated.
  ///
  /// In en, this message translates to:
  /// **'Password updated. Sign in with your new password.'**
  String get authPasswordUpdated;

  /// No description provided for @authRegisterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create an account to save your wishlist, cart and orders.'**
  String get authRegisterSubtitle;

  /// No description provided for @authRegisterTitle.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authRegisterTitle;

  /// No description provided for @authResetEmailSent.
  ///
  /// In en, this message translates to:
  /// **'If this email has an account, a 6-digit reset code is on its way. Check your inbox.'**
  String get authResetEmailSent;

  /// No description provided for @authResetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code sent to {email} and choose a new password.'**
  String authResetSubtitle(String email);

  /// No description provided for @authResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Set a new password'**
  String get authResetTitle;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @backToHome.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get backToHome;

  /// No description provided for @backToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get backToSignIn;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @cartAddToCart.
  ///
  /// In en, this message translates to:
  /// **'Add to cart'**
  String get cartAddToCart;

  /// No description provided for @cartAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to cart'**
  String get cartAdded;

  /// No description provided for @cartBrowseProducts.
  ///
  /// In en, this message translates to:
  /// **'Browse products'**
  String get cartBrowseProducts;

  /// No description provided for @cartCheckout.
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get cartCheckout;

  /// No description provided for @cartDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get cartDiscount;

  /// No description provided for @cartEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add products from the store and they will wait for you here.'**
  String get cartEmptyBody;

  /// No description provided for @cartEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your cart is empty'**
  String get cartEmptyTitle;

  /// No description provided for @cartItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String cartItemsCount(num count);

  /// No description provided for @cartLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'We could not load your cart'**
  String get cartLoadErrorTitle;

  /// No description provided for @cartLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your cart'**
  String get cartLoading;

  /// No description provided for @cartPromoApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get cartPromoApply;

  /// No description provided for @cartPromoHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. WELCOME10'**
  String get cartPromoHint;

  /// No description provided for @cartPromoInvalid.
  ///
  /// In en, this message translates to:
  /// **'This code is not valid for this cart.'**
  String get cartPromoInvalid;

  /// No description provided for @cartPromoLabel.
  ///
  /// In en, this message translates to:
  /// **'Promo code'**
  String get cartPromoLabel;

  /// No description provided for @cartPromoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove code'**
  String get cartPromoRemove;

  /// No description provided for @cartQuantityDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease quantity'**
  String get cartQuantityDecrease;

  /// No description provided for @cartQuantityIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase quantity'**
  String get cartQuantityIncrease;

  /// No description provided for @cartRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get cartRemove;

  /// No description provided for @cartRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed from cart'**
  String get cartRemoved;

  /// No description provided for @cartSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get cartSubtotal;

  /// No description provided for @cartTitle.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get cartTitle;

  /// No description provided for @cartTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get cartTotal;

  /// No description provided for @cartUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get cartUndo;

  /// No description provided for @cartViewCart.
  ///
  /// In en, this message translates to:
  /// **'View cart'**
  String get cartViewCart;

  /// No description provided for @catalogAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get catalogAllCategories;

  /// No description provided for @catalogClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get catalogClearFilters;

  /// No description provided for @catalogClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get catalogClearSearch;

  /// No description provided for @catalogEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Try a different search or loosen the filters.'**
  String get catalogEmptyBody;

  /// No description provided for @catalogEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching products'**
  String get catalogEmptyTitle;

  /// No description provided for @catalogFilterPrice.
  ///
  /// In en, this message translates to:
  /// **'Price range'**
  String get catalogFilterPrice;

  /// No description provided for @catalogFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get catalogFilters;

  /// No description provided for @catalogInStockOnly.
  ///
  /// In en, this message translates to:
  /// **'In stock only'**
  String get catalogInStockOnly;

  /// No description provided for @catalogLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'We could not load the catalog'**
  String get catalogLoadErrorTitle;

  /// No description provided for @catalogLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading the catalog'**
  String get catalogLoading;

  /// No description provided for @catalogLoadingMore.
  ///
  /// In en, this message translates to:
  /// **'Loading more products'**
  String get catalogLoadingMore;

  /// No description provided for @catalogMinRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get catalogMinRating;

  /// No description provided for @catalogPriceAny.
  ///
  /// In en, this message translates to:
  /// **'Any price'**
  String get catalogPriceAny;

  /// No description provided for @catalogPriceOver.
  ///
  /// In en, this message translates to:
  /// **'Over {amount}'**
  String catalogPriceOver(String amount);

  /// No description provided for @catalogPriceRange.
  ///
  /// In en, this message translates to:
  /// **'{min} – {max}'**
  String catalogPriceRange(String min, String max);

  /// No description provided for @catalogPriceUpTo.
  ///
  /// In en, this message translates to:
  /// **'Up to {amount}'**
  String catalogPriceUpTo(String amount);

  /// No description provided for @catalogRatingAndUp.
  ///
  /// In en, this message translates to:
  /// **'{rating} & up'**
  String catalogRatingAndUp(String rating);

  /// No description provided for @catalogRatingAny.
  ///
  /// In en, this message translates to:
  /// **'Any rating'**
  String get catalogRatingAny;

  /// No description provided for @catalogResultsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 product} other{{count} products}}'**
  String catalogResultsCount(int count);

  /// No description provided for @catalogShowResults.
  ///
  /// In en, this message translates to:
  /// **'Show results'**
  String get catalogShowResults;

  /// No description provided for @catalogSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get catalogSort;

  /// No description provided for @catalogSortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get catalogSortNewest;

  /// No description provided for @catalogSortPriceHigh.
  ///
  /// In en, this message translates to:
  /// **'Price: high to low'**
  String get catalogSortPriceHigh;

  /// No description provided for @catalogSortPriceLow.
  ///
  /// In en, this message translates to:
  /// **'Price: low to high'**
  String get catalogSortPriceLow;

  /// No description provided for @catalogSortTopRated.
  ///
  /// In en, this message translates to:
  /// **'Top rated'**
  String get catalogSortTopRated;

  /// No description provided for @catalogTitle.
  ///
  /// In en, this message translates to:
  /// **'Catalog'**
  String get catalogTitle;

  /// No description provided for @checkoutAddressTitle.
  ///
  /// In en, this message translates to:
  /// **'Delivery address'**
  String get checkoutAddressTitle;

  /// No description provided for @checkoutApartment.
  ///
  /// In en, this message translates to:
  /// **'Apartment'**
  String get checkoutApartment;

  /// No description provided for @checkoutBuilding.
  ///
  /// In en, this message translates to:
  /// **'Building'**
  String get checkoutBuilding;

  /// No description provided for @checkoutCashOnDelivery.
  ///
  /// In en, this message translates to:
  /// **'Cash on delivery'**
  String get checkoutCashOnDelivery;

  /// No description provided for @checkoutCashOnDeliveryBody.
  ///
  /// In en, this message translates to:
  /// **'Pay in cash when your order arrives.'**
  String get checkoutCashOnDeliveryBody;

  /// No description provided for @checkoutCity.
  ///
  /// In en, this message translates to:
  /// **'City / area'**
  String get checkoutCity;

  /// No description provided for @checkoutCityHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Nasr City'**
  String get checkoutCityHint;

  /// No description provided for @checkoutContinueShopping.
  ///
  /// In en, this message translates to:
  /// **'Continue shopping'**
  String get checkoutContinueShopping;

  /// No description provided for @checkoutDeliveryDays.
  ///
  /// In en, this message translates to:
  /// **'Delivery in {min}–{max} days'**
  String checkoutDeliveryDays(int min, int max);

  /// No description provided for @checkoutEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add products to your cart first, then come back to check out.'**
  String get checkoutEmptyBody;

  /// No description provided for @checkoutEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to check out'**
  String get checkoutEmptyTitle;

  /// No description provided for @checkoutFloor.
  ///
  /// In en, this message translates to:
  /// **'Floor'**
  String get checkoutFloor;

  /// No description provided for @checkoutGovernorate.
  ///
  /// In en, this message translates to:
  /// **'Governorate'**
  String get checkoutGovernorate;

  /// No description provided for @checkoutItemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your items'**
  String get checkoutItemsTitle;

  /// No description provided for @checkoutLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'We could not load checkout'**
  String get checkoutLoadErrorTitle;

  /// No description provided for @checkoutLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading checkout'**
  String get checkoutLoading;

  /// No description provided for @checkoutLocationOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get checkoutLocationOpenSettings;

  /// No description provided for @checkoutLocationPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission denied. You can still drop the pin manually.'**
  String get checkoutLocationPermissionDenied;

  /// No description provided for @checkoutLocationPermissionDeniedForever.
  ///
  /// In en, this message translates to:
  /// **'Location permission is blocked. Allow it in settings, or drop the pin manually.'**
  String get checkoutLocationPermissionDeniedForever;

  /// No description provided for @checkoutLocationServiceOff.
  ///
  /// In en, this message translates to:
  /// **'Location is off. Turn it on, or drop the pin manually.'**
  String get checkoutLocationServiceOff;

  /// No description provided for @checkoutLocationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not get your location. Try again, or drop the pin manually.'**
  String get checkoutLocationUnavailable;

  /// No description provided for @checkoutMapAttribution.
  ///
  /// In en, this message translates to:
  /// **'© OpenStreetMap contributors'**
  String get checkoutMapAttribution;

  /// No description provided for @checkoutMapHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the map, tap it, or use my location to drop the pin on your door.'**
  String get checkoutMapHint;

  /// No description provided for @checkoutMapMyLocation.
  ///
  /// In en, this message translates to:
  /// **'My location'**
  String get checkoutMapMyLocation;

  /// No description provided for @checkoutMapPinRequired.
  ///
  /// In en, this message translates to:
  /// **'Drop the pin on your delivery location first.'**
  String get checkoutMapPinRequired;

  /// No description provided for @checkoutMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Pin your location'**
  String get checkoutMapTitle;

  /// No description provided for @checkoutMapZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get checkoutMapZoomIn;

  /// No description provided for @checkoutMapZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get checkoutMapZoomOut;

  /// No description provided for @checkoutNotes.
  ///
  /// In en, this message translates to:
  /// **'Delivery notes (optional)'**
  String get checkoutNotes;

  /// No description provided for @checkoutNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Anything the courier should know'**
  String get checkoutNotesHint;

  /// No description provided for @checkoutOrderNumber.
  ///
  /// In en, this message translates to:
  /// **'Order number: {number}'**
  String checkoutOrderNumber(String number);

  /// No description provided for @checkoutPaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get checkoutPaymentTitle;

  /// No description provided for @checkoutPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get checkoutPhone;

  /// No description provided for @checkoutPlaceOrder.
  ///
  /// In en, this message translates to:
  /// **'Place order'**
  String get checkoutPlaceOrder;

  /// No description provided for @checkoutPlacingOrder.
  ///
  /// In en, this message translates to:
  /// **'Placing your order…'**
  String get checkoutPlacingOrder;

  /// No description provided for @checkoutRecipientName.
  ///
  /// In en, this message translates to:
  /// **'Recipient name'**
  String get checkoutRecipientName;

  /// No description provided for @checkoutShipping.
  ///
  /// In en, this message translates to:
  /// **'Shipping'**
  String get checkoutShipping;

  /// No description provided for @checkoutStreet.
  ///
  /// In en, this message translates to:
  /// **'Street address'**
  String get checkoutStreet;

  /// No description provided for @checkoutStreetHint.
  ///
  /// In en, this message translates to:
  /// **'Street name and number'**
  String get checkoutStreetHint;

  /// No description provided for @checkoutSuccessBody.
  ///
  /// In en, this message translates to:
  /// **'Your order is confirmed. Pay {amount} in cash when it arrives.'**
  String checkoutSuccessBody(String amount);

  /// No description provided for @checkoutSuccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Order placed'**
  String get checkoutSuccessTitle;

  /// No description provided for @checkoutSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Order summary'**
  String get checkoutSummaryTitle;

  /// No description provided for @checkoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get checkoutTitle;

  /// No description provided for @checkoutTotalToPay.
  ///
  /// In en, this message translates to:
  /// **'Total to pay on delivery'**
  String get checkoutTotalToPay;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @currencyEgp.
  ///
  /// In en, this message translates to:
  /// **'EGP'**
  String get currencyEgp;

  /// No description provided for @discountBadge.
  ///
  /// In en, this message translates to:
  /// **'-{percent}%'**
  String discountBadge(int percent);

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'you@example.com'**
  String get emailHint;

  /// No description provided for @failureAddressNotFound.
  ///
  /// In en, this message translates to:
  /// **'That delivery address is no longer saved. Enter it again and retry.'**
  String get failureAddressNotFound;

  /// No description provided for @failureConfiguration.
  ///
  /// In en, this message translates to:
  /// **'This build is not connected to the store yet. Run it with the store configuration to load products and account features.'**
  String get failureConfiguration;

  /// No description provided for @failureEmailAlreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'This email already has an account. Try signing in instead.'**
  String get failureEmailAlreadyRegistered;

  /// No description provided for @failureEmailNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email first with the 6-digit code, then sign in.'**
  String get failureEmailNotConfirmed;

  /// No description provided for @failureInvalidOtp.
  ///
  /// In en, this message translates to:
  /// **'That code is incorrect or expired. Check it and try again.'**
  String get failureInvalidOtp;

  /// No description provided for @failureEmptyCart.
  ///
  /// In en, this message translates to:
  /// **'Your cart is empty, so there is nothing to order.'**
  String get failureEmptyCart;

  /// No description provided for @failureInsufficientStock.
  ///
  /// In en, this message translates to:
  /// **'Some items no longer have enough stock. Review your cart and try again.'**
  String get failureInsufficientStock;

  /// No description provided for @failureInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Email or password is incorrect.'**
  String get failureInvalidCredentials;

  /// No description provided for @failureInvalidPromo.
  ///
  /// In en, this message translates to:
  /// **'That promo code is no longer valid. It was removed — place the order again to continue without it.'**
  String get failureInvalidPromo;

  /// No description provided for @failureNetwork.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again.'**
  String get failureNetwork;

  /// No description provided for @failureNotFound.
  ///
  /// In en, this message translates to:
  /// **'This product is no longer available.'**
  String get failureNotFound;

  /// No description provided for @failureProductUnavailable.
  ///
  /// In en, this message translates to:
  /// **'An item in your cart is no longer available. Review your cart and try again.'**
  String get failureProductUnavailable;

  /// No description provided for @failureRateLimit.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a little and try again.'**
  String get failureRateLimit;

  /// No description provided for @failureServer.
  ///
  /// In en, this message translates to:
  /// **'The store server could not complete this. Try again shortly.'**
  String get failureServer;

  /// No description provided for @failureSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Sign in again.'**
  String get failureSessionExpired;

  /// No description provided for @failureShippingUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Delivery to this governorate is not available right now.'**
  String get failureShippingUnavailable;

  /// No description provided for @failureStockLimit.
  ///
  /// In en, this message translates to:
  /// **'No more of this item in stock.'**
  String get failureStockLimit;

  /// No description provided for @failureUnexpected.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get failureUnexpected;

  /// No description provided for @failureWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'This password is too weak. Use at least 6 characters.'**
  String get failureWeakPassword;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @fullNameHint.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get fullNameHint;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get haveAccount;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @homeCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get homeCategories;

  /// No description provided for @homeEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'No products are available yet. Check back soon.'**
  String get homeEmptyBody;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'The store is getting ready'**
  String get homeEmptyTitle;

  /// No description provided for @homeFeatured.
  ///
  /// In en, this message translates to:
  /// **'Featured products'**
  String get homeFeatured;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello'**
  String get homeGreeting;

  /// No description provided for @homeHeroEyebrow.
  ///
  /// In en, this message translates to:
  /// **'Featured offer'**
  String get homeHeroEyebrow;

  /// No description provided for @homeLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'We could not load the store'**
  String get homeLoadErrorTitle;

  /// No description provided for @homeLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading the store'**
  String get homeLoading;

  /// No description provided for @homeNewArrivals.
  ///
  /// In en, this message translates to:
  /// **'New arrivals'**
  String get homeNewArrivals;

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

  /// No description provided for @languageSpanish.
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get languageSpanish;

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

  /// No description provided for @navTabWithCount.
  ///
  /// In en, this message translates to:
  /// **'{label}, {count}'**
  String navTabWithCount(String label, int count);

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

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @noAccountYet.
  ///
  /// In en, this message translates to:
  /// **'New to Matjary?'**
  String get noAccountYet;

  /// No description provided for @outOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get outOfStock;

  /// No description provided for @variantOutOfStockSemantics.
  ///
  /// In en, this message translates to:
  /// **'{label}, out of stock'**
  String variantOutOfStockSemantics(String label);

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get passwordHint;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone (optional)'**
  String get phone;

  /// No description provided for @phoneHint.
  ///
  /// In en, this message translates to:
  /// **'01xxxxxxxxx'**
  String get phoneHint;

  /// No description provided for @productAvailability.
  ///
  /// In en, this message translates to:
  /// **'Availability'**
  String get productAvailability;

  /// No description provided for @productCardSemantics.
  ///
  /// In en, this message translates to:
  /// **'{name}, {price}'**
  String productCardSemantics(String name, String price);

  /// No description provided for @productCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get productCategory;

  /// No description provided for @productDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get productDescription;

  /// No description provided for @productDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Product details'**
  String get productDetailsTitle;

  /// No description provided for @productGallerySemantics.
  ///
  /// In en, this message translates to:
  /// **'Image {current} of {total}'**
  String productGallerySemantics(int current, int total);

  /// No description provided for @productInStock.
  ///
  /// In en, this message translates to:
  /// **'In stock: {count}'**
  String productInStock(int count);

  /// No description provided for @productLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'We could not load this product'**
  String get productLoadErrorTitle;

  /// No description provided for @productLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading the product'**
  String get productLoading;

  /// No description provided for @productLowStock.
  ///
  /// In en, this message translates to:
  /// **'Only {count} left'**
  String productLowStock(int count);

  /// No description provided for @productOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get productOptions;

  /// No description provided for @productRatingCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 rating} other{{count} ratings}}'**
  String productRatingCount(int count);

  /// No description provided for @productSimilar.
  ///
  /// In en, this message translates to:
  /// **'Similar products'**
  String get productSimilar;

  /// No description provided for @productYouSave.
  ///
  /// In en, this message translates to:
  /// **'You save {amount}'**
  String productYouSave(Object amount);

  /// No description provided for @profileGuestBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in to save your wishlist and cart, place orders and track them. Browsing stays open without an account.'**
  String get profileGuestBody;

  /// No description provided for @profileGuestTitle.
  ///
  /// In en, this message translates to:
  /// **'You are browsing as a guest'**
  String get profileGuestTitle;

  /// No description provided for @profileLoadError.
  ///
  /// In en, this message translates to:
  /// **'We could not load your profile.'**
  String get profileLoadError;

  /// No description provided for @profileLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your profile'**
  String get profileLoading;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved.'**
  String get profileSaved;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @resetPasswordAction.
  ///
  /// In en, this message translates to:
  /// **'Save new password'**
  String get resetPasswordAction;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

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

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search products'**
  String get searchHint;

  /// No description provided for @sendResetCode.
  ///
  /// In en, this message translates to:
  /// **'Send reset code'**
  String get sendResetCode;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'You can sign back in any time. Your wishlist, cart and orders stay saved on your account.'**
  String get signOutConfirmBody;

  /// No description provided for @signOutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutConfirmTitle;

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

  /// No description provided for @validationCityRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your city or area.'**
  String get validationCityRequired;

  /// No description provided for @validationConfirmRequired.
  ///
  /// In en, this message translates to:
  /// **'Repeat the password.'**
  String get validationConfirmRequired;

  /// No description provided for @validationEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get validationEmailInvalid;

  /// No description provided for @validationEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your email.'**
  String get validationEmailRequired;

  /// No description provided for @validationGovernorateRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose your governorate.'**
  String get validationGovernorateRequired;

  /// No description provided for @validationNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your name.'**
  String get validationNameRequired;

  /// No description provided for @validationPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get validationPasswordRequired;

  /// No description provided for @validationPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 6 characters.'**
  String get validationPasswordTooShort;

  /// No description provided for @validationPasswordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get validationPasswordsDoNotMatch;

  /// No description provided for @validationPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Egyptian mobile number, e.g. 01012345678.'**
  String get validationPhoneInvalid;

  /// No description provided for @validationPhoneRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the phone number the courier can reach.'**
  String get validationPhoneRequired;

  /// No description provided for @validationStreetRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your street address.'**
  String get validationStreetRequired;

  /// No description provided for @wishlistBrowseProducts.
  ///
  /// In en, this message translates to:
  /// **'Browse products'**
  String get wishlistBrowseProducts;

  /// No description provided for @wishlistCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 saved product} other{{count} saved products}}'**
  String wishlistCount(num count);

  /// No description provided for @wishlistEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on any product to keep it here for later.'**
  String get wishlistEmptyBody;

  /// No description provided for @wishlistEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your wishlist is empty'**
  String get wishlistEmptyTitle;

  /// No description provided for @wishlistLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'We could not load your wishlist'**
  String get wishlistLoadErrorTitle;

  /// No description provided for @wishlistLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your wishlist'**
  String get wishlistLoading;

  /// No description provided for @wishlistRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from wishlist'**
  String get wishlistRemove;

  /// No description provided for @wishlistRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed from your wishlist'**
  String get wishlistRemoved;

  /// No description provided for @wishlistSave.
  ///
  /// In en, this message translates to:
  /// **'Save to wishlist'**
  String get wishlistSave;

  /// No description provided for @wishlistSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to your wishlist'**
  String get wishlistSaved;

  /// No description provided for @wishlistTitle.
  ///
  /// In en, this message translates to:
  /// **'Wishlist'**
  String get wishlistTitle;

  /// No description provided for @failurePaymentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Online payment is not available right now. Try again in a moment, or leave and your items go back to your cart.'**
  String get failurePaymentUnavailable;

  /// No description provided for @checkoutPayCard.
  ///
  /// In en, this message translates to:
  /// **'Card (Visa / Mastercard)'**
  String get checkoutPayCard;

  /// No description provided for @checkoutPayCardBody.
  ///
  /// In en, this message translates to:
  /// **'Pay securely online through Paymob.'**
  String get checkoutPayCardBody;

  /// No description provided for @checkoutPayWallet.
  ///
  /// In en, this message translates to:
  /// **'Mobile wallet'**
  String get checkoutPayWallet;

  /// No description provided for @checkoutPayWalletBody.
  ///
  /// In en, this message translates to:
  /// **'Vodafone Cash, Orange Cash, e& money and more, through Paymob.'**
  String get checkoutPayWalletBody;

  /// No description provided for @checkoutTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get checkoutTotal;

  /// No description provided for @paymentOpeningTitle.
  ///
  /// In en, this message translates to:
  /// **'Opening secure payment…'**
  String get paymentOpeningTitle;

  /// No description provided for @paymentOpeningBody.
  ///
  /// In en, this message translates to:
  /// **'Keep the app open while Paymob loads.'**
  String get paymentOpeningBody;

  /// No description provided for @paymentVerifyingTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirming your payment…'**
  String get paymentVerifyingTitle;

  /// No description provided for @paymentVerifyingBody.
  ///
  /// In en, this message translates to:
  /// **'We are checking with Paymob. This usually takes a few seconds.'**
  String get paymentVerifyingBody;

  /// No description provided for @paymentFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment did not go through'**
  String get paymentFailedTitle;

  /// No description provided for @paymentFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Your order is unpaid. Try again, or leave and your items go back to your cart — you will not be charged twice for the same order.'**
  String get paymentFailedBody;

  /// No description provided for @paymentCancelledTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment cancelled'**
  String get paymentCancelledTitle;

  /// No description provided for @paymentCancelledBody.
  ///
  /// In en, this message translates to:
  /// **'Your order is unpaid. Try again whenever you are ready, or leave and your items go back to your cart.'**
  String get paymentCancelledBody;

  /// No description provided for @paymentPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Still confirming your payment'**
  String get paymentPendingTitle;

  /// No description provided for @paymentPendingBody.
  ///
  /// In en, this message translates to:
  /// **'Paymob has not confirmed yet. Check again in a moment before paying again, so you are not charged twice.'**
  String get paymentPendingBody;

  /// No description provided for @paymentUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Online payment unavailable'**
  String get paymentUnavailableTitle;

  /// No description provided for @paymentRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get paymentRetry;

  /// No description provided for @paymentCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get paymentCheckAgain;

  /// No description provided for @paymentLeavePendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment still confirming'**
  String get paymentLeavePendingTitle;

  /// No description provided for @paymentLeavePendingBody.
  ///
  /// In en, this message translates to:
  /// **'Paymob has not confirmed this payment yet, so leaving will not cancel the order or return your items to the cart. If the payment goes through, your order will be prepared.'**
  String get paymentLeavePendingBody;

  /// No description provided for @paymentLeaveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Leave anyway'**
  String get paymentLeaveAnyway;

  /// No description provided for @paymentStay.
  ///
  /// In en, this message translates to:
  /// **'Stay and check'**
  String get paymentStay;

  /// No description provided for @paymentRestoringCart.
  ///
  /// In en, this message translates to:
  /// **'Returning your items to your cart…'**
  String get paymentRestoringCart;

  /// No description provided for @failurePaymentAlreadyPaid.
  ///
  /// In en, this message translates to:
  /// **'This order was already paid.'**
  String get failurePaymentAlreadyPaid;

  /// No description provided for @failurePaymentStillConfirming.
  ///
  /// In en, this message translates to:
  /// **'Your payment is still being confirmed. Check again in a moment.'**
  String get failurePaymentStillConfirming;

  /// No description provided for @paymentPaidBody.
  ///
  /// In en, this message translates to:
  /// **'Your payment of {amount} is confirmed. We will prepare your order right away.'**
  String paymentPaidBody(String amount);

  /// No description provided for @ordersTitle.
  ///
  /// In en, this message translates to:
  /// **'My orders'**
  String get ordersTitle;

  /// No description provided for @ordersLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your orders'**
  String get ordersLoading;

  /// No description provided for @ordersEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No orders yet'**
  String get ordersEmptyTitle;

  /// No description provided for @ordersEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Place your first order and it will show up here, ready to track until it arrives.'**
  String get ordersEmptyBody;

  /// No description provided for @ordersLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'We could not load your orders'**
  String get ordersLoadErrorTitle;

  /// No description provided for @ordersTrack.
  ///
  /// In en, this message translates to:
  /// **'Track order'**
  String get ordersTrack;

  /// No description provided for @ordersViewDetails.
  ///
  /// In en, this message translates to:
  /// **'View order details'**
  String get ordersViewDetails;

  /// No description provided for @orderPlacedOn.
  ///
  /// In en, this message translates to:
  /// **'Placed {date}'**
  String orderPlacedOn(String date);

  /// No description provided for @orderStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Awaiting confirmation'**
  String get orderStatusPending;

  /// No description provided for @orderStatusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get orderStatusConfirmed;

  /// No description provided for @orderStatusPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing'**
  String get orderStatusPreparing;

  /// No description provided for @orderStatusShipped.
  ///
  /// In en, this message translates to:
  /// **'Out for delivery'**
  String get orderStatusShipped;

  /// No description provided for @orderStatusDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get orderStatusDelivered;

  /// No description provided for @orderStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get orderStatusCancelled;

  /// No description provided for @orderPaymentCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get orderPaymentCard;

  /// No description provided for @orderPaymentWallet.
  ///
  /// In en, this message translates to:
  /// **'Mobile wallet'**
  String get orderPaymentWallet;

  /// No description provided for @orderPaymentStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Payment pending'**
  String get orderPaymentStatusPending;

  /// No description provided for @orderPaymentStatusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get orderPaymentStatusPaid;

  /// No description provided for @orderPaymentStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Payment failed'**
  String get orderPaymentStatusFailed;

  /// No description provided for @orderPaymentStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Payment cancelled'**
  String get orderPaymentStatusCancelled;

  /// No description provided for @orderPaymentStatusRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get orderPaymentStatusRefunded;

  /// No description provided for @orderDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Order details'**
  String get orderDetailsTitle;

  /// No description provided for @orderDetailsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading order details'**
  String get orderDetailsLoading;

  /// No description provided for @orderNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'This order was not found'**
  String get orderNotFoundTitle;

  /// No description provided for @orderNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'It may belong to another account, or the link is wrong. Go back to your orders and pick one from there.'**
  String get orderNotFoundBody;

  /// No description provided for @orderTimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Order status'**
  String get orderTimelineTitle;

  /// No description provided for @orderItemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Order items'**
  String get orderItemsTitle;

  /// No description provided for @orderPromoApplied.
  ///
  /// In en, this message translates to:
  /// **'Promo code {code}'**
  String orderPromoApplied(String code);

  /// No description provided for @orderDeliveryNotes.
  ///
  /// In en, this message translates to:
  /// **'Delivery notes: {notes}'**
  String orderDeliveryNotes(String notes);

  /// No description provided for @orderCancelledBanner.
  ///
  /// In en, this message translates to:
  /// **'This order was cancelled and its items went back to stock.'**
  String get orderCancelledBanner;

  /// No description provided for @orderDeliveredBanner.
  ///
  /// In en, this message translates to:
  /// **'Your order arrived. Enjoy your purchase!'**
  String get orderDeliveredBanner;

  /// No description provided for @orderCancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel order'**
  String get orderCancelButton;

  /// No description provided for @orderCancelConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this order?'**
  String get orderCancelConfirmTitle;

  /// No description provided for @orderCancelConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The order is not confirmed yet, so cancelling returns its items to stock and you will not be charged.'**
  String get orderCancelConfirmBody;

  /// No description provided for @orderKeepButton.
  ///
  /// In en, this message translates to:
  /// **'Keep order'**
  String get orderKeepButton;

  /// No description provided for @orderCancelledSuccess.
  ///
  /// In en, this message translates to:
  /// **'Your order was cancelled.'**
  String get orderCancelledSuccess;

  /// No description provided for @orderTrackingTitle.
  ///
  /// In en, this message translates to:
  /// **'Delivery tracking'**
  String get orderTrackingTitle;

  /// No description provided for @orderCourierName.
  ///
  /// In en, this message translates to:
  /// **'Courier: {name}'**
  String orderCourierName(String name);

  /// No description provided for @orderCourierPhone.
  ///
  /// In en, this message translates to:
  /// **'Courier phone: {phone}'**
  String orderCourierPhone(String phone);

  /// No description provided for @orderEta.
  ///
  /// In en, this message translates to:
  /// **'Expected by {time}'**
  String orderEta(String time);

  /// No description provided for @orderTrackingWaiting.
  ///
  /// In en, this message translates to:
  /// **'No courier assigned yet. Once the order is being prepared, their location will appear here on the map.'**
  String get orderTrackingWaiting;

  /// No description provided for @orderTrackingNoPin.
  ///
  /// In en, this message translates to:
  /// **'We do not have a pin for this delivery address, so we cannot draw the map. The order status above still updates live.'**
  String get orderTrackingNoPin;

  /// No description provided for @orderDeliveryPin.
  ///
  /// In en, this message translates to:
  /// **'Delivery location'**
  String get orderDeliveryPin;

  /// No description provided for @orderCourierPin.
  ///
  /// In en, this message translates to:
  /// **'Courier location'**
  String get orderCourierPin;

  /// No description provided for @orderSimulateButton.
  ///
  /// In en, this message translates to:
  /// **'Try the delivery simulation'**
  String get orderSimulateButton;

  /// No description provided for @orderSimulateBody.
  ///
  /// In en, this message translates to:
  /// **'This is a demo courier simulation: the order gets confirmed and prepared, and the courier moves on the map until it reaches you.'**
  String get orderSimulateBody;

  /// No description provided for @orderSimulateStop.
  ///
  /// In en, this message translates to:
  /// **'Stop simulation'**
  String get orderSimulateStop;

  /// No description provided for @orderSimulating.
  ///
  /// In en, this message translates to:
  /// **'Simulating… the courier is moving'**
  String get orderSimulating;

  /// No description provided for @profileOrders.
  ///
  /// In en, this message translates to:
  /// **'My orders'**
  String get profileOrders;

  /// No description provided for @profileOrdersBody.
  ///
  /// In en, this message translates to:
  /// **'Track your orders and delivery live'**
  String get profileOrdersBody;

  /// No description provided for @failureOrderNotCancellable.
  ///
  /// In en, this message translates to:
  /// **'This order cannot be cancelled now because it was confirmed or is already being prepared.'**
  String get failureOrderNotCancellable;

  /// No description provided for @failureSimulationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The delivery simulation is not available for this order right now.'**
  String get failureSimulationUnavailable;

  /// No description provided for @profileAddresses.
  ///
  /// In en, this message translates to:
  /// **'My addresses'**
  String get profileAddresses;

  /// No description provided for @profileAddressesBody.
  ///
  /// In en, this message translates to:
  /// **'Your saved delivery addresses'**
  String get profileAddressesBody;

  /// No description provided for @addressesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved addresses yet'**
  String get addressesEmptyTitle;

  /// No description provided for @addressesLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your addresses'**
  String get addressesLoading;

  /// No description provided for @addressesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add your first delivery address and checkout will be faster next time.'**
  String get addressesEmptyBody;

  /// No description provided for @addressesAdd.
  ///
  /// In en, this message translates to:
  /// **'Add address'**
  String get addressesAdd;

  /// No description provided for @addressesEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit address'**
  String get addressesEdit;

  /// No description provided for @addressDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving?'**
  String get addressDiscardTitle;

  /// No description provided for @addressDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes. If you leave now, they will be lost.'**
  String get addressDiscardBody;

  /// No description provided for @addressDiscardConfirm.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving'**
  String get addressDiscardConfirm;

  /// No description provided for @addressDiscardStay.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get addressDiscardStay;

  /// No description provided for @addressesDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete address'**
  String get addressesDelete;

  /// No description provided for @addressesDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this address?'**
  String get addressesDeleteConfirmTitle;

  /// No description provided for @addressesDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This address will be removed from your account. Past orders keep their delivery details.'**
  String get addressesDeleteConfirmBody;

  /// No description provided for @addressesDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get addressesDefault;

  /// No description provided for @addressesSetDefault.
  ///
  /// In en, this message translates to:
  /// **'Set as default'**
  String get addressesSetDefault;

  /// No description provided for @addressesMakeDefault.
  ///
  /// In en, this message translates to:
  /// **'Make this my default address'**
  String get addressesMakeDefault;

  /// No description provided for @addressesSaved.
  ///
  /// In en, this message translates to:
  /// **'Address saved.'**
  String get addressesSaved;

  /// No description provided for @addressesDeleted.
  ///
  /// In en, this message translates to:
  /// **'Address deleted.'**
  String get addressesDeleted;

  /// No description provided for @addressesDefaultUpdated.
  ///
  /// In en, this message translates to:
  /// **'Default address updated.'**
  String get addressesDefaultUpdated;

  /// No description provided for @addressesLoadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'We could not load your addresses'**
  String get addressesLoadErrorTitle;

  /// No description provided for @addressLabel.
  ///
  /// In en, this message translates to:
  /// **'Address label (optional)'**
  String get addressLabel;

  /// No description provided for @addressLabelHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Home, Work'**
  String get addressLabelHint;

  /// No description provided for @checkoutSavedAddresses.
  ///
  /// In en, this message translates to:
  /// **'Saved addresses'**
  String get checkoutSavedAddresses;

  /// No description provided for @checkoutUseNewAddress.
  ///
  /// In en, this message translates to:
  /// **'Add a new address'**
  String get checkoutUseNewAddress;

  /// No description provided for @checkoutAddressFromProfile.
  ///
  /// In en, this message translates to:
  /// **'Name and phone come from your account details.'**
  String get checkoutAddressFromProfile;

  /// No description provided for @profileEmailHint.
  ///
  /// In en, this message translates to:
  /// **'Your email cannot be changed here.'**
  String get profileEmailHint;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;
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
      <String>['ar', 'en', 'es'].contains(locale.languageCode);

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
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
