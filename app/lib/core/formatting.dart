import 'package:intl/intl.dart';

const String _arabicDigits = '٠١٢٣٤٥٦٧٨٩';
const String _asciiDigits = '0123456789';

/// تحويل الأرقام العربية-الهندية التي قد تكتبها المستخدمة إلى أرقام لاتينية
/// قبل إرسالها إلى الخادم (الخادم يتوقع 0-9).
String toAsciiDigits(String input) {
  final StringBuffer buffer = StringBuffer();
  for (int index = 0; index < input.length; index++) {
    final String character = input[index];
    final int found = _arabicDigits.indexOf(character);
    buffer.write(found == -1 ? character : _asciiDigits[found]);
  }
  return buffer.toString();
}

final NumberFormat _numbers = NumberFormat.decimalPattern('ar');
final DateFormat _time = DateFormat('h:mm a', 'ar');
final DateFormat _dayAndMonth = DateFormat('EEEE d MMMM', 'ar');
final DateFormat _fullDate = DateFormat('d MMMM yyyy', 'ar');

/// أرقام عربية-هندية (٤٨ بدل 48) لتطابق الهوية البصرية المعتمدة.
String formatNumber(num value) => _numbers.format(value);

/// «اليوم ٩:٠٠ م» / «غداً ٧:٣٠ ص» / «الأحد ٧ ديسمبر · ٨:٣٠ م».
String formatSchedule(DateTime? date) {
  if (date == null) {
    return 'بدون موعد محدد';
  }
  final DateTime local = date.toLocal();
  final DateTime now = DateTime.now();
  final DateTime day = DateTime(local.year, local.month, local.day);
  final DateTime today = DateTime(now.year, now.month, now.day);
  final int difference = day.difference(today).inDays;
  final String time = _time.format(local);
  if (difference == 0) {
    return 'اليوم $time';
  }
  if (difference == 1) {
    return 'غداً $time';
  }
  if (difference == -1) {
    return 'أمس $time';
  }
  return '${_dayAndMonth.format(local)} · $time';
}

/// «٤ ديسمبر ٢٠٢٦».
String formatDate(DateTime? date) {
  if (date == null) {
    return '';
  }
  return _fullDate.format(date.toLocal());
}

/// «الآن» / «قبل ٣ دقائق» / «قبل ساعتين» لسجل المحادثات والطلبات.
String formatSince(DateTime? date) {
  if (date == null) {
    return '';
  }
  final Duration elapsed = DateTime.now().difference(date.toLocal());
  if (elapsed.inMinutes < 1) {
    return 'الآن';
  }
  if (elapsed.inMinutes < 60) {
    return 'قبل ${formatNumber(elapsed.inMinutes)} دقيقة';
  }
  if (elapsed.inHours < 24) {
    return 'قبل ${formatNumber(elapsed.inHours)} ساعة';
  }
  if (elapsed.inDays < 30) {
    return 'قبل ${formatNumber(elapsed.inDays)} يوم';
  }
  return formatDate(date);
}
