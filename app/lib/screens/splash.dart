import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rafiqa_quran/screens/home.dart';
import 'package:rafiqa_quran/screens/login_phone.dart';
import 'package:rafiqa_quran/state/app_state.dart';
import 'package:rafiqa_quran/theme/app_theme.dart';

/// شاشة البداية: تعرض الهوية، تستعيد الجلسة المحفوظة، ثم توجّه إلى الرئيسية
/// أو إلى تسجيل الدخول.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final AppState state = context.read<AppState>();
    final NavigatorState navigator = Navigator.of(context);
    await state.ensureRestored();
    if (!mounted) {
      return;
    }
    navigator.pushReplacement(
      MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            state.isSignedIn ? const HomeScreen() : const LoginPhoneScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 88,
                  height: 88,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    borderRadius: AppRadius.xlAll,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[AppColors.green600, AppColors.green900],
                    ),
                  ),
                  child: Text(
                    'ق',
                    style: AppTheme.heading(size: 44, color: AppColors.gold400),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'رفيقة القرآن',
                  style: AppTheme.heading(size: 25, color: palette.ink),
                ),
                const SizedBox(height: 8),
                Text(
                  'مجتمع نسائي لحفظ كتاب الله ومراجعته وتسميعه',
                  textAlign: TextAlign.center,
                  style: AppTheme.body(size: 13, color: palette.inkMuted),
                ),
                const SizedBox(height: 34),
                SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: palette.primary),
                ),
                const SizedBox(height: 14),
                Text(
                  'جارٍ تجهيز جلستك…',
                  style: AppTheme.body(size: 12, color: palette.inkMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
