import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rafiqa_quran/core/api_client.dart';
import 'package:rafiqa_quran/core/formatting.dart';
import 'package:rafiqa_quran/core/ui.dart';
import 'package:rafiqa_quran/models/models.dart';
import 'package:rafiqa_quran/state/app_state.dart';
import 'package:rafiqa_quran/theme/app_theme.dart';
import 'package:rafiqa_quran/widgets/app_avatar.dart';
import 'package:rafiqa_quran/widgets/app_card.dart';
import 'package:rafiqa_quran/widgets/app_chip.dart';
import 'package:rafiqa_quran/widgets/error_state.dart';
import 'package:rafiqa_quran/widgets/loading_state.dart';
import 'package:rafiqa_quran/widgets/primary_button.dart';

/// الغرفة الافتراضية للحلقة: الأسماء، المقاعد، وأدوات الجلسة.
class HalaqaRoomScreen extends StatefulWidget {
  const HalaqaRoomScreen({super.key, required this.halaqaId, this.halaqa});

  final String halaqaId;
  final Halaqa? halaqa;

  @override
  State<HalaqaRoomScreen> createState() => _HalaqaRoomScreenState();
}

class _HalaqaRoomScreenState extends State<HalaqaRoomScreen> {
  HalaqaDetail? _detail;
  bool _loading = true;
  bool _joining = false;
  String? _error;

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
      final HalaqaDetail detail = await api.halaqaDetail(widget.halaqaId);
      if (!mounted) {
        return;
      }
      setState(() {
        _detail = detail;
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

  Future<void> _join() async {
    final ApiClient api = context.read<AppState>().api;
    setState(() {
      _joining = true;
    });
    try {
      await api.joinHalaqa(widget.halaqaId);
      if (!mounted) {
        return;
      }
      setState(() {
        _joining = false;
      });
      showMessage(context, 'تم انضمامك إلى الحلقة.');
      await _load();
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _joining = false;
      });
      showMessage(context, error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Halaqa? initial = widget.halaqa;
    final String title = _detail?.halaqa.title ?? initial?.title ?? 'غرفة الحلقة';

    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: <Widget>[
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh), tooltip: 'تحديث'),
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
    final HalaqaDetail? detail = _detail;
    if (detail == null) {
      return const SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: ErrorState(message: 'لم نجد تفاصيل هذه الحلقة.'),
      );
    }

    final Halaqa halaqa = detail.halaqa;
    final AppState state = context.watch<AppState>();
    final AppUser? me = state.user;
    final bool isMember = me != null && detail.includes(me.id);
    final bool canJoin = !isMember && detail.freeSeats > 0;

    return RefreshIndicator(
      onRefresh: _load,
      color: palette.primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: <Widget>[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AppAvatar(
                      label: halaqa.teacherName.substring(0, 1),
                      size: 48,
                      gold: true,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'المعلمة ${halaqa.teacherName}',
                            style: AppTheme.body(
                              size: 13.5,
                              weight: FontWeight.w600,
                              color: palette.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            halaqa.schedule.trim().isEmpty
                                ? 'المواعيد تُعلنها المعلمة'
                                : halaqa.schedule,
                            style: AppTheme.body(size: 11.5, color: palette.inkMuted),
                          ),
                        ],
                      ),
                    ),
                    AppChip(
                      label: '${formatNumber(detail.learners.length)}/${formatNumber(halaqa.maxLearners)}',
                      gold: true,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    AppChip(label: halaqa.specialtyLabel),
                    AppChip(
                      label: isMember ? 'أنتِ عضوة' : 'لم تنضمي بعد',
                      selected: isMember,
                    ),
                    if (detail.freeSeats == 0) const AppChip(label: 'مكتملة'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'الأسماء في الحلقة',
                  style: AppTheme.heading(size: 14.5, color: palette.ink),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: <Widget>[
                    for (final HalaqaMember member in detail.members)
                      SizedBox(
                        width: 60,
                        child: Column(
                          children: <Widget>[
                            AppAvatar(
                              label: member.initial,
                              gold: member.isTeacher,
                              highlighted: member.isTeacher,
                              size: 44,
                            ),
                            const SizedBox(height: 5),
                            Text(
                              member.isTeacher ? 'المعلمة' : member.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AppTheme.body(size: 10.5, color: palette.inkMuted),
                            ),
                          ],
                        ),
                      ),
                    if (detail.freeSeats > 0)
                      SizedBox(
                        width: 60,
                        child: Column(
                          children: <Widget>[
                            Container(
                              width: 44,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: palette.border, width: 1.5),
                              ),
                              child: Text(
                                '+${formatNumber(detail.freeSeats)}',
                                style: AppTheme.body(size: 12, color: palette.inkMuted),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'مقاعد',
                              textAlign: TextAlign.center,
                              style: AppTheme.body(size: 10.5, color: palette.inkMuted),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'أدوات الجلسة',
                  style: AppTheme.heading(size: 14.5, color: palette.ink),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: <Widget>[
                    _control(palette, Icons.mic_none, 'ميكروفون'),
                    _control(palette, Icons.videocam_outlined, 'كاميرا'),
                    _control(palette, Icons.screen_share_outlined, 'مشاركة القرآن'),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'الاتصال الصوتي والمرئي الجماعي ومشاركة الشاشة قيد التجهيز في هذا الإصدار، '
                  'وستُفتح من الخادم دون أي تسجيل افتراضي.',
                  style: AppTheme.body(size: 11.5, color: palette.inkMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.record_voice_over_outlined, size: 18, color: palette.chipInk),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'دور التسميع تُديره المعلمة: تُسمِّع متعلمة واحدة في كل مرة، '
                    'وباقي الحلقة تستمع مع إغلاق ميكروفوناتها.',
                    style: AppTheme.body(size: 11.5, color: palette.inkMuted),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
            decoration: BoxDecoration(
              color: palette.surfaceAlt,
              borderRadius: AppRadius.mdAll,
              border: Border.all(
                color: palette.isDark ? palette.border : AppColors.green100,
              ),
            ),
            child: Column(
              children: <Widget>[
                Text(
                  'عَمَّ يَتَسَاءَلُونَ ۝ عَنِ النَّبَإِ الْعَظِيمِ',
                  textAlign: TextAlign.center,
                  style: AppTheme.ayah(
                    size: 16,
                    color: palette.isDark ? AppColors.gold100 : AppColors.green900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'النبأ · ١-٢',
                  style: AppTheme.body(size: 11, color: palette.inkMuted),
                ),
              ],
            ),
          ),
          if (canJoin) ...<Widget>[
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'الانضمام للحلقة',
              loading: _joining,
              onPressed: _join,
            ),
          ],
          if (!isMember && detail.freeSeats == 0) ...<Widget>[
            const SizedBox(height: 18),
            Text(
              'الحلقة مكتملة (١٠ متعلمات كحد أقصى).',
              textAlign: TextAlign.center,
              style: AppTheme.body(size: 12, color: palette.inkMuted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _control(AppPalette palette, IconData icon, String label) {
    return Column(
      children: <Widget>[
        GestureDetector(
          onTap: () => showComingSoon(context),
          child: Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: palette.surfaceAlt,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 22, color: palette.chipInk),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: AppTheme.body(size: 10.5, color: palette.inkMuted)),
      ],
    );
  }
}
