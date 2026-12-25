import 'package:drift/drift.dart';
import '../models/operation_model.dart';
import 'app_database.dart';
import 'order_rules.dart';

extension OperationRowModel on OperationRow {
  Operation toModel() => Operation(
        id: id,
        serial: serial,
        customerId: customerId,
        customerName: customerName,
        amount: amount,
        isGift: isGift,
        status: status,
        createdAt: createdAt,
        confirmedAt: confirmedAt,
        outForDeliveryAt: outForDeliveryAt,
        deliveredAt: deliveredAt,
        deletedAt: deletedAt,
        racks: racks,
        batchIndex: batchIndex,
        newGroupKey: newGroupKey,
        readyGroupKey: readyGroupKey,
        deliveryGroupKey: deliveryGroupKey,
        deliveredGroupKey: deliveredGroupKey,
        deletedBatchId: deletedBatchId,
      );
}

class ConfirmedOrderCardData {
  const ConfirmedOrderCardData({
    required this.batchKey,
    required this.customerId,
    required this.customerName,
    required this.operations,
    required this.date,
  });
  final String batchKey;
  final String customerId;
  final String customerName;
  final List<Operation> operations;
  final DateTime date;
  int get ordersCount => operations.length;
  int get totalAmount => operations.fold<int>(0, (sum, o) => sum + o.amount);
}

extension ReadQueries on AppDatabase {
  /// كل قراءة تمر من هنا: المحذوف مستثنى، والترتيب مثل القائمة القديمة.
  Future<List<Operation>> _live(
      {String? customerId, List<OperationStatus>? only}) async {
    final query = select(operations)
      ..where((o) => o.status.equalsValue(OperationStatus.deleted).not())
      ..orderBy([(o) => OrderingTerm.asc(o.orderIndex)]);
    if (customerId != null) {
      query.where((o) => o.customerId.equals(customerId));
    }
    final rows = await query.get();
    return rows
        .where((r) => only == null || only.contains(r.status))
        .map((r) => r.toModel())
        .toList();
  }

  Future<DateTime?> _cardStart(String key) async {
    final g = await (select(cardGroups)..where((g) => g.groupKey.equals(key)))
        .getSingleOrNull();
    return g?.startedAt;
  }

  Future<List<Operation>> getOperationsForCustomer(String customerId) =>
      _live(customerId: customerId);

  Future<List<Operation>> getDisplayableOperationsForCustomer(
          String customerId) =>
      _live(
          customerId: customerId,
          only: [OperationStatus.unconfirmed, OperationStatus.confirmed]);

  Future<List<Operation>> getUnconfirmedOperations() =>
      _live(only: [OperationStatus.unconfirmed]);
  Future<List<Operation>> getConfirmedOperations() =>
      _live(only: [OperationStatus.confirmed]);
  Future<List<Operation>> getOutForDeliveryOperations() =>
      _live(only: [OperationStatus.outForDelivery]);
  Future<List<Operation>> getDeliveredOperations() =>
      _live(only: [OperationStatus.delivered]);

  Future<bool> hasUnconfirmedOrders(String customerId) async => (await _live(
          customerId: customerId, only: [OperationStatus.unconfirmed]))
      .isNotEmpty;
  Future<bool> hasConfirmedOrders(String customerId) async => (await _live(
          customerId: customerId, only: [OperationStatus.confirmed]))
      .isNotEmpty;

  String _readyKey(Operation o) =>
      o.readyGroupKey ?? '${o.customerId}_default_confirmed';

  Future<List<Operation>> getConfirmedOperationsInBatch(
          String customerId, String batchKey) async =>
      (await _live(
              customerId: customerId, only: [OperationStatus.confirmed]))
          .where((o) => _readyKey(o) == batchKey)
          .toList();

