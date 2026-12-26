// صفحة فحص مؤقتة للمخزن، مو جزء من التطبيق.
import 'package:flutter/material.dart';
import 'database/app_database.dart';
import 'database/open_database.dart';

Future<String> _check() async {
  final db = openAppDatabase();
  final row = await (db.select(db.appSettings)
        ..where((s) => s.name.equals('checkOpens')))
      .getSingleOrNull();
  final count = int.parse(row?.value ?? '0') + 1;
  await db.into(db.appSettings).insertOnConflictUpdate(
      AppSettingsCompanion.insert(name: 'checkOpens', value: '$count'));
  return 'المخزن يشتغل\nمرات الفتح: $count\n${storageName()}';
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final result = _check();
  runApp(MaterialApp(
    home: Scaffold(
      body: Center(
        child: FutureBuilder<String>(
          future: result,
          builder: (context, s) => SelectableText(
            s.hasError ? 'خطأ: ${s.error}' : s.data ?? '...',
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
  ));
}
