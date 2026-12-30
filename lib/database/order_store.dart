import '../models/operation_model.dart';
import 'database_gate.dart';
import 'order_rules.dart';
import 'read_queries.dart';

Stream<List<Operation>> watchRecentOperations() => appDb
    .customSelect('SELECT 1', readsFrom: {appDb.operations})
    .watch()
    .asyncMap((_) => appDb.getRecentOperations(DateTime.now()));

/// سبب رفض الملصق الممسوح، أو null إذا صالح.
Future<String?> checkSerial(String serial) async {
  if (await appDb.isRetiredSerial(serial)) return 'هذا الملصق لم يعد صالحاً بعد آخر تعديل لسعر الطلب.';
  final op = await appDb.getOperationBySerial(serial);
  if (op == null) return 'الرقم غير مسجل في التطبيق.';
  if (op.status == OperationStatus.deleted) return 'هذا الطلب في سلة المحذوفات.';
  return null;
}