  Future<DateTime?> getFirstUnconfirmedDateForCustomer(
      String customerId) async {
    final list = await _live(
        customerId: customerId, only: [OperationStatus.unconfirmed]);
    if (list.isEmpty) return null;
    DateTime? best;
    for (final o in list) {
      final key = o.newGroupKey;
      final start = key == null ? null : await _cardStart(key);
      if (start != null && (best == null || start.isBefore(best))) {
        best = start;
      }
    }
    if (best != null) return best;
    list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list.first.createdAt;
  }

  Future<List<ConfirmedOrderCardData>> getConfirmedCardsForCustomer(
      String customerId) async {
    final ops = await _live(
        customerId: customerId, only: [OperationStatus.confirmed]);
    if (ops.isEmpty) return const [];
    final customer = await (select(customers)
          ..where((c) => c.id.equals(customerId) & c.isDeleted.equals(false)))
        .getSingleOrNull();
    final name = customer?.primaryName ?? ops.first.customerName;
    final grouped = <String, List<Operation>>{};
    for (final op in ops) {
      grouped.putIfAbsent(_readyKey(op), () => []).add(op);
    }
    final cards = <ConfirmedOrderCardData>[];
    for (final entry in grouped.entries) {
      final list = entry.value
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final start = await _cardStart(entry.key) ??
          list
              .map((o) => o.confirmedAt ?? o.createdAt)
              .reduce((a, b) => a.isBefore(b) ? a : b);
      cards.add(ConfirmedOrderCardData(
        batchKey: entry.key,
        customerId: customerId,
        customerName: name,
        operations: list,
        date: start,
      ));
    }
    cards.sort((a, b) => b.date.compareTo(a.date));
    return cards;
  }
}

class TrashOrder {
  const TrashOrder(this.operation, this.daysLeft);
  final Operation operation;
  final int daysLeft;
}

class DeletedCardData {
  const DeletedCardData({
    required this.batchId,
    required this.customerId,
    required this.customerName,
    required this.operations,
    required this.deletedAt,
    required this.daysLeft,
  });
  final String batchId;
  final String customerId;
  final String customerName;
  final List<Operation> operations;
  final DateTime? deletedAt;
  final int daysLeft;
  int get ordersCount => operations.length;
  int get totalAmount => operations.fold<int>(0, (sum, o) => sum + o.amount);
}

class TrashCustomer {
  const TrashCustomer(this.customer, this.daysLeft);
  final CustomerRow customer;
  final int daysLeft;
}

extension TrashQueries on AppDatabase {
  /// المحذوف، بدون اللي انحذف ويه عميله (ذاك ضمن عنصر العميل). الأحدث أولاً.
  Future<List<OperationRow>> _trashRows() async {
    final held = <String>{};
    final gone = await (select(customers)
          ..where((c) => c.isDeleted.equals(true)))
        .get();
    for (final c in gone) {
      final saved = await (select(appSettings)
            ..where((s) => s.name.equals('removedWith_${c.id}')))
          .getSingleOrNull();
      held.addAll(saved?.value.split(',') ?? const <String>[]);
    }
    final rows = await (select(operations)
          ..where((o) => o.status.equalsValue(OperationStatus.deleted))
          ..orderBy([(o) => OrderingTerm.asc(o.orderIndex)]))
        .get();
    final list = rows.where((o) => !held.contains(o.id)).toList();
    final never = DateTime(0);
    list.sort((x, y) =>
        (y.deletedAt ?? never).compareTo(x.deletedAt ?? never));
    return list;
  }

  Future<int> _orderDays(OperationRow o, DateTime now) async {
    final at = o.deletedAt;
    return at == null ? 5 : await daysLeft('days_${o.id}', at, now, 5);
  }

  Future<List<TrashOrder>> getDeletedSingleOperations(DateTime now) async {
    final result = <TrashOrder>[];
    for (final o in await _trashRows()) {
      if (o.deletedBatchId != null) continue;
      result.add(TrashOrder(o.toModel(), await _orderDays(o, now)));
    }
    return result;
  }

