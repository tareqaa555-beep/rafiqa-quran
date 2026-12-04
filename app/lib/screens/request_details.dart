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
import 'package:rafiqa_quran/widgets/primary_button.dart';

/// تفاصيل طلب تسميع مع إمكانية قبوله.
class RequestDetailsScreen extends StatefulWidget {
  const RequestDetailsScreen({super.key, required this.request});

  final RecitationRequest request;

  @override
  State<RequestDetailsScreen> createState() => _RequestDetailsScreenState();
}

class _RequestDetailsScreenState extends State<RequestDetailsScreen> {
  late RecitationRequest _request;
  bool _accepting = false;

  @override
  void initState() {
    super.initState();
    _request = widget.request;
  }

  Future<void> _accept() async {
    final AppState state = context.read<AppState>();
    setState(() {
      _accepting = true;
    });
    try {
      final RecitationRequest updated = await state.api.acceptRequest(_request.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _request = updated;
        _accepting = false;
      });
      showMessage(context, 'تم قبول الطلب. سيصلك إشعار عند بدء الجلسة.');
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _accepting = false;
      });
      showMessage(context, error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppState state = context.watch<AppState>();
    final AppUser? owner = _request.owner;
    final AppUser? me = state.user;
    final bool isMine = owner != null && me != null && owner.id == me.id;
    final bool canAccept = _request.isOpen && !isMine;

    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(title: const Text('تفاصيل الطلب')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: <Widget>[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      AppAvatar(label: owner?.initial ?? 'ق', size: 48),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              owner?.displayName ?? 'مشتركة',
                              style: AppTheme.body(
                                size: 15,
                                weight: FontWeight.w600,
                                color: palette.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              owner == null
                                  ? 'صاحبة الطلب'
                                  : '${owner.cityLabel} · مستوى ${formatNumber(owner.level)}',
                              style: AppTheme.body(size: 11.5, color: palette.inkMuted),
                            ),
                          ],
                        ),
                      ),
                      AppChip(label: _request.typeLabel, gold: _request.isMemorisation),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      AppChip(label: 'سورة ${_request.suraName}'),
                      AppChip(label: _request.ayahLabel),
                      AppChip(label: _request.mediaLabel),
                      AppChip(label: _request.statusLabel),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                children: <Widget>[
                  _row(palette, 'نوع التسميع', _request.typeLabel),
                  _row(palette, 'الوسيلة', _request.mediaLabel),
                  _row(palette, 'المقطع', 'سورة ${_request.suraName} · ${_request.ayahLabel}'),
                  _row(palette, 'الموعد', formatSchedule(_request.scheduledAt)),
                  _row(palette, 'نُشر', formatSince(_request.createdAt)),
                ],
              ),
            ),
            if (isMine) ...<Widget>[
              const SizedBox(height: 12),
              AppCard(
                color: palette.surfaceAlt,
                borderColor: palette.isDark ? palette.border : AppColors.green100,
                showShadow: false,
                child: Text(
                  _request.isOpen
                      ? 'طلبك ظاهر الآن للمشتركات. سيصلك إشعار فور قبوله.'
                      : 'عالجت مشتركة طلبك. تفاصيل الجلسة تظهر في الإشعارات.',
                  style: AppTheme.body(size: 12, color: palette.inkMuted),
                ),
              ),
            ],
            if (_request.isAccepted) ...<Widget>[
              const SizedBox(height: 12),
              AppCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(Icons.videocam_outlined, size: 19, color: palette.chipInk),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'الغرفة الخاصة جاهزة',
                            style: AppTheme.body(
                              size: 13,
                              weight: FontWeight.w600,
                              color: palette.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'تُفتح الغرفة من الخادم عند بدء الجلسة، ولا تُسجَّل المكالمة افتراضياً.',
                            style: AppTheme.body(size: 11.5, color: palette.inkMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            AppCard(
              color: palette.surfaceAlt,
              borderColor: palette.isDark ? palette.border : AppColors.green100,
              showShadow: false,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(Icons.lock_outline, size: 17, color: palette.chipInk),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'غرفة الطلب خاصة بينك وبين من تقبل طلبك، والكاميرا والميكروفون بموافقة كل جلسة.',
                      style: AppTheme.body(size: 11.5, color: palette.inkMuted),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (canAccept)
              PrimaryButton(
                label: 'قبول الطلب',
                loading: _accepting,
                onPressed: _accept,
              )
            else
              Text(
                isMine ? 'هذا طلبك، ولا يمكنك قبوله بنفسك.' : 'هذا الطلب لم يعد متاحاً للقبول.',
                textAlign: TextAlign.center,
                style: AppTheme.body(size: 12, color: palette.inkMuted),
              ),
          ],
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
