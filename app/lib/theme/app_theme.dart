import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ألوان الهوية المعتمدة في التصميم (design/ui.html).
class AppColors {
  const AppColors._();

  static const Color green900 = Color(0xFF0C3B2E);
  static const Color green700 = Color(0xFF12513E);
  static const Color green600 = Color(0xFF16624C);
  static const Color green500 = Color(0xFF1E7A5F);
  static const Color green100 = Color(0xFFDCEBE3);
  static const Color green50 = Color(0xFFEFF6F1);

  static const Color gold600 = Color(0xFFB08A28);
  static const Color gold400 = Color(0xFFD9B44A);
  static const Color gold100 = Color(0xFFF6EBCB);

  static const Color ink = Color(0xFF15211C);
  static const Color ink2 = Color(0xFF4A5A52);
  static const Color line = Color(0xFFE1E7E2);
  static const Color paper = Color(0xFFFFFFFF);
  static const Color canvas = Color(0xFFF4F1EA);

  static const Color darkBg = Color(0xFF0F1714);
  static const Color darkSurface = Color(0xFF17211D);
  static const Color darkSurface2 = Color(0xFF1B2721);
  static const Color darkLine = Color(0xFF25322C);
  static const Color darkInk = Color(0xFFEDF3EF);
  static const Color darkInk2 = Color(0xFFA6B5AD);
  static const Color darkGoldSoft = Color(0xFF2A2313);
  static const Color darkPrimaryMuted = Color(0xFF2C453A);

  static const Color danger = Color(0xFFA33A3A);
  static const Color dangerSoft = Color(0xFFF6E3E3);
  static const Color dangerDark = Color(0xFFF0B5B5);
  static const Color dangerDarkSoft = Color(0xFF221617);

  static const Color white = Color(0xFFFFFFFF);
  static const Color darkOnPrimary = Color(0xFF07130E);

  /// شفافيات جاهزة بدل حسابها وقت التشغيل.
  static const Color white14 = Color(0x24FFFFFF);
  static const Color white10 = Color(0x1AFFFFFF);
  static const Color gold16 = Color(0x29D9B44A);
  static const Color shadowSoft = Color(0x1210281E);
  static const Color transparent = Color(0x00000000);
}

/// أنصاف الأقطار: بطاقات مدوّرة كما في التصميم (14 - 20).
class AppRadius {
  const AppRadius._();

  static const double xs = 10;
  static const double sm = 14;
  static const double md = 18;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));

  static const RoundedRectangleBorder smShape = RoundedRectangleBorder(borderRadius: smAll);
  static const RoundedRectangleBorder mdShape = RoundedRectangleBorder(borderRadius: mdAll);

  static const BorderRadius sheetTop = BorderRadius.vertical(
    top: Radius.circular(lg),
    bottom: Radius.circular(lg),
  );
}

/// مسافات موحّدة (شبكة 4).
class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 28;
}

/// ألوان الواجهة الحالية (نهاري/ليلي) بوصفها امتداداً للثيم.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.canvas,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.ink,
    required this.inkMuted,
    required this.primary,
    required this.primaryOn,
    required this.primaryMuted,
    required this.gold,
    required this.goldSoft,
    required this.goldInk,
    required this.chipInk,
    required this.danger,
    required this.dangerSoft,
    required this.isDark,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color ink;
  final Color inkMuted;
  final Color primary;
  final Color primaryOn;
  final Color primaryMuted;
  final Color gold;
  final Color goldSoft;
  final Color goldInk;
  final Color chipInk;
  final Color danger;
  final Color dangerSoft;
  final bool isDark;

  static const AppPalette light = AppPalette(
    canvas: AppColors.canvas,
    surface: AppColors.paper,
    surfaceAlt: AppColors.green50,
    border: AppColors.line,
    ink: AppColors.ink,
    inkMuted: AppColors.ink2,
    primary: AppColors.green700,
    primaryOn: AppColors.white,
    primaryMuted: Color(0xFF8FA9A0),
    gold: AppColors.gold400,
    goldSoft: AppColors.gold100,
    goldInk: AppColors.gold600,
    chipInk: AppColors.green700,
    danger: AppColors.danger,
    dangerSoft: AppColors.dangerSoft,
    isDark: false,
  );

  static const AppPalette dark = AppPalette(
    canvas: AppColors.darkBg,
    surface: AppColors.darkSurface,
    surfaceAlt: AppColors.darkSurface2,
    border: AppColors.darkLine,
    ink: AppColors.darkInk,
    inkMuted: AppColors.darkInk2,
    primary: AppColors.green500,
    primaryOn: AppColors.darkOnPrimary,
    primaryMuted: AppColors.darkPrimaryMuted,
    gold: AppColors.gold400,
    goldSoft: AppColors.darkGoldSoft,
    goldInk: AppColors.gold400,
    chipInk: AppColors.gold100,
    danger: AppColors.dangerDark,
    dangerSoft: AppColors.dangerDarkSoft,
    isDark: true,
  );

  static AppPalette of(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppPalette? palette = theme.extension<AppPalette>();
    if (palette != null) {
      return palette;
    }
    return theme.brightness == Brightness.dark ? dark : light;
  }

  @override
  AppPalette copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceAlt,
    Color? border,
    Color? ink,
    Color? inkMuted,
    Color? primary,
    Color? primaryOn,
    Color? primaryMuted,
    Color? gold,
    Color? goldSoft,
    Color? goldInk,
    Color? chipInk,
    Color? danger,
    Color? dangerSoft,
    bool? isDark,
  }) {
    return AppPalette(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      primary: primary ?? this.primary,
      primaryOn: primaryOn ?? this.primaryOn,
      primaryMuted: primaryMuted ?? this.primaryMuted,
      gold: gold ?? this.gold,
      goldSoft: goldSoft ?? this.goldSoft,
      goldInk: goldInk ?? this.goldInk,
      chipInk: chipInk ?? this.chipInk,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) {
      return this;
    }
    return AppPalette(
      canvas: Color.lerp(canvas, other.canvas, t) ?? canvas,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t) ?? surfaceAlt,
      border: Color.lerp(border, other.border, t) ?? border,
      ink: Color.lerp(ink, other.ink, t) ?? ink,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t) ?? inkMuted,
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      primaryOn: Color.lerp(primaryOn, other.primaryOn, t) ?? primaryOn,
      primaryMuted: Color.lerp(primaryMuted, other.primaryMuted, t) ?? primaryMuted,
      gold: Color.lerp(gold, other.gold, t) ?? gold,
      goldSoft: Color.lerp(goldSoft, other.goldSoft, t) ?? goldSoft,
      goldInk: Color.lerp(goldInk, other.goldInk, t) ?? goldInk,
      chipInk: Color.lerp(chipInk, other.chipInk, t) ?? chipInk,
      danger: Color.lerp(danger, other.danger, t) ?? danger,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t) ?? dangerSoft,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

