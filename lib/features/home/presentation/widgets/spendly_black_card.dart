import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/utils/formatters.dart';
import 'package:spendly/core/widgets/amount_mask.dart';
import 'package:spendly/core/widgets/app_editorial_hero.dart';

class SpendlyBlackCard extends StatelessWidget {
  const SpendlyBlackCard({
    super.key,
    required this.balance,
    required this.showValues,
    required this.onToggleValues,
    this.goalAllocation = 0,
    this.onTap,
    this.dailyExpense = const [],
  });

  final double balance;
  final bool showValues;
  final VoidCallback onToggleValues;
  final double goalAllocation;
  final VoidCallback? onTap;
  final List<double> dailyExpense;

  @override
  Widget build(BuildContext context) {
    final balanceColor = balance < 0 ? AppHeroColors.red : AppHeroColors.ink;

    return AppEditorialHero(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
      glows: const [
        AppHeroGlow(
          color: AppHeroColors.green,
          alpha: 0.16,
          size: 170,
          top: -58,
          right: 10,
        ),
        AppHeroGlow(
          color: AppHeroColors.purple,
          alpha: 0.14,
          size: 160,
          bottom: -60,
          left: -30,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'SPEND SNAPSHOT',
                style: TextStyle(
                  color: AppHeroColors.inkSoft,
                  fontSize: AppFontSizes.overline,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: onToggleValues,
                tooltip: showValues ? 'Hide amounts' : 'Show amounts',
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 28,
                  height: 28,
                ),
                padding: EdgeInsets.zero,
                icon: Icon(
                  showValues ? AppIcons.eye : AppIcons.eyeOff,
                  size: 16,
                  color: AppHeroColors.inkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 124,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final leftWidth = (constraints.maxWidth * 0.44).clamp(
                  132.0,
                  164.0,
                );
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: leftWidth,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Available to spend',
                              style: TextStyle(
                                color: AppHeroColors.ink,
                                fontSize: AppFontSizes.heading,
                                fontWeight: FontWeight.w500,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: AmountView(
                                    balance,
                                    style: TextStyle(
                                      color: balanceColor,
                                      fontSize: AppFontSizes.display,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -1.1,
                                      height: 1,
                                    ),
                                    maskColor: balanceColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          if (goalAllocation > 0)
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: AmountView(
                                goalAllocation,
                                formatter: (v) =>
                                    '${Formatters.currencyCompact(v)} allocated to goals',
                                style: TextStyle(
                                  color: AppColors.gold.withValues(alpha: 0.92),
                                  fontSize: AppFontSizes.captionPlus,
                                  fontWeight: FontWeight.w600,
                                ),
                                maskColor: AppColors.gold.withValues(
                                  alpha: 0.92,
                                ),
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.fromLTRB(9, 5, 6, 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(
                                  AppRadii.pill,
                                ),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.10),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'View details',
                                    style: TextStyle(
                                      color: AppHeroColors.ink,
                                      fontSize: AppFontSizes.overlinePlus,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.1,
                                    ),
                                  ),
                                  SizedBox(width: 2),
                                  Icon(
                                    AppIcons.chevronRight,
                                    size: 12,
                                    color: AppHeroColors.ink,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SpendGraphArea(
                        values: dailyExpense,
                        todayIndex: math.max(DateTime.now().day - 1, 0),
                        lineColor: AppHeroColors.green,
                        fillColor: AppHeroColors.green.withValues(alpha: 0.26),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SpendGraphArea extends StatefulWidget {
  const _SpendGraphArea({
    required this.values,
    required this.todayIndex,
    required this.lineColor,
    required this.fillColor,
  });

  final List<double> values;
  final int todayIndex;
  final Color lineColor;
  final Color fillColor;

  @override
  State<_SpendGraphArea> createState() => _SpendGraphAreaState();
}

class _SpendGraphAreaState extends State<_SpendGraphArea>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Daily spending chart this month; higher peaks mean more spent',
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _SpendGraphPainter(
              values: widget.values,
              todayIndex: widget.todayIndex,
              pulse: _controller.value,
              lineColor: widget.lineColor,
              fillColor: widget.fillColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _SpendGraphPainter extends CustomPainter {
  const _SpendGraphPainter({
    required this.values,
    required this.todayIndex,
    required this.pulse,
    required this.lineColor,
    required this.fillColor,
  });

  final List<double> values;
  final int todayIndex;
  final double pulse;
  final Color lineColor;
  final Color fillColor;

  static const double sidePadX = 16.0;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    final n = values.length;
    if (n == 0) return;

    canvas.clipRect(Offset.zero & size);

    // Generous padding keeps the pulsing final dot, glow and last-day
    // values fully inside the chart bounds.
    const padX = sidePadX;
    const padTop = 12.0;
    const padBottom = 12.0;
    final drawW = math.max(width - padX * 2, 1.0);
    final baseY = height - padBottom;
    final top = padTop;
    final chartH = math.max(baseY - top, 1.0);
    final seg = drawW / n;
    final lastDataIndex = values.lastIndexWhere((v) => v > 0);
    final lastVisible = math
        .max(todayIndex.clamp(0, n - 1), lastDataIndex)
        .clamp(0, n - 1);

    final visible = values.sublist(0, lastVisible + 1);
    final maxV = visible.reduce(math.max);

    Offset pointFor(int index, double value) {
      final x = padX + index * seg + seg / 2;
      final ratio = maxV <= 0 ? 0.0 : (value / maxV).clamp(0.0, 1.0);
      final y = maxV <= 0 ? baseY : baseY - ratio * chartH;
      return Offset(x, y.clamp(top, baseY));
    }

    void drawGlowDot(Offset pos) {
      final p = Offset(
        pos.dx.clamp(padX, width - padX),
        pos.dy.clamp(top, baseY),
      );
      final glowRadius = 6.0 + pulse * 5.5;
      final glowAlpha = 0.16 + pulse * 0.22;
      canvas.drawCircle(
        p,
        glowRadius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              lineColor.withValues(alpha: glowAlpha),
              lineColor.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: p, radius: glowRadius)),
      );
      canvas.drawCircle(
        p,
        6.5 - pulse * 1.5,
        Paint()
          ..color = lineColor.withValues(alpha: 0.16)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
      canvas.drawCircle(p, 3.6, Paint()..color = lineColor);
    }

    if (maxV <= 0) {
      // No spend yet — anchor a quietly pulsing dot at today's column.
      drawGlowDot(pointFor(lastVisible, 0));
      return;
    }

    final pts = <Offset>[
      for (var i = 0; i < visible.length; i++)
        if (visible[i] > 0) pointFor(i, visible[i]),
    ];

    if (pts.isEmpty) {
      drawGlowDot(pointFor(lastVisible, 0));
      return;
    }

    final linePath = _smoothPath(pts, minY: top, maxY: baseY);
    final firstPoint = pts.first;
    final lastPoint = pts.last;

    // Soft gradient area fill under the trend line.
    final fillPath = Path.from(linePath)
      ..lineTo(lastPoint.dx, baseY)
      ..lineTo(firstPoint.dx, baseY)
      ..close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [fillColor, fillColor.withValues(alpha: 0.02)],
        ).createShader(Rect.fromLTRB(0, 0, width, height)),
    );

    if (pts.length == 1) {
      canvas.drawLine(
        Offset(lastPoint.dx, baseY),
        lastPoint,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [lineColor, lineColor.withValues(alpha: 0.2)],
          ).createShader(Rect.fromLTRB(0, top, width, baseY))
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
    } else {
      canvas.drawPath(
        linePath,
        Paint()
          ..color = lineColor.withValues(alpha: 0.12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        linePath,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    drawGlowDot(lastPoint);
  }

  static Path _smoothPath(
    List<Offset> pts, {
    required double minY,
    required double maxY,
  }) {
    double clampY(double y) => y.clamp(minY, maxY);
    final path = Path();
    if (pts.isEmpty) return path;
    if (pts.length == 1) {
      path.moveTo(pts.first.dx, pts.first.dy);
      return path;
    }
    path.moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = i - 1 < 0 ? pts[0] : pts[i - 1];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = i + 2 < pts.length ? pts[i + 2] : pts[i + 1];
      final cp1 = p1 + (p2 - p0) * (1 / 6);
      final cp2 = p2 - (p3 - p1) * (1 / 6);
      path.cubicTo(
        cp1.dx,
        clampY(cp1.dy),
        cp2.dx,
        clampY(cp2.dy),
        p2.dx,
        p2.dy,
      );
    }
    return path;
  }

  @override
  bool shouldRepaint(covariant _SpendGraphPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.todayIndex != todayIndex ||
        oldDelegate.pulse != pulse ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.fillColor != fillColor;
  }
}
