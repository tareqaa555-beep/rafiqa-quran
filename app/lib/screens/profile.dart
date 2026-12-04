import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rafiqa_quran/core/api_client.dart';
import 'package:rafiqa_quran/core/formatting.dart';
import 'package:rafiqa_quran/models/models.dart';
import 'package:rafiqa_quran/screens/settings.dart';
import 'package:rafiqa_quran/state/app_state.dart';
import 'package:rafiqa_quran/theme/app_theme.dart';
import 'package:rafiqa_quran/widgets/app_avatar.dart';
import 'package:rafiqa_quran/widgets/app_card.dart';
import 'package:rafiqa_quran/widgets/app_chip.dart';
import 'package:rafiqa_quran/widgets/empty_state.dart';
import 'package:rafiqa_quran/widgets/error_state.dart';
import 'package:rafiqa_quran/widgets/loading_state.dart';
import 'package:rafiqa_quran/widgets/section_title.dart';

/// الملف الشخصي والإنجازات: الحساب، العدادات، والشارات.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _loading = true;
  String? _error;
  UserProfile? _profile;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final ApiClient api = context.read<AppState>().api;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final UserProfile profile = await api.profile();
      if (!mounted) {
        return;
      }
      setState(() {
        _profile = profile;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error.message;
      });
    }
  }

  String _maskedPhone(String? phone) {
    if (phone == null || phone.length < 4) {
      return '—';
    }
    return '•••• ${phone.substring(phone.length - 4)}';
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(
        title: const Text('ملفي'),
        actions: <Widget>[
          IconButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (BuildContext context) => const SettingsScreen(),
              ),
            ),
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'الإعدادات',
          ),
        ],
      ),
      body: SafeArea(top: false, child: _body(palette)),
    );
  }

  Widget _body(AppPalette palette) {
    if (_loading) {
      return const LoadingState();
    }
    final String? error = _error;
    if (error != null) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: ErrorState(message: error, onRetry: _load),
      );
    }
    final UserProfile? profile = _profile;
    if (profile == null) {
      return const SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: ErrorState(message: 'لم نجد بيانات ملفك.'),
      );
    }

    final AppUser user = profile.user;
    final List<Achievement> achievements = profile.achievements;

    return RefreshIndicator(
      onRefresh: _load,
      color: palette.primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: <Widget>[
          AppCard(
            child: Row(
              children: <Widget>[
                AppAvatar(label: user.initial, size: 58),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        user.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.heading(size: 16, color: palette.ink),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${user.cityLabel} · مستوى ${formatNumber(user.level)}',
                        style: AppTheme.body(size: 11.5, color: palette.inkMuted),
                      ),
                    ],
                  ),
                ),
                AppChip(
                  label: user.verified ? 'موثّقة' : 'قيد التحقق',
                  gold: user.verified,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _stat(palette, 'طلبات', profile.requestsCount),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _stat(palette, 'تسجيلات', profile.recordingsCount),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _stat(palette, 'حلقات', profile.halaqatCount),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SectionTitle(
            title: 'الشارات',
            actionLabel: '${formatNumber(achievements.length)} شارة',
          ),
          const SizedBox(height: 10),
          if (achievements.isEmpty)
            const EmptyState(
              title: 'لم تحصلي على شارة بعد',
              message: 'تأتي الشارات مع أول جلسة تسميع مكتملة وأول أسبوع مراجعة',
              icon: Icons.workspace_premium_outlined,
            )
          else
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: <Widget>[
                for (final Achievement achievement in achievements)
                  SizedBox(
                    width: 74,
                    child: Column(
                      children: <Widget>[
                        Container(
                          width: 52,
                          height: 52,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: palette.goldSoft,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '✦',
                            style: AppTheme.heading(size: 18, color: palette.goldInk),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          achievement.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: AppTheme.body(size: 10.5, color: palette.inkMuted),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 18),
          AppCard(
            child: Column(
              children: <Widget>[
                _row(palette, 'رقم الجوال', _maskedPhone(user.phone)),
                _row(palette, 'الحلقات', '${formatNumber(profile.halaqatCount)} حلقة'),
                _row(palette, 'الطلبات', '${formatNumber(profile.requestsCount)} طلب'),
                _row(palette, 'التسميع المسجل', '${formatNumber(profile.recordingsCount)} تسجيل'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (BuildContext context) => const SettingsScreen(),
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(Icons.lock_outline, size: 18, color: palette.chipInk),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'الإعدادات والخصوصية',
                    style: AppTheme.body(
                      size: 13,
                      weight: FontWeight.w500,
                      color: palette.ink,
                    ),
                  ),
                ),
                Icon(Icons.chevron_left, size: 20, color: palette.inkMuted),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(AppPalette palette, String label, int value) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      child: Column(
        children: <Widget>[
          Text(
            formatNumber(value),
            style: AppTheme.heading(size: 17, color: palette.ink),
          ),
          const SizedBox(height: 3),
          Text(label, style: AppTheme.body(size: 11, color: palette.inkMuted)),
        ],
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
