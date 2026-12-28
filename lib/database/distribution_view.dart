import '../models/customer_model.dart';
import 'app_database.dart';
import 'customer_store.dart';
import 'database_gate.dart';
import 'order_rules.dart';
import 'read_queries.dart';

class DistributionView {
  const DistributionView(this.customer, this.batches, this.opsCount);
  final MockCustomer? customer;
  final List<SortBatchRow> batches;
  final int opsCount;
}

class SaveResult {
  const SaveResult({this.full = false, this.autoShelf, this.moves = const []});
  final bool full;
  final int? autoShelf;
  final List<String> moves;
}

Future<DistributionView> _load(String id) async => DistributionView(
      (await appDb.getCustomerById(id))?.toModel(),
      await appDb.getBatches(),
      await appDb.getVisibleOpsCount(id),
    );

Stream<DistributionView> watchDistributionView(String id) => appDb
    .customSelect('SELECT 1', readsFrom: {appDb.operations, appDb.customers, appDb.sortBatches})
    .watch()
    .asyncMap((_) => _load(id));

extension DistributionSave on AppDatabase {
  Future<SaveResult> saveDistribution(String id, int batchId, List<int> wanted) {
    return transaction(() async {
      final me = await getCustomerById(id);
      if (me == null) throw StateError('missing customer');
      final changing = me.assignedBatch != batchId;
      var target = wanted;
      int? auto;
      if (target.isEmpty && changing) {
        auto = await getFirstFreeShelf(batchId);
        if (auto == null) return const SaveResult(full: true);
        target = [auto];
      }
      for (final s in me.shelfNumbers) {
        if (changing || !target.contains(s)) await removeShelf(id, s);
      }
      final lost = <String, List<int>>{};
      final names = <String, String>{};
      for (final s in target) {
        final other = await getCustomerAtShelf(batchId, s);
        if (other != null && other.id != id) {
          lost.putIfAbsent(other.id, () => []).add(s);
          names[other.id] = other.primaryName;
        }
        await assignShelf(id, batchId, s);
      }
      takeDisplacedCustomerIds();
      final moves = <String>[];
      for (final entry in lost.entries) {
        final name = names[entry.key]!;
        for (final old in entry.value) {
          final free = await getFirstFreeShelf(batchId);
          if (free != null) {
            await assignShelf(entry.key, batchId, free);
            moves.add('$name: من رف $old إلى رف $free');
            continue;
          }
          final now = (await getCustomerById(entry.key))!;
          if (now.shelfNumbers.isNotEmpty && now.assignedBatch == batchId) {
            moves.add('$name: بقي لديه رف ${now.shelfNumbers.join(' و ')} فقط، لا يوجد رف بديل في الوجبة.');
            continue;
          }
          if (now.shelfNumbers.isNotEmpty) {
            moves.add('$name: من رف $old، لا يوجد رف بديل.');
            continue;
          }
          await reseatCustomer(entry.key, preferredBatchId: batchId);
          final after = (await getCustomerById(entry.key))!;
          if (after.shelfNumbers.isEmpty) {
            moves.add('$name: من رف $old، لا يوجد رف بديل.');
          } else {
            final batch = (await getBatches()).firstWhere((b) => b.id == after.assignedBatch);
            moves.add('$name: من رف $old إلى ${batch.name} رف ${after.shelfNumbers.first}');
          }
        }
      }
      return SaveResult(autoShelf: auto, moves: moves);
    });
  }
}
