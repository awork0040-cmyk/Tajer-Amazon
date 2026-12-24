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

extension ConfirmRules on AppDatabase {
  Future<void> confirmOperation(String opId) {
    return transaction(() async {
      final op = await _liveOperation(opId);
      if (op == null) return;
      await _toConfirmed(op, DateTime.now());
      await _recalculateStats(op.customerId);
    });
  }

  Future<void> confirmAllUnconfirmedForCustomer(String customerId) {
    return transaction(() async {
      final now = DateTime.now();
      final list = await (select(operations)
            ..where((o) =>
                o.customerId.equals(customerId) &
                o.status.equalsValue(OperationStatus.unconfirmed))
            ..orderBy([(o) => OrderingTerm.asc(o.orderIndex)]))
          .get();
      if (list.isEmpty) return;
      for (final op in list) {
        await _toConfirmed(op, now);
      }
      await _recalculateStats(customerId);
    });
  }

  Future<void> unconfirmOperation(String opId) {
    return transaction(() async {
      final op = await _liveOperation(opId);
      if (op == null) return;
      if (op.status != OperationStatus.unconfirmed) {
        var key = await _findOpenKey(op.customerId, OperationStatus.unconfirmed);
        final own = op.newGroupKey;
        if (key == null && own != null && await _groupStart(own) != null) {
          key = own;
        }
        key ??= await _createKey(
            op.customerId, OperationStatus.unconfirmed, op.createdAt);
        await (update(operations)..where((o) => o.id.equals(opId))).write(
          OperationsCompanion(
            status: const Value(OperationStatus.unconfirmed),
            newGroupKey: Value(key),
          ),
        );
      }
      await _recalculateStats(op.customerId);
    });
  }

  Future<OperationRow?> _liveOperation(String opId) async {
    final op = await (select(operations)..where((o) => o.id.equals(opId)))
        .getSingleOrNull();
    return op?.status == OperationStatus.deleted ? null : op;
  }

  Future<void> _toConfirmed(OperationRow op, DateTime now) async {
    if (op.status == OperationStatus.confirmed) return;
    final key =
        await _findOpenKey(op.customerId, OperationStatus.confirmed) ??
            await _createKey(op.customerId, OperationStatus.confirmed, now);
    await (update(operations)..where((o) => o.id.equals(op.id))).write(
      OperationsCompanion(
        status: const Value(OperationStatus.confirmed),
        confirmedAt: Value(now),
        readyGroupKey: Value(key),
      ),
    );
  }

  Future<DateTime?> _groupStart(String key) async {
    final group = await (select(cardGroups)
          ..where((g) => g.groupKey.equals(key)))
        .getSingleOrNull();
    return group?.startedAt;
  }

  Future<String?> _findOpenKey(
      String customerId, OperationStatus stage) async {
    final list = await (select(operations)
          ..where((o) =>
              o.customerId.equals(customerId) & o.status.equalsValue(stage))
          ..orderBy([(o) => OrderingTerm.asc(o.orderIndex)]))
        .get();
    String? bestKey;
    DateTime? bestStart;
    for (final o in list) {
      final k = _keyOfStage(o, stage);
      if (k == null) continue;
      final s = await _groupStart(k);
      if (s == null) continue;
      if (bestStart == null || s.isBefore(bestStart)) {
        bestKey = k;
        bestStart = s;
      }
    }
    return bestKey;
  }

  Future<String> _createKey(
      String customerId, OperationStatus stage, DateTime start) async {
    final n = await _nextCounter('batchCounter', 0);
    final key =
        '${customerId}_${stage.name}_${n}_${start.microsecondsSinceEpoch}';
    await into(cardGroups)
        .insert(CardGroupsCompanion.insert(groupKey: key, startedAt: start));
    return key;
  }
}

extension DeliveryRules on AppDatabase {
  Future<void> deliverOperationsToDriver(List<String> opIds) =>
      _bulkDelivery(opIds, OperationStatus.outForDelivery);

  Future<void> markOperationsDelivered(List<String> opIds) =>
      _bulkDelivery(opIds, OperationStatus.delivered);

