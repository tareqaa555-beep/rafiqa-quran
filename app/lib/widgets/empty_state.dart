import 'package:flutter/material.dart';
import 'package:rafiqa_quran/theme/app_theme.dart';

/// حالة الفراغ: إطار متقطّع برسالة عربية وخطوة مقترحة.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.auto_awesome_outlined,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final String? text = message;
    final String? action = actionLabel;
    final VoidCallback? tap = onAction;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 26),
      decoration: BoxDecoration(
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: palette.border, width: 1.5),
        color: palette.isDark ? AppColors.transparent : palette.surface,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 26, color: palette.inkMuted),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTheme.body(
              size: 13,
              weight: FontWeight.w500,
              color: palette.ink,
            ),
          ),
          if (text != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppTheme.body(size: 11.5, color: palette.inkMuted),
            ),
          ],
          if (action != null && tap != null) ...<Widget>[
            const SizedBox(height: 12),
            TextButton(
              onPressed: tap,
              style: TextButton.styleFrom(
                foregroundColor: palette.isDark ? palette.gold : palette.primary,
                shape: const RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
              ),
              child: Text(action, style: AppTheme.body(size: 12.5, weight: FontWeight.w600)),
            ),
          ],
        ],
      ),
    );
  }
}