  Future<List<DeletedCardData>> getDeletedCards(DateTime now) async {
    final grouped = <String, List<OperationRow>>{};
    for (final o in await _trashRows()) {
      final id = o.deletedBatchId;
      if (id != null) grouped.putIfAbsent(id, () => []).add(o);
    }
    final cards = <DeletedCardData>[];
    for (final entry in grouped.entries) {
      var left = 0;
      for (final o in entry.value) {
        final days = await _orderDays(o, now);
        if (days > left) left = days;
      }
      final list = [...entry.value]
        ..sort((x, y) => x.orderIndex.compareTo(y.orderIndex));
      cards.add(DeletedCardData(
        batchId: entry.key,
        customerId: list.first.customerId,
        customerName: list.first.customerName,
        operations: list.map((o) => o.toModel()).toList(),
        deletedAt: entry.value.first.deletedAt,
        daysLeft: left,
      ));
    }
    return cards;
  }

  Future<List<TrashCustomer>> getDeletedCustomers(DateTime now) async {
    final gone = await (select(customers)
          ..where((c) => c.isDeleted.equals(true))
          ..orderBy([(c) => OrderingTerm.asc(c.orderIndex)]))
        .get();
    final result = <TrashCustomer>[];
    for (final c in gone) {
      final at = await (select(appSettings)
            ..where((s) => s.name.equals('customerDeletedAt_${c.id}')))
          .getSingleOrNull();
      final left = at == null
          ? 30
          : await daysLeft(
              'days_c_${c.id}', DateTime.parse(at.value), now, 30);
      result.add(TrashCustomer(c, left));
    }
    return result;
  }

  /// مثل القديم: كل عميل = 1، كل بطاقة = 1، كل طلب مفرد = 1.
  Future<int> deletedTrashCount(DateTime now) async =>
      (await getDeletedCustomers(now)).length +
      (await getDeletedSingleOperations(now)).length +
      (await getDeletedCards(now)).length;
}

extension CustomerQueries on AppDatabase {
  Future<List<CustomerRow>> getCustomers() => (select(customers)
        ..where((c) => c.isDeleted.equals(false))
        ..orderBy([(c) => OrderingTerm.asc(c.orderIndex)]))
      .get();

  Future<CustomerRow?> getCustomerById(String id) => (select(customers)
        ..where((c) => c.id.equals(id) & c.isDeleted.equals(false)))
      .getSingleOrNull();

  /// الأحدث استعمالاً أولاً، واللي ما استعمل بالآخر.
  int _byRecency(CustomerRow a, CustomerRow b) {
    final x = a.lastUsedAt;
    final y = b.lastUsedAt;
    if (x == null && y == null) return 0;
    if (x == null) return 1;
    if (y == null) return -1;
    return y.compareTo(x);
  }

  Future<List<CustomerRow>> getCustomersByRecency() async =>
      [...await getCustomers()]..sort(_byRecency);

  Future<List<CustomerRow>> searchCustomers(String query,
      {bool onlyVip = false, bool includePhone = true}) async {
    final q = normalizeArabic(query);
    final phone = latinDigits(query.trim());
    return (await getCustomers()).where((c) {
      if (onlyVip && !c.isVip) return false;
      if (q.isEmpty) return true;
      if (normalizeArabic(c.primaryName).startsWith(q)) return true;
      if (c.aliases.any((a) => normalizeArabic(a).startsWith(q))) return true;
      return includePhone &&
          ((c.primaryPhone ?? '').contains(phone) ||
              c.secondaryPhones.any((p) => p.contains(phone)));
    }).toList();
  }

