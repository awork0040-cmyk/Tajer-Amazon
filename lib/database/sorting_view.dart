import '../models/customer_model.dart';
import 'app_database.dart';
import 'customer_store.dart';
import 'database_gate.dart';
import 'order_rules.dart';

enum SortMethod { alphabetical, mostOperations }

class SortingView {
  const SortingView(this.customers, this.batches, this._counts, this.shelvesPerBatch, this.sortMethod);
  final List<MockCustomer> customers;
  final List<SortBatchRow> batches;
  final Map<String, int> _counts;
  final int shelvesPerBatch;
  final SortMethod sortMethod;
  int getVisibleOpsCount(String id) => _counts[id] ?? 0;
}

Future<SortingView> _load() async {
  final customers = (await appDb.getSortingCustomers()).map((r) => r.toModel()).toList();
  final counts = <String, int>{};
  for (final c in customers) {
    counts[c.id] = await appDb.getVisibleOpsCount(c.id);
  }
  return SortingView(
    customers,
    await appDb.getBatches(),
    counts,
    await appDb.getShelvesPerBatch(),
    await appDb.getSortMethod() == 'mostOperations' ? SortMethod.mostOperations : SortMethod.alphabetical,
  );
}

Stream<SortingView> watchSortingView() => appDb
    .customSelect('SELECT 1', readsFrom: {appDb.operations, appDb.customers, appDb.sortBatches, appDb.appSettings})
    .watch()
    .asyncMap((_) => _load());
