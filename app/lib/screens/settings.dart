import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rafiqa_quran/core/ui.dart';
import 'package:rafiqa_quran/screens/login_phone.dart';
import 'package:rafiqa_quran/state/app_state.dart';
import 'package:rafiqa_quran/theme/app_theme.dart';
import 'package:rafiqa_quran/widgets/app_card.dart';
import 'package:rafiqa_quran/widgets/app_chip.dart';
import 'package:rafiqa_quran/widgets/primary_button.dart';
import 'package:rafiqa_quran/widgets/section_title.dart';

/// الإعدادات والخصوصية: المظهر، الإشعارات، قواعد الخصوصية، والخروج.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _signingOut = false;

  Future<void> _signOut() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: AppPalette.of(dialogContext).surface,
        title: Text(
          'تسجيل الخروج',
          style: AppTheme.heading(size: 17, color: AppPalette.of(dialogContext).ink),
        ),
        content: Text(
          'سيُمسح رمز الدخول من هذا الجهاز فقط، ويبقى حسابك وبياناتك كما هي.',
          style: AppTheme.body(size: 13, color: AppPalette.of(dialogContext).inkMuted),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('خروج'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final AppState state = context.read<AppState>();
    final NavigatorState navigator = Navigator.of(context);
    setState(() {
      _signingOut = true;
    });
    await state.signOut();
    if (!mounted) {
      return;
    }
    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (BuildContext context) => const LoginPhoneScreen()),
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppState state = context.watch<AppState>();
    final bool verified = state.user?.verified ?? false;

    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(title: const Text('الإعدادات والخصوصية')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: <Widget>[
            SectionTitle(title: 'المظهر'),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: _themeOption(
                    palette,
                    'تلقائي',
                    ThemeMode.system,
                    state.themeMode,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _themeOption(
                    palette,
                    'فاتح',
                    ThemeMode.light,
                    state.themeMode,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _themeOption(
                    palette,
                    'داكن',
                    ThemeMode.dark,
                    state.themeMode,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SectionTitle(title: 'الإشعارات'),
            const SizedBox(height: 10),
            AppCard(
              child: Row(
                children: <Widget>[
                  Icon(Icons.notifications_none, size: 19, color: palette.chipInk),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'إشعارات الطلبات والحلقات',
                          style: AppTheme.body(
                            size: 13,
                            weight: FontWeight.w500,
                            color: palette.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'تُحفظ في هذا الجهاز، وإشعارات النظام تُضاف في تحديث لاحق.',
                          style: AppTheme.body(size: 11, color: palette.inkMuted),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: state.notificationsEnabled,
                    onChanged: (bool value) => state.setNotificationsEnabled(value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SectionTitle(title: 'الخصوصية'),
            const SizedBox(height: 10),
            AppCard(
              child: Column(
                children: <Widget>[
                  _row(palette, 'من يمكنه إرسال طلب لي', 'المتحققات فقط'),
                  _row(palette, 'الكاميرا والميكروفون', 'بموافقة كل جلسة'),
                  _row(palette, 'تسجيل المكالمات', 'مغلق دائماً'),
                  _row(palette, 'الغرف الخاصة', 'للمقبولات فقط'),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: <Widget>[
                        Text(
                          'التحقق من العضوية',
                          style: AppTheme.body(size: 12, color: palette.inkMuted),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: AppChip(
                              label: verified ? 'موثّقة' : 'قيد التحقق',
                              gold: verified,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SectionTitle(title: 'الحساب'),
            const SizedBox(height: 10),
            PrimaryButton(
              label: 'تسجيل الخروج',
              variant: PrimaryButtonVariant.ghost,
              loading: _signingOut,
              onPressed: _signOut,
            ),
            const SizedBox(height: 12),
            AppCard(
              onTap: () => showComingSoon(context),
              color: palette.dangerSoft,
              borderColor: palette.dangerSoft,
              showShadow: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'حذف الحساب',
                    style: AppTheme.body(
                      size: 13,
                      weight: FontWeight.w600,
                      color: palette.danger,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'يُحذف كل سجل التسميع نهائياً، ويُطلب تأكيد كتابي قبل التنفيذ.',
                    style: AppTheme.body(size: 11.5, color: palette.inkMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: Text(
                'رفيقة القرآن · الإصدار ١.٠.٠',
                style: AppTheme.body(size: 10.5, color: palette.inkMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _themeOption(
    AppPalette palette,
    String label,
    ThemeMode mode,
    ThemeMode current,
  ) {
    final bool selected = mode == current;
    return GestureDetector(
      onTap: () => context.read<AppState>().setThemeMode(mode),
      child: Container(
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? palette.primary : palette.surfaceAlt,
          borderRadius: AppRadius.pillAll,
        ),
        child: Text(
          label,
          style: AppTheme.body(
            size: 12.5,
            weight: FontWeight.w600,
            color: selected ? palette.primaryOn : palette.inkMuted,
            height: 1.2,
          ),
        ),
      ),
    );
  }

  Widget _row(AppPalette palette, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: <Widget>[
          Text(label, style: AppTheme.body(size: 12, color: palette.inkMuted)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTheme.body(size: 12.5, color: palette.ink),
            ),
          ),
        ],
      ),
    );
  }
}