  /// كل الطلبات بوقت واحد، وتنحفظ سوة أو ولا شي.
  Future<void> _bulkDelivery(List<String> opIds, OperationStatus stage) {
    return transaction(() async {
      final now = DateTime.now();
      final customerIds = <String>{};
      for (final opId in opIds) {
        final op = await _liveOperation(opId);
        if (op == null) continue;
        customerIds.add(op.customerId);
        if (op.status == stage) continue;
        final key = await _findOpenKey(op.customerId, stage) ??
            await _createKey(op.customerId, stage, now);
        final change = stage == OperationStatus.outForDelivery
            ? OperationsCompanion(
                status: Value(stage),
                outForDeliveryAt: Value(now),
                deliveryGroupKey: Value(key),
              )
            : OperationsCompanion(
                status: Value(stage),
                deliveredAt: Value(now),
                deliveredGroupKey: Value(key),
              );
        await (update(operations)..where((o) => o.id.equals(opId)))
            .write(change);
      }
      for (final c in customerIds) {
        await _recalculateStats(c);
      }
    });
  }

  String? _keyOfStage(OperationRow o, OperationStatus stage) {
    switch (stage) {
      case OperationStatus.unconfirmed:
        return o.newGroupKey;
      case OperationStatus.confirmed:
        return o.readyGroupKey;
      case OperationStatus.outForDelivery:
        return o.deliveryGroupKey;
      case OperationStatus.delivered:
        return o.deliveredGroupKey;
      case OperationStatus.deleted:
        return null;
    }
  }
}

extension DeletionRules on AppDatabase {
  Future<void> deleteOperation(String opId) => _moveToTrash([opId]);

  Future<void> cancelDeliveryOrder(String opId) => _moveToTrash([opId]);

  /// حذف بطاقة: وقت ومعرف حذف واحد لكل طلباتها.
  Future<void> deleteOperationsAsCard(List<String> opIds) =>
      _moveToTrash(opIds, asCard: true);

  Future<void> _moveToTrash(List<String> opIds, {bool asCard = false}) {
    return transaction(() async {
      final now = DateTime.now();
      final batchId = 'dcard_${now.microsecondsSinceEpoch}';
      final customerIds = <String>{};
      for (final opId in opIds) {
        final op = await _liveOperation(opId);
        if (op == null) continue;
        await (update(operations)..where((o) => o.id.equals(opId))).write(
          OperationsCompanion(
            status: const Value(OperationStatus.deleted),
            previousStatus: Value(op.status),
            deletedAt: Value(now),
            deletedBatchId: asCard ? Value(batchId) : const Value.absent(),
          ),
        );
        customerIds.add(op.customerId);
      }
      for (final c in customerIds) {
        await _recalculateStats(c);
      }
    });
  }
}

extension RestoreRules on AppDatabase {
  Future<bool> restoreOperation(String opId) {
    return transaction(() async {
      final op = await (select(operations)
            ..where((o) =>
                o.id.equals(opId) &
                o.status.equalsValue(OperationStatus.deleted)))
          .getSingleOrNull();
      if (op == null || !await _customerExists(op.customerId)) return false;
      await _restore(op);
      await _recalculateStats(op.customerId);
      return true;
    });
  }

  /// استرجاع بطاقة محذوفة: كل طلباتها سوة أو ولا شي.
  Future<bool> restoreCardBatch(String batchId) {
    return transaction(() async {
      final list = await (select(operations)
            ..where((o) =>
                o.deletedBatchId.equals(batchId) &
                o.status.equalsValue(OperationStatus.deleted))
            ..orderBy([(o) => OrderingTerm.asc(o.orderIndex)]))
          .get();
      if (list.isEmpty || !await _customerExists(list.first.customerId)) {
        return false;
      }
      for (final op in list) {
        await _restore(op);
      }
      for (final c in list.map((o) => o.customerId).toSet()) {
        await _recalculateStats(c);
      }
      return true;
    });
  }

  Future<bool> _customerExists(String id) async {
    final c = await (select(customers)
          ..where((c) => c.id.equals(id) & c.isDeleted.equals(false)))
        .getSingleOrNull();
    return c != null;
  }

