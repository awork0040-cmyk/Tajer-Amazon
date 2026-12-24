// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CustomersTable extends Customers
    with TableInfo<$CustomersTable, CustomerRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _primaryNameMeta =
      const VerificationMeta('primaryName');
  @override
  late final GeneratedColumn<String> primaryName = GeneratedColumn<String>(
      'primary_name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> aliases =
      GeneratedColumn<String>('aliases', aliasedName, false,
              type: DriftSqlType.string,
              requiredDuringInsert: false,
              defaultValue: const Constant('[]'))
          .withConverter<List<String>>($CustomersTable.$converteraliases);
  static const VerificationMeta _primaryPhoneMeta =
      const VerificationMeta('primaryPhone');
  @override
  late final GeneratedColumn<String> primaryPhone = GeneratedColumn<String>(
      'primary_phone', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String>
      secondaryPhones = GeneratedColumn<String>(
              'secondary_phones', aliasedName, false,
              type: DriftSqlType.string,
              requiredDuringInsert: false,
              defaultValue: const Constant('[]'))
          .withConverter<List<String>>(
              $CustomersTable.$convertersecondaryPhones);
  static const VerificationMeta _addressMeta =
      const VerificationMeta('address');
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
      'address', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _totalOpsMeta =
      const VerificationMeta('totalOps');
  @override
  late final GeneratedColumn<int> totalOps = GeneratedColumn<int>(
      'total_ops', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _totalAmountMeta =
      const VerificationMeta('totalAmount');
  @override
  late final GeneratedColumn<int> totalAmount = GeneratedColumn<int>(
      'total_amount', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _pendingOpsMeta =
      const VerificationMeta('pendingOps');
  @override
  late final GeneratedColumn<int> pendingOps = GeneratedColumn<int>(
      'pending_ops', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _pendingAmountMeta =
      const VerificationMeta('pendingAmount');
  @override
  late final GeneratedColumn<int> pendingAmount = GeneratedColumn<int>(
      'pending_amount', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _isVipMeta = const VerificationMeta('isVip');
  @override
  late final GeneratedColumn<bool> isVip = GeneratedColumn<bool>(
      'is_vip', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_vip" IN (0, 1))'),
      defaultValue: const Constant(false));
  @override
  late final GeneratedColumnWithTypeConverter<List<int>, String> shelfNumbers =
      GeneratedColumn<String>('shelf_numbers', aliasedName, false,
              type: DriftSqlType.string,
              requiredDuringInsert: false,
              defaultValue: const Constant('[]'))
          .withConverter<List<int>>($CustomersTable.$convertershelfNumbers);
  static const VerificationMeta _isPinnedMeta =
      const VerificationMeta('isPinned');
  @override
  late final GeneratedColumn<bool> isPinned = GeneratedColumn<bool>(
      'is_pinned', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_pinned" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _assignedBatchMeta =
      const VerificationMeta('assignedBatch');
  @override
  late final GeneratedColumn<int> assignedBatch = GeneratedColumn<int>(
      'assigned_batch', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _lastUsedAtMeta =
      const VerificationMeta('lastUsedAt');
  @override
  late final GeneratedColumn<DateTime> lastUsedAt = GeneratedColumn<DateTime>(
      'last_used_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _isDeletedMeta =
      const VerificationMeta('isDeleted');
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
      'is_deleted', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_deleted" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _orderIndexMeta =
      const VerificationMeta('orderIndex');
  @override
  late final GeneratedColumn<int> orderIndex = GeneratedColumn<int>(
      'order_index', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        primaryName,
        aliases,
        primaryPhone,
        secondaryPhones,
        address,
        notes,
        totalOps,
        totalAmount,
        pendingOps,
        pendingAmount,
        isVip,
        shelfNumbers,
        isPinned,
        assignedBatch,
        lastUsedAt,
        isDeleted,
        orderIndex
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'customers';
  @override
  VerificationContext validateIntegrity(Insertable<CustomerRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('primary_name')) {
      context.handle(
          _primaryNameMeta,
          primaryName.isAcceptableOrUnknown(
              data['primary_name']!, _primaryNameMeta));
    } else if (isInserting) {
      context.missing(_primaryNameMeta);
    }
    if (data.containsKey('primary_phone')) {
      context.handle(
          _primaryPhoneMeta,
          primaryPhone.isAcceptableOrUnknown(
              data['primary_phone']!, _primaryPhoneMeta));
    }
    if (data.containsKey('address')) {
      context.handle(_addressMeta,
          address.isAcceptableOrUnknown(data['address']!, _addressMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('total_ops')) {
      context.handle(_totalOpsMeta,
          totalOps.isAcceptableOrUnknown(data['total_ops']!, _totalOpsMeta));
    }
    if (data.containsKey('total_amount')) {
      context.handle(
          _totalAmountMeta,
          totalAmount.isAcceptableOrUnknown(
              data['total_amount']!, _totalAmountMeta));
    }
    if (data.containsKey('pending_ops')) {
      context.handle(
          _pendingOpsMeta,
          pendingOps.isAcceptableOrUnknown(
              data['pending_ops']!, _pendingOpsMeta));
    }
    if (data.containsKey('pending_amount')) {
      context.handle(
          _pendingAmountMeta,
          pendingAmount.isAcceptableOrUnknown(
              data['pending_amount']!, _pendingAmountMeta));
    }
    if (data.containsKey('is_vip')) {
      context.handle(
          _isVipMeta, isVip.isAcceptableOrUnknown(data['is_vip']!, _isVipMeta));
    }
    if (data.containsKey('is_pinned')) {
      context.handle(_isPinnedMeta,
          isPinned.isAcceptableOrUnknown(data['is_pinned']!, _isPinnedMeta));
    }
    if (data.containsKey('assigned_batch')) {
      context.handle(
          _assignedBatchMeta,
          assignedBatch.isAcceptableOrUnknown(
              data['assigned_batch']!, _assignedBatchMeta));
    }
    if (data.containsKey('last_used_at')) {
      context.handle(
          _lastUsedAtMeta,
          lastUsedAt.isAcceptableOrUnknown(
              data['last_used_at']!, _lastUsedAtMeta));
    }
    if (data.containsKey('is_deleted')) {
      context.handle(_isDeletedMeta,
          isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta));
    }
    if (data.containsKey('order_index')) {
      context.handle(
          _orderIndexMeta,
          orderIndex.isAcceptableOrUnknown(
              data['order_index']!, _orderIndexMeta));
    } else if (isInserting) {
      context.missing(_orderIndexMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CustomerRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomerRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      primaryName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}primary_name'])!,
      aliases: $CustomersTable.$converteraliases.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}aliases'])!),
      primaryPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}primary_phone']),
      secondaryPhones: $CustomersTable.$convertersecondaryPhones.fromSql(
          attachedDatabase.typeMapping.read(DriftSqlType.string,
              data['${effectivePrefix}secondary_phones'])!),
      address: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}address']),
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes']),
      totalOps: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}total_ops'])!,
      totalAmount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}total_amount'])!,
      pendingOps: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}pending_ops'])!,
      pendingAmount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}pending_amount'])!,
      isVip: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_vip'])!,
      shelfNumbers: $CustomersTable.$convertershelfNumbers.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}shelf_numbers'])!),
      isPinned: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_pinned'])!,
      assignedBatch: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}assigned_batch']),
      lastUsedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}last_used_at']),
      isDeleted: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_deleted'])!,
      orderIndex: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}order_index'])!,
    );
  }

  @override
  $CustomersTable createAlias(String alias) {
    return $CustomersTable(attachedDatabase, alias);
  }

  static TypeConverter<List<String>, String> $converteraliases =
      const StringListConverter();
  static TypeConverter<List<String>, String> $convertersecondaryPhones =
      const StringListConverter();
  static TypeConverter<List<int>, String> $convertershelfNumbers =
      const IntListConverter();
}

class CustomerRow extends DataClass implements Insertable<CustomerRow> {
  final String id;
  final String primaryName;
  final List<String> aliases;
  final String? primaryPhone;
  final List<String> secondaryPhones;
  final String? address;
  final String? notes;
  final int totalOps;
  final int totalAmount;
  final int pendingOps;
  final int pendingAmount;
  final bool isVip;
  final List<int> shelfNumbers;
  final bool isPinned;
  final int? assignedBatch;
  final DateTime? lastUsedAt;
  final bool isDeleted;
  final int orderIndex;
  const CustomerRow(
      {required this.id,
      required this.primaryName,
      required this.aliases,
      this.primaryPhone,
      required this.secondaryPhones,
      this.address,
      this.notes,
      required this.totalOps,
      required this.totalAmount,
      required this.pendingOps,
      required this.pendingAmount,
      required this.isVip,
      required this.shelfNumbers,
      required this.isPinned,
      this.assignedBatch,
      this.lastUsedAt,
      required this.isDeleted,
      required this.orderIndex});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['primary_name'] = Variable<String>(primaryName);
    {
      map['aliases'] =
          Variable<String>($CustomersTable.$converteraliases.toSql(aliases));
    }
    if (!nullToAbsent || primaryPhone != null) {
      map['primary_phone'] = Variable<String>(primaryPhone);
    }
    {
      map['secondary_phones'] = Variable<String>(
          $CustomersTable.$convertersecondaryPhones.toSql(secondaryPhones));
    }
    if (!nullToAbsent || address != null) {
      map['address'] = Variable<String>(address);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['total_ops'] = Variable<int>(totalOps);
    map['total_amount'] = Variable<int>(totalAmount);
    map['pending_ops'] = Variable<int>(pendingOps);
    map['pending_amount'] = Variable<int>(pendingAmount);
    map['is_vip'] = Variable<bool>(isVip);
    {
      map['shelf_numbers'] = Variable<String>(
          $CustomersTable.$convertershelfNumbers.toSql(shelfNumbers));
    }
    map['is_pinned'] = Variable<bool>(isPinned);
    if (!nullToAbsent || assignedBatch != null) {
      map['assigned_batch'] = Variable<int>(assignedBatch);
    }
    if (!nullToAbsent || lastUsedAt != null) {
      map['last_used_at'] = Variable<DateTime>(lastUsedAt);
    }
    map['is_deleted'] = Variable<bool>(isDeleted);
    map['order_index'] = Variable<int>(orderIndex);
    return map;
  }

