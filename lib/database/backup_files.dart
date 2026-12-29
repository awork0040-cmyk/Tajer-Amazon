import 'dart:convert';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/operation_model.dart';
import 'backup_data.dart';
import 'database_gate.dart';
import 'order_rules.dart';

const kBackupKind = 'backup';
const kBeforeRestoreKind = 'before_restore';
const _publicPath = '/storage/emulated/0/Documents/TajerAmazon';

class SavedBackup {
  const SavedBackup(this.file, this.inDocuments);
  final File file;
  final bool inDocuments;
}

class BackupDiff {
  DateTime? createdAt;
  final lostOrders = <String>[], backOrders = <String>[], changedOrders = <String>[];
  final lostCustomers = <String>[], backCustomers = <String>[], changedCustomers = <String>[];
  int lostAmount = 0, lostStickers = 0;
  bool messageChanged = false;
  bool get isEmpty =>
      !messageChanged &&
      lostStickers == 0 &&
      [lostOrders, backOrders, changedOrders, lostCustomers, backCustomers, changedCustomers]
          .every((l) => l.isEmpty);
}

Future<Directory> _privateDir() async {
  final base = await getApplicationDocumentsDirectory();
  return Directory('${base.path}/backups').create(recursive: true);
}

Future<Directory?> _publicDir() async {
  try {
    final android = await DeviceInfoPlugin().androidInfo;
    if (android.version.sdkInt <= 29 &&
        !(await Permission.storage.request()).isGranted) {
      return null;
    }
    return await Directory(_publicPath).create(recursive: true);
  } catch (_) {
    return null;
  }
}

List<File> _filesIn(Directory dir, String kind) {
  try {
    final list = dir.listSync().whereType<File>().where((f) {
      final name = f.uri.pathSegments.last;
      return name.startsWith('tajer_${kind}_') && name.endsWith('.json');
    }).toList();
    list.sort((a, b) => b.path.split('/').last.compareTo(a.path.split('/').last));
    return list;
  } catch (_) {
    return [];
  }
}

/// أحدث ملف من هذا النوع، أو null.
Future<File?> latestBackup(String kind) async {
  try {
    final list = _filesIn(await _privateDir(), kind);
    return list.isEmpty ? null : list.first;
  } catch (_) {
    return null;
  }
}

/// يكتب ويقرأ ويتأكد، وبعدها فقط يمسح السابق.
Future<File?> _writeVerified(Directory dir, String kind, String name, String content, [Set<String>? only]) async {
  final file = File('${dir.path}/$name');
  try {
    await file.writeAsString(content, flush: true);
    final read = await file.readAsString();
    if (read != content || await appDb.ordersLostByRestore(read) == null) {
      throw const FileSystemException('bad backup');
    }
  } catch (_) {
    try {
      await file.delete();
    } catch (_) {}
    return null;
  }
  for (final old in _filesIn(dir, kind)) {
    if (old.path == file.path) continue;
    if (only != null && !only.contains(old.uri.pathSegments.last)) continue;
    try {
      await old.delete();
    } catch (_) {}
  }
  return file;
}

/// null = فشل الحفظ، والسابق باقي.
Future<SavedBackup?> saveBackup(String kind) async {
  final content = await appDb.exportBackup();
  final stamp = DateTime.now().toIso8601String().replaceAll(RegExp(r'[^0-9]'), '').substring(0, 14);
  final name = 'tajer_${kind}_$stamp.json';
  final mine = {
    for (final f in _filesIn(await _privateDir(), kind)) f.uri.pathSegments.last
  };
  final private = await _writeVerified(await _privateDir(), kind, name, content);
  if (private == null) return null;
  final dir = await _publicDir();
  final public = dir == null ? null : await _writeVerified(dir, kind, name, content, mine);
  return SavedBackup(public ?? private, public != null);
}

Map<String, dynamic> _tables(String content) =>
    jsonDecode((jsonDecode(content) as Map)['data'] as String) as Map<String, dynamic>;

List<Map<String, dynamic>> _rows(Map<String, dynamic> t, String table) =>
    [for (final r in t[table] as List) Map<String, dynamic>.from(r as Map)];

