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
  });

  final double value;
  final TextStyle? style;
  final Color? maskColor;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  /// Optional formatter for the visible value. Defaults to [Formatters.currency].
  final String Function(num value)? formatter;

  @override
  Widget build(BuildContext context) {
    if (AmountVisibilityController.isVisible) {
      return Text(
        formatter?.call(value) ?? Formatters.currency(value),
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
