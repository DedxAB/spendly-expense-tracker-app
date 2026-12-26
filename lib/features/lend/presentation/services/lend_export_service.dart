import 'dart:io';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:spendly/core/constants/app_constants.dart';
import 'package:spendly/core/constants/app_enums.dart';
import 'package:spendly/core/pdf/pdf_report_template.dart';
import 'package:spendly/core/utils/formatters.dart';
import 'package:spendly/features/lend/domain/entities/lend_entry_entity.dart';
import 'package:spendly/features/lend/domain/entities/lend_settlement_event_entity.dart';

Future<void> saveAndShareLendHistory({
  required String personName,
  required List<LendEntryEntity> entries,
  required List<LendSettlementEventEntity> settlementEvents,
  required double totalLent,
  required double totalBorrowed,
  required double net,
}) async {
  try {
    final regularData = await rootBundle.load(
      'assets/fonts/general_sans/GeneralSans-Regular.ttf',
    );
    final boldData = await rootBundle.load(
      'assets/fonts/general_sans/GeneralSans-Semibold.ttf',
    );

    final pdfBytes = await generateLendStatementPdf(
      personName: personName,
      entries: entries,
      settlementEvents: settlementEvents,
      totalLent: totalLent,
      totalBorrowed: totalBorrowed,
      net: net,
      baseFont: pw.Font.ttf(regularData),
      boldFont: pw.Font.ttf(boldData),
    );

    final tempDir = await getTemporaryDirectory();
    final safeName = personName
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final fileName =
        '${AppConstants.appName}_${safeName.isEmpty ? 'Account' : safeName}_${DateFormat('yyyy-MM-dd').format(DateTime.now())}.pdf';
    final file = File('${tempDir.path}/$fileName');
    await file.writeAsBytes(pdfBytes);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: '${AppConstants.appName} account statement for $personName',
        text:
            '${AppConstants.appName} account statement for $personName — sharing the current balance and entry details.',
      ),
    );
  } catch (_) {
    // Sharing may fail silently (e.g., user cancels the share sheet).
  }
}