/// عدد الطلبات غير المحذوفة بالملف، أو null إذا مرفوض.
Future<int?> liveOrdersIn(String content) async {
  if (await appDb.ordersLostByRestore(content) == null) return null;
  final deleted = appDb.operations.status.converter.toSql(OperationStatus.deleted);
  return _rows(_tables(content), appDb.operations.actualTableName)
      .where((r) => r[appDb.operations.status.name] != deleted)
      .length;
}

/// الفرق بين الحالي والنسخة. null = الملف مرفوض.
Future<BackupDiff?> compareBackup(String content) async {
  if (await appDb.ordersLostByRestore(content) == null) return null;
  final next = _tables(content);
  final now = _tables(await appDb.exportBackup());
  final diff = BackupDiff()
    ..createdAt = DateTime.tryParse('${(jsonDecode(content) as Map)['createdAt']}');

  final o = appDb.operations;
  final deleted = o.status.converter.toSql(OperationStatus.deleted);
  final statusNames = {
    o.status.converter.toSql(OperationStatus.unconfirmed): 'جديد',
    o.status.converter.toSql(OperationStatus.confirmed): 'جاهز',
    o.status.converter.toSql(OperationStatus.outForDelivery): 'مع السائق',
    o.status.converter.toSql(OperationStatus.delivered): 'تم التوصيل',
  };
  String order(Map r) => '${r[o.customerName.name]} — ${r[o.amount.name]} د.ع — ${r[o.serial.name]}';
  Map<String, Map<String, dynamic>> orders(Map<String, dynamic> t) => {
        for (final r in _rows(t, o.actualTableName))
          if (r[o.status.name] != deleted) '${r[o.id.name]} ${r[o.createdAt.name]}': r
      };
  final a = orders(now), b = orders(next);
  for (final e in a.entries) {
    final other = b[e.key];
    if (other == null) {
      diff.lostOrders.add(order(e.value));
      diff.lostAmount += e.value[o.amount.name] as int;
    } else if (other[o.status.name] != e.value[o.status.name]) {
      diff.changedOrders.add('${order(e.value)}: من «${statusNames[e.value[o.status.name]]}» إلى «${statusNames[other[o.status.name]]}»');
    } else if (other[o.amount.name] != e.value[o.amount.name] ||
        other[o.serial.name] != e.value[o.serial.name]) {
      diff.changedOrders.add('${order(e.value)} ← ${order(other)}');
    }
  }
  for (final e in b.entries) {
    if (!a.containsKey(e.key)) diff.backOrders.add(order(e.value));
  }
  final kept = {for (final r in _rows(next, o.actualTableName)) r[o.serial.name]};
  diff.lostStickers = _rows(now, o.actualTableName)
      .where((r) => !kept.contains(r[o.serial.name]))
      .length;

  final c = appDb.customers;
  Map<Object?, Map<String, dynamic>> people(Map<String, dynamic> t) => {
        for (final r in _rows(t, c.actualTableName))
          if (r[c.isDeleted.name] != 1 && r[c.isDeleted.name] != true) r[c.id.name]: r
      };
  final x = people(now), y = people(next);
  final fields = [c.primaryName, c.primaryPhone, c.secondaryPhones, c.address, c.notes, c.shelfNumbers];
  for (final e in x.entries) {
    final other = y[e.key];
    final name = '${e.value[c.primaryName.name]}';
    if (other == null) {
      diff.lostCustomers.add(name);
    } else if (fields.any((f) => other[f.name] != e.value[f.name])) {
      diff.changedCustomers.add(name);
    }
  }
  for (final e in y.entries) {
    if (!x.containsKey(e.key)) diff.backCustomers.add('${e.value[c.primaryName.name]}');
  }

  final s = appDb.appSettings;
  Map<Object?, Object?> settings(Map<String, dynamic> t) => {
        for (final r in _rows(t, s.actualTableName)) r[s.name.name]: r[s.value.name]
      };
  final m = settings(now), n = settings(next);
  diff.messageChanged = ['whatsappTemplate', 'whatsappOpsList'].any((k) => m[k] != n[k]);
  return diff;
}

/// يحفظ «قبل آخر استعادة» ثم يستعيد. false = ما تغير شي.
Future<bool> restoreWithSafety(String content) async {
  if (await appDb.ordersLostByRestore(content) == null) return false;
  if (await saveBackup(kBeforeRestoreKind) == null) return false;
  final ok = await appDb.restoreBackup(content);
  if (ok) await appDb.ensureFirstBatch();
  return ok;
}
