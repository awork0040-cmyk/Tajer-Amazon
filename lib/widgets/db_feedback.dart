import 'package:flutter/material.dart';

/// ينفذ عملية على المخزن، وإذا فشلت يعرض السبب.
Future<bool> runDb(BuildContext context, Future<void> Function() action) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    return true;
  } catch (e) {
    messenger.showSnackBar(SnackBar(
      content: Text('تعذر الحفظ: $e'),
      backgroundColor: Colors.red,
    ));
    return false;
  }
}
