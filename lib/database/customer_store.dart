import 'package:drift/drift.dart' show Value;

import '../models/customer_model.dart';
import '../models/operation_model.dart';
import 'app_database.dart';
import 'database_gate.dart';
import 'order_rules.dart';
import 'read_queries.dart';

extension CustomerRowModel on CustomerRow {
  MockCustomer toModel() => MockCustomer(
        id: id,
        primaryName: primaryName,
        aliases: aliases,
        primaryPhone: primaryPhone,
        secondaryPhones: secondaryPhones,
        address: address,
        notes: notes,
        totalOps: totalOps,
        totalAmount: totalAmount,
        pendingOps: pendingOps,
        pendingAmount: pendingAmount,
        isVip: isVip,
        shelfNumbers: shelfNumbers,
        isPinned: isPinned,
        assignedBatch: assignedBatch,
        lastUsedAt: lastUsedAt,
      );
}

class CustomerProfileData {
  const CustomerProfileData(this.customer, this.delivered);
  final MockCustomer? customer;
  final List<Operation> delivered;
}

/// يعيد القراءة كل ما تغير العملاء أو الطلبات.
Stream<T> _watch<T>(Future<T> Function() load) => appDb
    .customSelect('SELECT 1', readsFrom: {appDb.customers, appDb.operations})
    .watch()
    .asyncMap((_) => load());

Stream<List<MockCustomer>> watchCustomers(String query, {bool onlyVip = false}) =>
    _watch(() async =>
        (await appDb.searchCustomersByRecency(query, onlyVip: onlyVip))
            .map((r) => r.toModel())
            .toList());

Stream<CustomerProfileData> watchCustomerProfile(String id) =>
    _watch(() async => CustomerProfileData(
          (await appDb.getCustomerById(id))?.toModel(),
          (await appDb.getOperationsForCustomer(id))
              .where((o) => o.status == OperationStatus.delivered)
              .toList(),
        ));

Future<void> addNewCustomer(MockCustomer c) =>
    appDb.addCustomer(CustomersCompanion.insert(
      id: c.id,
      primaryName: c.primaryName,
      aliases: Value(c.aliases),
      primaryPhone: Value(c.primaryPhone),
      secondaryPhones: Value(c.secondaryPhones),
      address: Value(c.address),
      notes: Value(c.notes),
      isVip: Value(c.isVip),
      orderIndex: 0,
    ));

/// يغير خانات شاشة التعديل فقط، والمجاميع والرف والتمييز تبقى.
Future<void> saveCustomerEdits(MockCustomer c) => appDb.transaction(() async {
      final current = await appDb.getCustomerById(c.id);
      if (current == null) throw StateError('العميل غير موجود');
      await appDb.updateCustomer(current.copyWith(
        primaryName: c.primaryName,
        aliases: c.aliases,
        primaryPhone: Value(c.primaryPhone),
        secondaryPhones: c.secondaryPhones,
        address: Value(c.address),
        notes: Value(c.notes),
      ));
    });

Stream<List<MockCustomer>> watchAllCustomers() =>
    _watch(() async => (await appDb.getCustomers()).map((r) => r.toModel()).toList());
