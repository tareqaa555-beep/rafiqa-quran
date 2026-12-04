import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rafiqa_quran/core/api_client.dart';
import 'package:rafiqa_quran/core/formatting.dart';
import 'package:rafiqa_quran/screens/home.dart';
import 'package:rafiqa_quran/state/app_state.dart';
import 'package:rafiqa_quran/theme/app_theme.dart';
import 'package:rafiqa_quran/widgets/app_card.dart';
import 'package:rafiqa_quran/widgets/primary_button.dart';

/// إدخال الرمز المُرسل إلى الجوال (٦ أرقام).
class LoginOtpScreen extends StatefulWidget {
  const LoginOtpScreen({super.key, required this.phone, this.devCode});

  final String phone;
  final String? devCode;

  @override
  State<LoginOtpScreen> createState() => _LoginOtpScreenState();
}

class _LoginOtpScreenState extends State<LoginOtpScreen> {
  final TextEditingController _code = TextEditingController();
  final FocusNode _codeFocus = FocusNode();

  Timer? _timer;
  int _secondsLeft = 60;
  bool _verifying = false;
  bool _resending = false;
  String? _error;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    _secondsLeft = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _secondsLeft--;
      });
      if (_secondsLeft <= 0) {
        timer.cancel();
      }
    });
  }

  String get _digits => toAsciiDigits(_code.text).replaceAll(RegExp(r'[^0-9]'), '');

  Future<void> _verify() async {
    final String code = _digits;
    if (code.length != 6) {
      setState(() {
        _error = 'أدخلي الرمز المكوّن من ٦ أرقام.';
      });
      return;
    }

    final AppState state = context.read<AppState>();
    final NavigatorState navigator = Navigator.of(context);
    setState(() {
      _verifying = true;
      _error = null;
    });

    try {
      final SignedInSession session = await state.api.verifyOtp(widget.phone, code);
      await state.completeSignIn(session, widget.phone);
      if (!mounted) {
        return;
      }
      navigator.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (BuildContext context) => const HomeScreen()),
        (Route<dynamic> route) => false,
      );
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _verifying = false;
        _error = error.message;
      });
    }
  }

  Future<void> _resend() async {
    if (_secondsLeft > 0 || _resending) {
      return;
    }
    final AppState state = context.read<AppState>();
    setState(() {
      _resending = true;
      _notice = null;
      _error = null;
    });
    try {
      await state.api.requestOtp(widget.phone);
      if (!mounted) {
        return;
      }
      setState(() {
        _resending = false;
        _notice = 'أرسلنا رمزاً جديداً إلى رقمك.';
      });
      _startCountdown();
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _resending = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final String? error = _error;
    final String? notice = _notice;
    final String? devCode = widget.devCode;
    final bool canResend = _secondsLeft <= 0;

    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(title: const Text('رمز التحقق')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: <Widget>[
            Text(
              'أدخلي الرمز المُرسل إلى',
              style: AppTheme.body(size: 13, color: palette.inkMuted),
            ),
            const SizedBox(height: 4),
            Text(
              widget.phone,
              textDirection: TextDirection.ltr,
              style: AppTheme.heading(size: 19, color: palette.ink),
            ),
            const SizedBox(height: 22),
            TextField(
              controller: _code,
              focusNode: _codeFocus,
              autofocus: true,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLength: 6,
              style: AppTheme.body(size: 24, weight: FontWeight.w600, color: palette.ink)
                  .copyWith(letterSpacing: 10),
              decoration: AppTheme.inputDecoration(context, hint: '——————'),
              onChanged: (String value) {
                if (value.length == 6) {
                  _verify();
                }
              },
            ),
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    canResend
                        ? 'لم يصلك الرمز؟ يمكنك إعادة الإرسال الآن.'
                        : 'لم يصلك الرمز؟ إعادة الإرسال بعد ${formatNumber(_secondsLeft)} ثانية',
                    style: AppTheme.body(size: 11.5, color: palette.inkMuted),
                  ),
                ),
                TextButton(
                  onPressed: canResend ? _resend : null,
                  style: TextButton.styleFrom(
                    foregroundColor: palette.isDark ? palette.gold : palette.primary,
                    disabledForegroundColor: palette.inkMuted,
                    shape: const RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
                  ),
                  child: _resending
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: palette.primary),
                        )
                      : Text(
                          'إعادة الإرسال',
                          style: AppTheme.body(size: 12, weight: FontWeight.w600),
                        ),
                ),
              ],
            ),
            if (error != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                error,
                style: AppTheme.body(size: 12.5, color: palette.danger),
              ),
            ],
            if (notice != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                notice,
                style: AppTheme.body(size: 12.5, color: palette.isDark ? palette.gold : palette.primary),
              ),
            ],
            if (devCode != null) ...<Widget>[
              const SizedBox(height: 14),
              AppCard(
                color: palette.goldSoft,
                borderColor: palette.goldSoft,
                showShadow: false,
                child: Row(
                  children: <Widget>[
                    Icon(Icons.info_outline, size: 17, color: palette.goldInk),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'وضع التطوير: رمز التحقق هو $devCode',
                        style: AppTheme.body(size: 12, color: palette.goldInk),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 22),
            PrimaryButton(
              label: 'تأكيد الرمز',
              loading: _verifying,
              onPressed: _verify,
            ),
            const SizedBox(height: 14),
            Center(
              child: Text(
                'بتأكيد الرمز توافقين على أن هذا حساب شخصي لكِ وحدك.',
                textAlign: TextAlign.center,
                style: AppTheme.body(size: 11, color: palette.inkMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
