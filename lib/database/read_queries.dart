import 'package:drift/drift.dart';
import '../models/operation_model.dart';
import 'app_database.dart';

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
