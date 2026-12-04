import 'package:flutter/material.dart';

/// رسالة قصيرة أسفل الشاشة (تُستبدل الرسالة السابقة بدل تراكمها).
void showMessage(BuildContext context, String message) {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(content: Text(message)));
}

/// للوظائف التي لم تُنجَز بعد في هذه النسخة: نُعلن ذلك بصراحة بدل تمثيلها.
void showComingSoon(BuildContext context) {
  showMessage(context, 'قريباً');
}