/// Builds the shared-template PDF statement for one person's lend/borrow
/// history. Exposed for reuse and unit testing.
Future<Uint8List> generateLendStatementPdf({
  required String personName,
  required List<LendEntryEntity> entries,
  required List<LendSettlementEventEntity> settlementEvents,
  required double totalLent,
  required double totalBorrowed,
  required double net,
  pw.Font? baseFont,
  pw.Font? boldFont,
}) async {
  final tpl = PdfReportTemplate(baseFont: baseFont, boldFont: boldFont);
  final muted = tpl.text(size: 9.5, color: PdfReportTheme.muted);
  final cell = tpl.text(size: 9.5);
  final generatedAt = DateTime.now();
  final pdf = pw.Document(
    title: '${AppConstants.appName} Account Statement \u2014 $personName',
    author: AppConstants.appName,
    creator: AppConstants.appName,
    producer: AppConstants.appName,
    subject: 'Lend & Borrow account statement for $personName',
  );

  final liveEntries = entries
      .where((e) => !e.isDeleted)
      .toList(growable: false);
  final activeEntries =
      liveEntries
          .where((e) => (e.amount - e.settledAmount) > 0)
          .toList(growable: false)
        ..sort((a, b) => b.date.compareTo(a.date));
  final settledEntries =
      liveEntries
          .where((e) => (e.amount - e.settledAmount) <= 0)
          .toList(growable: false)
        ..sort((a, b) => b.date.compareTo(a.date));
  final settlements =
      settlementEvents.where((e) => !e.isDeleted).toList(growable: false)
        ..sort((a, b) => b.date.compareTo(a.date));
  final entryById = {for (final e in liveEntries) e.id: e};
  final hasActivity = liveEntries.isNotEmpty || settlements.isNotEmpty;

  final openLentCount = activeEntries
      .where((e) => e.type == LendEntryType.lent)
      .length;
  final openBorrowedCount = activeEntries
      .where((e) => e.type == LendEntryType.borrowed)
      .length;

  final netLabel = net > 0
      ? 'You owe'
      : net < 0
      ? 'Owed to you'
      : activeEntries.isEmpty
      ? 'All settled'
      : 'Balanced out';
  final netColor = net > 0
      ? PdfReportTheme.green
      : net < 0
      ? PdfReportTheme.red
      : PdfReportTheme.muted;

  final pageHeader = tpl.header(
    eyebrow: 'Lend & Borrow',
    title: personName,
    subtitle: 'Account statement',
    generatedAt: generatedAt,
  );

  if (!hasActivity) {
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(PdfReportTemplate.pageMargin),
        header: (context) => pw.SizedBox.shrink(),
        footer: (context) => tpl.pageFooter(context),
        build: (context) => [
          pageHeader,
          pw.SizedBox(height: 20),
          tpl.card(
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'No activity yet',
                  style: tpl.text(size: 12, weight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'No lending or borrowing has been recorded with '
                  '$personName yet.',
                  style: muted,
                ),
              ],
            ),
            expand: true,
          ),
        ],
      ),
    );
    return pdf.save();
  }

  final openSection = activeEntries.isEmpty
      ? tpl.section(
          eyebrow: 'Open entries',
          title: 'Outstanding activity',
          trailing: '0',
          child: tpl.card(
            pw.Text(
              settledEntries.isEmpty
                  ? 'No entries recorded yet.'
                  : 'No outstanding entries. Everything with $personName is settled.',
              style: muted,
            ),
            expand: true,
          ),
        )
      : _buildEntriesSection(
          tpl: tpl,
          eyebrow: 'Open entries',
          title: 'Outstanding activity',
          entries: activeEntries,
          showRemaining: true,
          cell: cell,
        );

  final settlementsSection = settlements.isEmpty
      ? null
      : _buildSettlementsSection(
          tpl: tpl,
          settlements: settlements,
          entryById: entryById,
          cell: cell,
        );

  final closedSection = settledEntries.isEmpty
      ? null
      : _buildEntriesSection(
          tpl: tpl,
          eyebrow: 'Closed entries',
          title: 'Fully settled',
          entries: settledEntries,
          showRemaining: false,
          cell: cell,
        );

  final takeawaysSection = tpl.section(
    eyebrow: 'Takeaways',
    title: 'The short version',
    child: tpl.bulletList(
      _buildTakeaways(
        personName: personName,
        net: net,
        activeEntries: activeEntries,
        settledEntries: settledEntries,
        settlements: settlements,
      ),
    ),
  );
  // Keep the closing section with the summary when it fits on one page.
  final groupClosing =
      settledEntries.isNotEmpty && settledEntries.length <= _entriesPerChunk;

  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(PdfReportTemplate.pageMargin),
      header: (context) => context.pageNumber == 1
          ? pw.SizedBox.shrink()
          : tpl.runningHeader(personName, kind: 'Lend & Borrow statement'),
      footer: (context) => tpl.pageFooter(context),
      build: (context) => [
        pageHeader,
        pw.SizedBox(height: 16),
        tpl.metricCards([
          PdfMetric(
            label: 'Net balance',
            value: Formatters.rawCurrency(net.abs()),
            color: netColor,
            caption: netLabel,
          ),
          PdfMetric(
            label: 'Lent to you',
            value: Formatters.rawCurrency(totalLent),
            color: PdfReportTheme.green,
            caption: _plural(openLentCount, 'open entry', 'open entries'),
          ),
          PdfMetric(
            label: 'Borrowed from you',
            value: Formatters.rawCurrency(totalBorrowed),
            color: PdfReportTheme.red,
            caption: _plural(openBorrowedCount, 'open entry', 'open entries'),
          ),
          PdfMetric(
            label: 'Settlements',
            value: '${settlements.length}',
            caption: _plural(
              settledEntries.length,
              'closed entry',
              'closed entries',
            ),
          ),
        ]),
        pw.SizedBox(height: PdfReportTemplate.sectionGap),
        tpl.section(
          eyebrow: 'Balance breakdown',
          title: 'Where things stand',
          child: _buildBalanceCard(
            tpl: tpl,
            totalLent: totalLent,
            totalBorrowed: totalBorrowed,
            muted: muted,
          ),
        ),
        pw.SizedBox(height: PdfReportTemplate.sectionGap),
        openSection,
        if (settlementsSection != null) ...[
          pw.SizedBox(height: PdfReportTemplate.sectionGap),
          settlementsSection,
        ],
        if (groupClosing) ...[
          pw.SizedBox(height: PdfReportTemplate.sectionGap),
          pw.Inseparable(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                closedSection!,
                pw.SizedBox(height: PdfReportTemplate.sectionGap),
                takeawaysSection,
              ],
            ),
          ),
        ] else ...[
          if (closedSection != null) ...[
            pw.SizedBox(height: PdfReportTemplate.sectionGap),
            closedSection,
          ],
          pw.SizedBox(height: PdfReportTemplate.sectionGap),
          takeawaysSection,
        ],
      ],
    ),
  );

  return pdf.save();
}

