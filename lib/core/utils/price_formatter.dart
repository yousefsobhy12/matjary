import 'package:intl/intl.dart';
import 'package:matjary/core/l10n/l10n.dart';

/// EGP prices for display: grouped thousands, up to two decimals,
/// Western digits in both languages (the convention Egyptian
/// stores use for prices), with the localized currency label.
String formatEgpPrice(double price, AppLocalizations l10n) {
  final amount = NumberFormat('#,##0.##', 'en_US').format(price);
  return '$amount ${l10n.currencyEgp}';
}

/// A rating like `4.8`, always one decimal.
String formatRating(double rating) => rating.toStringAsFixed(1);
