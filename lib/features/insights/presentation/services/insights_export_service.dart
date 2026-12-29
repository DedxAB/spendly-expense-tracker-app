import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:spendly/core/constants/app_constants.dart';
import 'package:spendly/core/pdf/pdf_report_template.dart';
import 'package:spendly/core/utils/formatters.dart';
import 'package:spendly/features/insights/domain/entities/expense_slice.dart';
import 'package:spendly/features/insights/domain/entities/insight_point.dart';

/// Builds a clean, editorial PDF statement for an Analytics period using the
/// shared [PdfReportTemplate].
class InsightsExportService {
  Future<Uint8List> exportPdf({
    required DateTime month,
    required bool isYearly,
    String? userName,
    required double income,
    required double expense,
    double investment = 0,
    double goalTransfer = 0,
    double goalContributions = 0,
    double goalWithdrawals = 0,
    double prevExpense = 0,
    required double? changePercent,
    required List<ExpenseSlice> distribution,
    Map<String, double> paymentMode = const {},
    required double budget,
    required double projected,
    required List<InsightPoint> trend,
    pw.Font? lucideFont,
    pw.Font? baseFont,
    pw.Font? boldFont,
  }) async {
    final periodLabel = isYearly
        ? 'Year ${month.year}'
        : DateFormat('MMMM yyyy').format(month);
    final pdf = pw.Document(
      title: '${AppConstants.appName} Analytics Report \u2014 $periodLabel',
      author: AppConstants.appName,
      creator: AppConstants.appName,
      producer: AppConstants.appName,
      subject: 'Analytics report for $periodLabel',
    );
    final tpl = PdfReportTemplate(
      baseFont: baseFont,
      boldFont: boldFont,
      lucideFont: lucideFont,
    );
    final outflow = expense + investment + goalTransfer;
    final available = income - outflow;
    final savingsRate = income <= 0
        ? 0.0
        : (available / income * 100).clamp(-100, 100).toDouble();
    final expenseChange =
        changePercent ??
        (prevExpense > 0 ? (expense - prevExpense) / prevExpense * 100 : null);

    final body = tpl.text(size: 10);
    final muted = tpl.text(size: 9.5, color: PdfReportTheme.muted);
    final cellStyle = tpl.text(size: 9.5);
    final valueStyle = tpl.text(size: 13, weight: pw.FontWeight.bold);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(PdfReportTemplate.pageMargin),
        header: (context) => context.pageNumber == 1
            ? pw.SizedBox.shrink()
            : tpl.runningHeader(periodLabel, kind: 'Analytics report'),
        footer: (context) => tpl.pageFooter(context),
        build: (context) => [
          tpl.header(
            eyebrow: 'Analytics report',
            title: periodLabel,
            subtitle: userName != null && userName.trim().isNotEmpty
                ? 'Prepared for ${userName.trim()}'
                : 'Personal finance summary',
          ),
          pw.SizedBox(height: 16),
          tpl.metricCards([
            PdfMetric(label: 'Income', value: Formatters.rawCurrency(income)),
            PdfMetric(
              label: 'Total outflow',
              value: Formatters.rawCurrency(outflow),
            ),
            PdfMetric(
              label: 'Available to spend',
              value: Formatters.rawCurrency(available),
              color: available < 0 ? PdfReportTheme.red : PdfReportTheme.green,
              caption: income > 0
                  ? '${savingsRate.toStringAsFixed(0)}% of income'
                  : null,
            ),
            PdfMetric(
              label: isYearly ? 'Vs last year' : 'Vs last month',
              value: expenseChange == null
                  ? '\u2014'
                  : '${expenseChange >= 0 ? '+' : ''}${expenseChange.toStringAsFixed(1)}%',
              color: expenseChange == null
                  ? PdfReportTheme.muted
                  : expenseChange > 0
                  ? PdfReportTheme.red
                  : PdfReportTheme.green,
              caption: expenseChange == null
                  ? 'No prior data'
                  : expenseChange >= 0
                  ? 'Expenses higher'
                  : 'Expenses lower',
            ),
          ]),
          pw.SizedBox(height: PdfReportTemplate.sectionGap),
          tpl.section(
            eyebrow: 'Outflow composition',
            title: 'Where your money went',
            child: _buildOutflowSection(
              tpl: tpl,
              income: income,
              expense: expense,
              investment: investment,
              goalTransfer: goalTransfer,
              goalContributions: goalContributions,
              goalWithdrawals: goalWithdrawals,
              outflow: outflow,
              body: body,
              muted: muted,
            ),
          ),
          pw.SizedBox(height: PdfReportTemplate.sectionGap),
          _buildCategoryTable(
            tpl: tpl,
            distribution: distribution,
            body: body,
            cellStyle: cellStyle,
          ),
          pw.SizedBox(height: PdfReportTemplate.sectionGap),
          tpl.section(
            eyebrow: 'Spending rhythm',
            title: isYearly ? 'Monthly pace' : 'Weekly pace',
            child: _buildRhythmSection(
              tpl: tpl,
              trend: trend,
              isYearly: isYearly,
              body: body,
              muted: muted,
              valueStyle: valueStyle,
            ),
          ),
          if (paymentMode.isNotEmpty &&
              paymentMode.values.any((v) => v > 0)) ...[
            pw.SizedBox(height: PdfReportTemplate.sectionGap),
            tpl.section(
              eyebrow: 'Payment mix',
              title: 'How you paid',
              child: _buildPaymentMix(
                tpl: tpl,
                paymentMode: paymentMode,
                body: body,
              ),
            ),
          ],
          if (budget > 0) ...[
            pw.SizedBox(height: PdfReportTemplate.sectionGap),
            tpl.section(
              eyebrow: 'Budget',
              title: 'Monthly limit check',
              child: _buildBudgetSection(
                tpl: tpl,
                expense: expense,
                budget: budget,
                projected: projected,
                body: body,
              ),
            ),
          ],
          pw.SizedBox(height: PdfReportTemplate.sectionGap),
          tpl.section(
            eyebrow: 'Takeaways',
            title: 'The short version',
            child: tpl.bulletList(
              _buildTakeaways(
                income: income,
                expense: expense,
                outflow: outflow,
                available: available,
                prevExpense: prevExpense,
                changePercent: changePercent,
                budget: budget,
                distribution: distribution,
              ),
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  pw.Widget _buildOutflowSection({
    required PdfReportTemplate tpl,
    required double income,
    required double expense,
    required double investment,
    required double goalTransfer,
    required double goalContributions,
    required double goalWithdrawals,
    required double outflow,
    required pw.TextStyle body,
    required pw.TextStyle muted,
  }) {
    if (outflow <= 0) {
      return tpl.card(
        pw.Text('No outflow recorded for this period.', style: muted),
        expand: true,
      );
    }

    final parts = <Map<String, dynamic>>[
      {'label': 'Expenses', 'value': expense, 'color': PdfReportTheme.purple},
      {
        'label': 'Investments',
        'value': investment,
        'color': PdfReportTheme.blue,
      },
      {
        'label': goalWithdrawals > 0
            ? 'Goal transfer (net)'
            : 'Goal contributions',
        'value': goalTransfer,
        'color': PdfReportTheme.gold,
      },
    ];

    return tpl.card(
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          tpl.stackedBar([
            for (final part in parts)
              PdfBarSegment(
                weight: part['value'] as double,
                color: part['color'] as PdfColor,
              ),
          ]),
          pw.SizedBox(height: 12),
          ...parts.map((part) {
            final value = part['value'] as double;
            final shareOfOutflow = (value / outflow * 100);
            final shareOfIncome = income > 0 ? (value / income * 100) : null;
            return pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 7),
              child: pw.Row(
                children: [
                  pw.Container(
                    width: 7,
                    height: 7,
                    decoration: pw.BoxDecoration(
                      color: part['color'] as PdfColor,
                      shape: pw.BoxShape.circle,
                    ),
                  ),
                  pw.SizedBox(width: 8),
                  pw.Expanded(
                    child: pw.Text(part['label'] as String, style: body),
                  ),
                  pw.SizedBox(width: 10),
                  pw.SizedBox(
                    width: 82,
                    child: pw.Text(
                      Formatters.rawCurrency(value),
                      style: body.copyWith(fontWeight: pw.FontWeight.bold),
                      textAlign: pw.TextAlign.right,
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.SizedBox(
                    width: 104,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          '${shareOfOutflow.toStringAsFixed(0)}% of outflow',
                          style: muted.copyWith(fontSize: 8.5),
                          textAlign: pw.TextAlign.right,
                        ),
                        if (shareOfIncome != null)
                          pw.Text(
                            '${shareOfIncome.toStringAsFixed(0)}% of income',
                            style: muted.copyWith(fontSize: 8.2),
                            textAlign: pw.TextAlign.right,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          if (goalWithdrawals > 0) ...[
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 7),
              child: pw.Text(
                'Goal contributions ${Formatters.rawCurrency(goalContributions)} '
                'less withdrawals ${Formatters.rawCurrency(goalWithdrawals)}.',
                style: muted.copyWith(fontSize: 8.5),
              ),
            ),
          ],
          pw.Divider(color: PdfReportTheme.line, height: 1),
          pw.SizedBox(height: 6),
          tpl.keyValueRow(
            'Total outflow',
            '${Formatters.rawCurrency(outflow)}${income > 0 ? '  (${(outflow / income * 100).toStringAsFixed(0)}% of income)' : ''}',
            valueColor: PdfReportTheme.ink,
          ),
        ],
      ),
    );
  }

  pw.Widget _buildCategoryTable({
    required PdfReportTemplate tpl,
    required List<ExpenseSlice> distribution,
    required pw.TextStyle body,
    required pw.TextStyle cellStyle,
  }) {
    final sorted = [...distribution]
      ..sort((a, b) => b.total.compareTo(a.total));
    final total = sorted.fold<double>(0, (s, e) => s + e.total);
    if (sorted.isEmpty) {
      return tpl.section(
        eyebrow: 'Category breakdown',
        title: 'Top spending categories',
        child: tpl.card(
          pw.Text('No category spending recorded.', style: body),
          expand: true,
        ),
      );
    }

    final rows = [
      for (final slice in sorted)
        pw.TableRow(
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.fromLTRB(8, 7, 8, 5),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _categoryCell(slice, cellStyle, tpl.iconFont),
                  pw.SizedBox(height: 4),
                  pw.Container(
                    height: 2.5,
                    width: (total <= 0 ? 0 : (slice.total / total) * 180),
                    decoration: pw.BoxDecoration(
                      color: _parsePdfColor(slice.color),
                      borderRadius: const pw.BorderRadius.all(
                        pw.Radius.circular(2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            tpl.tableCell(
              Formatters.rawCurrency(slice.total),
              cellStyle.copyWith(fontWeight: pw.FontWeight.bold),
              pw.TextAlign.right,
            ),
            tpl.tableCell(
              total <= 0
                  ? '0.0%'
                  : '${(slice.total / total * 100).toStringAsFixed(1)}%',
              cellStyle.copyWith(color: PdfReportTheme.muted),
              pw.TextAlign.right,
            ),
          ],
        ),
    ];

    return tpl.tableSection(
      eyebrow: 'Category breakdown',
      title: 'Top spending categories',
      headers: const ['Category', 'Amount', 'Share'],
      columnFlex: const {0: 4.6, 1: 2.1, 2: 1.2},
      rows: rows,
      rowsPerChunk: 10,
      firstRowsPerChunk: 5,
      footerCells: [
        tpl.tableCell(
          'Total expenses',
          body.copyWith(fontWeight: pw.FontWeight.bold),
          pw.TextAlign.left,
        ),
        tpl.tableCell(
          Formatters.rawCurrency(total),
          body.copyWith(fontWeight: pw.FontWeight.bold),
          pw.TextAlign.right,
        ),
        tpl.tableCell(
          '100%',
          body.copyWith(fontWeight: pw.FontWeight.bold),
          pw.TextAlign.right,
        ),
      ],
    );
  }

  pw.Widget _buildRhythmSection({
    required PdfReportTemplate tpl,
    required List<InsightPoint> trend,
    required bool isYearly,
    required pw.TextStyle body,
    required pw.TextStyle muted,
    required pw.TextStyle valueStyle,
  }) {
    final buckets = _aggregateTrend(trend, isYearly);
    if (buckets.isEmpty) {
      return pw.Text(
        'No spending trend available for this period.',
        style: muted,
      );
    }

    final max = buckets.fold<double>(0, (m, b) => b.value > m ? b.value : m);
    final peak = buckets.fold<_AggregatedPoint>(
      buckets.first,
      (a, b) => a.value >= b.value ? a : b,
    );

    return tpl.card(
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            children: [
              pw.Text(
                'Peak ${isYearly ? 'month' : 'week'}: ${peak.label}',
                style: body.copyWith(fontWeight: pw.FontWeight.bold),
              ),
              pw.Spacer(),
              pw.Text(
                Formatters.rawCurrency(peak.value),
                style: valueStyle.copyWith(color: PdfReportTheme.purple),
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.SizedBox(
            height: 92,
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                for (final bucket in buckets) ...[
                  pw.Expanded(
                    child: pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 2),
                      child: pw.Column(
                        mainAxisAlignment: pw.MainAxisAlignment.end,
                        children: [
                          pw.Container(
                            height: max <= 0
                                ? 4.0
                                : (bucket.value / max * 64).clamp(4.0, 64.0),
                            decoration: pw.BoxDecoration(
                              color: bucket == peak
                                  ? PdfReportTheme.purple
                                  : PdfReportTheme.line,
                              borderRadius: const pw.BorderRadius.vertical(
                                top: pw.Radius.circular(3),
                              ),
                            ),
                          ),
                          pw.SizedBox(height: 5),
                          pw.Text(
                            bucket.label,
                            style: muted.copyWith(fontSize: 8.2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildPaymentMix({
    required PdfReportTemplate tpl,
    required Map<String, double> paymentMode,
    required pw.TextStyle body,
  }) {
    final items = <Map<String, dynamic>>[
      {
        'label': 'UPI',
        'pct': paymentMode['upi'] ?? 0,
        'color': PdfReportTheme.purple,
      },
      {
        'label': 'Card',
        'pct': paymentMode['card'] ?? 0,
        'color': PdfReportTheme.blue,
      },
      {
        'label': 'Cash',
        'pct': paymentMode['cash'] ?? 0,
        'color': PdfReportTheme.green,
      },
    ].where((e) => (e['pct'] as double) > 0).toList();
    if (items.isEmpty) return pw.SizedBox.shrink();

    return tpl.card(
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          tpl.stackedBar([
            for (final item in items)
              PdfBarSegment(
                weight: item['pct'] as double,
                color: item['color'] as PdfColor,
              ),
          ]),
          pw.SizedBox(height: 10),
          pw.Row(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                pw.Expanded(
                  child: pw.Row(
                    children: [
                      pw.Container(
                        width: 7,
                        height: 7,
                        decoration: pw.BoxDecoration(
                          color: items[i]['color'] as PdfColor,
                          shape: pw.BoxShape.circle,
                        ),
                      ),
                      pw.SizedBox(width: 6),
                      pw.Text(
                        '${items[i]['label']}  ${(items[i]['pct'] as double).toStringAsFixed(0)}%',
                        style: body.copyWith(fontSize: 9.5),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildBudgetSection({
    required PdfReportTemplate tpl,
    required double expense,
    required double budget,
    required double projected,
    required pw.TextStyle body,
  }) {
    final pct = budget <= 0 ? 0.0 : (expense / budget * 100);
    final remaining = budget - expense;
    final isOver = remaining < 0;
    final barColor = isOver
        ? PdfReportTheme.red
        : pct >= 80
        ? PdfReportTheme.gold
        : PdfReportTheme.green;

    return tpl.card(
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          tpl.keyValueRow(
            'Monthly budget',
            Formatters.rawCurrency(budget),
            valueColor: PdfReportTheme.ink,
          ),
          pw.SizedBox(height: 10),
          tpl.stackedBar([
            PdfBarSegment(weight: pct.clamp(0, 100), color: barColor),
            PdfBarSegment(
              weight: (100 - pct.clamp(0, 100)).clamp(0, 100).toDouble(),
              color: PdfReportTheme.line,
            ),
          ], height: 8),
          pw.SizedBox(height: 9),
          pw.Row(
            children: [
              pw.Text(
                'Used ${pct.toStringAsFixed(0)}%',
                style: body.copyWith(fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(width: 12),
              pw.Text(
                isOver
                    ? 'Over by ${Formatters.rawCurrency(remaining.abs())}'
                    : '${Formatters.rawCurrency(remaining)} left',
                style: body.copyWith(
                  color: isOver ? PdfReportTheme.red : PdfReportTheme.green,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              if (projected > 0) ...[
                pw.Spacer(),
                pw.Text(
                  'Projected ${Formatters.rawCurrency(projected)}',
                  style: tpl.text(size: 9.5, color: PdfReportTheme.muted),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  List<String> _buildTakeaways({
    required double income,
    required double expense,
    required double outflow,
    required double available,
    required double prevExpense,
    required double? changePercent,
    required double budget,
    required List<ExpenseSlice> distribution,
  }) {
    final points = <String>[];

    if (income > 0) {
      final pct = (outflow / income * 100).toStringAsFixed(0);
      points.add(
        available >= 0
            ? 'Outflows used $pct% of income, leaving ${Formatters.rawCurrency(available)}.'
            : 'Outflows used $pct% of income and exceeded it by ${Formatters.rawCurrency(available.abs())}.',
      );
    } else if (outflow > 0) {
      points.add('Total outflow was ${Formatters.rawCurrency(outflow)}.');
    }

    final change =
        changePercent ??
        (prevExpense > 0
            ? ((expense - prevExpense) / prevExpense * 100)
            : null);
    if (change != null && expense > 0) {
      points.add(
        'Expenses ${change >= 0 ? 'rose' : 'fell'} ${change.abs().toStringAsFixed(1)}% versus the previous period.',
      );
    }

    if (distribution.isNotEmpty) {
      final sorted = [...distribution]
        ..sort((a, b) => b.total.compareTo(a.total));
      final top = sorted.first;
      final share = expense > 0
          ? (top.total / expense * 100).toStringAsFixed(0)
          : '0';
      points.add(
        '${top.category} was your largest expense category at ${Formatters.rawCurrency(top.total)} ($share% of expenses).',
      );
    }

    if (budget > 0) {
      final pct = (expense / budget * 100).toStringAsFixed(0);
      points.add(
        expense <= budget
            ? 'You used $pct% of your monthly budget.'
            : 'You went ${Formatters.rawCurrency(expense - budget)} over your monthly budget ($pct% used).',
      );
    }

    if (points.isEmpty) {
      points.add('No activity recorded for this period.');
    }
    return points;
  }

  List<_AggregatedPoint> _aggregateTrend(
    List<InsightPoint> trend,
    bool isYearly,
  ) {
    if (trend.isEmpty) return const [];

    if (isYearly) {
      return [
        for (final point in trend)
          if (point.value > 0)
            _AggregatedPoint(
              label: DateFormat('MMM').format(point.date),
              value: point.value,
            ),
      ];
    }

    final month = trend.first.date;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final weekCount = ((daysInMonth - 1) ~/ 7) + 1;
    final totals = List<double>.filled(weekCount, 0);

    for (final point in trend) {
      final weekIndex = (point.date.day - 1) ~/ 7;
      if (weekIndex >= 0 && weekIndex < totals.length) {
        totals[weekIndex] += point.value;
      }
    }

    return [
      for (var i = 0; i < totals.length; i++)
        if (totals[i] > 0)
          _AggregatedPoint(label: 'W${i + 1}', value: totals[i]),
    ];
  }

  pw.Widget _categoryCell(
    ExpenseSlice slice,
    pw.TextStyle textStyle,
    pw.Font? lucideFont,
  ) {
    if (lucideFont == null) {
      return pw.Text(slice.category, style: textStyle);
    }

    return pw.Row(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.only(right: 6),
          child: pw.Text(
            _iconForCategory(slice.category),
            style: pw.TextStyle(
              font: lucideFont,
              fontSize: 10,
              color: _parsePdfColor(slice.color),
            ),
          ),
        ),
        pw.Text(slice.category, style: textStyle),
      ],
    );
  }

  PdfColor _parsePdfColor(String hex) {
    try {
      final normalized = hex.replaceFirst('#', '');
      final value = int.parse(normalized, radix: 16);
      return PdfColor(
        ((value >> 16) & 0xFF) / 255.0,
        ((value >> 8) & 0xFF) / 255.0,
        (value & 0xFF) / 255.0,
      );
    } catch (_) {
      return PdfReportTheme.purple;
    }
  }

  String _iconForCategory(String categoryName) {
    final name = categoryName.toLowerCase();
    if (name.contains('food') ||
        name.contains('dining') ||
        name.contains('restaurant')) {
      return String.fromCharCode(58102); // utensils
    }
    if (name.contains('transport') ||
        name.contains('uber') ||
        name.contains('taxi') ||
        name.contains('car') ||
        name.contains('bus')) {
      return String.fromCharCode(57813); // car
    }
    if (name.contains('shopping') ||
        name.contains('shop') ||
        name.contains('store') ||
        name.contains('bag') ||
        name.contains('grocery')) {
      return String.fromCharCode(57691); // shoppingBag
    }
    if (name.contains('bill') ||
        name.contains('utility') ||
        name.contains('electric') ||
        name.contains('receipt') ||
        name.contains('util')) {
      return String.fromCharCode(58323); // receipt
    }
    if (name.contains('health') ||
        name.contains('medical') ||
        name.contains('hospital')) {
      return String.fromCharCode(58222); // heartPulse
    }
    if (name.contains('gym') ||
        name.contains('workout') ||
        name.contains('fitness') ||
        name.contains('dumbbell')) {
      return String.fromCharCode(58273); // dumbbell
    }
    if (name.contains('travel') ||
        name.contains('flight') ||
        name.contains('air') ||
        name.contains('trip')) {
      return String.fromCharCode(57822); // plane
    }
    if (name.contains('salary') ||
        name.contains('income') ||
        name.contains('transfer') ||
        name.contains('freelance') ||
        name.contains('business') ||
        name.contains('work')) {
      return String.fromCharCode(58808); // handCoins
    }
    if (name.contains('rent') ||
        name.contains('home') ||
        name.contains('house')) {
      return String.fromCharCode(57589); // house
    }
    return String.fromCharCode(58323); // receipt fallback
  }
}

class _AggregatedPoint {
  const _AggregatedPoint({required this.label, required this.value});
  final String label;
  final double value;
}
