import 'package:flutter/material.dart';
import 'package:rafiqa_quran/core/api_client.dart';
import 'package:rafiqa_quran/models/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// حالة التطبيق المشتركة: الحساب الحالي، رمز الدخول، المظهر، وتفضيلات
/// الإشعارات. تُقرأ في الشاشات عبر provider.
class AppState extends ChangeNotifier {
  AppState({required this.api});

  final ApiClient api;

  static const String _themeKey = 'rafiqa.theme.mode';
  static const String _notificationsKey = 'rafiqa.notifications';
  static const String _phoneKey = 'rafiqa.phone';

  AppUser? _user;
  bool _restoring = true;
  ThemeMode _themeMode = ThemeMode.system;
  bool _notificationsEnabled = true;
  String? _phone;
  Future<void>? _restoreFuture;

  AppUser? get user => _user;
  bool get restoring => _restoring;
  ThemeMode get themeMode => _themeMode;
  bool get notificationsEnabled => _notificationsEnabled;
  String? get phone => _phone;
  bool get isSignedIn => api.isSignedIn;

  String get displayName => _user?.displayName ?? 'مشتركة';

  /// تُستدعى مرة واحدة عند الإقلاع (splash) — آمنة للتكرار.
  Future<void> ensureRestored() {
    return _restoreFuture ??= _restore();
  }

  Future<void> _restore() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    _themeMode = _themeModeFromName(prefs.getString(_themeKey));
    _notificationsEnabled = prefs.getBool(_notificationsKey) ?? true;
    _phone = prefs.getString(_phoneKey);
    await api.loadStoredToken();
    _restoring = false;
    notifyListeners();
    if (api.isSignedIn) {
      await loadUser();
    }
  }

  /// جلب الحساب الحالي من الخادم؛ إذا انتهت الجلسة نمسح الرمز.
  Future<void> loadUser() async {
    try {
      final AppUser loaded = await api.me();
      _user = loaded;
      notifyListeners();
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        await api.clearToken();
        _user = null;
        notifyListeners();
      }
    }
  }

  /// إكمال الدخول بعد التحقق من الرمز (الرمز محفوظ داخل ApiClient).
  Future<void> completeSignIn(SignedInSession session, String phone) async {
    _user = session.user;
    _phone = phone;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_phoneKey, phone);
    notifyListeners();
  }

  Future<void> signOut() async {
    await api.clearToken();
    _user = null;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
  }

  Future<void> setNotificationsEnabled(bool value) async {
    _notificationsEnabled = value;
    notifyListeners();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notificationsKey, value);
  }

  static ThemeMode _themeModeFromName(String? name) {
    switch (name) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }
}
