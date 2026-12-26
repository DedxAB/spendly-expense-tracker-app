import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:spendly/features/insights/domain/entities/expense_slice.dart';
import 'package:spendly/features/insights/domain/entities/insight_point.dart';
import 'package:spendly/features/insights/presentation/services/insights_export_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('exports a monthly PDF report with populated sections', () async {
    final baseFont = pw.Font.ttf(
      await rootBundle.load(
        'assets/fonts/general_sans/GeneralSans-Regular.ttf',
      ),
    );
    final boldFont = pw.Font.ttf(
      await rootBundle.load(
        'assets/fonts/general_sans/GeneralSans-Semibold.ttf',
      ),
    );
    final lucideFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/lucide/Lucide.ttf'),
    );
    final bytes = await InsightsExportService().exportPdf(
      month: DateTime(2026, 12),
      isYearly: false,
      userName: 'Aarav',
      income: 85000,
      expense: 32000,
      investment: 12000,
      goalTransfer: 5000,
      prevExpense: 29000,
      changePercent: 10.3,
      distribution: const [
        ExpenseSlice(category: 'Food', total: 14000, color: '#F97316'),
        ExpenseSlice(category: 'Rent', total: 18000, color: '#7C3AED'),
      ],
      paymentMode: const {'upi': 65, 'card': 25, 'cash': 10},
      budget: 40000,
      projected: 35000,
      trend: [
        for (var day = 1; day <= 28; day++)
          InsightPoint(
            date: DateTime(2026, 12, day),
            value: 800 + (day % 5) * 120,
          ),
      ],
      baseFont: baseFont,
      boldFont: boldFont,
      lucideFont: lucideFont,
    );

    expect(bytes.length, greaterThan(1000));
    expect(bytes.sublist(0, 4), '%PDF'.codeUnits);
  });

  test('exports a yearly PDF report with empty data', () async {
    final baseFont = pw.Font.ttf(
      await rootBundle.load(
        'assets/fonts/general_sans/GeneralSans-Regular.ttf',
      ),
    );
    final bytes = await InsightsExportService().exportPdf(
      month: DateTime(2026),
      isYearly: true,
      income: 0,
      expense: 0,
      changePercent: null,
      distribution: const [],
      budget: 0,
      projected: 0,
      trend: const [],
      baseFont: baseFont,
    );

    expect(bytes.length, greaterThan(500));
    expect(bytes.sublist(0, 4), '%PDF'.codeUnits);
  });
}
