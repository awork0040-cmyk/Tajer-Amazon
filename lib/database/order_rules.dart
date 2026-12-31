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
      final newKeys = <(String, String?), String>{};
      for (final opId in opIds) {
        final op = await _liveOperation(opId);
        if (op == null) continue;
        customerIds.add(op.customerId);
        if (op.status == stage) continue;
        final card = (op.customerId,
            stage == OperationStatus.delivered ? op.deliveryGroupKey : null);
        final key = newKeys[card] ??= await _createKey(op.customerId, stage, now);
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

  Future<void> _moveToTrash(List<String> opIds,
      {bool asCard = false, bool group = true}) {
    return transaction(() async {
      final now = DateTime.now();
      final batchId = 'dcard_${now.microsecondsSinceEpoch}';
      final customerIds = <String>{};
      final moved = <OperationRow>[];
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
        moved.add(op);
      }
      if (group) await _groupEmptiedCards(moved, now);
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
      if (await isRestoreLocked(op)) return false;
      if (await _deliveredMate(op) != null) return false;
      await _restore(op, toNew: true);
      await _recalculateStats(op.customerId);
      return true;
    });
  }

  /// استرجاع بطاقة محذوفة: المقفول يبقى بالسلة، والباقي يرجع سوة.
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
      await _rememberLocks();
      final open = <OperationRow>[];
      for (final op in list) {
        if (!await isRestoreLocked(op) && await _deliveredMate(op) == null) {
          open.add(op);
        }
      }
      if (open.isEmpty) return false;
      for (final op in open) {
        await _restore(op, toNew: true);
      }
      for (final c in list.map((o) => o.customerId).toSet()) {
        await _recalculateStats(c);
      }
      return true;
    });
  }

  /// مقفول: كان بـ«جديد» أو «جاهز»، وبطاقته راحت كلها للسائق بعد حذفه.
  Future<bool> isRestoreLocked(OperationRow op) async {
    final kept = await (select(appSettings)
          ..where((s) => s.name.equals('locked_${op.id}')))
        .getSingleOrNull();
    if (kept != null) return true;
    if (op.previousStatus == OperationStatus.outForDelivery) {
      return _deliveredCardInTrash(op);
    }
    final stage = op.previousStatus;
    final deletedAt = op.deletedAt;
    if (deletedAt == null ||
        (stage != OperationStatus.unconfirmed &&
            stage != OperationStatus.confirmed)) {
      return false;
    }
    final key = _keyOfStage(op, stage!);
    if (key == null) return false;
    final mates = await (select(operations)
          ..where((o) => o.customerId.equals(op.customerId)))
        .get();
    var sent = false;
    for (final o in mates) {
      if (o.id == op.id || _keyOfStage(o, stage) != key) continue;
      if (o.status == OperationStatus.unconfirmed ||
          o.status == OperationStatus.confirmed) {
        return false;
      }
      final at = o.outForDeliveryAt;
      if (at != null && at.isAfter(deletedAt)) sent = true;
    }
    return sent;
  }
  /// حذف من «جاري التوصيل» ومجموعته وصلت: المستخدم لازم يختار.
  Future<bool> needsDeliveredChoice(String opId) async {
    final op = await _trashed(opId);
    return op != null && await _deliveredMate(op) != null;
  }

  Future<bool> restoreToDeliveredCard(String opId) {
    return transaction(() async {
      final op = await _trashed(opId);
      if (op == null || !await _customerExists(op.customerId)) return false;
      if (await isRestoreLocked(op)) return false;
      final mate = await _deliveredMate(op);
      if (mate == null) return false;
      await _restore(op);
      await (update(operations)..where((o) => o.id.equals(opId))).write(
        OperationsCompanion(
          status: const Value(OperationStatus.delivered),
          deliveredAt: Value(mate.deliveredAt),
          deliveredGroupKey: Value(mate.deliveredGroupKey),
        ),
      );
      await _recalculateStats(op.customerId);
      return true;
    });
  }

  Future<OperationRow?> _trashed(String opId) => (select(operations)
        ..where((o) =>
            o.id.equals(opId) &
            o.status.equalsValue(OperationStatus.deleted)))
      .getSingleOrNull();

  Future<List<OperationRow>> _deliveryMates(OperationRow op) async {
    final key = op.deliveryGroupKey;
    if (op.previousStatus != OperationStatus.outForDelivery || key == null) {
      return [];
    }
    return (select(operations)
          ..where((o) =>
              o.deliveryGroupKey.equals(key) & o.id.equals(op.id).not()))
        .get();
  }

  Future<OperationRow?> _deliveredMate(OperationRow op) async {
    for (final o in await _deliveryMates(op)) {
      if (o.status == OperationStatus.delivered) return o;
    }
    return null;
  }

  Future<bool> _deliveredCardInTrash(OperationRow op) async {
    final mates = await _deliveryMates(op);
    if (mates.any((o) =>
        o.status == OperationStatus.outForDelivery ||
        o.status == OperationStatus.delivered)) {
      return false;
    }
    return mates.any((o) => o.previousStatus == OperationStatus.delivered);
  }

  Future<bool> _customerExists(String id) async {
    final c = await (select(customers)
          ..where((c) => c.id.equals(id) & c.isDeleted.equals(false)))
        .getSingleOrNull();
    return c != null;
  }

  /// يرجع الطلب لحالته السابقة وبطاقته الأصلية.
  Future<void> _restore(OperationRow op, {bool toNew = false}) async {
    final previous = op.previousStatus ?? OperationStatus.unconfirmed;
    final stage = toNew && previous == OperationStatus.confirmed
        ? OperationStatus.unconfirmed
        : previous;
    var key = _keyOfStage(op, stage);
    if (toNew && stage == OperationStatus.unconfirmed) {
      final own = previous == stage ? key : null;
      key = await _findOpenKey(op.customerId, stage) ?? own;
    }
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
      await _rememberLocks();
      final doomed = await (select(operations)
            ..where((o) =>
                target & o.status.equalsValue(OperationStatus.deleted)))
          .get();
      final lostCards = doomed
          .where((o) => o.previousStatus == OperationStatus.delivered)
          .map((o) => o.deliveryGroupKey)
          .whereType<String>()
          .toSet();
      final count = await (delete(operations)
            ..where((o) =>
                target & o.status.equalsValue(OperationStatus.deleted)))
          .go();
      await _lockOrphans(lostCards);
      if (count > 0) await _pruneCardGroups();
    });
  }

  /// قبل المسح النهائي: نسجل المقفول حتى لا ينفتح إذا انمسح دليله.
  Future<void> _rememberLocks() async {
    final trash = await (select(operations)
          ..where((o) => o.status.equalsValue(OperationStatus.deleted)))
        .get();
    for (final o in trash) {
      if (o.previousStatus != OperationStatus.outForDelivery &&
          await isRestoreLocked(o)) {
        await into(appSettings).insertOnConflictUpdate(
            AppSettingsCompanion.insert(name: 'locked_${o.id}', value: '1'));
      }
    }
  }
  /// انمسحت البطاقة المستلمة كلها: قفل رفيقها المحذوف يصير دائم.
  Future<void> _lockOrphans(Set<String> lostCards) async {
    if (lostCards.isEmpty) return;
    final all = await select(operations).get();
    for (final o in all) {
      if (o.status != OperationStatus.deleted ||
          o.previousStatus != OperationStatus.outForDelivery ||
          !lostCards.contains(o.deliveryGroupKey)) {
        continue;
      }
      final proof = all.any((m) =>
          m.deliveryGroupKey == o.deliveryGroupKey &&
          (m.status == OperationStatus.delivered ||
              m.previousStatus == OperationStatus.delivered));
      if (!proof) {
        await into(appSettings).insertOnConflictUpdate(
            AppSettingsCompanion.insert(name: 'locked_${o.id}', value: '1'));
      }
    }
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
          // تغيير السعر يحول الهدية لبيع
          isGift: Value(newAmount == op.amount && op.isGift),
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
        primaryPhone: c.primaryPhone.present
            ? Value(c.primaryPhone.value == null
                ? null
                : latinDigits(c.primaryPhone.value!))
            : null,
        secondaryPhones: c.secondaryPhones.present
            ? Value(c.secondaryPhones.value.map(latinDigits).toList())
            : null,
        orderIndex: Value(await _nextCustomerOrder()),
        lastUsedAt: Value(DateTime.now()),
      ));
    });
  }

  Future<void> updateCustomer(CustomerRow c) {
    return transaction(() async {
      final old = await _customer(c.id, deleted: false);
      if (old == null) return;
      if (c.primaryName != old.primaryName) {
        await (update(operations)..where((o) => o.customerId.equals(c.id)))
            .write(OperationsCompanion(customerName: Value(c.primaryName)));
      }
      await update(customers).replace(c.copyWith(
        primaryPhone: Value(c.primaryPhone == null
            ? null
            : latinDigits(c.primaryPhone!)),
        secondaryPhones: c.secondaryPhones.map(latinDigits).toList(),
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
      await _moveToTrash(ids, group: false);
      await into(appSettings).insertOnConflictUpdate(
          AppSettingsCompanion.insert(
              name: 'customerDeletedAt_$id',
              value: DateTime.now().toIso8601String()));
      // مثل القديم: أرقام العميل المحذوف تبقى مثل ما كانت
      await update(customers).replace(before.copyWith(isDeleted: true));
    });
  }

  /// يرجع العميل ويه الطلبات اللي انحذفت ويه حذفه فقط.
  Future<bool> restoreCustomer(String id, {String? newName}) {
    return transaction(() async {
      final trashed = await _customer(id, deleted: true);
      if (trashed == null) return false;
      final finalName = newName?.trim() ?? trashed.primaryName;
      if (finalName.isEmpty ||
          await isPrimaryNameTaken(finalName, excludeCustomerId: id)) {
        return false;
      }
      if (finalName != trashed.primaryName) {
        await (update(customers)..where((c) => c.id.equals(id)))
            .write(CustomersCompanion(primaryName: Value(finalName)));
        await (update(operations)..where((o) => o.customerId.equals(id)))
            .write(OperationsCompanion(customerName: Value(finalName)));
      }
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
      await _reseatRestored(id);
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

  /// الاسم مستعمل عند عميل حالي (اللي بالسلة ما ينحسب).
  Future<bool> isPrimaryNameTaken(String name,
      {String? excludeCustomerId}) async {
    final wanted = normalizeArabic(name);
    if (wanted.isEmpty) return false;
    final list = await (select(customers)
          ..where((c) => c.isDeleted.equals(false)))
        .get();
    return list.any((c) =>
        c.id != excludeCustomerId &&
        normalizeArabic(c.primaryName) == wanted);
  }

  /// يرجع الاسم إذا لازم يتغير قبل الاسترجاع، وإلا null.
  Future<String?> restoreNameConflict(String id) async {
    final trashed = await _customer(id, deleted: true);
    if (trashed == null) return null;
    final taken = await isPrimaryNameTaken(trashed.primaryName,
        excludeCustomerId: id);
    return taken ? trashed.primaryName : null;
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

/// الأرقام العربية والفارسية تصير إنگليزية.
String latinDigits(String input) => input.replaceAllMapped(
    RegExp(r'[\u0660-\u0669\u06F0-\u06F9]'),
    (m) => '${m[0]!.codeUnitAt(0) & 0xF}');

String normalizeArabic(String input) {
  if (input.isEmpty) return '';
  String s = latinDigits(input).replaceAll('ـ', '').trim();
  s = s.replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '');
  s = s.replaceAll(RegExp('[إأآا]'), 'ا');
  s = s.replaceAll('ى', 'ي');
  s = s.replaceAll('ة', 'ه');
  s = s.replaceAll('ؤ', 'و');
  s = s.replaceAll('ئ', 'ي');
  s = s.replaceAll(RegExp(r'\s+'), ' ');
  return s.toLowerCase();
}

final _displaced = Expando<List<String>>();
final _shelfNotice = Expando<String>();

extension ShelfRules on AppDatabase {
  Future<List<CustomerRow>> _activeCustomers() => (select(customers)
        ..where((c) => c.isDeleted.equals(false))
        ..orderBy([(c) => OrderingTerm.asc(c.orderIndex)]))
      .get();

  Future<void> _setShelves(String id, List<int> shelves, int? batch) =>
      (update(customers)..where((c) => c.id.equals(id))).write(
        CustomersCompanion(
          shelfNumbers: Value(shelves),
          assignedBatch: Value(shelves.isEmpty ? null : batch),
        ),
      );

  Future<CustomerRow?> getCustomerAtShelf(int batchId, int shelf) async {
    for (final c in await _activeCustomers()) {
      if (c.assignedBatch == batchId && c.shelfNumbers.contains(shelf)) {
        return c;
      }
    }
    return null;
  }

  Future<Map<int, String>> getOccupiedShelves(int batchId) async {
    final map = <int, String>{};
    for (final c in await _activeCustomers()) {
      if (c.assignedBatch != batchId) continue;
      for (final s in c.shelfNumbers) {
        map[s] = c.primaryName;
      }
    }
    return map;
  }

  /// يرجع أسماء اللي انزاحوا من هذا الرف.
  Future<List<String>> assignShelf(
      String customerId, int batchId, int shelf) async {
    final names = <String>[];
    final ids = <String>[];
    await transaction(() async {
      final all = await _activeCustomers();
      for (final c in all) {
        if (c.id == customerId) continue;
        if (c.assignedBatch != batchId || !c.shelfNumbers.contains(shelf)) {
          continue;
        }
        names.add(c.primaryName);
        ids.add(c.id);
        await _setShelves(c.id,
            c.shelfNumbers.where((x) => x != shelf).toList(), batchId);
      }
      for (final c in all.where((c) => c.id == customerId)) {
        final next = [...c.shelfNumbers];
        if (!next.contains(shelf)) next.add(shelf);
        await _setShelves(c.id, next..sort(), batchId);
      }
    });
    (_displaced[this] ??= []).addAll(ids);
    return names;
  }

  List<String> takeDisplacedCustomerIds() {
    final ids = (_displaced[this] ?? []).toSet().toList();
    _displaced[this] = null;
    return ids;
  }

  Future<void> removeShelf(String customerId, int shelf) {
    return transaction(() async {
      final c = await _customer(customerId, deleted: false);
      if (c == null) return;
      await _setShelves(c.id,
          c.shelfNumbers.where((s) => s != shelf).toList(), c.assignedBatch);
    });
  }

  Future<int?> getFirstFreeShelf(int batchId) async {
    final batch = await (select(sortBatches)
          ..where((b) => b.id.equals(batchId)))
        .getSingleOrNull();
    if (batch == null) return null;
    final occupied = await getOccupiedShelves(batchId);
    for (var s = 1; s <= batch.shelvesCount; s++) {
      if (!occupied.containsKey(s)) return s;
    }
    return null;
  }

  /// أول رف فارغ بنفس الوجبة ثم غيرها. لا يعمل شي إذا عنده رف.
  Future<String?> reseatCustomer(String customerId,
      {required int preferredBatchId}) {
    return transaction(() async {
      final c = await _customer(customerId, deleted: false);
      if (c == null || c.shelfNumbers.isNotEmpty) return null;
      final batches = await (select(sortBatches)
            ..orderBy([(b) => OrderingTerm.asc(b.id)]))
          .get();
      final order = <int>[
        preferredBatchId,
        ...batches.map((b) => b.id).where((id) => id != preferredBatchId),
      ];
      for (final bId in order) {
        final shelf = await getFirstFreeShelf(bId);
        if (shelf == null) continue;
        await _setShelves(c.id, [shelf], bId);
        if (bId == preferredBatchId) return '${c.primaryName} ← رف $shelf';
        final name = batches.firstWhere((b) => b.id == bId).name;
        return '${c.primaryName} ← $name رف $shelf';
      }
      return '${c.primaryName} (بلا رف)';
    });
  }

  Future<void> pinCustomer(String id) => _setPinned(id, true);

  Future<void> unpinCustomer(String id) => _setPinned(id, false);

  Future<void> _setPinned(String id, bool value) => (update(customers)
        ..where((c) => c.id.equals(id) & c.isDeleted.equals(false)))
      .write(CustomersCompanion(isPinned: Value(value)));

  /// بعد استرجاع عميل: الرف اللي انأخذ ينشال، وإذا ما بقى إله رف يأخذ فارغ.
  Future<void> _reseatRestored(String id) async {
    _shelfNotice[this] = null;
    final c = await _customer(id, deleted: false);
    final batch = c?.assignedBatch;
    if (c == null || batch == null) return;
    final taken = <int>{};
    for (final other in await _activeCustomers()) {
      if (other.id != id && other.assignedBatch == batch) {
        taken.addAll(other.shelfNumbers);
      }
    }
    final free = c.shelfNumbers.where((s) => !taken.contains(s)).toList();
    if (free.length == c.shelfNumbers.length) return;
    await _setShelves(id, free, batch);
    if (free.isEmpty) {
      _shelfNotice[this] = await reseatCustomer(id, preferredBatchId: batch);
    }
  }

  /// تنبيه الرف الجديد بعد الاسترجاع (للشاشة).
  String? takeShelfNotice() {
    final note = _shelfNotice[this];
    _shelfNotice[this] = null;
    return note;
  }
}

extension BatchRules on AppDatabase {
  Future<List<SortBatchRow>> getBatches() => (select(sortBatches)
        ..orderBy([(b) => OrderingTerm.asc(b.id)]))
      .get();

  /// لازم تبقى وجبة وحدة على الأقل، وإلا ماكو رفوف للتوزيع.
  Future<void> ensureFirstBatch() {
    return transaction(() async {
      if ((await getBatches()).isEmpty) await addBatch(name: 'الوجبة الأولى');
    });
  }

  Future<SortBatchRow?> addBatch({String? name}) {
    return transaction(() async {
      final list = await getBatches();
      if (list.length >= 5) return null;
      final id = list.isEmpty ? 0 : list.last.id + 1;
      return into(sortBatches).insertReturning(SortBatchesCompanion(
        id: Value(id),
        name: Value(name ??
            (id < 5
                ? 'الوجبة ${const ['الأولى', 'الثانية', 'الثالثة', 'الرابعة', 'الخامسة'][id]}'
                : 'الوجبة ${id + 1}')),
        shelvesCount: Value(await getShelvesPerBatch()),
        createdAt: Value(DateTime.now()),
      ));
    });
  }

  Future<String?> _setting(String name) async {
    final row = await (select(appSettings)..where((s) => s.name.equals(name)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> _saveSetting(String name, String value) =>
      into(appSettings).insertOnConflictUpdate(
          AppSettingsCompanion.insert(name: name, value: value));

  Future<int> getShelvesPerBatch() async =>
      int.parse(await _setting('shelvesPerBatch') ?? '50');

  Future<void> setShelvesPerBatch(int count) async {
    if (count >= 1) await _saveSetting('shelvesPerBatch', '$count');
  }

  /// القيم: alphabetical أو mostOperations.
  Future<String> getSortMethod() async =>
      await _setting('sortMethod') ?? 'alphabetical';

  Future<void> setSortMethod(String method) =>
      _saveSetting('sortMethod', method);

  Future<int> getVisibleOpsCount(String customerId) async {
    final list = await (select(operations)
          ..where((o) =>
              o.customerId.equals(customerId) &
              (o.status.equalsValue(OperationStatus.unconfirmed) |
                  o.status.equalsValue(OperationStatus.confirmed))))
        .get();
    return list.length;
  }

  /// المثبتين أول، ثم حسب رقم الرف، ثم اللي بلا رف.
  Future<List<CustomerRow>> getSortingCustomers() async {
    final visible = <CustomerRow>[];
    for (final c in await _activeCustomers()) {
      if (await getVisibleOpsCount(c.id) > 0) visible.add(c);
    }
    visible.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      final aHas = a.shelfNumbers.isNotEmpty;
      final bHas = b.shelfNumbers.isNotEmpty;
      if (aHas != bHas) return aHas ? -1 : 1;
      final byShelf = aHas
          ? a.shelfNumbers.first.compareTo(b.shelfNumbers.first)
          : 0;
      return byShelf != 0 ? byShelf : a.orderIndex.compareTo(b.orderIndex);
    });
    return visible;
  }
}

extension DistributionRules on AppDatabase {
  /// أول رف فارغ لكل عميل غير مثبت، بلا رف، وعنده طلبات.
  /// ترتيب إعطاء الرفوف حسب إعداد الفرز.
  Future<List<CustomerRow>> _inSortOrder(List<CustomerRow> list) async {
    final byCount = await getSortMethod() == 'mostOperations';
    final counts = <String, int>{};
    if (byCount) {
      for (final c in list) {
        counts[c.id] = await getVisibleOpsCount(c.id);
      }
    }
    String key(CustomerRow c) => normalizeArabic(c.primaryName)
        .replaceAll('پ', 'ب')
        .replaceAll('چ', 'ج')
        .replaceAll('گ', 'ك')
        .replaceAll('ڤ', 'ف');
    // عربي ثم إنجليزي ثم أرقام وغيرها
    int lang(String k) {
      if (RegExp(r'^[\u0621-\u064A\u066E-\u06D3]').hasMatch(k)) return 0;
      return RegExp(r'^[a-z]').hasMatch(k) ? 1 : 2;
    }

    return [...list]..sort((a, b) {
        if (byCount) {
          final most = counts[b.id]!.compareTo(counts[a.id]!);
          if (most != 0) return most;
        }
        final x = key(a), y = key(b);
        final group = lang(x).compareTo(lang(y));
        if (group != 0) return group;
        final name = x.compareTo(y);
        return name != 0 ? name : a.orderIndex.compareTo(b.orderIndex);
      });
  }

  Future<void> autoAssignUnassigned() {
    return transaction(() async {
      final batches = await getBatches();
      for (final c in await _inSortOrder(await _activeCustomers())) {
        if (c.shelfNumbers.isNotEmpty || c.isPinned) continue;
        if (await getVisibleOpsCount(c.id) == 0) continue;
        for (final batch in batches) {
          final shelf = await getFirstFreeShelf(batch.id);
          if (shelf == null) continue;
          await _setShelves(c.id, [shelf], batch.id);
          break;
        }
      }
    });
  }

  /// كل رف ينزل لمكان فارغ أصغر، وعدد رفوف العميل ما يتغير.
  Future<void> fillGaps() {
    return transaction(() async {
      for (final c in await _activeCustomers()) {
        final batch = c.assignedBatch;
        if (c.isPinned || c.shelfNumbers.isEmpty || batch == null) continue;
        final occupied = (await getOccupiedShelves(batch)).keys.toSet();
        final next = <int>[];
        var moved = false;
        for (final shelf in [...c.shelfNumbers]..sort()) {
          var target = shelf;
          for (var s = 1; s < shelf; s++) {
            if (occupied.add(s)) {
              target = s;
              moved = true;
              break;
            }
          }
          next.add(target);
        }
        if (moved) await _setShelves(c.id, next..sort(), batch);
      }
      await autoAssignUnassigned();
    });
  }

  Future<void> reorderFullNonPinned() {
    return transaction(() async {
      await (update(customers)
            ..where((c) =>
                c.isDeleted.equals(false) & c.isPinned.equals(false)))
          .write(const CustomersCompanion(
              shelfNumbers: Value([]), assignedBatch: Value(null)));
      await autoAssignUnassigned();
    });
  }

  Future<void> reorderFullAll() {
    return transaction(() async {
      await resetDistribution();
      await autoAssignUnassigned();
    });
  }

  Future<void> resetDistribution() =>
      (update(customers)..where((c) => c.isDeleted.equals(false))).write(
        const CustomersCompanion(
          shelfNumbers: Value([]),
          assignedBatch: Value(null),
          isPinned: Value(false),
        ),
      );
}

extension GroupRules on AppDatabase {
  /// بطاقة فرغت بالحذف: محذوفاتها تصير بطاقة وحدة، ومدتها من آخر حذف.
  Future<void> _groupEmptiedCards(
      List<OperationRow> moved, DateTime now) async {
    final done = <String>{};
    for (final op in moved) {
      final stage = op.status;
      final key = _keyOfStage(op, stage);
      if (key == null || !done.add(key)) continue;
      final mine = await (select(operations)
            ..where((o) => o.customerId.equals(op.customerId)))
          .get();
      final card = mine.where((o) => _keyOfStage(o, stage) == key).toList();
      if (card.any((o) => o.status == stage)) continue;
      // قبل تغيير وقت الحذف، حتى لا ينفتح المقفول
      await _rememberLocks();
      final ids = card
          .where((o) =>
              o.status == OperationStatus.deleted && o.previousStatus == stage)
          .map((o) => o.id)
          .toList();
      await (update(operations)..where((o) => o.id.isIn(ids))).write(
        OperationsCompanion(
          deletedAt: Value(now),
          deletedBatchId:
              Value('gcard_${now.microsecondsSinceEpoch}_${done.length}'),
        ),
      );
    }
  }
}

extension AutoPurgeRules on AppDatabase {
  /// الطلبات والبطاقات بعد 5 أيام، والعميل المحذوف بعد 30 يوم.
  /// الشرطين سوا: المدة بالتاريخ، ونفس العدد من أيام فتح التطبيق.
  Future<void> autoPurge(DateTime now) {
    return transaction(() async {
      final gone = await (select(customers)
            ..where((c) => c.isDeleted.equals(true)))
          .get();
      final held = <String>{};
      for (final c in gone) {
        final at = await (select(appSettings)
              ..where((s) => s.name.equals('customerDeletedAt_${c.id}')))
            .getSingleOrNull();
        final saved = await (select(appSettings)
              ..where((s) => s.name.equals(_removedKey(c.id))))
            .getSingleOrNull();
        if (at != null &&
            await _isDue(
                'days_c_${c.id}', DateTime.parse(at.value), now, 30)) {
          await permanentlyDeleteCustomer(c.id);
        } else {
          held.addAll(saved?.value.split(',') ?? const <String>[]);
        }
      }
      final trash = await (select(operations)
            ..where((o) => o.status.equalsValue(OperationStatus.deleted)))
          .get();
      final old = <String>[];
      for (final o in trash) {
        if (held.contains(o.id) || o.deletedAt == null) continue;
        if (await _isDue('days_${o.id}', o.deletedAt!, now, 5)) old.add(o.id);
      }
      if (old.isNotEmpty) await _purge(operations.id.isIn(old));
    });
  }

  /// الأيام الباقية للمسح: الأكبر بين شرط التاريخ وشرط أيام الفتح.
  Future<int> daysLeft(
      String key, DateTime from, DateTime now, int days) async {
    final row = await (select(appSettings)..where((s) => s.name.equals(key)))
        .getSingleOrNull();
    final parts = row?.value.split(',') ?? const ['', '0', ''];
    final count = parts[0] == from.toUtc().toIso8601String()
        ? int.parse(parts[1])
        : 0;
    final time = from.add(Duration(days: days)).difference(now);
    final byDate = time.isNegative
        ? 0
        : (time.inMicroseconds / Duration.microsecondsPerDay).ceil();
    final byOpen = count >= days ? 0 : days - count;
    return byDate > byOpen ? byDate : byOpen;
  }

  /// يعد أيام الفتح المختلفة بعد يوم الحذف، ويبدي من جديد إذا تغير وقت الحذف.
  Future<bool> _isDue(String key, DateTime from, DateTime now, int days) async {
    final row = await (select(appSettings)..where((s) => s.name.equals(key)))
        .getSingleOrNull();
    final stamp = from.toUtc().toIso8601String();
    final parts = row?.value.split(',') ?? const ['', '0', ''];
    final same = parts[0] == stamp;
    var count = same ? int.parse(parts[1]) : 0;
    final last =
        same ? parts[2] : from.toLocal().toIso8601String().substring(0, 10);
    final today = now.toLocal().toIso8601String().substring(0, 10);
    if (today != last) {
      count++;
      await into(appSettings).insertOnConflictUpdate(
          AppSettingsCompanion.insert(
              name: key, value: '$stamp,$count,$today'));
    }
    return count >= days && !now.isBefore(from.add(Duration(days: days)));
  }
}

extension ReturnRules on AppDatabase {
  /// يرجع طلبات من السائق إلى «جاهز».
  Future<void> returnOperationsFromDriver(List<String> opIds) {
    return transaction(() async {
      final readyKeys = <String, String>{};
      final cards = <String, String>{};
      for (final opId in opIds) {
        final op = await _liveOperation(opId);
        if (op == null || op.status != OperationStatus.outForDelivery) continue;
        final key = await _findOpenKey(op.customerId, OperationStatus.confirmed) ??
            await _createKey(op.customerId, OperationStatus.confirmed,
                op.confirmedAt ?? op.createdAt);
        readyKeys[op.customerId] = key;
        final card = op.deliveryGroupKey;
        if (card != null) cards[card] = op.customerId;
        await (update(operations)..where((o) => o.id.equals(opId))).write(
          OperationsCompanion(
            status: const Value(OperationStatus.confirmed),
            readyGroupKey: Value(key),
            deliveryGroupKey: const Value(null),
            outForDeliveryAt: const Value(null),
          ),
        );
      }
      // البطاقة رجعت كلها: المحذوف منها لم يعد تابعاً للسائق.
      for (final card in cards.entries) {
        final mates = await (select(operations)
              ..where((o) => o.deliveryGroupKey.equals(card.key)))
            .get();
        if (mates.any((o) =>
            o.status == OperationStatus.outForDelivery ||
            o.status == OperationStatus.delivered)) {
          continue;
        }
        for (final o in mates) {
          if (o.status != OperationStatus.deleted ||
              o.previousStatus != OperationStatus.outForDelivery) {
            continue;
          }
          await (update(operations)..where((x) => x.id.equals(o.id))).write(
            OperationsCompanion(
              previousStatus: const Value(OperationStatus.confirmed),
              readyGroupKey: Value(readyKeys[card.value]),
              deliveryGroupKey: const Value(null),
              outForDeliveryAt: const Value(null),
            ),
          );
        }
      }
      for (final c in readyKeys.keys) {
        await _recalculateStats(c);
      }
    });
  }
}
