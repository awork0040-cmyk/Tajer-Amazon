import '../models/operation_model.dart';
import 'database_gate.dart';
import 'read_queries.dart';

class OrdersView {
  OrdersView(this._ops, this._starts, this._cards);
  final List<Operation> _ops;
  final Map<String, DateTime> _starts;
  final Map<String, List<ConfirmedOrderCardData>> _cards;

  List<Operation> _by(OperationStatus s) => _ops.where((o) => o.status == s).toList();
  List<Operation> getUnconfirmedOperations() => _by(OperationStatus.unconfirmed);
  List<Operation> getConfirmedOperations() => _by(OperationStatus.confirmed);
  List<Operation> getOutForDeliveryOperations() => _by(OperationStatus.outForDelivery);
  List<Operation> getDeliveredOperations() => _by(OperationStatus.delivered);
  List<Operation> getOperationsForCustomer(String id) => _ops.where((o) => o.customerId == id).toList();
  bool hasConfirmedOrders(String id) => _ops.any((o) => o.customerId == id && o.status == OperationStatus.confirmed);
  bool hasUnconfirmedOrders(String id) => _ops.any((o) => o.customerId == id && o.status == OperationStatus.unconfirmed);
  String? getStageGroupKey(Operation o) => appDb.getStageGroupKey(o);
  DateTime? getGroupStart(String? key) => _starts[key];
  DateTime? getStageStartForOperation(Operation o) => _starts[getStageGroupKey(o)];
  List<ConfirmedOrderCardData> getConfirmedCardsForCustomer(String id) => _cards[id] ?? const [];
}

Future<OrdersView> loadOrdersView() async {
  final ops = await appDb.getLiveOperations();
  final starts = <String, DateTime>{};
  for (final key in ops.map(appDb.getStageGroupKey).whereType<String>().toSet()) {
    final start = await appDb.getGroupStart(key);
    if (start != null) starts[key] = start;
  }
  final cards = <String, List<ConfirmedOrderCardData>>{};
  for (final id in ops.where((o) => o.status == OperationStatus.confirmed).map((o) => o.customerId).toSet()) {
    cards[id] = await appDb.getConfirmedCardsForCustomer(id);
  }
  return OrdersView(ops, starts, cards);
}

Stream<void> _changes() => appDb.customSelect('SELECT 1', readsFrom: {
      appDb.operations,
      appDb.cardGroups,
      appDb.customers,
      appDb.appSettings,
    }).watch();

Stream<OrdersView> watchOrdersView() => _changes().asyncMap((_) => loadOrdersView());

Stream<int> watchTrashCount() => _changes().asyncMap((_) => appDb.deletedTrashCount(DateTime.now()));
