import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/constants/app_constants.dart';
import 'package:spendly/core/theme/app_date_picker_theme.dart';

void main() {
  test('date picker themes use the day-first locale', () {
    expect(
      AppDatePickerTheme.lightBoxy().locale,
      AppConstants.datePickerLocale,
    );
    expect(
      AppDatePickerTheme.darkBoxy().locale,
      AppConstants.datePickerLocale,
    );
  });

  testWidgets('numeric picker dates are dd/MM/yyyy', (tester) async {
    late String formatted;

    await tester.pumpWidget(
      MaterialApp(
        locale: AppConstants.datePickerLocale,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('en', 'GB')],
        home: Builder(
          builder: (context) {
            formatted = MaterialLocalizations.of(
              context,
            ).formatCompactDate(DateTime(2026, 12, 5));
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(formatted, '05/12/2026');
  });
}
