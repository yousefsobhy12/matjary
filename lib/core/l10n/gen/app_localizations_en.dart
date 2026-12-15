// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Matjary';

  @override
  String get authConfirmationRequired =>
      'Account created. Enter the 6-digit code we sent to your email.';

  @override
  String get authAccountReady => 'Account created. Sign in to continue.';

  @override
  String get authEmailVerified => 'Email verified. Sign in to continue.';

  @override
  String get authOtpCode => 'Verification code';

  @override
  String get authOtpCodeHint => '6 digits';

  @override
  String get authOtpInvalidLength => 'Enter the 6-digit code.';

  @override
  String get authOtpResend => 'Resend code';

  @override
  String authOtpResendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get authOtpResent => 'A new code is on its way to your email.';

  @override
  String authOtpSubtitle(String email) {
    return 'We sent a 6-digit code to $email. Enter it here to confirm your account.';
  }

  @override
  String get authOtpTitle => 'Check your email';

  @override
  String get authOtpVerify => 'Verify email';

  @override
  String get authForgotSubtitle =>
      'Enter your account email and we will send you a 6-digit code to set a new password.';

  @override
  String get authForgotTitle => 'Forgot password';

  @override
  String get authLoginSubtitle =>
      'Sign in to see your wishlist, cart and orders.';

  @override
  String get authLoginTitle => 'Welcome back';

  @override
  String get authPasswordUpdated =>
      'Password updated. Sign in with your new password.';

  @override
  String get authRegisterSubtitle =>
      'Create an account to save your wishlist, cart and orders.';

  @override
  String get authRegisterTitle => 'Create account';

  @override
  String get authResetEmailSent =>
      'If this email has an account, a 6-digit reset code is on its way. Check your inbox.';

  @override
  String authResetSubtitle(String email) {
    return 'Enter the 6-digit code sent to $email and choose a new password.';
  }

  @override
  String get authResetTitle => 'Set a new password';

  @override
  String get back => 'Back';

  @override
  String get backToHome => 'Back to home';

  @override
  String get backToSignIn => 'Back to sign in';

  @override
  String get cancel => 'Cancel';

  @override
  String get cartAddToCart => 'Add to cart';

  @override
  String get cartAdded => 'Added to cart';

  @override
  String get cartBrowseProducts => 'Browse products';

  @override
  String get cartCheckout => 'Checkout';

  @override
  String get cartDiscount => 'Discount';

  @override
  String get cartEmptyBody =>
      'Add products from the store and they will wait for you here.';

  @override
  String get cartEmptyTitle => 'Your cart is empty';

  @override
  String cartItemsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get cartLoadErrorTitle => 'We could not load your cart';

  @override
  String get cartLoading => 'Loading your cart';

  @override
  String get cartPromoApply => 'Apply';

  @override
  String get cartPromoHint => 'e.g. WELCOME10';

  @override
  String get cartPromoInvalid => 'This code is not valid for this cart.';

  @override
  String get cartPromoLabel => 'Promo code';

  @override
  String get cartPromoRemove => 'Remove code';

  @override
  String get cartQuantityDecrease => 'Decrease quantity';

  @override
  String get cartQuantityIncrease => 'Increase quantity';

  @override
  String get cartRemove => 'Remove';

  @override
  String get cartRemoved => 'Removed from cart';

  @override
  String get cartSubtotal => 'Subtotal';

  @override
  String get cartTitle => 'Cart';

  @override
  String get cartTotal => 'Total';

  @override
  String get cartUndo => 'Undo';

  @override
  String get cartViewCart => 'View cart';

  @override
  String get catalogAllCategories => 'All';

  @override
  String get catalogClearFilters => 'Clear filters';

  @override
  String get catalogClearSearch => 'Clear search';

  @override
  String get catalogEmptyBody =>
      'Try a different search or loosen the filters.';

  @override
  String get catalogEmptyTitle => 'No matching products';

  @override
  String get catalogFilterPrice => 'Price range';

  @override
  String get catalogFilters => 'Filters';

  @override
  String get catalogInStockOnly => 'In stock only';

  @override
  String get catalogLoadErrorTitle => 'We could not load the catalog';

  @override
  String get catalogLoading => 'Loading the catalog';

  @override
  String get catalogLoadingMore => 'Loading more products';

  @override
  String get catalogMinRating => 'Rating';

  @override
  String get catalogPriceAny => 'Any price';

  @override
  String catalogPriceOver(String amount) {
    return 'Over $amount';
  }

  @override
  String catalogPriceRange(String min, String max) {
    return '$min – $max';
  }

  @override
  String catalogPriceUpTo(String amount) {
    return 'Up to $amount';
  }

  @override
  String catalogRatingAndUp(String rating) {
    return '$rating & up';
  }

  @override
  String get catalogRatingAny => 'Any rating';

  @override
  String catalogResultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products',
      one: '1 product',
    );
    return '$_temp0';
  }

  @override
  String get catalogShowResults => 'Show results';

  @override
  String get catalogSort => 'Sort';

  @override
  String get catalogSortNewest => 'Newest first';

  @override
  String get catalogSortPriceHigh => 'Price: high to low';

  @override
  String get catalogSortPriceLow => 'Price: low to high';

  @override
  String get catalogSortTopRated => 'Top rated';

  @override
  String get catalogTitle => 'Catalog';

  @override
  String get checkoutAddressTitle => 'Delivery address';

  @override
  String get checkoutApartment => 'Apartment';

  @override
  String get checkoutBuilding => 'Building';

  @override
  String get checkoutCashOnDelivery => 'Cash on delivery';

  @override
  String get checkoutCashOnDeliveryBody =>
      'Pay in cash when your order arrives.';

  @override
  String get checkoutCity => 'City / area';

  @override
  String get checkoutCityHint => 'e.g. Nasr City';

  @override
  String get checkoutContinueShopping => 'Continue shopping';

  @override
  String checkoutDeliveryDays(int min, int max) {
    return 'Delivery in $min–$max days';
  }

  @override
  String get checkoutEmptyBody =>
      'Add products to your cart first, then come back to check out.';

  @override
  String get checkoutEmptyTitle => 'Nothing to check out';

  @override
  String get checkoutFloor => 'Floor';

  @override
  String get checkoutGovernorate => 'Governorate';

  @override
  String get checkoutItemsTitle => 'Your items';

  @override
  String get checkoutLoadErrorTitle => 'We could not load checkout';

  @override
  String get checkoutLoading => 'Loading checkout';

  @override
  String get checkoutLocationOpenSettings => 'Open settings';

  @override
  String get checkoutLocationPermissionDenied =>
      'Location permission denied. You can still drop the pin manually.';

  @override
  String get checkoutLocationPermissionDeniedForever =>
      'Location permission is blocked. Allow it in settings, or drop the pin manually.';

  @override
  String get checkoutLocationServiceOff =>
      'Location is off. Turn it on, or drop the pin manually.';

  @override
  String get checkoutLocationUnavailable =>
      'Could not get your location. Try again, or drop the pin manually.';

  @override
  String get checkoutMapAttribution => '© OpenStreetMap contributors';

  @override
  String get checkoutMapHint =>
      'Drag the map, tap it, or use my location to drop the pin on your door.';

  @override
  String get checkoutMapMyLocation => 'My location';

  @override
  String get checkoutMapPinRequired =>
      'Drop the pin on your delivery location first.';

  @override
  String get checkoutMapTitle => 'Pin your location';

  @override
  String get checkoutMapZoomIn => 'Zoom in';

  @override
  String get checkoutMapZoomOut => 'Zoom out';

  @override
  String get checkoutNotes => 'Delivery notes (optional)';

  @override
  String get checkoutNotesHint => 'Anything the courier should know';

  @override
  String checkoutOrderNumber(String number) {
    return 'Order number: $number';
  }

  @override
  String get checkoutPaymentTitle => 'Payment';

  @override
  String get checkoutPhone => 'Phone number';

  @override
  String get checkoutPlaceOrder => 'Place order';

  @override
  String get checkoutPlacingOrder => 'Placing your order…';

  @override
  String get checkoutRecipientName => 'Recipient name';

  @override
  String get checkoutShipping => 'Shipping';

  @override
  String get checkoutStreet => 'Street address';

  @override
  String get checkoutStreetHint => 'Street name and number';

  @override
  String checkoutSuccessBody(String amount) {
    return 'Your order is confirmed. Pay $amount in cash when it arrives.';
  }

  @override
  String get checkoutSuccessTitle => 'Order placed';

  @override
  String get checkoutSummaryTitle => 'Order summary';

  @override
  String get checkoutTitle => 'Checkout';

  @override
  String get checkoutTotalToPay => 'Total to pay on delivery';

  @override
  String get close => 'Close';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get createAccount => 'Create account';

  @override
  String get currencyEgp => 'EGP';

  @override
  String discountBadge(int percent) {
    return '-$percent%';
  }

  @override
  String get editProfile => 'Edit profile';

  @override
  String get email => 'Email';

  @override
  String get emailHint => 'you@example.com';

  @override
  String get failureAddressNotFound =>
      'That delivery address is no longer saved. Enter it again and retry.';

  @override
  String get failureConfiguration =>
      'This build is not connected to the store yet. Run it with the store configuration to load products and account features.';

  @override
  String get failureEmailAlreadyRegistered =>
      'This email already has an account. Try signing in instead.';

  @override
  String get failureEmailNotConfirmed =>
      'Confirm your email first with the 6-digit code, then sign in.';

  @override
  String get failureInvalidOtp =>
      'That code is incorrect or expired. Check it and try again.';

  @override
  String get failureEmptyCart =>
      'Your cart is empty, so there is nothing to order.';

  @override
  String get failureInsufficientStock =>
      'Some items no longer have enough stock. Review your cart and try again.';

  @override
  String get failureInvalidCredentials => 'Email or password is incorrect.';

  @override
  String get failureInvalidPromo =>
      'That promo code is no longer valid. It was removed — place the order again to continue without it.';

  @override
  String get failureNetwork =>
      'No connection. Check your internet and try again.';

  @override
  String get failureNotFound => 'This product is no longer available.';

  @override
  String get failureProductUnavailable =>
      'An item in your cart is no longer available. Review your cart and try again.';

  @override
  String get failureRateLimit =>
      'Too many attempts. Wait a little and try again.';

  @override
  String get failureServer =>
      'The store server could not complete this. Try again shortly.';

  @override
  String get failureSessionExpired => 'Your session expired. Sign in again.';

  @override
  String get failureShippingUnavailable =>
      'Delivery to this governorate is not available right now.';

  @override
  String get failureStockLimit => 'No more of this item in stock.';

  @override
  String get failureUnexpected => 'Something went wrong. Try again.';

  @override
  String get failureWeakPassword =>
      'This password is too weak. Use at least 6 characters.';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get fullName => 'Full name';

  @override
  String get fullNameHint => 'Your name';

  @override
  String get haveAccount => 'Already have an account?';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get homeCategories => 'Categories';

  @override
  String get homeEmptyBody => 'No products are available yet. Check back soon.';

  @override
  String get homeEmptyTitle => 'The store is getting ready';

  @override
  String get homeFeatured => 'Featured products';

  @override
  String get homeGreeting => 'Hello';

  @override
  String get homeHeroEyebrow => 'Featured offer';

  @override
  String get homeLoadErrorTitle => 'We could not load the store';

  @override
  String get homeLoading => 'Loading the store';

  @override
  String get homeNewArrivals => 'New arrivals';

  @override
  String get language => 'Language';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languageToggleTooltip => 'Switch language';

  @override
  String get navCart => 'Cart';

  @override
  String navTabWithCount(String label, int count) {
    return '$label, $count';
  }

  @override
  String get navCatalog => 'Catalog';

  @override
  String get navHome => 'Home';

  @override
  String get navProfile => 'Profile';

  @override
  String get navWishlist => 'Wishlist';

  @override
  String get newPassword => 'New password';

  @override
  String get noAccountYet => 'New to Matjary?';

  @override
  String get outOfStock => 'Out of stock';

  @override
  String variantOutOfStockSemantics(String label) {
    return '$label, out of stock';
  }

  @override
  String get password => 'Password';

  @override
  String get passwordHint => 'At least 6 characters';

  @override
  String get phone => 'Phone (optional)';

  @override
  String get phoneHint => '01xxxxxxxxx';

  @override
  String get productAvailability => 'Availability';

  @override
  String productCardSemantics(String name, String price) {
    return '$name, $price';
  }

  @override
  String get productCategory => 'Category';

  @override
  String get productDescription => 'Description';

  @override
  String get productDetailsTitle => 'Product details';

  @override
  String productGallerySemantics(int current, int total) {
    return 'Image $current of $total';
  }

  @override
  String productInStock(int count) {
    return 'In stock: $count';
  }

  @override
  String get productLoadErrorTitle => 'We could not load this product';

  @override
  String get productLoading => 'Loading the product';

  @override
  String productLowStock(int count) {
    return 'Only $count left';
  }

  @override
  String get productOptions => 'Options';

  @override
  String productRatingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ratings',
      one: '1 rating',
    );
    return '$_temp0';
  }

  @override
  String get productSimilar => 'Similar products';

  @override
  String productYouSave(Object amount) {
    return 'You save $amount';
  }

  @override
  String get profileGuestBody =>
      'Sign in to save your wishlist and cart, place orders and track them. Browsing stays open without an account.';

  @override
  String get profileGuestTitle => 'You are browsing as a guest';

  @override
  String get profileLoadError => 'We could not load your profile.';

  @override
  String get profileLoading => 'Loading your profile';

  @override
  String get profileSaved => 'Profile saved.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get resetPasswordAction => 'Save new password';

  @override
  String get retry => 'Try again';

  @override
  String get routeErrorBody => 'This link does not lead anywhere in Matjary.';

  @override
  String get routeErrorTitle => 'Page not found';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get searchHint => 'Search products';

  @override
  String get sendResetCode => 'Send reset code';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get showPassword => 'Show password';

  @override
  String get signIn => 'Sign in';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutConfirmBody =>
      'You can sign back in any time. Your wishlist, cart and orders stay saved on your account.';

  @override
  String get signOutConfirmTitle => 'Sign out?';

  @override
  String get theme => 'Theme';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get themeSystem => 'System';

  @override
  String get themeToggleTooltip => 'Switch theme';

  @override
  String get validationCityRequired => 'Enter your city or area.';

  @override
  String get validationConfirmRequired => 'Repeat the password.';

  @override
  String get validationEmailInvalid => 'Enter a valid email address.';

  @override
  String get validationEmailRequired => 'Enter your email.';

  @override
  String get validationGovernorateRequired => 'Choose your governorate.';

  @override
  String get validationNameRequired => 'Enter your name.';

  @override
  String get validationPasswordRequired => 'Enter your password.';

  @override
  String get validationPasswordTooShort => 'Use at least 6 characters.';

  @override
  String get validationPasswordsDoNotMatch => 'Passwords do not match.';

  @override
  String get validationPhoneInvalid =>
      'Enter a valid Egyptian mobile number, e.g. 01012345678.';

  @override
  String get validationPhoneRequired =>
      'Enter the phone number the courier can reach.';

  @override
  String get validationStreetRequired => 'Enter your street address.';

  @override
  String get wishlistBrowseProducts => 'Browse products';

  @override
  String wishlistCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saved products',
      one: '1 saved product',
    );
    return '$_temp0';
  }

  @override
  String get wishlistEmptyBody =>
      'Tap the heart on any product to keep it here for later.';

  @override
  String get wishlistEmptyTitle => 'Your wishlist is empty';

  @override
  String get wishlistLoadErrorTitle => 'We could not load your wishlist';

  @override
  String get wishlistLoading => 'Loading your wishlist';

  @override
  String get wishlistRemove => 'Remove from wishlist';

  @override
  String get wishlistRemoved => 'Removed from your wishlist';

  @override
  String get wishlistSave => 'Save to wishlist';

  @override
  String get wishlistSaved => 'Saved to your wishlist';

  @override
  String get wishlistTitle => 'Wishlist';

  @override
  String get failurePaymentUnavailable =>
      'Online payment is not available right now. Try again in a moment, or leave and your items go back to your cart.';

  @override
  String get checkoutPayCard => 'Card (Visa / Mastercard)';

  @override
  String get checkoutPayCardBody => 'Pay securely online through Paymob.';

  @override
  String get checkoutPayWallet => 'Mobile wallet';

  @override
  String get checkoutPayWalletBody =>
      'Vodafone Cash, Orange Cash, e& money and more, through Paymob.';

  @override
  String get checkoutTotal => 'Total';

  @override
  String get paymentOpeningTitle => 'Opening secure payment…';

  @override
  String get paymentOpeningBody => 'Keep the app open while Paymob loads.';

  @override
  String get paymentVerifyingTitle => 'Confirming your payment…';

  @override
  String get paymentVerifyingBody =>
      'We are checking with Paymob. This usually takes a few seconds.';

  @override
  String get paymentFailedTitle => 'Payment did not go through';

  @override
  String get paymentFailedBody =>
      'Your order is unpaid. Try again, or leave and your items go back to your cart — you will not be charged twice for the same order.';

  @override
  String get paymentCancelledTitle => 'Payment cancelled';

  @override
  String get paymentCancelledBody =>
      'Your order is unpaid. Try again whenever you are ready, or leave and your items go back to your cart.';

  @override
  String get paymentPendingTitle => 'Still confirming your payment';

  @override
  String get paymentPendingBody =>
      'Paymob has not confirmed yet. Check again in a moment before paying again, so you are not charged twice.';

  @override
  String get paymentUnavailableTitle => 'Online payment unavailable';

  @override
  String get paymentRetry => 'Try again';

  @override
  String get paymentCheckAgain => 'Check again';

  @override
  String get paymentLeavePendingTitle => 'Payment still confirming';

  @override
  String get paymentLeavePendingBody =>
      'Paymob has not confirmed this payment yet, so leaving will not cancel the order or return your items to the cart. If the payment goes through, your order will be prepared.';

  @override
  String get paymentLeaveAnyway => 'Leave anyway';

  @override
  String get paymentStay => 'Stay and check';

  @override
  String get paymentRestoringCart => 'Returning your items to your cart…';

  @override
  String get failurePaymentAlreadyPaid => 'This order was already paid.';

  @override
  String get failurePaymentStillConfirming =>
      'Your payment is still being confirmed. Check again in a moment.';

  @override
  String paymentPaidBody(String amount) {
    return 'Your payment of $amount is confirmed. We will prepare your order right away.';
  }

  @override
  String get ordersTitle => 'My orders';

  @override
  String get ordersLoading => 'Loading your orders';

  @override
  String get ordersEmptyTitle => 'No orders yet';

  @override
  String get ordersEmptyBody =>
      'Place your first order and it will show up here, ready to track until it arrives.';

  @override
  String get ordersLoadErrorTitle => 'We could not load your orders';

  @override
  String get ordersTrack => 'Track order';

  @override
  String get ordersViewDetails => 'View order details';

  @override
  String orderPlacedOn(String date) {
    return 'Placed $date';
  }

  @override
  String get orderStatusPending => 'Awaiting confirmation';

  @override
  String get orderStatusConfirmed => 'Confirmed';

  @override
  String get orderStatusPreparing => 'Preparing';

  @override
  String get orderStatusShipped => 'Out for delivery';

  @override
  String get orderStatusDelivered => 'Delivered';

  @override
  String get orderStatusCancelled => 'Cancelled';

  @override
  String get orderPaymentCard => 'Card';

  @override
  String get orderPaymentWallet => 'Mobile wallet';

  @override
  String get orderPaymentStatusPending => 'Payment pending';

  @override
  String get orderPaymentStatusPaid => 'Paid';

  @override
  String get orderPaymentStatusFailed => 'Payment failed';

  @override
  String get orderPaymentStatusCancelled => 'Payment cancelled';

  @override
  String get orderPaymentStatusRefunded => 'Refunded';

  @override
  String get orderDetailsTitle => 'Order details';

  @override
  String get orderDetailsLoading => 'Loading order details';

  @override
  String get orderNotFoundTitle => 'This order was not found';

  @override
  String get orderNotFoundBody =>
      'It may belong to another account, or the link is wrong. Go back to your orders and pick one from there.';

  @override
  String get orderTimelineTitle => 'Order status';

  @override
  String get orderItemsTitle => 'Order items';

  @override
  String orderPromoApplied(String code) {
    return 'Promo code $code';
  }

  @override
  String orderDeliveryNotes(String notes) {
    return 'Delivery notes: $notes';
  }

  @override
  String get orderCancelledBanner =>
      'This order was cancelled and its items went back to stock.';

  @override
  String get orderDeliveredBanner => 'Your order arrived. Enjoy your purchase!';

  @override
  String get orderCancelButton => 'Cancel order';

  @override
  String get orderCancelConfirmTitle => 'Cancel this order?';

  @override
  String get orderCancelConfirmBody =>
      'The order is not confirmed yet, so cancelling returns its items to stock and you will not be charged.';

  @override
  String get orderKeepButton => 'Keep order';

  @override
  String get orderCancelledSuccess => 'Your order was cancelled.';

  @override
  String get orderTrackingTitle => 'Delivery tracking';

  @override
  String orderCourierName(String name) {
    return 'Courier: $name';
  }

  @override
  String orderCourierPhone(String phone) {
    return 'Courier phone: $phone';
  }

  @override
  String orderEta(String time) {
    return 'Expected by $time';
  }

  @override
  String get orderTrackingWaiting =>
      'No courier assigned yet. Once the order is being prepared, their location will appear here on the map.';

  @override
  String get orderTrackingNoPin =>
      'We do not have a pin for this delivery address, so we cannot draw the map. The order status above still updates live.';

  @override
  String get orderDeliveryPin => 'Delivery location';

  @override
  String get orderCourierPin => 'Courier location';

  @override
  String get orderSimulateButton => 'Try the delivery simulation';

  @override
  String get orderSimulateBody =>
      'This is a demo courier simulation: the order gets confirmed and prepared, and the courier moves on the map until it reaches you.';

  @override
  String get orderSimulateStop => 'Stop simulation';

  @override
  String get orderSimulating => 'Simulating… the courier is moving';

  @override
  String get profileOrders => 'My orders';

  @override
  String get profileOrdersBody => 'Track your orders and delivery live';

  @override
  String get failureOrderNotCancellable =>
      'This order cannot be cancelled now because it was confirmed or is already being prepared.';

  @override
  String get failureSimulationUnavailable =>
      'The delivery simulation is not available for this order right now.';

  @override
  String get profileAddresses => 'My addresses';

  @override
  String get profileAddressesBody => 'Your saved delivery addresses';

  @override
  String get addressesEmptyTitle => 'No saved addresses yet';

  @override
  String get addressesLoading => 'Loading your addresses';

  @override
  String get addressesEmptyBody =>
      'Add your first delivery address and checkout will be faster next time.';

  @override
  String get addressesAdd => 'Add address';

  @override
  String get addressesEdit => 'Edit address';

  @override
  String get addressDiscardTitle => 'Leave without saving?';

  @override
  String get addressDiscardBody =>
      'You have unsaved changes. If you leave now, they will be lost.';

  @override
  String get addressDiscardConfirm => 'Leave without saving';

  @override
  String get addressDiscardStay => 'Keep editing';

  @override
  String get addressesDelete => 'Delete address';

  @override
  String get addressesDeleteConfirmTitle => 'Delete this address?';

  @override
  String get addressesDeleteConfirmBody =>
      'This address will be removed from your account. Past orders keep their delivery details.';

  @override
  String get addressesDefault => 'Default';

  @override
  String get addressesSetDefault => 'Set as default';

  @override
  String get addressesMakeDefault => 'Make this my default address';

  @override
  String get addressesSaved => 'Address saved.';

  @override
  String get addressesDeleted => 'Address deleted.';

  @override
  String get addressesDefaultUpdated => 'Default address updated.';

  @override
  String get addressesLoadErrorTitle => 'We could not load your addresses';

  @override
  String get addressLabel => 'Address label (optional)';

  @override
  String get addressLabelHint => 'e.g. Home, Work';

  @override
  String get checkoutSavedAddresses => 'Saved addresses';

  @override
  String get checkoutUseNewAddress => 'Add a new address';

  @override
  String get checkoutAddressFromProfile =>
      'Name and phone come from your account details.';

  @override
  String get profileEmailHint => 'Your email cannot be changed here.';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';
}
