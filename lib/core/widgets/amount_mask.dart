import 'package:flutter/material.dart';
import 'package:spendly/core/utils/amount_visibility.dart';
import 'package:spendly/core/utils/formatters.dart';

class AmountView extends StatelessWidget {
  const AmountView(
    this.value, {
    super.key,
    this.style,
    this.maskColor,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.formatter,
    this.shrinkDecimals = true,
  });

  final double value;
  final TextStyle? style;
  final Color? maskColor;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  /// Optional formatter for the visible value. Defaults to [Formatters.currency].
  final String Function(num value)? formatter;

  /// When true, decimal/paisa digits are rendered slightly smaller.
  final bool shrinkDecimals;

  @override
  Widget build(BuildContext context) {
    if (AmountVisibilityController.isVisible) {
      final text = formatter?.call(value) ?? Formatters.currency(value);
      if (!shrinkDecimals) {
        return Text(
          text,
          style: style,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
        );
      }
      return _AmountStyledText(
        text: text,
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      );
    }
    return Text(
      '✦ ✦ ✦',
      style: (style?.copyWith(color: maskColor)) ?? TextStyle(color: maskColor),
      textAlign: textAlign,
    );
  }
}

/// Renders a pre-formatted amount/currency string with decimal digits smaller.
///
/// Useful when the amount is already formatted (including compact forms like
/// `₹1.2k`) or when the amount is embedded in a larger label is not desired.
class FormattedAmountText extends StatelessWidget {
  const FormattedAmountText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.shrinkDecimals = true,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool shrinkDecimals;

  /// Builds a [TextSpan] with smaller decimal digits, for use inside
  /// [Text.rich] when the amount is embedded in a larger sentence.
  static TextSpan span(String text, {TextStyle? style}) {
    return _AmountStyledText.decimalSpan(text, style: style);
  }

  @override
  Widget build(BuildContext context) {
    if (!shrinkDecimals) {
      return Text(
        text,
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      );
    }
    return _AmountStyledText(
      text: text,
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

/// Renders an amount string with decimal/paisa digits slightly smaller.
///
/// Keeps the integer portion prominent while making `.xx` visually secondary.
/// Used by [AmountView] and can be used directly for pre-formatted amount
/// strings.
class _AmountStyledText extends StatelessWidget {
  const _AmountStyledText({
    required this.text,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  // Skip decimals in percentages (e.g. 21.2%) and compact suffixes (e.g. 1.2k).
  static final RegExp _decimalPattern = RegExp(r'\.\d+(?![A-Za-z%])');

  static TextSpan decimalSpan(String text, {TextStyle? style}) {
    final matches = _decimalPattern.allMatches(text).toList();
    if (matches.isEmpty) return TextSpan(text: text, style: style);

    final baseFontSize = style?.fontSize ?? 14;
    final decimalStyle = (style ?? const TextStyle()).copyWith(
      fontSize: (baseFontSize * 0.72).clamp(8.0, baseFontSize),
      fontWeight: FontWeight.w500,
      letterSpacing: (style?.letterSpacing ?? 0) + 0.1,
    );

    final children = <InlineSpan>[];
    var cursor = 0;
    for (final match in matches) {
      if (match.start > cursor) {
        children.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      children.add(TextSpan(text: match.group(0), style: decimalStyle));
      cursor = match.end;
    }
    if (cursor < text.length) {
      children.add(TextSpan(text: text.substring(cursor)));
    }

    return TextSpan(style: style, children: children);
  }

  @override
  Widget build(BuildContext context) {
    final defaultStyle = DefaultTextStyle.of(context).style;
    final effectiveStyle = defaultStyle.merge(style);
    final matches = _decimalPattern.allMatches(text).toList();

    // No decimal portion (e.g. compact whole values) — render as plain text.
    if (matches.isEmpty) {
      return Text(
        text,
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      );
    }

    final baseFontSize = effectiveStyle.fontSize ?? 14;
    final decimalStyle = effectiveStyle.copyWith(
      fontSize: (baseFontSize * 0.72).clamp(8.0, baseFontSize),
      fontWeight: FontWeight.w500,
      letterSpacing: (effectiveStyle.letterSpacing ?? 0) + 0.1,
    );

    final children = <InlineSpan>[];
    var cursor = 0;
    for (final match in matches) {
      if (match.start > cursor) {
        children.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      children.add(TextSpan(text: match.group(0), style: decimalStyle));
      cursor = match.end;
    }
    if (cursor < text.length) {
      children.add(TextSpan(text: text.substring(cursor)));
    }

    return Text.rich(
      TextSpan(style: style, children: children),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
