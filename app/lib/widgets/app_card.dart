import 'package:flutter/material.dart';
import 'package:rafiqa_quran/theme/app_theme.dart';

/// البطاقة الأساسية: سطح أبيض/ليلي، حدّ رقيق، زوايا مدوّرة وظل خفيف.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
    this.borderColor,
    this.borderRadius = AppRadius.mdAll,
    this.showShadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final BorderRadius borderRadius;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Widget inner = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? palette.surface,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor ?? palette.border),
        boxShadow: showShadow ? AppTheme.cardShadow(palette) : const <BoxShadow>[],
      ),
      child: child,
    );

    final VoidCallback? tap = onTap;
    if (tap == null) {
      return inner;
    }
    return Material(
      color: AppColors.transparent,
      borderRadius: borderRadius,
      child: InkWell(borderRadius: borderRadius, onTap: tap, child: inner),
    );
  }
}
