/// Corner radii. Uniform radii are RTL-safe; asymmetric ones must use
/// BorderRadiusDirectional.
abstract final class AppRadius {
  static const double tile = 14;
  static const double card = 20;
  static const double input = 16;
  static const double sheet = 28;

  /// Full pill (buttons, chips, bars).
  static const double pill = 999;

  /// iOS 17-style glass surfaces (floating bars, sheets, dialogs): very
  /// round, so the frost reads as a floating sheet rather than a card.
  static const double glass = 24;
}