const int _entriesPerChunk = 8;
const int _firstEntriesPerChunk = 5;
const int _settlementsPerChunk = 14;
const int _firstSettlementsPerChunk = 6;

pw.Widget _buildBalanceCard({
  required PdfReportTemplate tpl,
  required double totalLent,
  required double totalBorrowed,
  required pw.TextStyle muted,
}) {
  final totalOpen = totalLent + totalBorrowed;
  if (totalOpen <= 0) {
    return tpl.card(
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'No outstanding balance',
            style: tpl.text(size: 11.5, weight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 3),
          pw.Text('All entries are settled.', style: muted),
        ],
      ),
      expand: true,
    );
  }

  String share(double value) =>
      '${(value / totalOpen * 100).toStringAsFixed(0)}%';

  pw.Widget legendRow({
    required PdfColor color,
    required String label,
    required double value,
  }) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Container(
          width: 7,
          height: 7,
          decoration: pw.BoxDecoration(color: color, shape: pw.BoxShape.circle),
        ),
        pw.SizedBox(width: 7),
        pw.Text(label, style: tpl.text(size: 10)),
        pw.Spacer(),
        pw.Text(
          Formatters.rawCurrency(value),
          style: tpl.text(size: 10.5, weight: pw.FontWeight.bold),
        ),
        pw.SizedBox(width: 8),
        pw.SizedBox(
          width: 46,
          child: pw.Text(
            share(value),
            style: muted,
            textAlign: pw.TextAlign.right,
          ),
        ),
      ],
    );
  }

  return tpl.card(
    pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        tpl.stackedBar([
          PdfBarSegment(weight: totalLent, color: PdfReportTheme.green),
          PdfBarSegment(weight: totalBorrowed, color: PdfReportTheme.red),
        ]),
        pw.SizedBox(height: 12),
        legendRow(
          color: PdfReportTheme.green,
          label: 'Lent to you',
          value: totalLent,
        ),
        pw.SizedBox(height: 6),
        legendRow(
          color: PdfReportTheme.red,
          label: 'Borrowed from you',
          value: totalBorrowed,
        ),
      ],
    ),
  );
}

pw.Widget _buildEntriesSection({
  required PdfReportTemplate tpl,
  required String eyebrow,
  required String title,
  required List<LendEntryEntity> entries,
  required bool showRemaining,
  required pw.TextStyle cell,
}) {
  final rows = entries.map((entry) {
    final isLent = entry.type == LendEntryType.lent;
    final remaining = (entry.amount - entry.settledAmount).clamp(
      0,
      entry.amount,
    );
    final note = _shorten((entry.note ?? '').trim());
    return pw.TableRow(
      children: [
        tpl.tableCell(
          isLent ? 'Lent' : 'Borrowed',
          cell.copyWith(
            color: isLent ? PdfReportTheme.green : PdfReportTheme.red,
            fontWeight: pw.FontWeight.bold,
          ),
          pw.TextAlign.left,
        ),
        tpl.tableCell(
          DateFormat('dd MMM yy').format(entry.date),
          cell.copyWith(color: PdfReportTheme.muted),
          pw.TextAlign.left,
        ),
        tpl.tableCell(
          Formatters.rawCurrency(entry.amount),
          cell.copyWith(fontWeight: pw.FontWeight.bold),
          pw.TextAlign.right,
        ),
        tpl.tableCell(
          showRemaining ? Formatters.rawCurrency(remaining) : 'Settled',
          cell.copyWith(
            color: showRemaining ? PdfReportTheme.ink : PdfReportTheme.muted,
            fontWeight: showRemaining
                ? pw.FontWeight.bold
                : pw.FontWeight.normal,
          ),
          pw.TextAlign.right,
        ),
        tpl.tableCell(
          note.isEmpty ? '-' : note,
          cell.copyWith(fontSize: 9, color: PdfReportTheme.muted),
          pw.TextAlign.left,
        ),
      ],
    );
  }).toList();

  return tpl.tableSection(
    eyebrow: eyebrow,
    title: title,
    trailing: '${entries.length}',
    headers: [
      'Type',
      'Date',
      'Amount',
      showRemaining ? 'Remaining' : 'Status',
      'Note',
    ],
    columnFlex: const {0: 1.3, 1: 1.3, 2: 1.5, 3: 1.5, 4: 2.2},
    columnAlign: const [
      pw.TextAlign.left,
      pw.TextAlign.left,
      pw.TextAlign.right,
      pw.TextAlign.right,
      pw.TextAlign.left,
    ],
    rows: rows,
    rowsPerChunk: _entriesPerChunk,
    firstRowsPerChunk: _firstEntriesPerChunk,
  );
}

