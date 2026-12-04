import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rafiqa_quran/core/api_client.dart';
import 'package:rafiqa_quran/core/formatting.dart';
import 'package:rafiqa_quran/screens/login_otp.dart';
import 'package:rafiqa_quran/state/app_state.dart';
import 'package:rafiqa_quran/theme/app_theme.dart';
import 'package:rafiqa_quran/widgets/app_card.dart';
import 'package:rafiqa_quran/widgets/primary_button.dart';

/// الشاشة الأولى: إدخال رقم الجوال ثم إرسال رمز التحقق.
class LoginPhoneScreen extends StatefulWidget {
  const LoginPhoneScreen({super.key});

  @override
  State<LoginPhoneScreen> createState() => _LoginPhoneScreenState();
}

class _LoginPhoneScreenState extends State<LoginPhoneScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _phone = TextEditingController();

  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  String _normalisedPhone() {
    final String digits = toAsciiDigits(_phone.text).replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('967') && digits.length > 9) {
      return '+$digits';
    }
    if (digits.startsWith('0')) {
      return '+967${digits.substring(1)}';
    }
    if (digits.length == 9) {
      return '+967$digits';
    }
    return '+$digits';
  }

  Future<void> _submit() async {
    final FormState? form = _formKey.currentState;
    if (form != null && !form.validate()) {
      return;
    }
    final AppState state = context.read<AppState>();
    final NavigatorState navigator = Navigator.of(context);
    final String phone = _normalisedPhone();

    setState(() {
      _sending = true;
      _error = null;
    });

    try {
      final OtpRequestResult result = await state.api.requestOtp(phone);
      if (!mounted) {
        return;
      }
      setState(() {
        _sending = false;
      });
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (BuildContext context) =>
              LoginOtpScreen(phone: phone, devCode: result.devCode),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _sending = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final String? error = _error;

    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(title: const Text('تسجيل الدخول')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: <Widget>[
              Text(
                'أهلاً بك في رفيقة القرآن',
                style: AppTheme.heading(size: 21, color: palette.ink),
              ),
              const SizedBox(height: 6),
              Text(
                'أدخلي رقم جوالك، ونرسل لك رمزاً للتحقق. الحساب يُنشأ تلقائياً عند أول دخول.',
                style: AppTheme.body(size: 13, color: palette.inkMuted),
              ),
              const SizedBox(height: 22),
              Text(
                'رقم الجوال',
                style: AppTheme.body(size: 12, color: palette.inkMuted),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    height: 56,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: palette.surfaceAlt,
                      borderRadius: AppRadius.smAll,
                      border: Border.all(color: palette.border),
                    ),
                    child: Text(
                      '+967',
                      style: AppTheme.body(size: 14, weight: FontWeight.w500, color: palette.ink),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      style: AppTheme.body(size: 16, weight: FontWeight.w500, color: palette.ink),
                      decoration: AppTheme.inputDecoration(context, hint: '7XX XXX XXX'),
                      validator: (String? value) {
                        final String digits =
                            toAsciiDigits(value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                        if (digits.length < 7) {
                          return 'أدخلي رقم جوال صحيح';
                        }
                        if (digits.length > 15) {
                          return 'الرقم أطول من المسموح';
                        }
                        return null;
                      },
                      onFieldSubmitted: (_) => _submit(),
                    ),
                  ),
                ],
              ),
              if (error != null) ...<Widget>[
                const SizedBox(height: 14),
                Text(
                  error,
                  style: AppTheme.body(size: 12.5, color: palette.danger),
                ),
              ],
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'أرسلي الرمز',
                loading: _sending,
                onPressed: _submit,
              ),
              const SizedBox(height: 18),
              AppCard(
                color: palette.surfaceAlt,
                borderColor: palette.isDark ? palette.border : AppColors.green100,
                showShadow: false,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(Icons.shield_outlined, size: 18, color: palette.chipInk),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'مجتمع نسائي فقط. تُراجع العضوية قبل فتح الغرف الخاصة، ولا يُعرض رقم جوالك لأي مشتركة.',
                        style: AppTheme.body(size: 12, color: palette.inkMuted),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
                decoration: BoxDecoration(
                  color: palette.surfaceAlt,
                  borderRadius: AppRadius.mdAll,
                  border: Border.all(color: palette.isDark ? palette.border : AppColors.green100),
                ),
                child: Column(
                  children: <Widget>[
                    Text(
                      'وَرَتِّلِ الْقُرْآنَ تَرْتِيلًا',
                      textAlign: TextAlign.center,
                      style: AppTheme.ayah(size: 19, color: palette.isDark ? AppColors.gold100 : AppColors.green900),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'المزمل · ٤',
                      style: AppTheme.body(size: 11, color: palette.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
