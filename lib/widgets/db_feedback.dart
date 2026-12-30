import '../theme/app_theme.dart' show snackColor;
import 'package:flutter/material.dart';

/// ينفذ عملية على المخزن، وإذا فشلت يعرض السبب.
Future<bool> runDb(BuildContext context, Future<void> Function() action) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    return true;
  } catch (_) {
    messenger.showSnackBar(SnackBar(
      content: Text('لم يتم الحفظ، يرجى المحاولة مرة أخرى.'),
      backgroundColor: snackColor(Colors.red),
    ));
    return false;
  }
}