  /// يرجع الطلب لحالته السابقة وبطاقته الأصلية.
  Future<void> _restore(OperationRow op) async {
    final stage = op.previousStatus ?? OperationStatus.unconfirmed;
    var key = _keyOfStage(op, stage);
    if (stage != OperationStatus.deleted) {
      final start = _startFor(op, stage);
      if (key == null) {
        key = await _findOpenKey(op.customerId, stage) ??
            await _createKey(op.customerId, stage, start);
      } else if (await _groupStart(key) == null) {
        await into(cardGroups).insert(
            CardGroupsCompanion.insert(groupKey: key, startedAt: start));
      }
    }
    final last = await (select(operations)
          ..orderBy([(o) => OrderingTerm.desc(o.orderIndex)])
          ..limit(1))
        .getSingle();
    Value<String?> keyFor(OperationStatus s) =>
        stage == s ? Value(key) : const Value.absent();
    await (update(operations)..where((o) => o.id.equals(op.id))).write(
      OperationsCompanion(
        status: Value(stage),
        previousStatus: const Value(null),
        deletedAt: const Value(null),
        deletedBatchId: const Value(null),
        orderIndex: Value(last.orderIndex + 1),
        newGroupKey: keyFor(OperationStatus.unconfirmed),
        readyGroupKey: keyFor(OperationStatus.confirmed),
        deliveryGroupKey: keyFor(OperationStatus.outForDelivery),
        deliveredGroupKey: keyFor(OperationStatus.delivered),
      ),
    );
  }

  DateTime _startFor(OperationRow o, OperationStatus stage) {
    final at = switch (stage) {
      OperationStatus.confirmed => o.confirmedAt,
      OperationStatus.outForDelivery => o.outForDeliveryAt,
      OperationStatus.delivered => o.deliveredAt,
      _ => null,
    };
    return at ?? o.createdAt;
  }
}

extension PurgeRules on AppDatabase {
  Future<void> permanentlyDeleteOperation(String opId) =>
      _purge(operations.id.equals(opId));

  Future<void> permanentlyDeleteBatch(String batchId) =>
      _purge(operations.deletedBatchId.equals(batchId));

  /// يحذف من المحذوفات فقط، وينظف تواريخ البطاقات الفارغة.
  Future<void> _purge(Expression<bool> target) {
    return transaction(() async {
      final count = await (delete(operations)
            ..where((o) =>
                target & o.status.equalsValue(OperationStatus.deleted)))
          .go();
      if (count > 0) await _pruneCardGroups();
    });
  }

  Future<void> _pruneCardGroups() async {
    final used = <String>{};
    for (final o in await select(operations).get()) {
      for (final k in [
        o.newGroupKey,
        o.readyGroupKey,
        o.deliveryGroupKey,
        o.deliveredGroupKey,
      ]) {
        if (k != null) used.add(k);
      }
    }
    await (delete(cardGroups)..where((g) => g.groupKey.isNotIn(used))).go();
  }
}

extension PriceRules on AppDatabase {
  /// تعديل السعر: رقم ملصق جديد والقديم يلغى نهائياً.
  Future<OperationRow?> updateOperation(String opId,
      {required int newAmount}) {
    return transaction(() async {
      final op = await _liveOperation(opId);
      if (op == null) return null;
      final customer = await (select(customers)
            ..where((c) => c.id.equals(op.customerId)))
          .getSingleOrNull();

      var serial = op.serial;
      if (newAmount != op.amount) {
        final n = await _nextCounter('serialCounter', 1050);
        await into(retiredSerials).insert(
            RetiredSerialsCompanion.insert(serial: op.serial),
            mode: InsertMode.insertOrIgnore);
        serial = 'TA1-$n';
      }
      final last = await (select(operations)
            ..orderBy([(o) => OrderingTerm.desc(o.orderIndex)])
            ..limit(1))
          .getSingle();

      await (update(operations)..where((o) => o.id.equals(opId))).write(
        OperationsCompanion(
          serial: Value(serial),
          amount: Value(newAmount),
          customerName: Value(customer?.primaryName ?? op.customerName),
          orderIndex: Value(last.orderIndex + 1),
        ),
      );
      await _recalculateStats(op.customerId);
      return (select(operations)..where((o) => o.id.equals(opId)))
          .getSingle();
    });
  }

