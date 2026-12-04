/// دوال صغيرة لقراءة حقول JSON بأمان دون انهيار عند غياب الحقل أو تغيّر نوعه.
library;

String? textOrNull(Object? value) {
  if (value is String && value.trim().isNotEmpty) {
    return value.trim();
  }
  return null;
}

String textOr(Object? value, String fallback) => textOrNull(value) ?? fallback;

int intOr(Object? value, int fallback) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value) ?? fallback;
  }
  return fallback;
}

bool boolOr(Object? value, bool fallback) {
  if (value is bool) {
    return value;
  }
  return fallback;
}

DateTime? dateOrNull(Object? value) {
  if (value is String) {
    return DateTime.tryParse(value);
  }
  return null;
}

Map<String, dynamic> mapOrEmpty(Object? value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return value.map(
      (dynamic key, dynamic item) => MapEntry<String, dynamic>(key.toString(), item),
    );
  }
  return <String, dynamic>{};
}

List<Map<String, dynamic>> mapList(Object? value) {
  if (value is List) {
    return value.whereType<Map<String, dynamic>>().toList(growable: false);
  }
  return <Map<String, dynamic>>[];
}
