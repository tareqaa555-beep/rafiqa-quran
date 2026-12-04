import 'package:flutter/material.dart';
import 'package:rafiqa_quran/theme/app_theme.dart';

/// شريحة صغيرة (chip) للتصنيفات والوسوم: «حفظ»، «فيديو»، «٧/١٠ متعلمات».
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.gold = false,
    this.icon,
    this.onTap,
    this.selected = false,
  });

  final String label;
  final bool gold;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Color background = selected
        ? palette.primary
        : (gold ? palette.goldSoft : palette.surfaceAlt);
    final Color foreground = selected
        ? palette.primaryOn
        : (gold ? palette.goldInk : palette.chipInk);
    final IconData? iconValue = icon;

    final Widget content = Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (iconValue != null) ...<Widget>[
            Icon(iconValue, size: 14, color: foreground),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(size: 11.5, color: foreground, height: 1.3),
            ),
          ),
        ],
      ),
    );

    final VoidCallback? tap = onTap;
    if (tap == null) {
      return content;
    }
    return GestureDetector(onTap: tap, behavior: HitTestBehavior.opaque, child: content);
  }
}