/// الخطوط والثيم النهاري والليلي.
class AppTheme {
  const AppTheme._();

  static ThemeData light() => _build(AppPalette.light, Brightness.light);

  static ThemeData dark() => _build(AppPalette.dark, Brightness.dark);

  /// عناوين وتسميات بارزة بخط El Messiri.
  static TextStyle heading({
    double size = 20,
    FontWeight weight = FontWeight.w700,
    Color? color,
    double height = 1.45,
  }) {
    return GoogleFonts.elMessiri(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  /// نص المتن بخط Tajawal.
  static TextStyle body({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double height = 1.65,
  }) {
    return GoogleFonts.tajawal(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  /// نص قرآني: El Messiri بتباعد أوسع ومحاذاة وسط.
  static TextStyle ayah({double size = 19, Color? color}) {
    return GoogleFonts.elMessiri(
      fontSize: size,
      fontWeight: FontWeight.w600,
      color: color,
      height: 2.05,
    );
  }

  static ThemeData _build(AppPalette palette, Brightness brightness) {
    final TextTheme base = brightness == Brightness.dark
        ? ThemeData.dark().textTheme
        : ThemeData.light().textTheme;
    final TextTheme textTheme =
        GoogleFonts.tajawalTextTheme(base)
            .apply(bodyColor: palette.ink, displayColor: palette.ink)
            .copyWith(
              titleLarge: heading(size: 20, color: palette.ink),
              titleMedium: heading(size: 16, color: palette.ink),
              titleSmall: heading(size: 14.5, color: palette.ink),
              bodyLarge: body(size: 15, color: palette.ink),
              bodyMedium: body(size: 14, color: palette.ink),
              bodySmall: body(size: 12.5, color: palette.inkMuted),
              labelLarge: body(size: 15, weight: FontWeight.w500, color: palette.ink),
            );

    final ColorScheme scheme = ColorScheme(
      brightness: brightness,
      primary: palette.primary,
      onPrimary: palette.primaryOn,
      secondary: palette.gold,
      onSecondary: palette.goldInk,
      error: palette.danger,
      onError: AppColors.white,
      surface: palette.surface,
      onSurface: palette.ink,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.canvas,
      canvasColor: palette.canvas,
      dividerColor: palette.border,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[palette],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.canvas,
        foregroundColor: palette.ink,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: heading(size: 19, color: palette.ink),
        iconTheme: IconThemeData(color: palette.ink, size: 21),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.isDark ? AppColors.darkSurface2 : AppColors.green900,
        contentTextStyle: body(size: 13.5, color: AppColors.white),
        actionTextColor: palette.gold,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: palette.primary),
    );
  }

  /// زخرفة حقول الإدخال (موحّدة في كل الشاشات).
  static InputDecoration inputDecoration(
    BuildContext context, {
    String? hint,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    final AppPalette palette = AppPalette.of(context);
    return InputDecoration(
      hintText: hint,
      hintStyle: body(size: 14, color: palette.inkMuted),
      filled: true,
      fillColor: palette.surface,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      counterText: '',
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.smAll,
        borderSide: BorderSide(color: palette.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.smAll,
        borderSide: BorderSide(color: palette.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: AppRadius.smAll,
        borderSide: BorderSide(color: palette.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: AppRadius.smAll,
        borderSide: BorderSide(color: palette.danger, width: 1.6),
      ),
      errorStyle: body(size: 12, color: palette.danger),
      errorMaxLines: 2,
    );
  }

  /// ظل البطاقات في الوضع النهاري (بلا ظل في الوضع الليلي كما في التصميم).
  static List<BoxShadow> cardShadow(AppPalette palette) {
    if (palette.isDark) {
      return const <BoxShadow>[];
    }
    return const <BoxShadow>[
      BoxShadow(color: AppColors.shadowSoft, blurRadius: 18, offset: Offset(0, 6)),
    ];
  }
}
