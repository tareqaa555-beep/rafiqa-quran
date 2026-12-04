import 'package:flutter/material.dart';
import 'package:rafiqa_quran/theme/app_theme.dart';

/// دائرة الحرف الأول للاسم — تُستخدم في القوائم والرأس والغرف.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.label,
    this.size = 44,
    this.gold = false,
    this.highlighted = false,
  });

  final String label;
  final double size;
  final bool gold;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: gold ? palette.goldSoft : palette.surfaceAlt,
        shape: BoxShape.circle,
        border: highlighted ? Border.all(color: palette.gold, width: 2) : null,
      ),
      child: Text(
        label,
        style: AppTheme.heading(
          size: size * 0.34,
          color: gold ? palette.goldInk : palette.ink,
          height: 1.2,
        ),
      ),
    );
  }
}
