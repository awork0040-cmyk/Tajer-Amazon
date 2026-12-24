import 'package:drift/drift.dart';
import '../models/operation_model.dart';
import 'app_database.dart';

extension OrderRules on AppDatabase {
  /// إضافة طلب: كل الخطوات تنحفظ سوة أو ولا شي.
  Future<OperationRow?> addOperation({
    required String customerId,
    required int amount,
    bool isGift = false,
  }) {
    return transaction(() async {
      final customer = await (select(customers)
            ..where((c) => c.id.equals(customerId) & c.isDeleted.equals(false)))
          .getSingleOrNull();
      if (customer == null) return null;

      final serial = await _nextCounter('serialCounter', 1050);
      final id = await _nextCounter('idCounter', 100);
      final now = DateTime.now();
      final key = await _openNewGroupKey(customerId, now);

      final last = await (select(operations)
            ..orderBy([(o) => OrderingTerm.desc(o.orderIndex)])
            ..limit(1))
          .getSingleOrNull();

      final row = await into(operations).insertReturning(
        OperationsCompanion.insert(
          id: 'op$id',
          serial: 'TA1-$serial',
          customerId: customerId,
          customerName: customer.primaryName,
          amount: amount,
          isGift: Value(isGift),
          status: OperationStatus.unconfirmed,
          createdAt: now,
          newGroupKey: Value(key),
          orderIndex: (last?.orderIndex ?? 0) + 1,
        ),
      );

      await (update(customers)..where((c) => c.id.equals(customerId)))
          .write(CustomersCompanion(lastUsedAt: Value(now)));
      await _recalculateStats(customerId);
      return row;
    });
  }

  Future<int> _nextCounter(String name, int start) async {
    final row = await (select(appSettings)..where((s) => s.name.equals(name)))
        .getSingleOrNull();
    final next = (row == null ? start : int.parse(row.value)) + 1;
    await into(appSettings).insertOnConflictUpdate(
        AppSettingsCompanion.insert(name: name, value: '$next'));
    return next;
  }

  /// أقدم بطاقة «جديد» مفتوحة للعميل، وإلا بطاقة جديدة.
  Future<String> _openNewGroupKey(String customerId, DateTime now) async {
    final open = await (select(operations)
          ..where((o) =>
              o.customerId.equals(customerId) &
              o.status.equalsValue(OperationStatus.unconfirmed))
          ..orderBy([(o) => OrderingTerm.asc(o.orderIndex)]))
        .get();
    String? bestKey;
    DateTime? bestStart;
    for (final o in open) {
      final k = o.newGroupKey;
      if (k == null) continue;
      final group = await (select(cardGroups)
            ..where((g) => g.groupKey.equals(k)))
          .getSingleOrNull();
      if (group == null) continue;
      if (bestStart == null || group.startedAt.isBefore(bestStart)) {
        bestKey = k;
        bestStart = group.startedAt;
      }
    }
    if (bestKey != null) return bestKey;

    final n = await _nextCounter('batchCounter', 0);
    final key =
        '${customerId}_${OperationStatus.unconfirmed.name}_${n}_${now.microsecondsSinceEpoch}';
    await into(cardGroups)
        .insert(CardGroupsCompanion.insert(groupKey: key, startedAt: now));
    return key;
  }

  Future<void> _recalculateStats(String customerId) async {
    final ops = await (select(operations)
          ..where((o) => o.customerId.equals(customerId)))
        .get();
    final live =
        ops.where((o) => o.status != OperationStatus.deleted).toList();
    final pending =
        live.where((o) => o.status != OperationStatus.delivered).toList();
    await (update(customers)..where((c) => c.id.equals(customerId))).write(
      CustomersCompanion(
        totalOps: Value(live.length),
        totalAmount: Value(live.fold<int>(0, (s, o) => s + o.amount)),
        pendingOps: Value(pending.length),
        pendingAmount: Value(pending.fold<int>(0, (s, o) => s + o.amount)),
      ),
    );
  }
}
