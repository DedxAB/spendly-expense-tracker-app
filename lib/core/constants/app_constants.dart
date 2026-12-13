import 'package:flutter/widgets.dart';

class AppConstants {
  static const String appName = 'Spendly';

  /// Locale used by Material date pickers so their numeric input reads
  /// `dd/MM/yyyy` on every device. Month-name date labels are unaffected.
  static const Locale datePickerLocale = Locale('en', 'GB');

  /// Earliest year selectable in date pickers and analytics.
  static const int earliestYear = 1900;

  static const String currencyCode = 'INR';
  static const String currencySymbol = '\u20B9';
  static const int exportSchemaVersion = 1;

  static const double screenPadding = 16;
  static const double cardRadius = 24;
  static const double sectionSpacing = 24;
}