  Future<bool> isRetiredSerial(String serial) async {
    final row = await (select(retiredSerials)
          ..where((r) => r.serial.equals(serial)))
        .getSingleOrNull();
    return row != null;
  }
}

extension CustomerRules on AppDatabase {
  Future<void> addCustomer(CustomersCompanion c) {
    return transaction(() async {
      await into(customers).insert(c.copyWith(
        orderIndex: Value(await _nextCustomerOrder()),
        lastUsedAt: Value(DateTime.now()),
      ));
    });
  }

  Future<void> updateCustomer(CustomerRow c) {
    return transaction(() async {
      final old = await _customer(c.id, deleted: false);
      if (old == null) return;
      await update(customers).replace(c.copyWith(
        isDeleted: false,
        orderIndex: old.orderIndex,
        lastUsedAt: Value(DateTime.now()),
      ));
    });
  }

  Future<void> toggleVip(String id) {
    return transaction(() async {
      final c = await _customer(id, deleted: false);
      if (c == null) return;
      await (update(customers)..where((x) => x.id.equals(id)))
          .write(CustomersCompanion(isVip: Value(!c.isVip)));
    });
  }

  /// حذف العميل ويه طلباته الحية، ونتذكر أي طلبات راحت وياه.
  Future<void> deleteCustomer(String id) {
    return transaction(() async {
      final before = await _customer(id, deleted: false);
      if (before == null) return;
      final live = await (select(operations)
            ..where((o) =>
                o.customerId.equals(id) &
                o.status.equalsValue(OperationStatus.deleted).not()))
          .get();
      final ids = live.map((o) => o.id).toList();
      await into(appSettings).insertOnConflictUpdate(
          AppSettingsCompanion.insert(
              name: _removedKey(id), value: ids.join(',')));
      await _moveToTrash(ids);
      // مثل القديم: أرقام العميل المحذوف تبقى مثل ما كانت
      await update(customers).replace(before.copyWith(isDeleted: true));
    });
  }

  /// يرجع العميل ويه الطلبات اللي انحذفت ويه حذفه فقط.
  Future<bool> restoreCustomer(String id) {
    return transaction(() async {
      if (await _customer(id, deleted: true) == null) return false;
      await (update(customers)..where((c) => c.id.equals(id))).write(
        CustomersCompanion(
          isDeleted: const Value(false),
          orderIndex: Value(await _nextCustomerOrder()),
        ),
      );
      final saved = await (select(appSettings)
            ..where((s) => s.name.equals(_removedKey(id))))
          .getSingleOrNull();
      final ids = saved?.value.split(',') ?? const <String>[];
      final list = await (select(operations)
            ..where((o) =>
                o.id.isIn(ids) &
                o.status.equalsValue(OperationStatus.deleted))
            ..orderBy([(o) => OrderingTerm.asc(o.orderIndex)]))
          .get();
      for (final op in list) {
        await _restore(op);
      }
      await _forgetRemoved(id);
      await _recalculateStats(id);
      return true;
    });
  }

  Future<void> permanentlyDeleteCustomer(String id) {
    return transaction(() async {
      if (await _customer(id, deleted: true) == null) return;
      await (delete(customers)..where((c) => c.id.equals(id))).go();
      await _forgetRemoved(id);
      await _purge(operations.customerId.equals(id));
    });
  }

  String _removedKey(String id) => 'removedWith_$id';

  Future<void> _forgetRemoved(String id) => (delete(appSettings)
        ..where((s) => s.name.equals(_removedKey(id))))
      .go();

  Future<CustomerRow?> _customer(String id, {required bool deleted}) =>
      (select(customers)
            ..where((c) => c.id.equals(id) & c.isDeleted.equals(deleted)))
          .getSingleOrNull();

  Future<int> _nextCustomerOrder() async {
    final last = await (select(customers)
          ..orderBy([(c) => OrderingTerm.desc(c.orderIndex)])
          ..limit(1))
        .getSingleOrNull();
    return (last?.orderIndex ?? 0) + 1;
  }
}
