import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:spendly/core/constants/app_constants.dart';

/// Shared visual language for Spendly PDF statements (Analytics, Lend/Borrow,
/// etc.). Keeps headers, brand lockup, metrics, section rhythm, bars, tables
/// and footers consistent across every exported report.
class PdfReportTheme {
  static PdfColor get ink => PdfColor.fromHex('#121620');
  static PdfColor get muted => PdfColor.fromHex('#5D6A7E');
  static PdfColor get line => PdfColor.fromHex('#E4E7EC');
  static PdfColor get surface => PdfColor.fromHex('#F7F8FA');
  static PdfColor get white => PdfColor.fromHex('#FFFFFF');
  static PdfColor get gold => PdfColor.fromHex('#D4A017');
  static PdfColor get goldBright => PdfColor.fromHex('#F5B83D');
  static PdfColor get green => PdfColor.fromHex('#0A7A45');
  static PdfColor get red => PdfColor.fromHex('#C6283F');
  static PdfColor get purple => PdfColor.fromHex('#7C3AED');
  static PdfColor get blue => PdfColor.fromHex('#2563EB');
  static PdfColor get headerSubtle => PdfColor.fromHex('#B9C0CC');
  static PdfColor get headerMuted => PdfColor.fromHex('#98A1B0');
}

class PdfMetric {
  const PdfMetric({
    required this.label,
    required this.value,
    this.color,
    this.caption,
  });

  final String label;
  final String value;
  final PdfColor? color;
  final String? caption;
}

class PdfBarSegment {
  const PdfBarSegment({required this.weight, required this.color});

  final double weight;
  final PdfColor color;
}

class PdfReportTemplate {
  PdfReportTemplate({pw.Font? baseFont, pw.Font? boldFont, pw.Font? lucideFont})
    : _baseFont = baseFont,
      _boldFont = boldFont,
      _lucideFont = lucideFont;

  final pw.Font? _baseFont;
  final pw.Font? _boldFont;
  final pw.Font? _lucideFont;

  static const double pageMargin = 36;
  static const double sectionGap = 20;

  pw.Font? get font => _baseFont;
  pw.Font? get iconFont => _lucideFont;

