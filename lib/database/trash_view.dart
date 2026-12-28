import '../models/customer_model.dart';
import '../models/operation_model.dart';
import 'app_database.dart';
import 'customer_store.dart';
import 'database_gate.dart';
import 'order_rules.dart';
import 'read_queries.dart';

class TrashedCustomer {
  const TrashedCustomer(this.customer, this.daysLeft, this.deletedAt);
  final MockCustomer customer;
  final int daysLeft;
  final DateTime? deletedAt;
}

class TrashData {
  const TrashData(this.customers, this.cards, this.singles);
  final List<TrashedCustomer> customers;
  final List<DeletedCardData> cards;
  final List<TrashOrder> singles;
  bool get isEmpty => customers.isEmpty && cards.isEmpty && singles.isEmpty;
}

Future<TrashData> _load() async {
  final now = DateTime.now();
  final settings = {
    for (final s in await appDb.select(appDb.appSettings).get()) s.name: s.value
  };
  final customers = [
    for (final t in await appDb.getDeletedCustomers(now))
      TrashedCustomer(t.customer.toModel(), t.daysLeft,
          DateTime.tryParse(settings['customerDeletedAt_${t.customer.id}'] ?? ''))
  ];
  return TrashData(customers, await appDb.getDeletedCards(now),
      await appDb.getDeletedSingleOperations(now));
}

Stream<TrashData> watchTrash() => appDb
    .customSelect('SELECT 1', readsFrom: {appDb.operations, appDb.customers, appDb.appSettings})
    .watch()
    .asyncMap((_) => _load());

extension TrashChecks on AppDatabase {
  Future<DateTime?> deliveredDateFor(String id) async {
    final rows = await select(operations).get();
    final key = rows.firstWhere((o) => o.id == id).deliveryGroupKey;
    for (final o in rows) {
      if (o.deliveryGroupKey == key && o.status == OperationStatus.delivered) {
        return o.deliveredAt;
      }
    }
    return null;
  }

  Future<String?> lockReason(String id) async {
    final rows = await select(operations).get();
    final op = rows.firstWhere((o) => o.id == id);
    if (!await isRestoreLocked(op)) return null;
    if (op.previousStatus != OperationStatus.outForDelivery) {
      return 'لا يمكن استرجاع هذا الطلب، لأن باقي الطلبات التي كانت معه سُلّمت إلى السائق.';
    }
    final inTrash = rows.any((o) =>
        o.id != id &&
        o.deliveryGroupKey == op.deliveryGroupKey &&
        o.previousStatus == OperationStatus.delivered);
    return inTrash
        ? 'استرجع أولاً الطلبات التي تم توصيلها معه.'
        : 'لم يعد بالإمكان استرجاع هذا الطلب.';
  }

  Future<bool> locksOthers(Set<String> doomed) async {
    final rows = await select(operations).get();
    final lost = {
      for (final o in rows)
        if (doomed.contains(o.id) && o.previousStatus == OperationStatus.delivered)
          o.deliveryGroupKey
    }..remove(null);
    return rows.any((o) =>
        !doomed.contains(o.id) &&
        o.status == OperationStatus.deleted &&
        o.previousStatus == OperationStatus.outForDelivery &&
        lost.contains(o.deliveryGroupKey) &&
        !rows.any((m) =>
            !doomed.contains(m.id) &&
            m.deliveryGroupKey == o.deliveryGroupKey &&
            (m.status == OperationStatus.delivered ||
                m.previousStatus == OperationStatus.delivered)));
  }
}
