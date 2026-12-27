import '../models/customer_model.dart';
import '../models/operation_model.dart';
import 'customer_store.dart';
import 'database_gate.dart';
import 'read_queries.dart';

class CustomerOpsView {
  const CustomerOpsView(this.customer, this.ops, this.batch);
  final MockCustomer? customer;
  final List<Operation> ops;
  final List<Operation> batch;

  List<Operation> getOperationsForCustomer(String id) => ops;
  bool hasConfirmedOrders(String id) => ops.any((o) => o.status == OperationStatus.confirmed);
  bool hasUnconfirmedOrders(String id) => ops.any((o) => o.status == OperationStatus.unconfirmed);
}

Stream<CustomerOpsView> watchCustomerOps(String id, String? batchKey) => appDb
    .customSelect('SELECT 1', readsFrom: {appDb.operations, appDb.customers, appDb.cardGroups})
    .watch()
    .asyncMap((_) async => CustomerOpsView(
          (await appDb.getCustomerById(id))?.toModel(),
          await appDb.getOperationsForCustomer(id),
          batchKey == null ? const [] : await appDb.getConfirmedOperationsInBatch(id, batchKey),
        ));
