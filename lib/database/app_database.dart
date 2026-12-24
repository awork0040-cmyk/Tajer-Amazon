import 'dart:convert';
import 'package:drift/drift.dart';
import '../models/operation_model.dart';

part 'app_database.g.dart';

class StringListConverter extends TypeConverter<List<String>, String> {
  const StringListConverter();
  @override
  List<String> fromSql(String fromDb) => (jsonDecode(fromDb) as List).cast<String>();
  @override
  String toSql(List<String> value) => jsonEncode(value);
}

class IntListConverter extends TypeConverter<List<int>, String> {
  const IntListConverter();
  @override
  List<int> fromSql(String fromDb) => (jsonDecode(fromDb) as List).cast<int>();
  @override
  String toSql(List<int> value) => jsonEncode(value);
}

/// العملاء (والمحذوفين بعلامة isDeleted).
@DataClassName('CustomerRow')
class Customers extends Table {
  TextColumn get id => text()();
  TextColumn get primaryName => text()();
  TextColumn get aliases => text().withDefault(const Constant('[]')).map(const StringListConverter())();
  TextColumn get primaryPhone => text().nullable()();
  TextColumn get secondaryPhones => text().withDefault(const Constant('[]')).map(const StringListConverter())();
  TextColumn get address => text().nullable()();
  TextColumn get notes => text().nullable()();
  IntColumn get totalOps => integer().withDefault(const Constant(0))();
  IntColumn get totalAmount => integer().withDefault(const Constant(0))();
  IntColumn get pendingOps => integer().withDefault(const Constant(0))();
  IntColumn get pendingAmount => integer().withDefault(const Constant(0))();
  BoolColumn get isVip => boolean().withDefault(const Constant(false))();
  TextColumn get shelfNumbers => text().withDefault(const Constant('[]')).map(const IntListConverter())();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();
  IntColumn get assignedBatch => integer().nullable()();
  DateTimeColumn get lastUsedAt => dateTime().nullable()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  IntColumn get orderIndex => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// الطلبات (والمحذوفة حالتها deleted ومعها حالتها السابقة).
@DataClassName('OperationRow')
@TableIndex(name: 'operations_customer', columns: {#customerId})
class Operations extends Table {
  TextColumn get id => text()();
  TextColumn get serial => text().unique()();
  TextColumn get customerId => text()();
  TextColumn get customerName => text()();
  IntColumn get amount => integer()();
  BoolColumn get isGift => boolean().withDefault(const Constant(false))();
  TextColumn get status => textEnum<OperationStatus>()();
  TextColumn get previousStatus => textEnum<OperationStatus>().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get confirmedAt => dateTime().nullable()();
  DateTimeColumn get outForDeliveryAt => dateTime().nullable()();
  DateTimeColumn get deliveredAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get racks => text().withDefault(const Constant('[]')).map(const StringListConverter())();
  IntColumn get batchIndex => integer().withDefault(const Constant(0))();
  TextColumn get newGroupKey => text().nullable()();
  TextColumn get readyGroupKey => text().nullable()();
  TextColumn get deliveryGroupKey => text().nullable()();
  TextColumn get deliveredGroupKey => text().nullable()();
  TextColumn get deletedBatchId => text().nullable()();
  IntColumn get orderIndex => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// تاريخ بداية كل بطاقة.
@DataClassName('CardGroupRow')
class CardGroups extends Table {
  TextColumn get groupKey => text()();
  DateTimeColumn get startedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {groupKey};
}

/// وجبات الفرز.
@DataClassName('SortBatchRow')
class SortBatches extends Table {
  IntColumn get id => integer()();
  TextColumn get name => text()();
  IntColumn get shelvesCount => integer()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// أرقام الملصقات الملغية.
@DataClassName('RetiredSerialRow')
class RetiredSerials extends Table {
  TextColumn get serial => text()();

  @override
  Set<Column> get primaryKey => {serial};
}

/// الإعدادات والعدادات (مفتاح وقيمة).
@DataClassName('SettingRow')
class AppSettings extends Table {
  TextColumn get name => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {name};
}

@DriftDatabase(tables: [Customers, Operations, CardGroups, SortBatches, RetiredSerials, AppSettings])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;
}
