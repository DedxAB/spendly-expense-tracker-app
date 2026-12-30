import 'package:flutter/material.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';

enum AppToastStyle { normal, success, error }

void showAppToast(
  BuildContext context,
  String message, {
  AppToastStyle style = AppToastStyle.normal,
  Duration duration = const Duration(seconds: 3),
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late OverlayEntry entry;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  entry = OverlayEntry(
    builder: (_) => _TopToast(
      message: message,
      style: style,
      isDark: isDark,
      onDismiss: () {
        if (entry.mounted) entry.remove();
      },
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
    ),
  );

  overlay.insert(entry);
}

class _TopToast extends StatefulWidget {
  final String message;
  final AppToastStyle style;
  final bool isDark;
  final VoidCallback onDismiss;
  final Duration duration;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _TopToast({
    required this.message,
    required this.style,
    required this.isDark,
    required this.onDismiss,
    required this.duration,
    this.actionLabel,
    this.onAction,
  });

  @override
  State<_TopToast> createState() => _TopToastState();
}

class _TopToastState extends State<_TopToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      reverseDuration: const Duration(milliseconds: 180),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, -0.35),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);

    _controller.forward();
    Future.delayed(widget.duration, _dismiss);
  }

  void _dismiss() {
    if (_dismissed || !mounted) return;
    _dismissed = true;
    _controller.reverse().then((_) {
      widget.onDismiss();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (accent, icon) = switch (widget.style) {
      AppToastStyle.success => (const Color(0xFF34C47A), Icons.check_rounded),
      AppToastStyle.error => (
        const Color(0xFFFF6B6B),
        Icons.error_outline_rounded,
      ),
      AppToastStyle.normal => (
        widget.isDark ? const Color(0xFFEAEAEA) : const Color(0xFF1A1C1E),
        Icons.notifications_none_rounded,
      ),
    };

    final bg = widget.isDark ? const Color(0xFF1C1F23) : Colors.white;
    final text = widget.isDark
        ? const Color(0xFFF2F2F2)
        : const Color(0xFF17181A);
    final sub = widget.isDark
        ? const Color(0xFFB8BCC2)
        : const Color(0xFF5C6168);
    final border = widget.isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    return Align(
      alignment: Alignment.topCenter,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 10, right: 16, left: 16),
          child: SlideTransition(
            position: _slide,
            child: FadeTransition(
              opacity: _fade,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 420),
                  padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: widget.isDark ? 0.30 : 0.10,
                        ),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: accent.withValues(
                            alpha: widget.isDark ? 0.18 : 0.12,
                          ),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(icon, size: 17, color: accent),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.message,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: text,
                                  fontSize: AppFontSizes.label,
                                  fontWeight: FontWeight.w600,
                                  height: 1.3,
                                ),
                              ),
                              if (widget.actionLabel != null) ...[
                                const SizedBox(height: 6),
                                GestureDetector(
                                  onTap: () {
                                    widget.onAction?.call();
                                    _dismiss();
                                  },
                                  child: Text(
                                    widget.actionLabel!,
                                    style: TextStyle(
                                      color: accent,
                                      fontSize: AppFontSizes.caption,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: _dismiss,
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: sub,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