  /// الاسم الأساسي، ثم الكنية، ثم الرقم. وداخل كل مجموعة الأحدث أولاً.
  Future<List<CustomerRow>> searchCustomersByRecency(String query,
      {bool onlyVip = false, bool includePhone = true}) async {
    final results = await searchCustomers(query,
        onlyVip: onlyVip, includePhone: includePhone);
    final q = normalizeArabic(query);
    int rank(CustomerRow c) {
      if (q.isEmpty || normalizeArabic(c.primaryName).startsWith(q)) return 0;
      if (c.aliases.any((a) => normalizeArabic(a).startsWith(q))) return 1;
      return 2;
    }

    results.sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      return byRank != 0 ? byRank : _byRecency(a, b);
    });
    return results;
  }
}

class OperationCardInfo {
  const OperationCardInfo({
    required this.operation,
    required this.customerId,
    required this.customerName,
    this.batchKey,
    this.isConfirmed = false,
    this.isDelivery = false,
    this.isDelivered = false,
  });
  final Operation operation;
  final String customerId;
  final String customerName;
  final String? batchKey;
  final bool isConfirmed;
  final bool isDelivery;
  final bool isDelivered;
}

extension ScanQueries on AppDatabase {
  /// يشمل المحذوف، حتى الماسح يگول إنه محذوف.
  Future<Operation?> getOperationBySerial(String serial) async {
    final row = await (select(operations)
          ..where((o) => o.serial.equals(serial)))
        .getSingleOrNull();
    return row?.toModel();
  }

  Future<OperationCardInfo?> getOperationCardInfo(String serial) async {
    final op = await getOperationBySerial(serial);
    if (op == null || op.status == OperationStatus.deleted) return null;
    final customer = await getCustomerById(op.customerId);
    final ready = op.status == OperationStatus.confirmed;
    return OperationCardInfo(
      operation: op,
      customerId: op.customerId,
      customerName: customer?.primaryName ?? op.customerName,
      batchKey: ready ? _readyKey(op) : null,
      isConfirmed: ready,
      isDelivery: op.status == OperationStatus.outForDelivery,
      isDelivered: op.status == OperationStatus.delivered,
    );
  }

  /// طلبات آخر 24 ساعة، الأحدث أولاً.
  Future<List<Operation>> getRecentOperations(DateTime now) async =>
      (await _live())
          .where((o) => now.difference(o.createdAt).inHours < 24)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// رقم الملصق الجاي للمعاينة، بدون حجز.
  Future<String> peekNextSerial() async {
    final row = await (select(appSettings)
          ..where((s) => s.name.equals('serialCounter')))
        .getSingleOrNull();
    return 'TA1-${(row == null ? 1050 : int.parse(row.value)) + 1}';
  }
}

extension ScreenQueries on AppDatabase {
  int get maxBatches => 5;

  Future<List<Operation>> getLiveOperations() => _live();

  /// كل المحذوفات، ومنها اللي انحذفت ويه عميلها. بترتيب الحذف مثل القديم.
  Future<List<Operation>> getDeletedOperations() async {
    final rows = await (select(operations)
          ..where((o) => o.status.equalsValue(OperationStatus.deleted))
          ..orderBy([
            (o) => OrderingTerm.asc(o.deletedAt),
            (o) => OrderingTerm.asc(o.orderIndex),
          ]))
        .get();
    return rows.map((r) => r.toModel()).toList();
  }

  /// مفتاح بطاقة الطلب بمرحلته الحالية.
  String? getStageGroupKey(Operation o) => switch (o.status) {
        OperationStatus.unconfirmed => o.newGroupKey,
        OperationStatus.confirmed => o.readyGroupKey,
        OperationStatus.outForDelivery => o.deliveryGroupKey,
        OperationStatus.delivered => o.deliveredGroupKey,
        OperationStatus.deleted => null,
      };

  Future<DateTime?> getGroupStart(String? key) async =>
      key == null ? null : await _cardStart(key);

  Future<DateTime?> getStageStartForOperation(Operation o) =>
      getGroupStart(getStageGroupKey(o));
}