  pw.TextStyle text({
    double size = 10,
    pw.FontWeight? weight,
    PdfColor? color,
    pw.Font? font,
    double? letterSpacing,
    double? lineSpacing,
  }) {
    final normal = font ?? _baseFont;
    final bold = _boldFont ?? normal;
    return pw.TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color ?? PdfReportTheme.ink,
      fontNormal: normal,
      fontBold: bold,
      fontItalic: normal,
      fontBoldItalic: bold,
      letterSpacing: letterSpacing,
      lineSpacing: lineSpacing ?? size * 0.25,
    );
  }

  /// Dark editorial masthead with the report title on the left and the
  /// Spendly brand lockup and issue date on the right.
  pw.Widget header({
    required String eyebrow,
    required String title,
    String? subtitle,
    DateTime? generatedAt,
  }) {
    final dateLabel = DateFormat(
      'dd MMMM yyyy',
    ).format(generatedAt ?? DateTime.now());
    return pw.Container(
      padding: const pw.EdgeInsets.fromLTRB(24, 22, 24, 22),
      decoration: pw.BoxDecoration(
        color: PdfReportTheme.ink,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(16)),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  children: [
                    pw.Container(
                      width: 18,
                      height: 2,
                      color: PdfReportTheme.gold,
                    ),
                    pw.SizedBox(width: 8),
                    pw.Text(
                      eyebrow.toUpperCase(),
                      style: text(
                        size: 8.5,
                        weight: pw.FontWeight.bold,
                        color: PdfReportTheme.gold,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 10),
                pw.Text(
                  title,
                  style: text(
                    size: 25,
                    weight: pw.FontWeight.bold,
                    color: PdfReportTheme.white,
                    letterSpacing: -0.2,
                    lineSpacing: 3,
                  ),
                ),
                if (subtitle != null && subtitle.isNotEmpty) ...[
                  pw.SizedBox(height: 6),
                  pw.Text(
                    subtitle,
                    style: text(
                      size: 10.5,
                      color: PdfReportTheme.headerSubtle,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ],
            ),
          ),
          pw.SizedBox(width: 18),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Row(
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  pw.Container(
                    width: 30,
                    height: 30,
                    alignment: pw.Alignment.center,
                    decoration: pw.BoxDecoration(
                      gradient: pw.LinearGradient(
                        begin: pw.Alignment.topLeft,
                        end: pw.Alignment.bottomRight,
                        colors: [
                          PdfReportTheme.goldBright,
                          PdfReportTheme.gold,
                        ],
                      ),
                      borderRadius: const pw.BorderRadius.all(
                        pw.Radius.circular(9),
                      ),
                    ),
                    child: pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 1.5),
                      child: pw.Text(
                        'S',
                        style: text(
                          size: 17,
                          weight: pw.FontWeight.bold,
                          color: PdfReportTheme.ink,
                          letterSpacing: -0.2,
                          lineSpacing: 0,
                        ),
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Text(
                    AppConstants.appName,
                    style: text(
                      size: 16.5,
                      weight: pw.FontWeight.bold,
                      color: PdfReportTheme.white,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                dateLabel,
                style: text(
                  size: 9,
                  color: PdfReportTheme.headerMuted,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget runningHeader(String label, {String kind = 'Account statement'}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 12),
      child: pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 8),
        decoration: pw.BoxDecoration(
          border: pw.Border(
            bottom: pw.BorderSide(color: PdfReportTheme.line, width: 0.6),
          ),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Row(
              children: [
                pw.Container(
                  width: 4.5,
                  height: 4.5,
                  decoration: pw.BoxDecoration(
                    color: PdfReportTheme.gold,
                    shape: pw.BoxShape.circle,
                  ),
                ),
                pw.SizedBox(width: 6),
                pw.Text(
                  '${AppConstants.appName}  \u00b7  $label',
                  style: text(
                    size: 8.5,
                    color: PdfReportTheme.muted,
                    letterSpacing: 0.15,
                  ),
                ),
              ],
            ),
            pw.Text(
              kind,
              style: text(
                size: 8.5,
                color: PdfReportTheme.muted,
                letterSpacing: 0.15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget pageFooter(
    pw.Context context, {
    String note =
        'Generated on-device by ${AppConstants.appName} \u00b7 Your data stays private',
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 10),
      child: pw.Container(
        padding: const pw.EdgeInsets.only(top: 8),
        decoration: pw.BoxDecoration(
          border: pw.Border(
            top: pw.BorderSide(color: PdfReportTheme.line, width: 0.6),
          ),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Expanded(
              child: pw.Text(
                note,
                style: text(
                  size: 8.5,
                  color: PdfReportTheme.muted,
                  letterSpacing: 0.1,
                ),
              ),
            ),
            pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: text(
                size: 8.5,
                color: PdfReportTheme.muted,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget sectionHeading({
    required String eyebrow,
    required String title,
    String? trailing,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          width: 22,
          height: 2.5,
          decoration: pw.BoxDecoration(
            color: PdfReportTheme.gold,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(2)),
          ),
        ),
        pw.SizedBox(height: 7),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    eyebrow.toUpperCase(),
                    style: text(
                      size: 8.5,
                      weight: pw.FontWeight.bold,
                      color: PdfReportTheme.muted,
                      letterSpacing: 0.85,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    title,
                    style: text(
                      size: 16,
                      weight: pw.FontWeight.bold,
                      letterSpacing: -0.1,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[
              pw.SizedBox(width: 10),
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 2),
                child: pw.Text(
                  trailing,
                  style: text(
                    size: 9.5,
                    weight: pw.FontWeight.bold,
                    color: PdfReportTheme.muted,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  /// A section heading paired with its content. When [keepTogether] is true
  /// the block is kept on one page instead of orphaning the heading at the
  /// bottom of a page.
  pw.Widget section({
    required String eyebrow,
    required String title,
    String? trailing,
    required pw.Widget child,
    bool keepTogether = true,
  }) {
    final block = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        sectionHeading(eyebrow: eyebrow, title: title, trailing: trailing),
        pw.SizedBox(height: 10),
        child,
      ],
    );
    return keepTogether ? pw.Inseparable(child: block) : block;
  }

  static double get contentWidth => PdfPageFormat.a4.width - pageMargin * 2;

  pw.Widget card(
    pw.Widget child, {
    PdfColor? fill,
    PdfColor? border,
    pw.EdgeInsets padding = const pw.EdgeInsets.all(14),
    bool expand = false,
  }) {
    return pw.Container(
      width: expand ? contentWidth : null,
      padding: padding,
      decoration: pw.BoxDecoration(
        color: fill,
        border: pw.Border.all(color: border ?? PdfReportTheme.line),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
      ),
      child: child,
    );
  }

  pw.Widget metricCards(List<PdfMetric> metrics) {
    if (metrics.isEmpty) return pw.SizedBox.shrink();
    // A single full-height table row makes every KPI card share the tallest
    // card's height, so cards with and without captions stay aligned.
    final cells = <pw.Widget>[];
    final widths = <int, pw.TableColumnWidth>{};
    for (var i = 0; i < metrics.length; i++) {
      if (i > 0) {
        widths[cells.length] = const pw.FixedColumnWidth(8);
        cells.add(pw.SizedBox.shrink());
      }
      widths[cells.length] = const pw.FlexColumnWidth(1);
      cells.add(
        card(
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                metrics[i].label.toUpperCase(),
                style: text(
                  size: 8.4,
                  weight: pw.FontWeight.bold,
                  color: PdfReportTheme.muted,
                  letterSpacing: 0.65,
                ),
              ),
              pw.SizedBox(height: 7),
              pw.FittedBox(
                fit: pw.BoxFit.scaleDown,
                alignment: pw.Alignment.centerLeft,
                child: pw.Text(
                  metrics[i].value,
                  style: text(
                    size: 14,
                    weight: pw.FontWeight.bold,
                    color: metrics[i].color ?? PdfReportTheme.ink,
                    lineSpacing: 0,
                  ),
                ),
              ),
              if (metrics[i].caption != null) ...[
                pw.SizedBox(height: 4),
                pw.Text(
                  metrics[i].caption!,
                  style: text(size: 8.8, color: PdfReportTheme.muted),
                ),
              ],
            ],
          ),
          fill: PdfReportTheme.surface,
          padding: const pw.EdgeInsets.fromLTRB(11, 12, 11, 12),
        ),
      );
    }
    return pw.Table(
      columnWidths: widths,
      children: [
        pw.TableRow(
          verticalAlignment: pw.TableCellVerticalAlignment.full,
          children: cells,
        ),
      ],
    );
  }

  pw.Widget stackedBar(List<PdfBarSegment> segments, {double height = 9}) {
    final active = segments.where((s) => s.weight > 0).toList();
    if (active.isEmpty) {
      return pw.Container(
        height: height,
        decoration: pw.BoxDecoration(
          color: PdfReportTheme.line,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
        ),
      );
    }
    return pw.ClipRRect(
      horizontalRadius: 4,
      verticalRadius: 4,
      child: pw.Row(
        children: [
          for (final segment in active)
            pw.Expanded(
              flex: (segment.weight * 1000).round() + 1,
              child: pw.Container(height: height, color: segment.color),
            ),
        ],
      ),
    );
  }

  pw.Widget keyValueRow(
    String label,
    String value, {
    PdfColor? valueColor,
    bool boldValue = true,
  }) {
    return pw.Row(
      children: [
        pw.Expanded(child: pw.Text(label, style: text(size: 10))),
        pw.SizedBox(width: 10),
        pw.Flexible(
          child: pw.Text(
            value,
            textAlign: pw.TextAlign.right,
            style: text(
              size: 10.5,
              weight: boldValue ? pw.FontWeight.bold : null,
              color: valueColor ?? PdfReportTheme.ink,
            ),
          ),
        ),
      ],
    );
  }

  pw.Widget bulletList(
    List<String> points, {
    PdfColor? bulletColor,
    double size = 10,
  }) {
    return card(
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < points.length; i++) ...[
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  '\u2022',
                  style: text(
                    size: size,
                    weight: pw.FontWeight.bold,
                    color: bulletColor ?? PdfReportTheme.gold,
                    lineSpacing: 0,
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: pw.Text(points[i], style: text(size: size)),
                ),
              ],
            ),
            if (i != points.length - 1) pw.SizedBox(height: 6),
          ],
        ],
      ),
      fill: PdfReportTheme.surface,
      padding: const pw.EdgeInsets.fromLTRB(15, 14, 15, 14),
    );
  }

  /// Builds a titled table that paginates in safe chunks. Every chunk stays
  /// whole on its page, so headings never orphan and long tables never clip.
  pw.Widget tableSection({
    required String eyebrow,
    required String title,
    String? trailing,
    required List<String> headers,
    required List<pw.TableRow> rows,
    required Map<int, double> columnFlex,
    List<pw.TextAlign>? columnAlign,
    List<pw.Widget>? footerCells,
    int rowsPerChunk = 12,
    int? firstRowsPerChunk,
  }) {
    final chunks = <List<pw.TableRow>>[];
    if (rows.length <= rowsPerChunk) {
      chunks.add(List.of(rows));
    } else {
      var firstSize = firstRowsPerChunk ?? rowsPerChunk;
      if (firstSize < 1) firstSize = 1;
      if (firstSize > rowsPerChunk) firstSize = rowsPerChunk;
      if (firstSize > rows.length) firstSize = rows.length;
      chunks.add(rows.sublist(0, firstSize));
      final remaining = rows.length - firstSize;
      final chunkCount = (remaining / rowsPerChunk).ceil();
      final chunkSize = (remaining / chunkCount).ceil();
      var start = firstSize;
      while (start < rows.length) {
        var end = start + chunkSize;
        if (end > rows.length) end = rows.length;
        chunks.add(rows.sublist(start, end));
        start = end;
      }
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < chunks.length; i++)
          pw.Padding(
            padding: pw.EdgeInsets.only(top: i == 0 ? 0 : sectionGap),
            child: pw.Inseparable(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (i == 0)
                    sectionHeading(
                      eyebrow: eyebrow,
                      title: title,
                      trailing: trailing,
                    )
                  else
                    pw.Text(
                      '$title (continued)',
                      style: text(
                        size: 11,
                        weight: pw.FontWeight.bold,
                        color: PdfReportTheme.muted,
                        letterSpacing: 0.1,
                      ),
                    ),
                  pw.SizedBox(height: i == 0 ? 10 : 8),
                  dataTable(
                    headers: headers,
                    rows: chunks[i],
                    columnFlex: columnFlex,
                    columnAlign: columnAlign,
                    footerCells: i == chunks.length - 1 ? footerCells : null,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  pw.Widget dataTable({
    required List<String> headers,
    required List<pw.TableRow> rows,
    required Map<int, double> columnFlex,
    List<pw.TextAlign>? columnAlign,
    List<pw.Widget>? footerCells,
  }) {
    pw.TextAlign alignFor(int index) {
      if (columnAlign != null && index < columnAlign.length) {
        return columnAlign[index];
      }
      return index == 0 ? pw.TextAlign.left : pw.TextAlign.right;
    }

    return pw.Table(
      border: pw.TableBorder(
        top: pw.BorderSide(color: PdfReportTheme.line),
        bottom: pw.BorderSide(color: PdfReportTheme.line),
        horizontalInside: pw.BorderSide(color: PdfReportTheme.line),
      ),
      columnWidths: {
        for (final entry in columnFlex.entries)
          entry.key: pw.FlexColumnWidth(entry.value),
      },
      children: [
        pw.TableRow(
          repeat: true,
          decoration: pw.BoxDecoration(color: PdfReportTheme.ink),
          children: [
            for (var i = 0; i < headers.length; i++)
              tableCell(
                headers[i].toUpperCase(),
                text(
                  size: 8.5,
                  weight: pw.FontWeight.bold,
                  color: PdfReportTheme.white,
                  letterSpacing: 0.65,
                ),
                alignFor(i),
                padding: const pw.EdgeInsets.fromLTRB(8, 9, 8, 9),
              ),
          ],
        ),
        ...rows.asMap().entries.map((entry) {
          final color = entry.key.isEven
              ? PdfReportTheme.white
              : PdfReportTheme.surface;
          return pw.TableRow(
            decoration: pw.BoxDecoration(color: color),
            children: entry.value.children,
          );
        }),
        if (footerCells != null)
          pw.TableRow(
            decoration: pw.BoxDecoration(color: PdfReportTheme.surface),
            children: footerCells,
          ),
      ],
    );
  }

  pw.Widget tableCell(
    String textValue,
    pw.TextStyle style,
    pw.TextAlign align, {
    pw.EdgeInsets padding = const pw.EdgeInsets.fromLTRB(8, 8, 8, 8),
  }) {
    return pw.Padding(
      padding: padding,
      child: pw.Text(textValue, style: style, textAlign: align),
    );
  }
}
