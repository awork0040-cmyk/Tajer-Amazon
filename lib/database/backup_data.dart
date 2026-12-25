import 'dart:convert';
import 'package:drift/drift.dart';
import 'app_database.dart';

const _appName = 'tajer_amazon';
const _lost = 'lostRange_';

/// بصمة بسيطة تكشف أي تغيير بمحتوى الملف.
int _checksum(String s) {
  var a = 1, b = 0;
  for (final byte in utf8.encode(s)) {
    a = (a + byte) % 65521;
    b = (b + a) % 65521;
  }
  return b * 65536 + a;
}

extension BackupData on AppDatabase {
  /// المخزن كله، بالقيم مثل ما هي محفوظة.
  Future<String> exportBackup() => transaction(() async {
        final tables = <String, Object?>{};
        for (final t in allTables) {
          final rows = await customSelect(
                  'SELECT * FROM "${t.actualTableName}" ORDER BY rowid')
              .get();
          tables[t.actualTableName] = rows.map((r) => r.data).toList();
        }
        final data = jsonEncode(tables);
        return jsonEncode({
          'app': _appName,
          'schema': schemaVersion,
          'createdAt': DateTime.now().toIso8601String(),
          'check': _checksum(data),
          'data': data,
        });
      });

  /// null = الملف ناقص أو خربان أو مو إلنا.
  Map<String, List<Map<String, Object?>>>? _parseBackup(String content) {
    try {
      final file = jsonDecode(content) as Map<String, dynamic>;
      final data = file['data'] as String;
      if (file['app'] != _appName ||
          file['schema'] != schemaVersion ||
          file['check'] != _checksum(data)) {
        return null;
      }
      final tables = jsonDecode(data) as Map<String, dynamic>;
      final result = <String, List<Map<String, Object?>>>{};
      for (final t in allTables) {
        final columns = t.$columns.map((c) => c.name).toSet();
        final rows = <Map<String, Object?>>[];
        for (final row in tables[t.actualTableName] as List) {
          final map = Map<String, Object?>.from(row as Map);
          if (map.length != columns.length ||
              !columns.containsAll(map.keys)) {
            return null;
          }
          rows.add(map);
        }
        result[t.actualTableName] = rows;
      }
      return result;
    } catch (_) {
      return null;
    }
  }

  /// كم طلب موجود هسه وما موجود بالنسخة. null = الملف مرفوض.
  Future<int?> ordersLostByRestore(String content) async {
    final tables = _parseBackup(content);
    if (tables == null) return null;
    final id = operations.id.name;
    final created = operations.createdAt.name;
    final kept = tables[operations.actualTableName]!
        .map((r) => '${r[id]} ${r[created]}')
        .toSet();
    final rows = await customSelect(
            'SELECT * FROM "${operations.actualTableName}"')
        .get();
    return rows
        .where((r) => !kept.contains('${r.data[id]} ${r.data[created]}'))
        .length;
  }

  /// يا يرجع كله يا ولا شي.
  Future<bool> restoreBackup(String content) async {
    final tables = _parseBackup(content);
    if (tables == null) return false;
    try {
      await transaction(() async {
        final current = await _serialNow();
        final oldRanges = await _lostRanges();
        for (final t in allTables) {
          await customStatement('DELETE FROM "${t.actualTableName}"');
        }
        for (final t in allTables) {
          for (final row in tables[t.actualTableName]!) {
            final names = row.keys.map((k) => '"$k"').join(',');
            final marks = List.filled(row.length, '?').join(',');
            await customStatement(
                'INSERT INTO "${t.actualTableName}" ($names) VALUES ($marks)',
                row.values.toList());
          }
        }
        // قراءة تجريبية: أي قيمة غلط ترجع كل شي مثل ما كان
        for (final t in allTables) {
          await select(t).get();
        }
        final saved = await _serialNow();
        // الرقم ما يرجع لورا. تنصيب جديد أو عداد أقل = قفزة 1000
        final next = current >= saved ? current : saved + 1000;
        await _put('serialCounter', '$next');
        for (final r in oldRanges) {
          await _keepRange(r.name, int.parse(r.value));
        }
        if (next > saved) await _keepRange('$_lost${saved + 1}', next);
        markTablesUpdated(allTables);
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// ملصق رقمه ضاع بسبب استرجاع: لازم يتسجل طلبه من جديد.
  Future<bool> isLostSerial(String serial) async {
    if (!serial.startsWith('TA1-')) return false;
    final n = int.tryParse(serial.substring(4));
    if (n == null) return false;
    final order = await (select(operations)
          ..where((o) => o.serial.equals(serial)))
        .getSingleOrNull();
    if (order != null) return false;
    final retired = await (select(retiredSerials)
          ..where((r) => r.serial.equals(serial)))
        .getSingleOrNull();
    if (retired != null) return false;
    return (await _lostRanges()).any((r) =>
        n >= int.parse(r.name.substring(_lost.length)) &&
        n <= int.parse(r.value));
  }

  Future<List<SettingRow>> _lostRanges() =>
      (select(appSettings)..where((s) => s.name.like('$_lost%'))).get();

  Future<int> _serialNow() async {
    final row = await (select(appSettings)
          ..where((s) => s.name.equals('serialCounter')))
        .getSingleOrNull();
    return row == null ? 1050 : int.parse(row.value);
  }

  Future<void> _put(String name, String value) =>
      into(appSettings).insertOnConflictUpdate(
          AppSettingsCompanion.insert(name: name, value: value));

  Future<void> _keepRange(String name, int to) async {
    final row = await (select(appSettings)..where((s) => s.name.equals(name)))
        .getSingleOrNull();
    if (row == null || int.parse(row.value) < to) await _put(name, '$to');
  }
}