pw.Widget _buildSettlementsSection({
  required PdfReportTemplate tpl,
  required List<LendSettlementEventEntity> settlements,
  required Map<String, LendEntryEntity> entryById,
  required pw.TextStyle cell,
}) {
  final rows = settlements.map((event) {
    final entry = entryById[event.entryId];
    String label;
    if (entry == null) {
      label = 'Entry no longer available';
    } else {
      final kind = entry.type == LendEntryType.lent ? 'Lent' : 'Borrowed';
      final date = DateFormat('dd MMM yy').format(entry.date);
      final note = _shorten((entry.note ?? '').trim());
      label = note.isEmpty
          ? '$kind \u00b7 $date'
          : '$kind \u00b7 $date \u00b7 $note';
    }
    return pw.TableRow(
      children: [
        tpl.tableCell(
          DateFormat('dd MMM yy').format(event.date),
          cell.copyWith(color: PdfReportTheme.muted),
          pw.TextAlign.left,
        ),
        tpl.tableCell(
          Formatters.rawCurrency(event.amount),
          cell.copyWith(fontWeight: pw.FontWeight.bold),
          pw.TextAlign.right,
        ),
        tpl.tableCell(
          label,
          cell.copyWith(fontSize: 9, color: PdfReportTheme.muted),
          pw.TextAlign.left,
        ),
      ],
    );
  }).toList();

  return tpl.tableSection(
    eyebrow: 'Settlements',
    title: 'Payments recorded',
    trailing: '${settlements.length}',
    headers: const ['Date', 'Amount', 'Applied to'],
    columnFlex: const {0: 1.4, 1: 1.5, 2: 3.4},
    columnAlign: const [
      pw.TextAlign.left,
      pw.TextAlign.right,
      pw.TextAlign.left,
    ],
    rows: rows,
    rowsPerChunk: _settlementsPerChunk,
    firstRowsPerChunk: _firstSettlementsPerChunk,
  );
}

List<String> _buildTakeaways({
  required String personName,
  required double net,
  required List<LendEntryEntity> activeEntries,
  required List<LendEntryEntity> settledEntries,
  required List<LendSettlementEventEntity> settlements,
}) {
  final points = <String>[];
  final openCount = _plural(activeEntries.length, 'open entry', 'open entries');

  if (activeEntries.isEmpty) {
    points.add(
      settledEntries.isNotEmpty
          ? 'All entries with $personName are fully settled.'
          : 'No open entries remain.',
    );
  } else if (net > 0) {
    points.add('You owe ${Formatters.rawCurrency(net)} across $openCount.');
  } else if (net < 0) {
    points.add(
      '${Formatters.rawCurrency(net.abs())} is owed to you across $openCount.',
    );
  } else {
    points.add('Open lent and borrowed amounts balance out to zero.');
  }

  if (settlements.isNotEmpty) {
    final totalSettled = settlements.fold<double>(
      0,
      (sum, e) => sum + e.amount,
    );
    points.add(
      '${_plural(settlements.length, 'settlement payment')} totalling '
      '${Formatters.rawCurrency(totalSettled)} recorded so far.',
    );
  }

  if (settledEntries.isNotEmpty && activeEntries.isNotEmpty) {
    final count = _plural(settledEntries.length, 'entry', 'entries');
    points.add(
      settledEntries.length == 1
          ? '$count has been closed in full.'
          : '$count have been closed in full.',
    );
  }

  return points;
}

String _plural(int count, String singular, [String? plural]) {
  return '$count ${count == 1 ? singular : (plural ?? '${singular}s')}';
}

String _shorten(String value, {int max = 64}) {
  if (value.length <= max) return value;
  return '${value.substring(0, max - 1).trimRight()}\u2026';
}
