import 'package:flutter/material.dart';
import 'package:rafiqa_quran/theme/app_theme.dart';

/// عنوان قسم داخل الشاشة، مع رابط «الكل» اختياري على الطرف الآخر.
class SectionTitle extends StatelessWidget {
  const SectionTitle({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final String? action = actionLabel;
    final VoidCallback? tap = onAction;

    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            title,
            style: AppTheme.heading(size: 15.5, color: palette.ink),
          ),
        ),
        if (action != null)
          GestureDetector(
            onTap: tap,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Text(
                action,
                style: AppTheme.body(size: 11.5, color: palette.inkMuted),
              ),
            ),
          ),
      ],
    );
  }
}