  CustomersCompanion toCompanion(bool nullToAbsent) {
    return CustomersCompanion(
      id: Value(id),
      primaryName: Value(primaryName),
      aliases: Value(aliases),
      primaryPhone: primaryPhone == null && nullToAbsent
          ? const Value.absent()
          : Value(primaryPhone),
      secondaryPhones: Value(secondaryPhones),
      address: address == null && nullToAbsent
          ? const Value.absent()
          : Value(address),
      notes:
          notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      totalOps: Value(totalOps),
      totalAmount: Value(totalAmount),
      pendingOps: Value(pendingOps),
      pendingAmount: Value(pendingAmount),
      isVip: Value(isVip),
      shelfNumbers: Value(shelfNumbers),
      isPinned: Value(isPinned),
      assignedBatch: assignedBatch == null && nullToAbsent
          ? const Value.absent()
          : Value(assignedBatch),
      lastUsedAt: lastUsedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastUsedAt),
      isDeleted: Value(isDeleted),
      orderIndex: Value(orderIndex),
    );
  }

  factory CustomerRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomerRow(
      id: serializer.fromJson<String>(json['id']),
      primaryName: serializer.fromJson<String>(json['primaryName']),
      aliases: serializer.fromJson<List<String>>(json['aliases']),
      primaryPhone: serializer.fromJson<String?>(json['primaryPhone']),
      secondaryPhones:
          serializer.fromJson<List<String>>(json['secondaryPhones']),
      address: serializer.fromJson<String?>(json['address']),
      notes: serializer.fromJson<String?>(json['notes']),
      totalOps: serializer.fromJson<int>(json['totalOps']),
      totalAmount: serializer.fromJson<int>(json['totalAmount']),
      pendingOps: serializer.fromJson<int>(json['pendingOps']),
      pendingAmount: serializer.fromJson<int>(json['pendingAmount']),
      isVip: serializer.fromJson<bool>(json['isVip']),
      shelfNumbers: serializer.fromJson<List<int>>(json['shelfNumbers']),
      isPinned: serializer.fromJson<bool>(json['isPinned']),
      assignedBatch: serializer.fromJson<int?>(json['assignedBatch']),
      lastUsedAt: serializer.fromJson<DateTime?>(json['lastUsedAt']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
      orderIndex: serializer.fromJson<int>(json['orderIndex']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'primaryName': serializer.toJson<String>(primaryName),
      'aliases': serializer.toJson<List<String>>(aliases),
      'primaryPhone': serializer.toJson<String?>(primaryPhone),
      'secondaryPhones': serializer.toJson<List<String>>(secondaryPhones),
      'address': serializer.toJson<String?>(address),
      'notes': serializer.toJson<String?>(notes),
      'totalOps': serializer.toJson<int>(totalOps),
      'totalAmount': serializer.toJson<int>(totalAmount),
      'pendingOps': serializer.toJson<int>(pendingOps),
      'pendingAmount': serializer.toJson<int>(pendingAmount),
      'isVip': serializer.toJson<bool>(isVip),
      'shelfNumbers': serializer.toJson<List<int>>(shelfNumbers),
      'isPinned': serializer.toJson<bool>(isPinned),
      'assignedBatch': serializer.toJson<int?>(assignedBatch),
      'lastUsedAt': serializer.toJson<DateTime?>(lastUsedAt),
      'isDeleted': serializer.toJson<bool>(isDeleted),
      'orderIndex': serializer.toJson<int>(orderIndex),
    };
  }

  CustomerRow copyWith(
          {String? id,
          String? primaryName,
          List<String>? aliases,
          Value<String?> primaryPhone = const Value.absent(),
          List<String>? secondaryPhones,
          Value<String?> address = const Value.absent(),
          Value<String?> notes = const Value.absent(),
          int? totalOps,
          int? totalAmount,
          int? pendingOps,
          int? pendingAmount,
          bool? isVip,
          List<int>? shelfNumbers,
          bool? isPinned,
          Value<int?> assignedBatch = const Value.absent(),
          Value<DateTime?> lastUsedAt = const Value.absent(),
          bool? isDeleted,
          int? orderIndex}) =>
      CustomerRow(
        id: id ?? this.id,
        primaryName: primaryName ?? this.primaryName,
        aliases: aliases ?? this.aliases,
        primaryPhone:
            primaryPhone.present ? primaryPhone.value : this.primaryPhone,
        secondaryPhones: secondaryPhones ?? this.secondaryPhones,
        address: address.present ? address.value : this.address,
        notes: notes.present ? notes.value : this.notes,
        totalOps: totalOps ?? this.totalOps,
        totalAmount: totalAmount ?? this.totalAmount,
        pendingOps: pendingOps ?? this.pendingOps,
        pendingAmount: pendingAmount ?? this.pendingAmount,
        isVip: isVip ?? this.isVip,
        shelfNumbers: shelfNumbers ?? this.shelfNumbers,
        isPinned: isPinned ?? this.isPinned,
        assignedBatch:
            assignedBatch.present ? assignedBatch.value : this.assignedBatch,
        lastUsedAt: lastUsedAt.present ? lastUsedAt.value : this.lastUsedAt,
        isDeleted: isDeleted ?? this.isDeleted,
        orderIndex: orderIndex ?? this.orderIndex,
      );
  CustomerRow copyWithCompanion(CustomersCompanion data) {
    return CustomerRow(
      id: data.id.present ? data.id.value : this.id,
      primaryName:
          data.primaryName.present ? data.primaryName.value : this.primaryName,
      aliases: data.aliases.present ? data.aliases.value : this.aliases,
      primaryPhone: data.primaryPhone.present
          ? data.primaryPhone.value
          : this.primaryPhone,
      secondaryPhones: data.secondaryPhones.present
          ? data.secondaryPhones.value
          : this.secondaryPhones,
      address: data.address.present ? data.address.value : this.address,
      notes: data.notes.present ? data.notes.value : this.notes,
      totalOps: data.totalOps.present ? data.totalOps.value : this.totalOps,
      totalAmount:
          data.totalAmount.present ? data.totalAmount.value : this.totalAmount,
      pendingOps:
          data.pendingOps.present ? data.pendingOps.value : this.pendingOps,
      pendingAmount: data.pendingAmount.present
          ? data.pendingAmount.value
          : this.pendingAmount,
      isVip: data.isVip.present ? data.isVip.value : this.isVip,
      shelfNumbers: data.shelfNumbers.present
          ? data.shelfNumbers.value
          : this.shelfNumbers,
      isPinned: data.isPinned.present ? data.isPinned.value : this.isPinned,
      assignedBatch: data.assignedBatch.present
          ? data.assignedBatch.value
          : this.assignedBatch,
      lastUsedAt:
          data.lastUsedAt.present ? data.lastUsedAt.value : this.lastUsedAt,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
      orderIndex:
          data.orderIndex.present ? data.orderIndex.value : this.orderIndex,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomerRow(')
          ..write('id: $id, ')
          ..write('primaryName: $primaryName, ')
          ..write('aliases: $aliases, ')
          ..write('primaryPhone: $primaryPhone, ')
          ..write('secondaryPhones: $secondaryPhones, ')
          ..write('address: $address, ')
          ..write('notes: $notes, ')
          ..write('totalOps: $totalOps, ')
          ..write('totalAmount: $totalAmount, ')
          ..write('pendingOps: $pendingOps, ')
          ..write('pendingAmount: $pendingAmount, ')
          ..write('isVip: $isVip, ')
          ..write('shelfNumbers: $shelfNumbers, ')
          ..write('isPinned: $isPinned, ')
          ..write('assignedBatch: $assignedBatch, ')
          ..write('lastUsedAt: $lastUsedAt, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('orderIndex: $orderIndex')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      primaryName,
      aliases,
      primaryPhone,
      secondaryPhones,
      address,
      notes,
      totalOps,
      totalAmount,
      pendingOps,
      pendingAmount,
      isVip,
      shelfNumbers,
      isPinned,
      assignedBatch,
      lastUsedAt,
      isDeleted,
      orderIndex);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomerRow &&
          other.id == this.id &&
          other.primaryName == this.primaryName &&
          other.aliases == this.aliases &&
          other.primaryPhone == this.primaryPhone &&
          other.secondaryPhones == this.secondaryPhones &&
          other.address == this.address &&
          other.notes == this.notes &&
          other.totalOps == this.totalOps &&
          other.totalAmount == this.totalAmount &&
          other.pendingOps == this.pendingOps &&
          other.pendingAmount == this.pendingAmount &&
          other.isVip == this.isVip &&
          other.shelfNumbers == this.shelfNumbers &&
          other.isPinned == this.isPinned &&
          other.assignedBatch == this.assignedBatch &&
          other.lastUsedAt == this.lastUsedAt &&
          other.isDeleted == this.isDeleted &&
          other.orderIndex == this.orderIndex);
}

class CustomersCompanion extends UpdateCompanion<CustomerRow> {
  final Value<String> id;
  final Value<String> primaryName;
  final Value<List<String>> aliases;
  final Value<String?> primaryPhone;
  final Value<List<String>> secondaryPhones;
  final Value<String?> address;
  final Value<String?> notes;
  final Value<int> totalOps;
  final Value<int> totalAmount;
  final Value<int> pendingOps;
  final Value<int> pendingAmount;
  final Value<bool> isVip;
  final Value<List<int>> shelfNumbers;
  final Value<bool> isPinned;
  final Value<int?> assignedBatch;
  final Value<DateTime?> lastUsedAt;
  final Value<bool> isDeleted;
  final Value<int> orderIndex;
  final Value<int> rowid;
  const CustomersCompanion({
    this.id = const Value.absent(),
    this.primaryName = const Value.absent(),
    this.aliases = const Value.absent(),
    this.primaryPhone = const Value.absent(),
    this.secondaryPhones = const Value.absent(),
    this.address = const Value.absent(),
    this.notes = const Value.absent(),
    this.totalOps = const Value.absent(),
    this.totalAmount = const Value.absent(),
    this.pendingOps = const Value.absent(),
    this.pendingAmount = const Value.absent(),
    this.isVip = const Value.absent(),
    this.shelfNumbers = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.assignedBatch = const Value.absent(),
    this.lastUsedAt = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.orderIndex = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CustomersCompanion.insert({
    required String id,
    required String primaryName,
    this.aliases = const Value.absent(),
    this.primaryPhone = const Value.absent(),
    this.secondaryPhones = const Value.absent(),
    this.address = const Value.absent(),
    this.notes = const Value.absent(),
    this.totalOps = const Value.absent(),
    this.totalAmount = const Value.absent(),
    this.pendingOps = const Value.absent(),
    this.pendingAmount = const Value.absent(),
    this.isVip = const Value.absent(),
    this.shelfNumbers = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.assignedBatch = const Value.absent(),
    this.lastUsedAt = const Value.absent(),
    this.isDeleted = const Value.absent(),
    required int orderIndex,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        primaryName = Value(primaryName),
        orderIndex = Value(orderIndex);
  static Insertable<CustomerRow> custom({
    Expression<String>? id,
    Expression<String>? primaryName,
    Expression<String>? aliases,
    Expression<String>? primaryPhone,
    Expression<String>? secondaryPhones,
    Expression<String>? address,
    Expression<String>? notes,
    Expression<int>? totalOps,
    Expression<int>? totalAmount,
    Expression<int>? pendingOps,
    Expression<int>? pendingAmount,
    Expression<bool>? isVip,
    Expression<String>? shelfNumbers,
    Expression<bool>? isPinned,
    Expression<int>? assignedBatch,
    Expression<DateTime>? lastUsedAt,
    Expression<bool>? isDeleted,
    Expression<int>? orderIndex,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (primaryName != null) 'primary_name': primaryName,
      if (aliases != null) 'aliases': aliases,
      if (primaryPhone != null) 'primary_phone': primaryPhone,
      if (secondaryPhones != null) 'secondary_phones': secondaryPhones,
      if (address != null) 'address': address,
      if (notes != null) 'notes': notes,
      if (totalOps != null) 'total_ops': totalOps,
      if (totalAmount != null) 'total_amount': totalAmount,
      if (pendingOps != null) 'pending_ops': pendingOps,
      if (pendingAmount != null) 'pending_amount': pendingAmount,
      if (isVip != null) 'is_vip': isVip,
      if (shelfNumbers != null) 'shelf_numbers': shelfNumbers,
      if (isPinned != null) 'is_pinned': isPinned,
      if (assignedBatch != null) 'assigned_batch': assignedBatch,
      if (lastUsedAt != null) 'last_used_at': lastUsedAt,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (orderIndex != null) 'order_index': orderIndex,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CustomersCompanion copyWith(
      {Value<String>? id,
      Value<String>? primaryName,
      Value<List<String>>? aliases,
      Value<String?>? primaryPhone,
      Value<List<String>>? secondaryPhones,
      Value<String?>? address,
      Value<String?>? notes,
      Value<int>? totalOps,
      Value<int>? totalAmount,
      Value<int>? pendingOps,
      Value<int>? pendingAmount,
      Value<bool>? isVip,
      Value<List<int>>? shelfNumbers,
      Value<bool>? isPinned,
      Value<int?>? assignedBatch,
      Value<DateTime?>? lastUsedAt,
      Value<bool>? isDeleted,
      Value<int>? orderIndex,
      Value<int>? rowid}) {
    return CustomersCompanion(
      id: id ?? this.id,
      primaryName: primaryName ?? this.primaryName,
      aliases: aliases ?? this.aliases,
      primaryPhone: primaryPhone ?? this.primaryPhone,
      secondaryPhones: secondaryPhones ?? this.secondaryPhones,
      address: address ?? this.address,
      notes: notes ?? this.notes,
      totalOps: totalOps ?? this.totalOps,
      totalAmount: totalAmount ?? this.totalAmount,
      pendingOps: pendingOps ?? this.pendingOps,
      pendingAmount: pendingAmount ?? this.pendingAmount,
      isVip: isVip ?? this.isVip,
      shelfNumbers: shelfNumbers ?? this.shelfNumbers,
      isPinned: isPinned ?? this.isPinned,
      assignedBatch: assignedBatch ?? this.assignedBatch,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      orderIndex: orderIndex ?? this.orderIndex,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (primaryName.present) {
      map['primary_name'] = Variable<String>(primaryName.value);
    }
    if (aliases.present) {
      map['aliases'] = Variable<String>(
          $CustomersTable.$converteraliases.toSql(aliases.value));
    }
    if (primaryPhone.present) {
      map['primary_phone'] = Variable<String>(primaryPhone.value);
    }
    if (secondaryPhones.present) {
      map['secondary_phones'] = Variable<String>($CustomersTable
          .$convertersecondaryPhones
          .toSql(secondaryPhones.value));
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (totalOps.present) {
      map['total_ops'] = Variable<int>(totalOps.value);
    }
    if (totalAmount.present) {
      map['total_amount'] = Variable<int>(totalAmount.value);
    }
    if (pendingOps.present) {
      map['pending_ops'] = Variable<int>(pendingOps.value);
    }
    if (pendingAmount.present) {
      map['pending_amount'] = Variable<int>(pendingAmount.value);
    }
    if (isVip.present) {
      map['is_vip'] = Variable<bool>(isVip.value);
    }
    if (shelfNumbers.present) {
      map['shelf_numbers'] = Variable<String>(
          $CustomersTable.$convertershelfNumbers.toSql(shelfNumbers.value));
    }
    if (isPinned.present) {
      map['is_pinned'] = Variable<bool>(isPinned.value);
    }
    if (assignedBatch.present) {
      map['assigned_batch'] = Variable<int>(assignedBatch.value);
    }
    if (lastUsedAt.present) {
      map['last_used_at'] = Variable<DateTime>(lastUsedAt.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (orderIndex.present) {
      map['order_index'] = Variable<int>(orderIndex.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomersCompanion(')
          ..write('id: $id, ')
          ..write('primaryName: $primaryName, ')
          ..write('aliases: $aliases, ')
          ..write('primaryPhone: $primaryPhone, ')
          ..write('secondaryPhones: $secondaryPhones, ')
          ..write('address: $address, ')
          ..write('notes: $notes, ')
          ..write('totalOps: $totalOps, ')
          ..write('totalAmount: $totalAmount, ')
          ..write('pendingOps: $pendingOps, ')
          ..write('pendingAmount: $pendingAmount, ')
          ..write('isVip: $isVip, ')
          ..write('shelfNumbers: $shelfNumbers, ')
          ..write('isPinned: $isPinned, ')
          ..write('assignedBatch: $assignedBatch, ')
          ..write('lastUsedAt: $lastUsedAt, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('orderIndex: $orderIndex, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OperationsTable extends Operations
    with TableInfo<$OperationsTable, OperationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OperationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _serialMeta = const VerificationMeta('serial');
  @override
  late final GeneratedColumn<String> serial = GeneratedColumn<String>(
      'serial', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _customerIdMeta =
      const VerificationMeta('customerId');
  @override
  late final GeneratedColumn<String> customerId = GeneratedColumn<String>(
      'customer_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _customerNameMeta =
      const VerificationMeta('customerName');
  @override
  late final GeneratedColumn<String> customerName = GeneratedColumn<String>(
      'customer_name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
      'amount', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _isGiftMeta = const VerificationMeta('isGift');
  @override
  late final GeneratedColumn<bool> isGift = GeneratedColumn<bool>(
      'is_gift', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_gift" IN (0, 1))'),
      defaultValue: const Constant(false));
  @override
  late final GeneratedColumnWithTypeConverter<OperationStatus, String> status =
      GeneratedColumn<String>('status', aliasedName, false,
              type: DriftSqlType.string, requiredDuringInsert: true)
          .withConverter<OperationStatus>($OperationsTable.$converterstatus);
  @override
  late final GeneratedColumnWithTypeConverter<OperationStatus?, String>
      previousStatus = GeneratedColumn<String>(
              'previous_status', aliasedName, true,
              type: DriftSqlType.string, requiredDuringInsert: false)
          .withConverter<OperationStatus?>(
              $OperationsTable.$converterpreviousStatusn);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _confirmedAtMeta =
      const VerificationMeta('confirmedAt');
  @override
  late final GeneratedColumn<DateTime> confirmedAt = GeneratedColumn<DateTime>(
      'confirmed_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _outForDeliveryAtMeta =
      const VerificationMeta('outForDeliveryAt');
  @override
  late final GeneratedColumn<DateTime> outForDeliveryAt =
      GeneratedColumn<DateTime>('out_for_delivery_at', aliasedName, true,
          type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _deliveredAtMeta =
      const VerificationMeta('deliveredAt');
  @override
  late final GeneratedColumn<DateTime> deliveredAt = GeneratedColumn<DateTime>(
      'delivered_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> racks =
      GeneratedColumn<String>('racks', aliasedName, false,
              type: DriftSqlType.string,
              requiredDuringInsert: false,
              defaultValue: const Constant('[]'))
          .withConverter<List<String>>($OperationsTable.$converterracks);
  static const VerificationMeta _batchIndexMeta =
      const VerificationMeta('batchIndex');
  @override
  late final GeneratedColumn<int> batchIndex = GeneratedColumn<int>(
      'batch_index', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _newGroupKeyMeta =
      const VerificationMeta('newGroupKey');
  @override
  late final GeneratedColumn<String> newGroupKey = GeneratedColumn<String>(
      'new_group_key', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _readyGroupKeyMeta =
      const VerificationMeta('readyGroupKey');
  @override
  late final GeneratedColumn<String> readyGroupKey = GeneratedColumn<String>(
      'ready_group_key', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _deliveryGroupKeyMeta =
      const VerificationMeta('deliveryGroupKey');
  @override
  late final GeneratedColumn<String> deliveryGroupKey = GeneratedColumn<String>(
      'delivery_group_key', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _deliveredGroupKeyMeta =
      const VerificationMeta('deliveredGroupKey');
  @override
  late final GeneratedColumn<String> deliveredGroupKey =
      GeneratedColumn<String>('delivered_group_key', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _deletedBatchIdMeta =
      const VerificationMeta('deletedBatchId');
  @override
  late final GeneratedColumn<String> deletedBatchId = GeneratedColumn<String>(
      'deleted_batch_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _orderIndexMeta =
      const VerificationMeta('orderIndex');
  @override
  late final GeneratedColumn<int> orderIndex = GeneratedColumn<int>(
      'order_index', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        serial,
        customerId,
        customerName,
        amount,
        isGift,
        status,
        previousStatus,
        createdAt,
        confirmedAt,
        outForDeliveryAt,
        deliveredAt,
        deletedAt,
        racks,
        batchIndex,
        newGroupKey,
        readyGroupKey,
        deliveryGroupKey,
        deliveredGroupKey,
        deletedBatchId,
        orderIndex
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'operations';
  @override
  VerificationContext validateIntegrity(Insertable<OperationRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('serial')) {
      context.handle(_serialMeta,
          serial.isAcceptableOrUnknown(data['serial']!, _serialMeta));
    } else if (isInserting) {
      context.missing(_serialMeta);
    }
    if (data.containsKey('customer_id')) {
      context.handle(
          _customerIdMeta,
          customerId.isAcceptableOrUnknown(
              data['customer_id']!, _customerIdMeta));
    } else if (isInserting) {
      context.missing(_customerIdMeta);
    }
    if (data.containsKey('customer_name')) {
      context.handle(
          _customerNameMeta,
          customerName.isAcceptableOrUnknown(
              data['customer_name']!, _customerNameMeta));
    } else if (isInserting) {
      context.missing(_customerNameMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(_amountMeta,
          amount.isAcceptableOrUnknown(data['amount']!, _amountMeta));
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('is_gift')) {
      context.handle(_isGiftMeta,
          isGift.isAcceptableOrUnknown(data['is_gift']!, _isGiftMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('confirmed_at')) {
      context.handle(
          _confirmedAtMeta,
          confirmedAt.isAcceptableOrUnknown(
              data['confirmed_at']!, _confirmedAtMeta));
    }
    if (data.containsKey('out_for_delivery_at')) {
      context.handle(
          _outForDeliveryAtMeta,
          outForDeliveryAt.isAcceptableOrUnknown(
              data['out_for_delivery_at']!, _outForDeliveryAtMeta));
    }
    if (data.containsKey('delivered_at')) {
      context.handle(
          _deliveredAtMeta,
          deliveredAt.isAcceptableOrUnknown(
              data['delivered_at']!, _deliveredAtMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('batch_index')) {
      context.handle(
          _batchIndexMeta,
          batchIndex.isAcceptableOrUnknown(
              data['batch_index']!, _batchIndexMeta));
    }
    if (data.containsKey('new_group_key')) {
      context.handle(
          _newGroupKeyMeta,
          newGroupKey.isAcceptableOrUnknown(
              data['new_group_key']!, _newGroupKeyMeta));
    }
    if (data.containsKey('ready_group_key')) {
      context.handle(
          _readyGroupKeyMeta,
          readyGroupKey.isAcceptableOrUnknown(
              data['ready_group_key']!, _readyGroupKeyMeta));
    }
    if (data.containsKey('delivery_group_key')) {
      context.handle(
          _deliveryGroupKeyMeta,
          deliveryGroupKey.isAcceptableOrUnknown(
              data['delivery_group_key']!, _deliveryGroupKeyMeta));
    }
    if (data.containsKey('delivered_group_key')) {
      context.handle(
          _deliveredGroupKeyMeta,
          deliveredGroupKey.isAcceptableOrUnknown(
              data['delivered_group_key']!, _deliveredGroupKeyMeta));
    }
    if (data.containsKey('deleted_batch_id')) {
      context.handle(
          _deletedBatchIdMeta,
          deletedBatchId.isAcceptableOrUnknown(
              data['deleted_batch_id']!, _deletedBatchIdMeta));
    }
    if (data.containsKey('order_index')) {
      context.handle(
          _orderIndexMeta,
          orderIndex.isAcceptableOrUnknown(
              data['order_index']!, _orderIndexMeta));
    } else if (isInserting) {
      context.missing(_orderIndexMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OperationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OperationRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      serial: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}serial'])!,
      customerId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}customer_id'])!,
      customerName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}customer_name'])!,
      amount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}amount'])!,
      isGift: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_gift'])!,
      status: $OperationsTable.$converterstatus.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!),
      previousStatus: $OperationsTable.$converterpreviousStatusn.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.string, data['${effectivePrefix}previous_status'])),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      confirmedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}confirmed_at']),
      outForDeliveryAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}out_for_delivery_at']),
      deliveredAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}delivered_at']),
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      racks: $OperationsTable.$converterracks.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}racks'])!),
      batchIndex: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}batch_index'])!,
      newGroupKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}new_group_key']),
      readyGroupKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}ready_group_key']),
      deliveryGroupKey: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}delivery_group_key']),
      deliveredGroupKey: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}delivered_group_key']),
      deletedBatchId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}deleted_batch_id']),
      orderIndex: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}order_index'])!,
    );
  }

  @override
  $OperationsTable createAlias(String alias) {
    return $OperationsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<OperationStatus, String, String> $converterstatus =
      const EnumNameConverter<OperationStatus>(OperationStatus.values);
  static JsonTypeConverter2<OperationStatus, String, String>
      $converterpreviousStatus =
      const EnumNameConverter<OperationStatus>(OperationStatus.values);
  static JsonTypeConverter2<OperationStatus?, String?, String?>
      $converterpreviousStatusn =
      JsonTypeConverter2.asNullable($converterpreviousStatus);
  static TypeConverter<List<String>, String> $converterracks =
      const StringListConverter();
}

class OperationRow extends DataClass implements Insertable<OperationRow> {
  final String id;
  final String serial;
  final String customerId;
  final String customerName;
  final int amount;
  final bool isGift;
  final OperationStatus status;
  final OperationStatus? previousStatus;
  final DateTime createdAt;
  final DateTime? confirmedAt;
  final DateTime? outForDeliveryAt;
  final DateTime? deliveredAt;
  final DateTime? deletedAt;
  final List<String> racks;
  final int batchIndex;
  final String? newGroupKey;
  final String? readyGroupKey;
  final String? deliveryGroupKey;
  final String? deliveredGroupKey;
  final String? deletedBatchId;
  final int orderIndex;
  const OperationRow(
      {required this.id,
      required this.serial,
      required this.customerId,
      required this.customerName,
      required this.amount,
      required this.isGift,
      required this.status,
      this.previousStatus,
      required this.createdAt,
      this.confirmedAt,
      this.outForDeliveryAt,
      this.deliveredAt,
      this.deletedAt,
      required this.racks,
      required this.batchIndex,
      this.newGroupKey,
      this.readyGroupKey,
      this.deliveryGroupKey,
      this.deliveredGroupKey,
      this.deletedBatchId,
      required this.orderIndex});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['serial'] = Variable<String>(serial);
    map['customer_id'] = Variable<String>(customerId);
    map['customer_name'] = Variable<String>(customerName);
    map['amount'] = Variable<int>(amount);
    map['is_gift'] = Variable<bool>(isGift);
    {
      map['status'] =
          Variable<String>($OperationsTable.$converterstatus.toSql(status));
    }
    if (!nullToAbsent || previousStatus != null) {
      map['previous_status'] = Variable<String>(
          $OperationsTable.$converterpreviousStatusn.toSql(previousStatus));
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || confirmedAt != null) {
      map['confirmed_at'] = Variable<DateTime>(confirmedAt);
    }
    if (!nullToAbsent || outForDeliveryAt != null) {
      map['out_for_delivery_at'] = Variable<DateTime>(outForDeliveryAt);
    }
    if (!nullToAbsent || deliveredAt != null) {
      map['delivered_at'] = Variable<DateTime>(deliveredAt);
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    {
      map['racks'] =
          Variable<String>($OperationsTable.$converterracks.toSql(racks));
    }
    map['batch_index'] = Variable<int>(batchIndex);
    if (!nullToAbsent || newGroupKey != null) {
      map['new_group_key'] = Variable<String>(newGroupKey);
    }
    if (!nullToAbsent || readyGroupKey != null) {
      map['ready_group_key'] = Variable<String>(readyGroupKey);
    }
    if (!nullToAbsent || deliveryGroupKey != null) {
      map['delivery_group_key'] = Variable<String>(deliveryGroupKey);
    }
    if (!nullToAbsent || deliveredGroupKey != null) {
      map['delivered_group_key'] = Variable<String>(deliveredGroupKey);
    }
    if (!nullToAbsent || deletedBatchId != null) {
      map['deleted_batch_id'] = Variable<String>(deletedBatchId);
    }
    map['order_index'] = Variable<int>(orderIndex);
    return map;
  }

  OperationsCompanion toCompanion(bool nullToAbsent) {
    return OperationsCompanion(
      id: Value(id),
      serial: Value(serial),
      customerId: Value(customerId),
      customerName: Value(customerName),
      amount: Value(amount),
      isGift: Value(isGift),
      status: Value(status),
      previousStatus: previousStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(previousStatus),
      createdAt: Value(createdAt),
      confirmedAt: confirmedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(confirmedAt),
      outForDeliveryAt: outForDeliveryAt == null && nullToAbsent
          ? const Value.absent()
          : Value(outForDeliveryAt),
      deliveredAt: deliveredAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deliveredAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      racks: Value(racks),
      batchIndex: Value(batchIndex),
      newGroupKey: newGroupKey == null && nullToAbsent
          ? const Value.absent()
          : Value(newGroupKey),
      readyGroupKey: readyGroupKey == null && nullToAbsent
          ? const Value.absent()
          : Value(readyGroupKey),
      deliveryGroupKey: deliveryGroupKey == null && nullToAbsent
          ? const Value.absent()
          : Value(deliveryGroupKey),
      deliveredGroupKey: deliveredGroupKey == null && nullToAbsent
          ? const Value.absent()
          : Value(deliveredGroupKey),
      deletedBatchId: deletedBatchId == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedBatchId),
      orderIndex: Value(orderIndex),
    );
  }

  factory OperationRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OperationRow(
      id: serializer.fromJson<String>(json['id']),
      serial: serializer.fromJson<String>(json['serial']),
      customerId: serializer.fromJson<String>(json['customerId']),
      customerName: serializer.fromJson<String>(json['customerName']),
      amount: serializer.fromJson<int>(json['amount']),
      isGift: serializer.fromJson<bool>(json['isGift']),
      status: $OperationsTable.$converterstatus
          .fromJson(serializer.fromJson<String>(json['status'])),
      previousStatus: $OperationsTable.$converterpreviousStatusn
          .fromJson(serializer.fromJson<String?>(json['previousStatus'])),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      confirmedAt: serializer.fromJson<DateTime?>(json['confirmedAt']),
      outForDeliveryAt:
          serializer.fromJson<DateTime?>(json['outForDeliveryAt']),
      deliveredAt: serializer.fromJson<DateTime?>(json['deliveredAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      racks: serializer.fromJson<List<String>>(json['racks']),
      batchIndex: serializer.fromJson<int>(json['batchIndex']),
      newGroupKey: serializer.fromJson<String?>(json['newGroupKey']),
      readyGroupKey: serializer.fromJson<String?>(json['readyGroupKey']),
      deliveryGroupKey: serializer.fromJson<String?>(json['deliveryGroupKey']),
      deliveredGroupKey:
          serializer.fromJson<String?>(json['deliveredGroupKey']),
      deletedBatchId: serializer.fromJson<String?>(json['deletedBatchId']),
      orderIndex: serializer.fromJson<int>(json['orderIndex']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'serial': serializer.toJson<String>(serial),
      'customerId': serializer.toJson<String>(customerId),
      'customerName': serializer.toJson<String>(customerName),
      'amount': serializer.toJson<int>(amount),
      'isGift': serializer.toJson<bool>(isGift),
      'status': serializer
          .toJson<String>($OperationsTable.$converterstatus.toJson(status)),
      'previousStatus': serializer.toJson<String?>(
          $OperationsTable.$converterpreviousStatusn.toJson(previousStatus)),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'confirmedAt': serializer.toJson<DateTime?>(confirmedAt),
      'outForDeliveryAt': serializer.toJson<DateTime?>(outForDeliveryAt),
      'deliveredAt': serializer.toJson<DateTime?>(deliveredAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'racks': serializer.toJson<List<String>>(racks),
      'batchIndex': serializer.toJson<int>(batchIndex),
      'newGroupKey': serializer.toJson<String?>(newGroupKey),
      'readyGroupKey': serializer.toJson<String?>(readyGroupKey),
      'deliveryGroupKey': serializer.toJson<String?>(deliveryGroupKey),
      'deliveredGroupKey': serializer.toJson<String?>(deliveredGroupKey),
      'deletedBatchId': serializer.toJson<String?>(deletedBatchId),
      'orderIndex': serializer.toJson<int>(orderIndex),
    };
  }

  OperationRow copyWith(
          {String? id,
          String? serial,
          String? customerId,
          String? customerName,
          int? amount,
          bool? isGift,
          OperationStatus? status,
          Value<OperationStatus?> previousStatus = const Value.absent(),
          DateTime? createdAt,
          Value<DateTime?> confirmedAt = const Value.absent(),
          Value<DateTime?> outForDeliveryAt = const Value.absent(),
          Value<DateTime?> deliveredAt = const Value.absent(),
          Value<DateTime?> deletedAt = const Value.absent(),
          List<String>? racks,
          int? batchIndex,
          Value<String?> newGroupKey = const Value.absent(),
          Value<String?> readyGroupKey = const Value.absent(),
          Value<String?> deliveryGroupKey = const Value.absent(),
          Value<String?> deliveredGroupKey = const Value.absent(),
          Value<String?> deletedBatchId = const Value.absent(),
          int? orderIndex}) =>
      OperationRow(
        id: id ?? this.id,
        serial: serial ?? this.serial,
        customerId: customerId ?? this.customerId,
        customerName: customerName ?? this.customerName,
        amount: amount ?? this.amount,
        isGift: isGift ?? this.isGift,
        status: status ?? this.status,
        previousStatus:
            previousStatus.present ? previousStatus.value : this.previousStatus,
        createdAt: createdAt ?? this.createdAt,
        confirmedAt: confirmedAt.present ? confirmedAt.value : this.confirmedAt,
        outForDeliveryAt: outForDeliveryAt.present
            ? outForDeliveryAt.value
            : this.outForDeliveryAt,
        deliveredAt: deliveredAt.present ? deliveredAt.value : this.deliveredAt,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        racks: racks ?? this.racks,
        batchIndex: batchIndex ?? this.batchIndex,
        newGroupKey: newGroupKey.present ? newGroupKey.value : this.newGroupKey,
        readyGroupKey:
            readyGroupKey.present ? readyGroupKey.value : this.readyGroupKey,
        deliveryGroupKey: deliveryGroupKey.present
            ? deliveryGroupKey.value
            : this.deliveryGroupKey,
        deliveredGroupKey: deliveredGroupKey.present
            ? deliveredGroupKey.value
            : this.deliveredGroupKey,
        deletedBatchId:
            deletedBatchId.present ? deletedBatchId.value : this.deletedBatchId,
        orderIndex: orderIndex ?? this.orderIndex,
      );
  OperationRow copyWithCompanion(OperationsCompanion data) {
    return OperationRow(
      id: data.id.present ? data.id.value : this.id,
      serial: data.serial.present ? data.serial.value : this.serial,
      customerId:
          data.customerId.present ? data.customerId.value : this.customerId,
      customerName: data.customerName.present
          ? data.customerName.value
          : this.customerName,
      amount: data.amount.present ? data.amount.value : this.amount,
      isGift: data.isGift.present ? data.isGift.value : this.isGift,
      status: data.status.present ? data.status.value : this.status,
      previousStatus: data.previousStatus.present
          ? data.previousStatus.value
          : this.previousStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      confirmedAt:
          data.confirmedAt.present ? data.confirmedAt.value : this.confirmedAt,
      outForDeliveryAt: data.outForDeliveryAt.present
          ? data.outForDeliveryAt.value
          : this.outForDeliveryAt,
      deliveredAt:
          data.deliveredAt.present ? data.deliveredAt.value : this.deliveredAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      racks: data.racks.present ? data.racks.value : this.racks,
      batchIndex:
          data.batchIndex.present ? data.batchIndex.value : this.batchIndex,
      newGroupKey:
          data.newGroupKey.present ? data.newGroupKey.value : this.newGroupKey,
      readyGroupKey: data.readyGroupKey.present
          ? data.readyGroupKey.value
          : this.readyGroupKey,
      deliveryGroupKey: data.deliveryGroupKey.present
          ? data.deliveryGroupKey.value
          : this.deliveryGroupKey,
      deliveredGroupKey: data.deliveredGroupKey.present
          ? data.deliveredGroupKey.value
          : this.deliveredGroupKey,
      deletedBatchId: data.deletedBatchId.present
          ? data.deletedBatchId.value
          : this.deletedBatchId,
      orderIndex:
          data.orderIndex.present ? data.orderIndex.value : this.orderIndex,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OperationRow(')
          ..write('id: $id, ')
          ..write('serial: $serial, ')
          ..write('customerId: $customerId, ')
          ..write('customerName: $customerName, ')
          ..write('amount: $amount, ')
          ..write('isGift: $isGift, ')
          ..write('status: $status, ')
          ..write('previousStatus: $previousStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('confirmedAt: $confirmedAt, ')
          ..write('outForDeliveryAt: $outForDeliveryAt, ')
          ..write('deliveredAt: $deliveredAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('racks: $racks, ')
          ..write('batchIndex: $batchIndex, ')
          ..write('newGroupKey: $newGroupKey, ')
          ..write('readyGroupKey: $readyGroupKey, ')
          ..write('deliveryGroupKey: $deliveryGroupKey, ')
          ..write('deliveredGroupKey: $deliveredGroupKey, ')
          ..write('deletedBatchId: $deletedBatchId, ')
          ..write('orderIndex: $orderIndex')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        serial,
        customerId,
        customerName,
        amount,
        isGift,
        status,
        previousStatus,
        createdAt,
        confirmedAt,
        outForDeliveryAt,
        deliveredAt,
        deletedAt,
        racks,
        batchIndex,
        newGroupKey,
        readyGroupKey,
        deliveryGroupKey,
        deliveredGroupKey,
        deletedBatchId,
        orderIndex
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OperationRow &&
          other.id == this.id &&
          other.serial == this.serial &&
          other.customerId == this.customerId &&
          other.customerName == this.customerName &&
          other.amount == this.amount &&
          other.isGift == this.isGift &&
          other.status == this.status &&
          other.previousStatus == this.previousStatus &&
          other.createdAt == this.createdAt &&
          other.confirmedAt == this.confirmedAt &&
          other.outForDeliveryAt == this.outForDeliveryAt &&
          other.deliveredAt == this.deliveredAt &&
          other.deletedAt == this.deletedAt &&
          other.racks == this.racks &&
          other.batchIndex == this.batchIndex &&
          other.newGroupKey == this.newGroupKey &&
          other.readyGroupKey == this.readyGroupKey &&
          other.deliveryGroupKey == this.deliveryGroupKey &&
          other.deliveredGroupKey == this.deliveredGroupKey &&
          other.deletedBatchId == this.deletedBatchId &&
          other.orderIndex == this.orderIndex);
}

class OperationsCompanion extends UpdateCompanion<OperationRow> {
  final Value<String> id;
  final Value<String> serial;
  final Value<String> customerId;
  final Value<String> customerName;
  final Value<int> amount;
  final Value<bool> isGift;
  final Value<OperationStatus> status;
  final Value<OperationStatus?> previousStatus;
  final Value<DateTime> createdAt;
  final Value<DateTime?> confirmedAt;
  final Value<DateTime?> outForDeliveryAt;
  final Value<DateTime?> deliveredAt;
  final Value<DateTime?> deletedAt;
  final Value<List<String>> racks;
  final Value<int> batchIndex;
  final Value<String?> newGroupKey;
  final Value<String?> readyGroupKey;
  final Value<String?> deliveryGroupKey;
  final Value<String?> deliveredGroupKey;
  final Value<String?> deletedBatchId;
  final Value<int> orderIndex;
  final Value<int> rowid;
  const OperationsCompanion({
    this.id = const Value.absent(),
    this.serial = const Value.absent(),
    this.customerId = const Value.absent(),
    this.customerName = const Value.absent(),
    this.amount = const Value.absent(),
    this.isGift = const Value.absent(),
    this.status = const Value.absent(),
    this.previousStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.confirmedAt = const Value.absent(),
    this.outForDeliveryAt = const Value.absent(),
    this.deliveredAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.racks = const Value.absent(),
    this.batchIndex = const Value.absent(),
    this.newGroupKey = const Value.absent(),
    this.readyGroupKey = const Value.absent(),
    this.deliveryGroupKey = const Value.absent(),
    this.deliveredGroupKey = const Value.absent(),
    this.deletedBatchId = const Value.absent(),
    this.orderIndex = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OperationsCompanion.insert({
    required String id,
    required String serial,
    required String customerId,
    required String customerName,
    required int amount,
    this.isGift = const Value.absent(),
    required OperationStatus status,
    this.previousStatus = const Value.absent(),
    required DateTime createdAt,
    this.confirmedAt = const Value.absent(),
    this.outForDeliveryAt = const Value.absent(),
    this.deliveredAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.racks = const Value.absent(),
    this.batchIndex = const Value.absent(),
    this.newGroupKey = const Value.absent(),
    this.readyGroupKey = const Value.absent(),
    this.deliveryGroupKey = const Value.absent(),
    this.deliveredGroupKey = const Value.absent(),
    this.deletedBatchId = const Value.absent(),
    required int orderIndex,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        serial = Value(serial),
        customerId = Value(customerId),
        customerName = Value(customerName),
        amount = Value(amount),
        status = Value(status),
        createdAt = Value(createdAt),
        orderIndex = Value(orderIndex);
  static Insertable<OperationRow> custom({
    Expression<String>? id,
    Expression<String>? serial,
    Expression<String>? customerId,
    Expression<String>? customerName,
    Expression<int>? amount,
    Expression<bool>? isGift,
    Expression<String>? status,
    Expression<String>? previousStatus,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? confirmedAt,
    Expression<DateTime>? outForDeliveryAt,
    Expression<DateTime>? deliveredAt,
    Expression<DateTime>? deletedAt,
    Expression<String>? racks,
    Expression<int>? batchIndex,
    Expression<String>? newGroupKey,
    Expression<String>? readyGroupKey,
    Expression<String>? deliveryGroupKey,
    Expression<String>? deliveredGroupKey,
    Expression<String>? deletedBatchId,
    Expression<int>? orderIndex,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (serial != null) 'serial': serial,
      if (customerId != null) 'customer_id': customerId,
      if (customerName != null) 'customer_name': customerName,
      if (amount != null) 'amount': amount,
      if (isGift != null) 'is_gift': isGift,
      if (status != null) 'status': status,
      if (previousStatus != null) 'previous_status': previousStatus,
      if (createdAt != null) 'created_at': createdAt,
      if (confirmedAt != null) 'confirmed_at': confirmedAt,
      if (outForDeliveryAt != null) 'out_for_delivery_at': outForDeliveryAt,
      if (deliveredAt != null) 'delivered_at': deliveredAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (racks != null) 'racks': racks,
      if (batchIndex != null) 'batch_index': batchIndex,
      if (newGroupKey != null) 'new_group_key': newGroupKey,
      if (readyGroupKey != null) 'ready_group_key': readyGroupKey,
      if (deliveryGroupKey != null) 'delivery_group_key': deliveryGroupKey,
      if (deliveredGroupKey != null) 'delivered_group_key': deliveredGroupKey,
      if (deletedBatchId != null) 'deleted_batch_id': deletedBatchId,
      if (orderIndex != null) 'order_index': orderIndex,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OperationsCompanion copyWith(
      {Value<String>? id,
      Value<String>? serial,
      Value<String>? customerId,
      Value<String>? customerName,
      Value<int>? amount,
      Value<bool>? isGift,
      Value<OperationStatus>? status,
      Value<OperationStatus?>? previousStatus,
      Value<DateTime>? createdAt,
      Value<DateTime?>? confirmedAt,
      Value<DateTime?>? outForDeliveryAt,
      Value<DateTime?>? deliveredAt,
      Value<DateTime?>? deletedAt,
      Value<List<String>>? racks,
      Value<int>? batchIndex,
      Value<String?>? newGroupKey,
      Value<String?>? readyGroupKey,
      Value<String?>? deliveryGroupKey,
      Value<String?>? deliveredGroupKey,
      Value<String?>? deletedBatchId,
      Value<int>? orderIndex,
      Value<int>? rowid}) {
    return OperationsCompanion(
      id: id ?? this.id,
      serial: serial ?? this.serial,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      amount: amount ?? this.amount,
      isGift: isGift ?? this.isGift,
      status: status ?? this.status,
      previousStatus: previousStatus ?? this.previousStatus,
      createdAt: createdAt ?? this.createdAt,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      outForDeliveryAt: outForDeliveryAt ?? this.outForDeliveryAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      deletedAt: deletedAt ?? this.deletedAt,
      racks: racks ?? this.racks,
      batchIndex: batchIndex ?? this.batchIndex,
      newGroupKey: newGroupKey ?? this.newGroupKey,
      readyGroupKey: readyGroupKey ?? this.readyGroupKey,
      deliveryGroupKey: deliveryGroupKey ?? this.deliveryGroupKey,
      deliveredGroupKey: deliveredGroupKey ?? this.deliveredGroupKey,
      deletedBatchId: deletedBatchId ?? this.deletedBatchId,
      orderIndex: orderIndex ?? this.orderIndex,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (serial.present) {
      map['serial'] = Variable<String>(serial.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<String>(customerId.value);
    }
    if (customerName.present) {
      map['customer_name'] = Variable<String>(customerName.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (isGift.present) {
      map['is_gift'] = Variable<bool>(isGift.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
          $OperationsTable.$converterstatus.toSql(status.value));
    }
    if (previousStatus.present) {
      map['previous_status'] = Variable<String>($OperationsTable
          .$converterpreviousStatusn
          .toSql(previousStatus.value));
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (confirmedAt.present) {
      map['confirmed_at'] = Variable<DateTime>(confirmedAt.value);
    }
    if (outForDeliveryAt.present) {
      map['out_for_delivery_at'] = Variable<DateTime>(outForDeliveryAt.value);
    }
    if (deliveredAt.present) {
      map['delivered_at'] = Variable<DateTime>(deliveredAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (racks.present) {
      map['racks'] =
          Variable<String>($OperationsTable.$converterracks.toSql(racks.value));
    }
    if (batchIndex.present) {
      map['batch_index'] = Variable<int>(batchIndex.value);
    }
    if (newGroupKey.present) {
      map['new_group_key'] = Variable<String>(newGroupKey.value);
    }
    if (readyGroupKey.present) {
      map['ready_group_key'] = Variable<String>(readyGroupKey.value);
    }
    if (deliveryGroupKey.present) {
      map['delivery_group_key'] = Variable<String>(deliveryGroupKey.value);
    }
    if (deliveredGroupKey.present) {
      map['delivered_group_key'] = Variable<String>(deliveredGroupKey.value);
    }
    if (deletedBatchId.present) {
      map['deleted_batch_id'] = Variable<String>(deletedBatchId.value);
    }
    if (orderIndex.present) {
      map['order_index'] = Variable<int>(orderIndex.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OperationsCompanion(')
          ..write('id: $id, ')
          ..write('serial: $serial, ')
          ..write('customerId: $customerId, ')
          ..write('customerName: $customerName, ')
          ..write('amount: $amount, ')
          ..write('isGift: $isGift, ')
          ..write('status: $status, ')
          ..write('previousStatus: $previousStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('confirmedAt: $confirmedAt, ')
          ..write('outForDeliveryAt: $outForDeliveryAt, ')
          ..write('deliveredAt: $deliveredAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('racks: $racks, ')
          ..write('batchIndex: $batchIndex, ')
          ..write('newGroupKey: $newGroupKey, ')
          ..write('readyGroupKey: $readyGroupKey, ')
          ..write('deliveryGroupKey: $deliveryGroupKey, ')
          ..write('deliveredGroupKey: $deliveredGroupKey, ')
          ..write('deletedBatchId: $deletedBatchId, ')
          ..write('orderIndex: $orderIndex, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CardGroupsTable extends CardGroups
    with TableInfo<$CardGroupsTable, CardGroupRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CardGroupsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _groupKeyMeta =
      const VerificationMeta('groupKey');
  @override
  late final GeneratedColumn<String> groupKey = GeneratedColumn<String>(
      'group_key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _startedAtMeta =
      const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
      'started_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [groupKey, startedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'card_groups';
  @override
  VerificationContext validateIntegrity(Insertable<CardGroupRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('group_key')) {
      context.handle(_groupKeyMeta,
          groupKey.isAcceptableOrUnknown(data['group_key']!, _groupKeyMeta));
    } else if (isInserting) {
      context.missing(_groupKeyMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(_startedAtMeta,
          startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta));
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {groupKey};
  @override
  CardGroupRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CardGroupRow(
      groupKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}group_key'])!,
      startedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}started_at'])!,
    );
  }

  @override
  $CardGroupsTable createAlias(String alias) {
    return $CardGroupsTable(attachedDatabase, alias);
  }
}

class CardGroupRow extends DataClass implements Insertable<CardGroupRow> {
  final String groupKey;
  final DateTime startedAt;
  const CardGroupRow({required this.groupKey, required this.startedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['group_key'] = Variable<String>(groupKey);
    map['started_at'] = Variable<DateTime>(startedAt);
    return map;
  }

  CardGroupsCompanion toCompanion(bool nullToAbsent) {
    return CardGroupsCompanion(
      groupKey: Value(groupKey),
      startedAt: Value(startedAt),
    );
  }

  factory CardGroupRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CardGroupRow(
      groupKey: serializer.fromJson<String>(json['groupKey']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'groupKey': serializer.toJson<String>(groupKey),
      'startedAt': serializer.toJson<DateTime>(startedAt),
    };
  }

  CardGroupRow copyWith({String? groupKey, DateTime? startedAt}) =>
      CardGroupRow(
        groupKey: groupKey ?? this.groupKey,
        startedAt: startedAt ?? this.startedAt,
      );
  CardGroupRow copyWithCompanion(CardGroupsCompanion data) {
    return CardGroupRow(
      groupKey: data.groupKey.present ? data.groupKey.value : this.groupKey,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CardGroupRow(')
          ..write('groupKey: $groupKey, ')
          ..write('startedAt: $startedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(groupKey, startedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CardGroupRow &&
          other.groupKey == this.groupKey &&
          other.startedAt == this.startedAt);
}

class CardGroupsCompanion extends UpdateCompanion<CardGroupRow> {
  final Value<String> groupKey;
  final Value<DateTime> startedAt;
  final Value<int> rowid;
  const CardGroupsCompanion({
    this.groupKey = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CardGroupsCompanion.insert({
    required String groupKey,
    required DateTime startedAt,
    this.rowid = const Value.absent(),
  })  : groupKey = Value(groupKey),
        startedAt = Value(startedAt);
  static Insertable<CardGroupRow> custom({
    Expression<String>? groupKey,
    Expression<DateTime>? startedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (groupKey != null) 'group_key': groupKey,
      if (startedAt != null) 'started_at': startedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CardGroupsCompanion copyWith(
      {Value<String>? groupKey,
      Value<DateTime>? startedAt,
      Value<int>? rowid}) {
    return CardGroupsCompanion(
      groupKey: groupKey ?? this.groupKey,
      startedAt: startedAt ?? this.startedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (groupKey.present) {
      map['group_key'] = Variable<String>(groupKey.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CardGroupsCompanion(')
          ..write('groupKey: $groupKey, ')
          ..write('startedAt: $startedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SortBatchesTable extends SortBatches
    with TableInfo<$SortBatchesTable, SortBatchRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SortBatchesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _shelvesCountMeta =
      const VerificationMeta('shelvesCount');
  @override
  late final GeneratedColumn<int> shelvesCount = GeneratedColumn<int>(
      'shelves_count', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [id, name, shelvesCount, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sort_batches';
  @override
  VerificationContext validateIntegrity(Insertable<SortBatchRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('shelves_count')) {
      context.handle(
          _shelvesCountMeta,
          shelvesCount.isAcceptableOrUnknown(
              data['shelves_count']!, _shelvesCountMeta));
    } else if (isInserting) {
      context.missing(_shelvesCountMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SortBatchRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SortBatchRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      shelvesCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}shelves_count'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $SortBatchesTable createAlias(String alias) {
    return $SortBatchesTable(attachedDatabase, alias);
  }
}

class SortBatchRow extends DataClass implements Insertable<SortBatchRow> {
  final int id;
  final String name;
  final int shelvesCount;
  final DateTime createdAt;
  const SortBatchRow(
      {required this.id,
      required this.name,
      required this.shelvesCount,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['shelves_count'] = Variable<int>(shelvesCount);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SortBatchesCompanion toCompanion(bool nullToAbsent) {
    return SortBatchesCompanion(
      id: Value(id),
      name: Value(name),
      shelvesCount: Value(shelvesCount),
      createdAt: Value(createdAt),
    );
  }

  factory SortBatchRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SortBatchRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      shelvesCount: serializer.fromJson<int>(json['shelvesCount']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'shelvesCount': serializer.toJson<int>(shelvesCount),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SortBatchRow copyWith(
          {int? id, String? name, int? shelvesCount, DateTime? createdAt}) =>
      SortBatchRow(
        id: id ?? this.id,
        name: name ?? this.name,
        shelvesCount: shelvesCount ?? this.shelvesCount,
        createdAt: createdAt ?? this.createdAt,
      );
  SortBatchRow copyWithCompanion(SortBatchesCompanion data) {
    return SortBatchRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      shelvesCount: data.shelvesCount.present
          ? data.shelvesCount.value
          : this.shelvesCount,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SortBatchRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('shelvesCount: $shelvesCount, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, shelvesCount, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SortBatchRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.shelvesCount == this.shelvesCount &&
          other.createdAt == this.createdAt);
}

class SortBatchesCompanion extends UpdateCompanion<SortBatchRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<int> shelvesCount;
  final Value<DateTime> createdAt;
  const SortBatchesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.shelvesCount = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  SortBatchesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required int shelvesCount,
    required DateTime createdAt,
  })  : name = Value(name),
        shelvesCount = Value(shelvesCount),
        createdAt = Value(createdAt);
  static Insertable<SortBatchRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? shelvesCount,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (shelvesCount != null) 'shelves_count': shelvesCount,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  SortBatchesCompanion copyWith(
      {Value<int>? id,
      Value<String>? name,
      Value<int>? shelvesCount,
      Value<DateTime>? createdAt}) {
    return SortBatchesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      shelvesCount: shelvesCount ?? this.shelvesCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (shelvesCount.present) {
      map['shelves_count'] = Variable<int>(shelvesCount.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SortBatchesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('shelvesCount: $shelvesCount, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $RetiredSerialsTable extends RetiredSerials
    with TableInfo<$RetiredSerialsTable, RetiredSerialRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RetiredSerialsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _serialMeta = const VerificationMeta('serial');
  @override
  late final GeneratedColumn<String> serial = GeneratedColumn<String>(
      'serial', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [serial];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'retired_serials';
  @override
  VerificationContext validateIntegrity(Insertable<RetiredSerialRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('serial')) {
      context.handle(_serialMeta,
          serial.isAcceptableOrUnknown(data['serial']!, _serialMeta));
    } else if (isInserting) {
      context.missing(_serialMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {serial};
  @override
  RetiredSerialRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RetiredSerialRow(
      serial: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}serial'])!,
    );
  }

  @override
  $RetiredSerialsTable createAlias(String alias) {
    return $RetiredSerialsTable(attachedDatabase, alias);
  }
}

class RetiredSerialRow extends DataClass
    implements Insertable<RetiredSerialRow> {
  final String serial;
  const RetiredSerialRow({required this.serial});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['serial'] = Variable<String>(serial);
    return map;
  }

  RetiredSerialsCompanion toCompanion(bool nullToAbsent) {
    return RetiredSerialsCompanion(
      serial: Value(serial),
    );
  }

  factory RetiredSerialRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RetiredSerialRow(
      serial: serializer.fromJson<String>(json['serial']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'serial': serializer.toJson<String>(serial),
    };
  }

  RetiredSerialRow copyWith({String? serial}) => RetiredSerialRow(
        serial: serial ?? this.serial,
      );
  RetiredSerialRow copyWithCompanion(RetiredSerialsCompanion data) {
    return RetiredSerialRow(
      serial: data.serial.present ? data.serial.value : this.serial,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RetiredSerialRow(')
          ..write('serial: $serial')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => serial.hashCode;
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RetiredSerialRow && other.serial == this.serial);
}

class RetiredSerialsCompanion extends UpdateCompanion<RetiredSerialRow> {
  final Value<String> serial;
  final Value<int> rowid;
  const RetiredSerialsCompanion({
    this.serial = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RetiredSerialsCompanion.insert({
    required String serial,
    this.rowid = const Value.absent(),
  }) : serial = Value(serial);
  static Insertable<RetiredSerialRow> custom({
    Expression<String>? serial,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (serial != null) 'serial': serial,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RetiredSerialsCompanion copyWith({Value<String>? serial, Value<int>? rowid}) {
    return RetiredSerialsCompanion(
      serial: serial ?? this.serial,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (serial.present) {
      map['serial'] = Variable<String>(serial.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RetiredSerialsCompanion(')
          ..write('serial: $serial, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
      'value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [name, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(Insertable<SettingRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
          _valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {name};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      value: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String name;
  final String value;
  const SettingRow({required this.name, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['name'] = Variable<String>(name);
    map['value'] = Variable<String>(value);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      name: Value(name),
      value: Value(value),
    );
  }

  factory SettingRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      name: serializer.fromJson<String>(json['name']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'name': serializer.toJson<String>(name),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingRow copyWith({String? name, String? value}) => SettingRow(
        name: name ?? this.name,
        value: value ?? this.value,
      );
  SettingRow copyWithCompanion(AppSettingsCompanion data) {
    return SettingRow(
      name: data.name.present ? data.name.value : this.name,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('name: $name, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(name, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow &&
          other.name == this.name &&
          other.value == this.value);
}

class AppSettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> name;
  final Value<String> value;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.name = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String name,
    required String value,
    this.rowid = const Value.absent(),
  })  : name = Value(name),
        value = Value(value);
  static Insertable<SettingRow> custom({
    Expression<String>? name,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (name != null) 'name': name,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith(
      {Value<String>? name, Value<String>? value, Value<int>? rowid}) {
    return AppSettingsCompanion(
      name: name ?? this.name,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('name: $name, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CustomersTable customers = $CustomersTable(this);
  late final $OperationsTable operations = $OperationsTable(this);
  late final $CardGroupsTable cardGroups = $CardGroupsTable(this);
  late final $SortBatchesTable sortBatches = $SortBatchesTable(this);
  late final $RetiredSerialsTable retiredSerials = $RetiredSerialsTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final Index operationsCustomer = Index('operations_customer',
      'CREATE INDEX operations_customer ON operations (customer_id)');
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        customers,
        operations,
        cardGroups,
        sortBatches,
        retiredSerials,
        appSettings,
        operationsCustomer
      ];
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$CustomersTableCreateCompanionBuilder = CustomersCompanion Function({
  required String id,
  required String primaryName,
  Value<List<String>> aliases,
  Value<String?> primaryPhone,
  Value<List<String>> secondaryPhones,
  Value<String?> address,
  Value<String?> notes,
  Value<int> totalOps,
  Value<int> totalAmount,
  Value<int> pendingOps,
  Value<int> pendingAmount,
  Value<bool> isVip,
  Value<List<int>> shelfNumbers,
  Value<bool> isPinned,
  Value<int?> assignedBatch,
  Value<DateTime?> lastUsedAt,
  Value<bool> isDeleted,
  required int orderIndex,
  Value<int> rowid,
});
typedef $$CustomersTableUpdateCompanionBuilder = CustomersCompanion Function({
  Value<String> id,
  Value<String> primaryName,
  Value<List<String>> aliases,
  Value<String?> primaryPhone,
  Value<List<String>> secondaryPhones,
  Value<String?> address,
  Value<String?> notes,
  Value<int> totalOps,
  Value<int> totalAmount,
  Value<int> pendingOps,
  Value<int> pendingAmount,
  Value<bool> isVip,
  Value<List<int>> shelfNumbers,
  Value<bool> isPinned,
  Value<int?> assignedBatch,
  Value<DateTime?> lastUsedAt,
  Value<bool> isDeleted,
  Value<int> orderIndex,
  Value<int> rowid,
});

class $$CustomersTableFilterComposer
    extends Composer<_$AppDatabase, $CustomersTable> {
  $$CustomersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get primaryName => $composableBuilder(
      column: $table.primaryName, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
      get aliases => $composableBuilder(
          column: $table.aliases,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get primaryPhone => $composableBuilder(
      column: $table.primaryPhone, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
      get secondaryPhones => $composableBuilder(
          column: $table.secondaryPhones,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get address => $composableBuilder(
      column: $table.address, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalOps => $composableBuilder(
      column: $table.totalOps, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalAmount => $composableBuilder(
      column: $table.totalAmount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pendingOps => $composableBuilder(
      column: $table.pendingOps, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pendingAmount => $composableBuilder(
      column: $table.pendingAmount, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isVip => $composableBuilder(
      column: $table.isVip, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<List<int>, List<int>, String>
      get shelfNumbers => $composableBuilder(
          column: $table.shelfNumbers,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<bool> get isPinned => $composableBuilder(
      column: $table.isPinned, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get assignedBatch => $composableBuilder(
      column: $table.assignedBatch, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastUsedAt => $composableBuilder(
      column: $table.lastUsedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDeleted => $composableBuilder(
      column: $table.isDeleted, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get orderIndex => $composableBuilder(
      column: $table.orderIndex, builder: (column) => ColumnFilters(column));
}

class $$CustomersTableOrderingComposer
    extends Composer<_$AppDatabase, $CustomersTable> {
  $$CustomersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get primaryName => $composableBuilder(
      column: $table.primaryName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get aliases => $composableBuilder(
      column: $table.aliases, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get primaryPhone => $composableBuilder(
      column: $table.primaryPhone,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get secondaryPhones => $composableBuilder(
      column: $table.secondaryPhones,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get address => $composableBuilder(
      column: $table.address, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalOps => $composableBuilder(
      column: $table.totalOps, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalAmount => $composableBuilder(
      column: $table.totalAmount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pendingOps => $composableBuilder(
      column: $table.pendingOps, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pendingAmount => $composableBuilder(
      column: $table.pendingAmount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isVip => $composableBuilder(
      column: $table.isVip, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get shelfNumbers => $composableBuilder(
      column: $table.shelfNumbers,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isPinned => $composableBuilder(
      column: $table.isPinned, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get assignedBatch => $composableBuilder(
      column: $table.assignedBatch,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastUsedAt => $composableBuilder(
      column: $table.lastUsedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
      column: $table.isDeleted, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get orderIndex => $composableBuilder(
      column: $table.orderIndex, builder: (column) => ColumnOrderings(column));
}

class $$CustomersTableAnnotationComposer
    extends Composer<_$AppDatabase, $CustomersTable> {
  $$CustomersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get primaryName => $composableBuilder(
      column: $table.primaryName, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get aliases =>
      $composableBuilder(column: $table.aliases, builder: (column) => column);

  GeneratedColumn<String> get primaryPhone => $composableBuilder(
      column: $table.primaryPhone, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get secondaryPhones =>
      $composableBuilder(
          column: $table.secondaryPhones, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<int> get totalOps =>
      $composableBuilder(column: $table.totalOps, builder: (column) => column);

  GeneratedColumn<int> get totalAmount => $composableBuilder(
      column: $table.totalAmount, builder: (column) => column);

  GeneratedColumn<int> get pendingOps => $composableBuilder(
      column: $table.pendingOps, builder: (column) => column);

  GeneratedColumn<int> get pendingAmount => $composableBuilder(
      column: $table.pendingAmount, builder: (column) => column);

  GeneratedColumn<bool> get isVip =>
      $composableBuilder(column: $table.isVip, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<int>, String> get shelfNumbers =>
      $composableBuilder(
          column: $table.shelfNumbers, builder: (column) => column);

  GeneratedColumn<bool> get isPinned =>
      $composableBuilder(column: $table.isPinned, builder: (column) => column);

  GeneratedColumn<int> get assignedBatch => $composableBuilder(
      column: $table.assignedBatch, builder: (column) => column);

  GeneratedColumn<DateTime> get lastUsedAt => $composableBuilder(
      column: $table.lastUsedAt, builder: (column) => column);

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  GeneratedColumn<int> get orderIndex => $composableBuilder(
      column: $table.orderIndex, builder: (column) => column);
}

class $$CustomersTableTableManager extends RootTableManager<
    _$AppDatabase,
    $CustomersTable,
    CustomerRow,
    $$CustomersTableFilterComposer,
    $$CustomersTableOrderingComposer,
    $$CustomersTableAnnotationComposer,
    $$CustomersTableCreateCompanionBuilder,
    $$CustomersTableUpdateCompanionBuilder,
    (CustomerRow, BaseReferences<_$AppDatabase, $CustomersTable, CustomerRow>),
    CustomerRow,
    PrefetchHooks Function()> {
  $$CustomersTableTableManager(_$AppDatabase db, $CustomersTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> primaryName = const Value.absent(),
            Value<List<String>> aliases = const Value.absent(),
            Value<String?> primaryPhone = const Value.absent(),
            Value<List<String>> secondaryPhones = const Value.absent(),
            Value<String?> address = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<int> totalOps = const Value.absent(),
            Value<int> totalAmount = const Value.absent(),
            Value<int> pendingOps = const Value.absent(),
            Value<int> pendingAmount = const Value.absent(),
            Value<bool> isVip = const Value.absent(),
            Value<List<int>> shelfNumbers = const Value.absent(),
            Value<bool> isPinned = const Value.absent(),
            Value<int?> assignedBatch = const Value.absent(),
            Value<DateTime?> lastUsedAt = const Value.absent(),
            Value<bool> isDeleted = const Value.absent(),
            Value<int> orderIndex = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CustomersCompanion(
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
            isDeleted: isDeleted,
            orderIndex: orderIndex,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String primaryName,
            Value<List<String>> aliases = const Value.absent(),
            Value<String?> primaryPhone = const Value.absent(),
            Value<List<String>> secondaryPhones = const Value.absent(),
            Value<String?> address = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<int> totalOps = const Value.absent(),
            Value<int> totalAmount = const Value.absent(),
            Value<int> pendingOps = const Value.absent(),
            Value<int> pendingAmount = const Value.absent(),
            Value<bool> isVip = const Value.absent(),
            Value<List<int>> shelfNumbers = const Value.absent(),
            Value<bool> isPinned = const Value.absent(),
            Value<int?> assignedBatch = const Value.absent(),
            Value<DateTime?> lastUsedAt = const Value.absent(),
            Value<bool> isDeleted = const Value.absent(),
            required int orderIndex,
            Value<int> rowid = const Value.absent(),
          }) =>
              CustomersCompanion.insert(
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
            isDeleted: isDeleted,
            orderIndex: orderIndex,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$CustomersTable, CustomerRow>(table),
                    BaseReferences<_$AppDatabase, $CustomersTable, CustomerRow>(
                        db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$CustomersTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $CustomersTable,
    CustomerRow,
    $$CustomersTableFilterComposer,
    $$CustomersTableOrderingComposer,
    $$CustomersTableAnnotationComposer,
    $$CustomersTableCreateCompanionBuilder,
    $$CustomersTableUpdateCompanionBuilder,
    (CustomerRow, BaseReferences<_$AppDatabase, $CustomersTable, CustomerRow>),
    CustomerRow,
    PrefetchHooks Function()>;
typedef $$OperationsTableCreateCompanionBuilder = OperationsCompanion Function({
  required String id,
  required String serial,
  required String customerId,
  required String customerName,
  required int amount,
  Value<bool> isGift,
  required OperationStatus status,
  Value<OperationStatus?> previousStatus,
  required DateTime createdAt,
  Value<DateTime?> confirmedAt,
  Value<DateTime?> outForDeliveryAt,
  Value<DateTime?> deliveredAt,
  Value<DateTime?> deletedAt,
  Value<List<String>> racks,
  Value<int> batchIndex,
  Value<String?> newGroupKey,
  Value<String?> readyGroupKey,
  Value<String?> deliveryGroupKey,
  Value<String?> deliveredGroupKey,
  Value<String?> deletedBatchId,
  required int orderIndex,
  Value<int> rowid,
});
typedef $$OperationsTableUpdateCompanionBuilder = OperationsCompanion Function({
  Value<String> id,
  Value<String> serial,
  Value<String> customerId,
  Value<String> customerName,
  Value<int> amount,
  Value<bool> isGift,
  Value<OperationStatus> status,
  Value<OperationStatus?> previousStatus,
  Value<DateTime> createdAt,
  Value<DateTime?> confirmedAt,
  Value<DateTime?> outForDeliveryAt,
  Value<DateTime?> deliveredAt,
  Value<DateTime?> deletedAt,
  Value<List<String>> racks,
  Value<int> batchIndex,
  Value<String?> newGroupKey,
  Value<String?> readyGroupKey,
  Value<String?> deliveryGroupKey,
  Value<String?> deliveredGroupKey,
  Value<String?> deletedBatchId,
  Value<int> orderIndex,
  Value<int> rowid,
});

class $$OperationsTableFilterComposer
    extends Composer<_$AppDatabase, $OperationsTable> {
  $$OperationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get serial => $composableBuilder(
      column: $table.serial, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get customerId => $composableBuilder(
      column: $table.customerId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get customerName => $composableBuilder(
      column: $table.customerName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amount => $composableBuilder(
      column: $table.amount, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isGift => $composableBuilder(
      column: $table.isGift, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<OperationStatus, OperationStatus, String>
      get status => $composableBuilder(
          column: $table.status,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<OperationStatus?, OperationStatus, String>
      get previousStatus => $composableBuilder(
          column: $table.previousStatus,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get confirmedAt => $composableBuilder(
      column: $table.confirmedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get outForDeliveryAt => $composableBuilder(
      column: $table.outForDeliveryAt,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deliveredAt => $composableBuilder(
      column: $table.deliveredAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
      get racks => $composableBuilder(
          column: $table.racks,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get batchIndex => $composableBuilder(
      column: $table.batchIndex, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get newGroupKey => $composableBuilder(
      column: $table.newGroupKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get readyGroupKey => $composableBuilder(
      column: $table.readyGroupKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deliveryGroupKey => $composableBuilder(
      column: $table.deliveryGroupKey,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deliveredGroupKey => $composableBuilder(
      column: $table.deliveredGroupKey,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deletedBatchId => $composableBuilder(
      column: $table.deletedBatchId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get orderIndex => $composableBuilder(
      column: $table.orderIndex, builder: (column) => ColumnFilters(column));
}

class $$OperationsTableOrderingComposer
    extends Composer<_$AppDatabase, $OperationsTable> {
  $$OperationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get serial => $composableBuilder(
      column: $table.serial, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get customerId => $composableBuilder(
      column: $table.customerId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get customerName => $composableBuilder(
      column: $table.customerName,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amount => $composableBuilder(
      column: $table.amount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isGift => $composableBuilder(
      column: $table.isGift, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get previousStatus => $composableBuilder(
      column: $table.previousStatus,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get confirmedAt => $composableBuilder(
      column: $table.confirmedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get outForDeliveryAt => $composableBuilder(
      column: $table.outForDeliveryAt,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deliveredAt => $composableBuilder(
      column: $table.deliveredAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get racks => $composableBuilder(
      column: $table.racks, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get batchIndex => $composableBuilder(
      column: $table.batchIndex, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get newGroupKey => $composableBuilder(
      column: $table.newGroupKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get readyGroupKey => $composableBuilder(
      column: $table.readyGroupKey,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deliveryGroupKey => $composableBuilder(
      column: $table.deliveryGroupKey,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deliveredGroupKey => $composableBuilder(
      column: $table.deliveredGroupKey,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deletedBatchId => $composableBuilder(
      column: $table.deletedBatchId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get orderIndex => $composableBuilder(
      column: $table.orderIndex, builder: (column) => ColumnOrderings(column));
}

class $$OperationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $OperationsTable> {
  $$OperationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get serial =>
      $composableBuilder(column: $table.serial, builder: (column) => column);

  GeneratedColumn<String> get customerId => $composableBuilder(
      column: $table.customerId, builder: (column) => column);

  GeneratedColumn<String> get customerName => $composableBuilder(
      column: $table.customerName, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<bool> get isGift =>
      $composableBuilder(column: $table.isGift, builder: (column) => column);

  GeneratedColumnWithTypeConverter<OperationStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumnWithTypeConverter<OperationStatus?, String>
      get previousStatus => $composableBuilder(
          column: $table.previousStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get confirmedAt => $composableBuilder(
      column: $table.confirmedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get outForDeliveryAt => $composableBuilder(
      column: $table.outForDeliveryAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deliveredAt => $composableBuilder(
      column: $table.deliveredAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get racks =>
      $composableBuilder(column: $table.racks, builder: (column) => column);

  GeneratedColumn<int> get batchIndex => $composableBuilder(
      column: $table.batchIndex, builder: (column) => column);

  GeneratedColumn<String> get newGroupKey => $composableBuilder(
      column: $table.newGroupKey, builder: (column) => column);

  GeneratedColumn<String> get readyGroupKey => $composableBuilder(
      column: $table.readyGroupKey, builder: (column) => column);

  GeneratedColumn<String> get deliveryGroupKey => $composableBuilder(
      column: $table.deliveryGroupKey, builder: (column) => column);

  GeneratedColumn<String> get deliveredGroupKey => $composableBuilder(
      column: $table.deliveredGroupKey, builder: (column) => column);

  GeneratedColumn<String> get deletedBatchId => $composableBuilder(
      column: $table.deletedBatchId, builder: (column) => column);

  GeneratedColumn<int> get orderIndex => $composableBuilder(
      column: $table.orderIndex, builder: (column) => column);
}

class $$OperationsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $OperationsTable,
    OperationRow,
    $$OperationsTableFilterComposer,
    $$OperationsTableOrderingComposer,
    $$OperationsTableAnnotationComposer,
    $$OperationsTableCreateCompanionBuilder,
    $$OperationsTableUpdateCompanionBuilder,
    (
      OperationRow,
      BaseReferences<_$AppDatabase, $OperationsTable, OperationRow>
    ),
    OperationRow,
    PrefetchHooks Function()> {
  $$OperationsTableTableManager(_$AppDatabase db, $OperationsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OperationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OperationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OperationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> serial = const Value.absent(),
            Value<String> customerId = const Value.absent(),
            Value<String> customerName = const Value.absent(),
            Value<int> amount = const Value.absent(),
            Value<bool> isGift = const Value.absent(),
            Value<OperationStatus> status = const Value.absent(),
            Value<OperationStatus?> previousStatus = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime?> confirmedAt = const Value.absent(),
            Value<DateTime?> outForDeliveryAt = const Value.absent(),
            Value<DateTime?> deliveredAt = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<List<String>> racks = const Value.absent(),
            Value<int> batchIndex = const Value.absent(),
            Value<String?> newGroupKey = const Value.absent(),
            Value<String?> readyGroupKey = const Value.absent(),
            Value<String?> deliveryGroupKey = const Value.absent(),
            Value<String?> deliveredGroupKey = const Value.absent(),
            Value<String?> deletedBatchId = const Value.absent(),
            Value<int> orderIndex = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              OperationsCompanion(
            id: id,
            serial: serial,
            customerId: customerId,
            customerName: customerName,
            amount: amount,
            isGift: isGift,
            status: status,
            previousStatus: previousStatus,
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
            orderIndex: orderIndex,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String serial,
            required String customerId,
            required String customerName,
            required int amount,
            Value<bool> isGift = const Value.absent(),
            required OperationStatus status,
            Value<OperationStatus?> previousStatus = const Value.absent(),
            required DateTime createdAt,
            Value<DateTime?> confirmedAt = const Value.absent(),
            Value<DateTime?> outForDeliveryAt = const Value.absent(),
            Value<DateTime?> deliveredAt = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<List<String>> racks = const Value.absent(),
            Value<int> batchIndex = const Value.absent(),
            Value<String?> newGroupKey = const Value.absent(),
            Value<String?> readyGroupKey = const Value.absent(),
            Value<String?> deliveryGroupKey = const Value.absent(),
            Value<String?> deliveredGroupKey = const Value.absent(),
            Value<String?> deletedBatchId = const Value.absent(),
            required int orderIndex,
            Value<int> rowid = const Value.absent(),
          }) =>
              OperationsCompanion.insert(
            id: id,
            serial: serial,
            customerId: customerId,
            customerName: customerName,
            amount: amount,
            isGift: isGift,
            status: status,
            previousStatus: previousStatus,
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
            orderIndex: orderIndex,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$OperationsTable, OperationRow>(table),
                    BaseReferences<_$AppDatabase, $OperationsTable,
                        OperationRow>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$OperationsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $OperationsTable,
    OperationRow,
    $$OperationsTableFilterComposer,
    $$OperationsTableOrderingComposer,
    $$OperationsTableAnnotationComposer,
    $$OperationsTableCreateCompanionBuilder,
    $$OperationsTableUpdateCompanionBuilder,
    (
      OperationRow,
      BaseReferences<_$AppDatabase, $OperationsTable, OperationRow>
    ),
    OperationRow,
    PrefetchHooks Function()>;
typedef $$CardGroupsTableCreateCompanionBuilder = CardGroupsCompanion Function({
  required String groupKey,
  required DateTime startedAt,
  Value<int> rowid,
});
typedef $$CardGroupsTableUpdateCompanionBuilder = CardGroupsCompanion Function({
  Value<String> groupKey,
  Value<DateTime> startedAt,
  Value<int> rowid,
});

class $$CardGroupsTableFilterComposer
    extends Composer<_$AppDatabase, $CardGroupsTable> {
  $$CardGroupsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get groupKey => $composableBuilder(
      column: $table.groupKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
      column: $table.startedAt, builder: (column) => ColumnFilters(column));
}

class $$CardGroupsTableOrderingComposer
    extends Composer<_$AppDatabase, $CardGroupsTable> {
  $$CardGroupsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get groupKey => $composableBuilder(
      column: $table.groupKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
      column: $table.startedAt, builder: (column) => ColumnOrderings(column));
}

class $$CardGroupsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CardGroupsTable> {
  $$CardGroupsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get groupKey =>
      $composableBuilder(column: $table.groupKey, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);
}

class $$CardGroupsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $CardGroupsTable,
    CardGroupRow,
    $$CardGroupsTableFilterComposer,
    $$CardGroupsTableOrderingComposer,
    $$CardGroupsTableAnnotationComposer,
    $$CardGroupsTableCreateCompanionBuilder,
    $$CardGroupsTableUpdateCompanionBuilder,
    (
      CardGroupRow,
      BaseReferences<_$AppDatabase, $CardGroupsTable, CardGroupRow>
    ),
    CardGroupRow,
    PrefetchHooks Function()> {
  $$CardGroupsTableTableManager(_$AppDatabase db, $CardGroupsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CardGroupsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CardGroupsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CardGroupsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> groupKey = const Value.absent(),
            Value<DateTime> startedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CardGroupsCompanion(
            groupKey: groupKey,
            startedAt: startedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String groupKey,
            required DateTime startedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              CardGroupsCompanion.insert(
            groupKey: groupKey,
            startedAt: startedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$CardGroupsTable, CardGroupRow>(table),
                    BaseReferences<_$AppDatabase, $CardGroupsTable,
                        CardGroupRow>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$CardGroupsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $CardGroupsTable,
    CardGroupRow,
    $$CardGroupsTableFilterComposer,
    $$CardGroupsTableOrderingComposer,
    $$CardGroupsTableAnnotationComposer,
    $$CardGroupsTableCreateCompanionBuilder,
    $$CardGroupsTableUpdateCompanionBuilder,
    (
      CardGroupRow,
      BaseReferences<_$AppDatabase, $CardGroupsTable, CardGroupRow>
    ),
    CardGroupRow,
    PrefetchHooks Function()>;
typedef $$SortBatchesTableCreateCompanionBuilder = SortBatchesCompanion
    Function({
  Value<int> id,
  required String name,
  required int shelvesCount,
  required DateTime createdAt,
});
typedef $$SortBatchesTableUpdateCompanionBuilder = SortBatchesCompanion
    Function({
  Value<int> id,
  Value<String> name,
  Value<int> shelvesCount,
  Value<DateTime> createdAt,
});

class $$SortBatchesTableFilterComposer
    extends Composer<_$AppDatabase, $SortBatchesTable> {
  $$SortBatchesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get shelvesCount => $composableBuilder(
      column: $table.shelvesCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$SortBatchesTableOrderingComposer
    extends Composer<_$AppDatabase, $SortBatchesTable> {
  $$SortBatchesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get shelvesCount => $composableBuilder(
      column: $table.shelvesCount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$SortBatchesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SortBatchesTable> {
  $$SortBatchesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get shelvesCount => $composableBuilder(
      column: $table.shelvesCount, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$SortBatchesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SortBatchesTable,
    SortBatchRow,
    $$SortBatchesTableFilterComposer,
    $$SortBatchesTableOrderingComposer,
    $$SortBatchesTableAnnotationComposer,
    $$SortBatchesTableCreateCompanionBuilder,
    $$SortBatchesTableUpdateCompanionBuilder,
    (
      SortBatchRow,
      BaseReferences<_$AppDatabase, $SortBatchesTable, SortBatchRow>
    ),
    SortBatchRow,
    PrefetchHooks Function()> {
  $$SortBatchesTableTableManager(_$AppDatabase db, $SortBatchesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SortBatchesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SortBatchesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SortBatchesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> shelvesCount = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              SortBatchesCompanion(
            id: id,
            name: name,
            shelvesCount: shelvesCount,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
            required int shelvesCount,
            required DateTime createdAt,
          }) =>
              SortBatchesCompanion.insert(
            id: id,
            name: name,
            shelvesCount: shelvesCount,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$SortBatchesTable, SortBatchRow>(table),
                    BaseReferences<_$AppDatabase, $SortBatchesTable,
                        SortBatchRow>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SortBatchesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SortBatchesTable,
    SortBatchRow,
    $$SortBatchesTableFilterComposer,
    $$SortBatchesTableOrderingComposer,
    $$SortBatchesTableAnnotationComposer,
    $$SortBatchesTableCreateCompanionBuilder,
    $$SortBatchesTableUpdateCompanionBuilder,
    (
      SortBatchRow,
      BaseReferences<_$AppDatabase, $SortBatchesTable, SortBatchRow>
    ),
    SortBatchRow,
    PrefetchHooks Function()>;
typedef $$RetiredSerialsTableCreateCompanionBuilder = RetiredSerialsCompanion
    Function({
  required String serial,
  Value<int> rowid,
});
typedef $$RetiredSerialsTableUpdateCompanionBuilder = RetiredSerialsCompanion
    Function({
  Value<String> serial,
  Value<int> rowid,
});

class $$RetiredSerialsTableFilterComposer
    extends Composer<_$AppDatabase, $RetiredSerialsTable> {
  $$RetiredSerialsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get serial => $composableBuilder(
      column: $table.serial, builder: (column) => ColumnFilters(column));
}

class $$RetiredSerialsTableOrderingComposer
    extends Composer<_$AppDatabase, $RetiredSerialsTable> {
  $$RetiredSerialsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get serial => $composableBuilder(
      column: $table.serial, builder: (column) => ColumnOrderings(column));
}

class $$RetiredSerialsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RetiredSerialsTable> {
  $$RetiredSerialsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get serial =>
      $composableBuilder(column: $table.serial, builder: (column) => column);
}

class $$RetiredSerialsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $RetiredSerialsTable,
    RetiredSerialRow,
    $$RetiredSerialsTableFilterComposer,
    $$RetiredSerialsTableOrderingComposer,
    $$RetiredSerialsTableAnnotationComposer,
    $$RetiredSerialsTableCreateCompanionBuilder,
    $$RetiredSerialsTableUpdateCompanionBuilder,
    (
      RetiredSerialRow,
      BaseReferences<_$AppDatabase, $RetiredSerialsTable, RetiredSerialRow>
    ),
    RetiredSerialRow,
    PrefetchHooks Function()> {
  $$RetiredSerialsTableTableManager(
      _$AppDatabase db, $RetiredSerialsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RetiredSerialsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RetiredSerialsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RetiredSerialsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> serial = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              RetiredSerialsCompanion(
            serial: serial,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String serial,
            Value<int> rowid = const Value.absent(),
          }) =>
              RetiredSerialsCompanion.insert(
            serial: serial,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$RetiredSerialsTable, RetiredSerialRow>(table),
                    BaseReferences<_$AppDatabase, $RetiredSerialsTable,
                        RetiredSerialRow>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$RetiredSerialsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $RetiredSerialsTable,
    RetiredSerialRow,
    $$RetiredSerialsTableFilterComposer,
    $$RetiredSerialsTableOrderingComposer,
    $$RetiredSerialsTableAnnotationComposer,
    $$RetiredSerialsTableCreateCompanionBuilder,
    $$RetiredSerialsTableUpdateCompanionBuilder,
    (
      RetiredSerialRow,
      BaseReferences<_$AppDatabase, $RetiredSerialsTable, RetiredSerialRow>
    ),
    RetiredSerialRow,
    PrefetchHooks Function()>;
typedef $$AppSettingsTableCreateCompanionBuilder = AppSettingsCompanion
    Function({
  required String name,
  required String value,
  Value<int> rowid,
});
typedef $$AppSettingsTableUpdateCompanionBuilder = AppSettingsCompanion
    Function({
  Value<String> name,
  Value<String> value,
  Value<int> rowid,
});

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$AppSettingsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AppSettingsTable,
    SettingRow,
    $$AppSettingsTableFilterComposer,
    $$AppSettingsTableOrderingComposer,
    $$AppSettingsTableAnnotationComposer,
    $$AppSettingsTableCreateCompanionBuilder,
    $$AppSettingsTableUpdateCompanionBuilder,
    (SettingRow, BaseReferences<_$AppDatabase, $AppSettingsTable, SettingRow>),
    SettingRow,
    PrefetchHooks Function()> {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> name = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AppSettingsCompanion(
            name: name,
            value: value,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String name,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) =>
              AppSettingsCompanion.insert(
            name: name,
            value: value,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$AppSettingsTable, SettingRow>(table),
                    BaseReferences<_$AppDatabase, $AppSettingsTable,
                        SettingRow>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$AppSettingsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $AppSettingsTable,
    SettingRow,
    $$AppSettingsTableFilterComposer,
    $$AppSettingsTableOrderingComposer,
    $$AppSettingsTableAnnotationComposer,
    $$AppSettingsTableCreateCompanionBuilder,
    $$AppSettingsTableUpdateCompanionBuilder,
    (SettingRow, BaseReferences<_$AppDatabase, $AppSettingsTable, SettingRow>),
    SettingRow,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CustomersTableTableManager get customers =>
      $$CustomersTableTableManager(_db, _db.customers);
  $$OperationsTableTableManager get operations =>
      $$OperationsTableTableManager(_db, _db.operations);
  $$CardGroupsTableTableManager get cardGroups =>
      $$CardGroupsTableTableManager(_db, _db.cardGroups);
  $$SortBatchesTableTableManager get sortBatches =>
      $$SortBatchesTableTableManager(_db, _db.sortBatches);
  $$RetiredSerialsTableTableManager get retiredSerials =>
      $$RetiredSerialsTableTableManager(_db, _db.retiredSerials);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
}
