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
      'Account created. Check your email and open the confirmation link, then sign in.';

  @override
  String get authForgotSubtitle =>
      'Enter your account email and we will send you a link to set a new password.';

  @override
  String get authForgotTitle => 'Forgot password';

  @override
  String get authLoginSubtitle =>
      'Sign in to see your wishlist, cart and orders.';

  @override
  String get authLoginTitle => 'Welcome back';

  @override
  String get authPasswordUpdated => 'Password updated. You are signed in.';

  @override
  String get authRegisterSubtitle =>
      'Create an account to save your wishlist, cart and orders.';

  @override
  String get authRegisterTitle => 'Create account';

  @override
  String get authResetEmailSent =>
      'If this email has an account, a password reset link is on its way. Check your inbox.';

  @override
  String get authResetSubtitle => 'Choose a new password for your account.';

  @override
  String get authResetTitle => 'Set a new password';

  @override
  String get backToHome => 'Back to home';

  @override
  String get backToSignIn => 'Back to sign in';

  @override
  String get cancel => 'Cancel';

  @override
  String get cartPlaceholderBody =>
      'The shell is ready. Cart items and promo codes land in S10.';

  @override
  String get cartPlaceholderTitle => 'Cart';

  @override
  String get catalogPlaceholderBody =>
      'The shell is ready. Products, search and filters land in S6 and S7.';

  @override
  String get catalogPlaceholderTitle => 'Catalog';

  @override
  String get close => 'Close';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get createAccount => 'Create account';

  @override
  String get demoHint => 'One tap, no sign-up needed.';

  @override
  String get demoSignIn => 'Try the demo account';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get email => 'Email';

  @override
  String get emailHint => 'you@example.com';

  @override
  String get failureConfiguration =>
      'Account features are not configured in this build. Guest browsing still works.';

  @override
  String get failureEmailAlreadyRegistered =>
      'This email already has an account. Try signing in instead.';

  @override
  String get failureEmailNotConfirmed =>
      'Confirm your email first: open the link we sent you, then sign in.';

  @override
  String get failureInvalidCredentials => 'Email or password is incorrect.';

  @override
  String get failureNetwork =>
      'No connection. Check your internet and try again.';

  @override
  String get failureRateLimit =>
      'Too many attempts. Wait a little and try again.';

  @override
  String get failureServer =>
      'The store server could not complete this. Try again shortly.';

  @override
  String get failureSessionExpired => 'Your session expired. Sign in again.';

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
  String get language => 'Language';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageToggleTooltip => 'Switch language';

  @override
  String get navCart => 'Cart';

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
  String get password => 'Password';

  @override
  String get passwordHint => 'At least 6 characters';

  @override
  String get phone => 'Phone (optional)';

  @override
  String get phoneHint => '01xxxxxxxxx';

  @override
  String get profileGuestBody =>
      'Sign in to save your wishlist and cart, place orders and track them. Browsing stays open without an account.';

  @override
  String get profileGuestTitle => 'You are browsing as a guest';

  @override
  String get profileLoadError => 'We could not load your profile.';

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
  String get sendResetLink => 'Send reset link';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get showPassword => 'Show password';

  @override
  String get showcaseAll => 'All';

  @override
  String get showcaseBody =>
      'Original products and fast delivery to every governorate.';

  @override
  String get showcaseButtons => 'Buttons & chips';

  @override
  String get showcaseCaption => 'Caption / secondary text';

  @override
  String get showcaseColors => 'Colors';

  @override
  String get showcaseElectronics => 'Electronics';

  @override
  String get showcaseFashion => 'Fashion';

  @override
  String get showcaseGlass => 'Glass surface';

  @override
  String get showcaseGlassBar => 'Floating glass bar';

  @override
  String get showcaseHeadline => 'Shop everything you need';

  @override
  String get showcaseInput => 'Input';

  @override
  String get showcaseNone => 'None';

  @override
  String get showcaseOffer => 'Offer';

  @override
  String get showcaseOpenSheet => 'Open glass sheet';

  @override
  String showcasePressed(String button) {
    return 'Pressed: $button';
  }

  @override
  String get showcasePrimary => 'Primary';

  @override
  String get showcaseProductCard => 'Product card (placeholder)';

  @override
  String get showcaseProductName => 'Product placeholder';

  @override
  String get showcaseSecondary => 'Secondary';

  @override
  String get showcaseSheetBody =>
      'Same frosted glass as Evolo: half tint over a light barrier, page blurred behind.';

  @override
  String get showcaseSheetTitle => 'Glass sheet';

  @override
  String get showcaseSubtitle =>
      'Temporary home page for the S3 visual test. Switch the language or theme from the top corner and watch the direction flip.';

  @override
  String get showcaseTitle => 'Design showcase';

  @override
  String get showcaseTypography => 'Typography';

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
  String get validationConfirmRequired => 'Repeat the password.';

  @override
  String get validationEmailInvalid => 'Enter a valid email address.';

  @override
  String get validationEmailRequired => 'Enter your email.';

  @override
  String get validationNameRequired => 'Enter your name.';

  @override
  String get validationPasswordRequired => 'Enter your password.';

  @override
  String get validationPasswordTooShort => 'Use at least 6 characters.';

  @override
  String get validationPasswordsDoNotMatch => 'Passwords do not match.';

  @override
  String get wishlistPlaceholderBody =>
      'The shell is ready. Saved products land in S9.';

  @override
  String get wishlistPlaceholderTitle => 'Wishlist';
}
