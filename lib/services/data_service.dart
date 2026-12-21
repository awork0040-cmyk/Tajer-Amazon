import 'package:flutter/material.dart';
import '../models/customer_model.dart';
import '../models/operation_model.dart';

enum SortMethod { alphabetical, mostOperations }

class BatchModel {
  final int id;
  final String name;
  final int shelvesCount;
  final DateTime createdAt;

  const BatchModel({
    required this.id,
    required this.name,
    required this.shelvesCount,
    required this.createdAt,
  });

  BatchModel copyWith({String? name, int? shelvesCount}) {
    return BatchModel(
      id: id,
      name: name ?? this.name,
      shelvesCount: shelvesCount ?? this.shelvesCount,
      createdAt: createdAt,
    );
  }
}

class ConfirmedOrderCardData {
  final String batchKey;
  final String customerId;
  final String customerName;
  final List<Operation> operations;
  final DateTime date;

  const ConfirmedOrderCardData({
    required this.batchKey,
    required this.customerId,
    required this.customerName,
    required this.operations,
    required this.date,
  });

  int get ordersCount => operations.length;
  int get totalAmount => operations.fold<int>(0, (sum, o) => sum + o.amount);
}

class OperationCardInfo {
  final Operation operation;
  final String customerId;
  final String customerName;
  final String? batchKey;
  final bool isConfirmed;
  final bool isDelivery;
  final bool isDelivered;

  const OperationCardInfo({
    required this.operation,
    required this.customerId,
    required this.customerName,
    this.batchKey,
    this.isConfirmed = false,
    this.isDelivery = false,
    this.isDelivered = false,
  });
}

/// بطاقة محذوفة كاملة (طلبات حُذفت معاً) تظهر بالسلة عنصراً واحداً.
class DeletedCardData {
  final String batchId;
  final String customerId;
  final String customerName;
  final List<Operation> operations;
  final DateTime? deletedAt;

  const DeletedCardData({
    required this.batchId,
    required this.customerId,
    required this.customerName,
    required this.operations,
    this.deletedAt,
  });

  int get ordersCount => operations.length;
  int get totalAmount => operations.fold<int>(0, (sum, o) => sum + o.amount);
}

class DataService extends ChangeNotifier {
  static final DataService instance = DataService._internal();
  DataService._internal();

  final List<MockCustomer> _customers = [];
  final List<Operation> _operations = [];
  final List<MockCustomer> _deletedCustomers = [];
  final List<Operation> _deletedOperations = [];
  final List<BatchModel> _batches = [];
  final Map<String, OperationStatus> _previousStatuses = {};

  /// نسخة مرآة لمفتاح الدفعة الجاهزة لكل عملية جاهزة (المصدر الأصلي
  /// أصبح Operation.readyGroupKey ويُزامَن هنا).
  final Map<String, String> _operationBatchMap = {};

  /// تاريخ بداية كل مجموعة (بطاقة) في أي مرحلة، مستقل عن وجود العمليات.
  /// المفتاح = مفتاح المجموعة، القيمة = وقت دخول المجموعة للمرحلة.
  final Map<String, DateTime> _groupStarts = {};

  int _batchCounter = 0;

  /// سجل مؤقت بمعرّفات العملاء الذين أُزيحت رفوفهم في آخر عملية توزيع.
  final List<String> _displacedLog = [];

  String _storeName = 'متجر علي ';
  String _whatsappTemplate = 'مرحباً [اسم العميل]...';
  int _shelvesPerBatch = 50;
  SortMethod _sortMethod = SortMethod.alphabetical;
  int _serialCounter = 1050;
  final Set<String> _retiredSerials = {};
  int _idCounter = 100;
  bool _initialized = false;
  static const int _maxBatches = 5;

  int _lastDeliverySubTab = 0;

  void initialize() {
    if (_initialized) return;
    _initialized = true;
    _seedData();
    _seedBatches();
    _migrateGroups();
  }

  void _seedBatches() {
    _batches.add(BatchModel(
      id: 0,
      name: 'الوجبة الأولى',
      shelvesCount: _shelvesPerBatch,
      createdAt: DateTime.now(),
    ));
  }

  void _seedData() {
    final c1 = MockCustomer(id: 'c1', primaryName: 'أحمد علي', aliases: const ['أبو علي'], primaryPhone: '07801234567', isVip: true);
    final c2 = MockCustomer(id: 'c2', primaryName: 'حميدة سالم');
    final c3 = MockCustomer(id: 'c3', primaryName: 'محمد كريم', aliases: const ['محمد'], primaryPhone: '07709876543');
    final c4 = MockCustomer(id: 'c4', primaryName: 'زينب حسن', aliases: const ['أم حسين'], isVip: true);
    final c5 = MockCustomer(id: 'c5', primaryName: 'علي جاسم', primaryPhone: '07811111111');
    final c6 = MockCustomer(id: 'c6', primaryName: 'فاطمة عبد', primaryPhone: '07701112233');
    final c7 = MockCustomer(id: 'c7', primaryName: 'حسين كاظم', primaryPhone: '07803334455');
    final c8 = MockCustomer(id: 'c8', primaryName: 'هدى حسين');
    final c9 = MockCustomer(id: 'c9', primaryName: 'رقية عبد', aliases: const ['أم عبد']);
    final c10 = MockCustomer(id: 'c10', primaryName: 'كرار محمود', isVip: true);

    _customers.addAll([c1, c2, c3, c4, c5, c6, c7, c8, c9, c10]);

    // غير مؤكدة فقط
    _addSeedOp(c1, 25000, OperationStatus.unconfirmed);
    _addSeedOp(c1, 15000, OperationStatus.unconfirmed);
    _addSeedOp(c2, 30000, OperationStatus.unconfirmed);
    _addSeedOp(c7, 8000, OperationStatus.unconfirmed);

    // مختلط: جديد + جاهز (سيناريو البطاقة المفتوحة)
    _addSeedOp(c6, 12000, OperationStatus.unconfirmed);
    _addSeedOp(c6, 8000, OperationStatus.unconfirmed);
    _addSeedOp(c6, 20000, OperationStatus.confirmed);

    // جاهزة فقط (بطاقة واحدة)
    _addSeedOp(c3, 15000, OperationStatus.confirmed);
    _addSeedOp(c3, 10000, OperationStatus.confirmed);

    // هدى: بطاقة جاهزة واحدة (3 عمليات)
    final hudaBatchKey = _createBatchKey('c8', DateTime.now());
    _addSeedOp(c8, 18000, OperationStatus.confirmed, batchKey: hudaBatchKey);
    _addSeedOp(c8, 22000, OperationStatus.confirmed, batchKey: hudaBatchKey);
    _addSeedOp(c8, 15000, OperationStatus.confirmed, batchKey: hudaBatchKey);

    // مختلط: جاهز + جديد
    _addSeedOp(c10, 35000, OperationStatus.confirmed);
    _addSeedOp(c10, 5000, OperationStatus.unconfirmed);

    // جاري التوصيل
    _addSeedOp(c4, 60000, OperationStatus.outForDelivery);

    // تم التوصيل
    _addSeedOp(c9, 15000, OperationStatus.delivered);
    _addSeedOp(c5, 30000, OperationStatus.delivered);

    for (final c in _customers) {
      _recalculateStatsForCustomer(c.id);
    }
  }

  void _addSeedOp(MockCustomer customer, int amount, OperationStatus status, {String? batchKey}) {
    _serialCounter++;
    _idCounter++;
    final opId = 'op$_idCounter';
    final now = DateTime.now();
    final createdAt = now.subtract(Duration(minutes: _idCounter * 10));
    String? readyKey;
    if (status == OperationStatus.confirmed) {
      readyKey = batchKey ?? _createBatchKey(customer.id, createdAt);
      _operationBatchMap[opId] = readyKey;
    }
    _operations.add(Operation(
      id: opId,
      serial: 'TA1-$_serialCounter',
      customerId: customer.id,
      customerName: customer.primaryName,
      amount: amount,
      status: status,
      createdAt: createdAt,
      deliveredAt: status == OperationStatus.delivered ? now : null,
      confirmedAt: status == OperationStatus.confirmed ? createdAt : null,
      outForDeliveryAt: status == OperationStatus.outForDelivery ? now : null,
      readyGroupKey: readyKey,
    ));
  }

  // ═══════════════════════════════════════════════════════════
  // مجموعات المراحل (تواريخ بداية البطاقات)
  // ═══════════════════════════════════════════════════════════

  String _createBatchKey(String customerId, DateTime stamp) {
    _batchCounter++;
    final key = '${customerId}_batch_${_batchCounter}_${stamp.microsecondsSinceEpoch}';
    _groupStarts[key] = stamp;
    return key;
  }

  /// ينشئ مجموعة جديدة في مرحلة معيّنة بمفتاح فريد وتاريخ بداية مستقل.
  String _createGroupKey(String customerId, OperationStatus stage, DateTime start) {
    _batchCounter++;
    final key = '${customerId}_${stage.name}_${_batchCounter}_${start.microsecondsSinceEpoch}';
    _groupStarts[key] = start;
    return key;
  }

  String? _groupKeyOf(Operation o, OperationStatus stage) {
    switch (stage) {
      case OperationStatus.unconfirmed:
        return o.newGroupKey;
      case OperationStatus.confirmed:
        return o.readyGroupKey;
      case OperationStatus.outForDelivery:
        return o.deliveryGroupKey;
      case OperationStatus.delivered:
        return o.deliveredGroupKey;
      case OperationStatus.deleted:
        return null;
    }
  }

  Operation _copyWithStageKey(Operation o, OperationStatus stage, String key) {
    switch (stage) {
      case OperationStatus.unconfirmed:
        return o.copyWith(newGroupKey: key);
      case OperationStatus.confirmed:
        return o.copyWith(readyGroupKey: key);
      case OperationStatus.outForDelivery:
        return o.copyWith(deliveryGroupKey: key);
      case OperationStatus.delivered:
        return o.copyWith(deliveredGroupKey: key);
      case OperationStatus.deleted:
        return o;
    }
  }

  /// تاريخ بداية احتياطي (للبيانات القديمة فقط) عند غياب تاريخ المجموعة.
  DateTime _fallbackStart(Operation o, OperationStatus stage) {
    switch (stage) {
      case OperationStatus.unconfirmed:
        return o.createdAt;
      case OperationStatus.confirmed:
        return o.confirmedAt ?? o.createdAt;
      case OperationStatus.outForDelivery:
        return o.outForDeliveryAt ?? o.createdAt;
      case OperationStatus.delivered:
        return o.deliveredAt ?? o.createdAt;
      case OperationStatus.deleted:
        return o.createdAt;
    }
  }

  /// يبحث عن المجموعة المفتوحة للعميل في مرحلة (الحيّة، الأقدم بدايةً)
  /// دون إنشاء شيء. العمليات المحذوفة لا تُحتسب هنا.
  String? _findOpenGroupKey(String customerId, OperationStatus stage) {
    String? bestKey;
    DateTime? bestStart;
    for (final o in _operations) {
      if (o.customerId != customerId || o.status != stage) continue;
      final k = _groupKeyOf(o, stage);
      if (k == null) continue;
      final s = _groupStarts[k];
      if (s == null) continue;
      if (bestStart == null || s.isBefore(bestStart)) {
        bestKey = k;
        bestStart = s;
      }
    }
    return bestKey;
  }

  /// يرجع المجموعة المفتوحة للعميل في المرحلة، أو ينشئ مجموعة جديدة
  /// بتاريخ بداية جديد إن لم توجد عمليات حيّة فيها.
  String _openGroupKey(String customerId, OperationStatus stage, {DateTime? start}) {
    return _findOpenGroupKey(customerId, stage) ??
        _createGroupKey(customerId, stage, start ?? DateTime.now());
  }

  /// يرجع مفتاح البطاقة الجاهزة المفتوحة للعميل (الأقدم)، أو ينشئ واحدة جديدة.
  String _getOrCreateOpenBatchKey(String customerId, {DateTime? start}) {
    return _openGroupKey(customerId, OperationStatus.confirmed, start: start);
  }

  /// عند الرجوع لمرحلة "جديد" (إلغاء التأكيد): مجموعة العميل المفتوحة إن وجدت،
  /// وإلا مجموعة الطلب الأصلية إن كانت مسجّلة، وإلا مجموعة جديدة.
  String _returnKeyForNew(Operation op) {
    final open = _findOpenGroupKey(op.customerId, OperationStatus.unconfirmed);
    if (open != null) return open;
    final own = op.newGroupKey;
    if (own != null && _groupStarts.containsKey(own)) return own;
    return _createGroupKey(op.customerId, OperationStatus.unconfirmed, _fallbackStart(op, OperationStatus.unconfirmed));
  }

  void _ensureStartsFor(List<Operation> ops) {
    const stages = [
      OperationStatus.unconfirmed,
      OperationStatus.confirmed,
      OperationStatus.outForDelivery,
      OperationStatus.delivered,
    ];
    for (final o in ops) {
      for (final stage in stages) {
        final k = _groupKeyOf(o, stage);
        if (k != null && !_groupStarts.containsKey(k)) {
          _groupStarts[k] = _fallbackStart(o, stage);
        }
      }
    }
  }

  /// يملأ المفاتيح والتواريخ الناقصة (النسخ القديمة والبيانات التجريبية) مرة واحدة.
  /// ما هو موجود أصلاً لا يُلمس أبداً، فتبقى التواريخ ثابتة.
  void _migrateGroups() {
    _ensureStartsFor(_operations);
    _ensureStartsFor(_deletedOperations);

    const stages = [
      OperationStatus.unconfirmed,
      OperationStatus.confirmed,
      OperationStatus.outForDelivery,
      OperationStatus.delivered,
    ];

    for (final stage in stages) {
      final byCustomer = <String, List<int>>{};
      for (int i = 0; i < _operations.length; i++) {
        final o = _operations[i];
        if (o.status == stage && _groupKeyOf(o, stage) == null) {
          byCustomer.putIfAbsent(o.customerId, () => []).add(i);
        }
      }
      byCustomer.forEach((custId, idxs) {
        DateTime minStart = _fallbackStart(_operations[idxs.first], stage);
        for (final i in idxs) {
          final s = _fallbackStart(_operations[i], stage);
          if (s.isBefore(minStart)) minStart = s;
        }
        final key = _openGroupKey(custId, stage, start: minStart);
        for (final i in idxs) {
          _operations[i] = _copyWithStageKey(_operations[i], stage, key);
        }
      });
    }

    for (int i = 0; i < _deletedOperations.length; i++) {
      final o = _deletedOperations[i];
      final prev = _previousStatuses[o.id];
      if (prev == null || prev == OperationStatus.deleted) continue;
      if (_groupKeyOf(o, prev) == null) {
        final key = _openGroupKey(o.customerId, prev, start: _fallbackStart(o, prev));
        _deletedOperations[i] = _copyWithStageKey(o, prev, key);
      }
    }

    _operationBatchMap.clear();
    for (final o in _operations) {
      if (o.status == OperationStatus.confirmed && o.readyGroupKey != null) {
        _operationBatchMap[o.id] = o.readyGroupKey!;
      }
    }
  }

  /// يحذف تواريخ المجموعات التي لا تشير إليها أي عملية (حيّة أو محذوفة).
  void _pruneGroupStarts() {
    final used = <String>{};
    for (final list in [_operations, _deletedOperations]) {
      for (final o in list) {
        if (o.newGroupKey != null) used.add(o.newGroupKey!);
        if (o.readyGroupKey != null) used.add(o.readyGroupKey!);
        if (o.deliveryGroupKey != null) used.add(o.deliveryGroupKey!);
        if (o.deliveredGroupKey != null) used.add(o.deliveredGroupKey!);
      }
    }
    _groupStarts.removeWhere((k, _) => !used.contains(k));
  }

  /// عند الاستعادة: يرجع الطلب إلى مجموعته الأصلية بتاريخها الأصلي.
  /// المجموعة الجديدة تُنشأ فقط للبيانات القديمة التي لا تحمل مفتاحاً.
  Operation _attachStageKeyOnRestore(Operation o, OperationStatus stage) {
    if (stage == OperationStatus.deleted) return o;
    final k = _groupKeyOf(o, stage);
    if (k == null) {
      final key = _openGroupKey(o.customerId, stage, start: _fallbackStart(o, stage));
      return _copyWithStageKey(o, stage, key);
    }
    if (!_groupStarts.containsKey(k)) {
      _groupStarts[k] = _fallbackStart(o, stage);
    }
    return o;
  }

  /// يطبّق تغيير حالة على عملية بوقت موحّد يُمرَّر من المستدعي.
  void _applyStatusChange(int idx, OperationStatus newStatus, DateTime now) {
    final op = _operations[idx];
    switch (newStatus) {
      case OperationStatus.confirmed:
        if (op.status != OperationStatus.confirmed) {
          final key = _getOrCreateOpenBatchKey(op.customerId, start: now);
          _operationBatchMap[op.id] = key;
          _operations[idx] = op.copyWith(
            status: newStatus,
            confirmedAt: now,
            readyGroupKey: key,
          );
        } else {
          _operations[idx] = op.copyWith(status: newStatus);
        }
        break;
      case OperationStatus.unconfirmed:
        _operationBatchMap.remove(op.id);
        if (op.status != OperationStatus.unconfirmed) {
          final key = _returnKeyForNew(op);
          _operations[idx] = op.copyWith(status: newStatus, newGroupKey: key);
        } else {
          _operations[idx] = op.copyWith(status: newStatus);
        }
        break;
      case OperationStatus.outForDelivery:
        _operationBatchMap.remove(op.id);
        if (op.status != OperationStatus.outForDelivery) {
          final key = _openGroupKey(op.customerId, OperationStatus.outForDelivery, start: now);
          _operations[idx] = op.copyWith(
            status: newStatus,
            outForDeliveryAt: now,
            deliveryGroupKey: key,
          );
        } else {
          _operations[idx] = op.copyWith(status: newStatus);
        }
        break;
      case OperationStatus.delivered:
        _operationBatchMap.remove(op.id);
        if (op.status != OperationStatus.delivered) {
          final key = _openGroupKey(op.customerId, OperationStatus.delivered, start: now);
          _operations[idx] = op.copyWith(
            status: newStatus,
            deliveredAt: now,
            deliveredGroupKey: key,
          );
        } else {
          _operations[idx] = op.copyWith(status: newStatus);
        }
        break;
      case OperationStatus.deleted:
        _operationBatchMap.remove(op.id);
        _operations[idx] = op.copyWith(status: newStatus);
        break;
    }
  }

  // ═══════════════════════════════════════════════════════════
  // Getters
  // ═══════════════════════════════════════════════════════════

  List<MockCustomer> get customers => List.unmodifiable(_customers);
  List<Operation> get operations => List.unmodifiable(_operations);
  List<BatchModel> get batches => List.unmodifiable(_batches);
  int get shelvesPerBatch => _shelvesPerBatch;
  SortMethod get sortMethod => _sortMethod;
  int get maxBatches => _maxBatches;
  List<MockCustomer> getDeletedCustomers() => List.unmodifiable(_deletedCustomers);
  List<Operation> getDeletedOperations() => List.unmodifiable(_deletedOperations);

  /// الطلبات المحذوفة كطلبات مفردة (غير المحذوفة ضمن بطاقة).
  List<Operation> getDeletedSingleOperations() =>
      _deletedOperations.where((o) => o.deletedBatchId == null).toList();

  /// البطاقات المحذوفة كاملة (الأحدث حذفاً أولاً).
  List<DeletedCardData> getDeletedCards() {
    final Map<String, List<Operation>> byBatch = {};
    for (final o in _deletedOperations) {
      final id = o.deletedBatchId;
      if (id == null) continue;
      byBatch.putIfAbsent(id, () => []).add(o);
    }
    final cards = byBatch.entries.map((e) {
      final list = e.value;
      DateTime? at;
      for (final o in list) {
        if (o.deletedAt != null && (at == null || o.deletedAt!.isAfter(at))) {
          at = o.deletedAt;
        }
      }
      return DeletedCardData(
        batchId: e.key,
        customerId: list.first.customerId,
        customerName: list.first.customerName,
        operations: list,
        deletedAt: at,
      );
    }).toList();
    cards.sort((x, y) {
      final a = x.deletedAt;
      final b = y.deletedAt;
      if (a == null && b == null) return 0;
      if (a == null) return 1;
      if (b == null) return -1;
      return b.compareTo(a);
    });
    return cards;
  }

  /// عدد عناصر السلة كما تظهر: كل عميل = 1، كل بطاقة = 1، كل طلب مفرد = 1.
  int get deletedTrashCount =>
      _deletedCustomers.length + getDeletedSingleOperations().length + getDeletedCards().length;

  /// تواريخ بداية المجموعات (للنسخ الاحتياطي).
  Map<String, DateTime> get groupStarts => Map.unmodifiable(_groupStarts);

  /// الحالات السابقة للعمليات المحذوفة (للنسخ الاحتياطي).
  Map<String, OperationStatus> get previousStatuses => Map.unmodifiable(_previousStatuses);

  /// تاريخ بداية مجموعة بمفتاحها.
  DateTime? getGroupStart(String? key) {
    if (key == null) return null;
    return _groupStarts[key];
  }

  /// مفتاح مجموعة العملية في مرحلتها الحالية.
  String? getStageGroupKey(Operation op) => _groupKeyOf(op, op.status);

  /// تاريخ بداية بطاقة العملية في مرحلتها الحالية (ثابت ومستقل عن بقية العمليات).
  DateTime? getStageStartForOperation(Operation op) {
    final k = _groupKeyOf(op, op.status);
    if (k == null) return null;
    return _groupStarts[k];
  }

  int get lastDeliverySubTab => _lastDeliverySubTab;
  set lastDeliverySubTab(int v) {
    if (v == 0 || v == 1) _lastDeliverySubTab = v;
  }

  MockCustomer? getCustomerById(String id) {
    for (final c in _customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<MockCustomer> getCustomersByRecency() {
    final sorted = List<MockCustomer>.from(_customers);
    sorted.sort((a, b) {
      final aTime = a.lastUsedAt;
      final bTime = b.lastUsedAt;
      if (aTime == null && bTime == null) return 0;
      if (aTime == null) return 1;
      if (bTime == null) return -1;
      return bTime.compareTo(aTime);
    });
    return sorted;
  }

  Operation? getOperationBySerial(String serial) {
    for (final o in _operations) {
      if (o.serial == serial) return o;
    }
    for (final o in _deletedOperations) {
      if (o.serial == serial) return o;
    }
    return null;
  }

  OperationCardInfo? getOperationCardInfo(String serial) {
    final op = getOperationBySerial(serial);
    if (op == null || op.status == OperationStatus.deleted) return null;

    final customer = getCustomerById(op.customerId);
    final customerName = customer?.primaryName ?? op.customerName;

    if (op.status == OperationStatus.confirmed) {
      final batchKey = _operationBatchMap[op.id] ?? '${op.customerId}_default_confirmed';
      return OperationCardInfo(
        operation: op,
        customerId: op.customerId,
        customerName: customerName,
        batchKey: batchKey,
        isConfirmed: true,
      );
    } else if (op.status == OperationStatus.unconfirmed) {
      return OperationCardInfo(
        operation: op,
        customerId: op.customerId,
        customerName: customerName,
      );
    } else if (op.status == OperationStatus.outForDelivery) {
      return OperationCardInfo(
        operation: op,
        customerId: op.customerId,
        customerName: customerName,
        isDelivery: true,
      );
    } else if (op.status == OperationStatus.delivered) {
      return OperationCardInfo(
        operation: op,
        customerId: op.customerId,
        customerName: customerName,
        isDelivered: true,
      );
    }
    return null;
  }

  List<Operation> getOperationsForCustomer(String customerId) {
    return _operations.where((o) => o.customerId == customerId).toList();
  }
  List<Operation> getConfirmedOperationsInBatch(String customerId, String batchKey) {
    return _operations.where((o) =>
        o.customerId == customerId &&
        o.status == OperationStatus.confirmed &&
        (_operationBatchMap[o.id] ?? "${customerId}_default_confirmed") == batchKey).toList();
  }

  List<Operation> getDisplayableOperationsForCustomer(String customerId) {
    return _operations
        .where((o) =>
            o.customerId == customerId &&
            (o.status == OperationStatus.unconfirmed || o.status == OperationStatus.confirmed))
        .toList();
  }

  List<Operation> getUnconfirmedOperations() =>
      _operations.where((o) => o.status == OperationStatus.unconfirmed).toList();

  List<Operation> getConfirmedOperations() =>
      _operations.where((o) => o.status == OperationStatus.confirmed).toList();

  List<Operation> getOutForDeliveryOperations() =>
      _operations.where((o) => o.status == OperationStatus.outForDelivery).toList();

  List<Operation> getDeliveredOperations() =>
      _operations.where((o) => o.status == OperationStatus.delivered).toList();

  /// تاريخ بداية بطاقة الطلبات الجديدة للعميل (أقدم مجموعة حيّة).
  /// يُقرأ من تاريخ المجموعة المحفوظ وليس من createdAt الحالية.
  DateTime? getFirstUnconfirmedDateForCustomer(String customerId) {
    final unconfirmed = _operations
        .where((o) => o.customerId == customerId && o.status == OperationStatus.unconfirmed)
        .toList();
    if (unconfirmed.isEmpty) return null;
    DateTime? best;
    for (final o in unconfirmed) {
      final k = o.newGroupKey;
      final s = k != null ? _groupStarts[k] : null;
      if (s != null && (best == null || s.isBefore(best))) best = s;
    }
    if (best != null) return best;
    // احتياط للبيانات التي لم تُرحَّل بعد
    unconfirmed.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return unconfirmed.first.createdAt;
  }

  List<ConfirmedOrderCardData> getConfirmedCardsForCustomer(String customerId) {
    final ops = _operations
        .where((o) => o.customerId == customerId && o.status == OperationStatus.confirmed)
        .toList();
    if (ops.isEmpty) return const [];

    final customer = getCustomerById(customerId);
    final custName = customer?.primaryName ?? ops.first.customerName;

    final Map<String, List<Operation>> grouped = {};
    for (final op in ops) {
      final key = _operationBatchMap[op.id] ?? '${customerId}_default_confirmed';
      grouped.putIfAbsent(key, () => []).add(op);
    }

    final cards = grouped.entries.map((entry) {
      final list = entry.value;
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      DateTime? start = _groupStarts[entry.key];
      // احتياط للبيانات التي لم تُرحَّل بعد: أقدم وقت تأكيد
      start ??= list.map((o) => o.confirmedAt ?? o.createdAt).reduce((a, b) => a.isBefore(b) ? a : b);
      return ConfirmedOrderCardData(
        batchKey: entry.key,
        customerId: customerId,
        customerName: custName,
        operations: list,
        date: start,
      );
    }).toList();

    cards.sort((a, b) => b.date.compareTo(a.date));
    return cards;
  }

  bool hasConfirmedOrders(String customerId) {
    return _operations.any((o) => o.customerId == customerId && o.status == OperationStatus.confirmed);
  }

  bool hasUnconfirmedOrders(String customerId) {
    return _operations.any((o) => o.customerId == customerId && o.status == OperationStatus.unconfirmed);
  }

  // ═══════════════════════════════════════════════════════════
  // تغييرات الحالة
  // ═══════════════════════════════════════════════════════════

  void confirmOperation(String opId) {
    final idx = _operations.indexWhere((o) => o.id == opId);
    if (idx == -1) return;
    final op = _operations[idx];
    _applyStatusChange(idx, OperationStatus.confirmed, DateTime.now());
    _recalculateStatsForCustomer(op.customerId);
    notifyListeners();
  }

  void confirmAllUnconfirmedForCustomer(String customerId) {
    final now = DateTime.now();
    bool changed = false;
    for (int i = 0; i < _operations.length; i++) {
      if (_operations[i].customerId == customerId && _operations[i].status == OperationStatus.unconfirmed) {
        _applyStatusChange(i, OperationStatus.confirmed, now);
        changed = true;
      }
    }
    if (changed) {
      _recalculateStatsForCustomer(customerId);
      notifyListeners();
    }
  }

  void unconfirmOperation(String opId) {
    final idx = _operations.indexWhere((o) => o.id == opId);
    if (idx == -1) return;
    final op = _operations[idx];
    _applyStatusChange(idx, OperationStatus.unconfirmed, DateTime.now());
    _recalculateStatsForCustomer(op.customerId);
    notifyListeners();
  }

  void updateOperationStatus(String opId, OperationStatus newStatus) {
    final idx = _operations.indexWhere((o) => o.id == opId);
    if (idx == -1) return;
    final op = _operations[idx];
    _applyStatusChange(idx, newStatus, DateTime.now());
    _recalculateStatsForCustomer(op.customerId);
    notifyListeners();
  }

  /// تسليم مجموعة طلبات للسائق دفعة واحدة بوقت موحّد.
  void deliverOperationsToDriver(List<String> opIds) {
    _bulkStatusChange(opIds, OperationStatus.outForDelivery);
  }

  /// تأكيد توصيل مجموعة طلبات دفعة واحدة بوقت إتمام موحّد.
  void markOperationsDelivered(List<String> opIds) {
    _bulkStatusChange(opIds, OperationStatus.delivered);
  }

  void _bulkStatusChange(List<String> opIds, OperationStatus newStatus) {
    final now = DateTime.now();
    final customerIds = <String>{};
    for (final opId in opIds) {
      final idx = _operations.indexWhere((o) => o.id == opId);
      if (idx == -1) continue;
      customerIds.add(_operations[idx].customerId);
      _applyStatusChange(idx, newStatus, now);
    }
    if (customerIds.isEmpty) return;
    for (final c in customerIds) {
      _recalculateStatsForCustomer(c);
    }
    notifyListeners();
  }

  /// هل هذا رقم ستيكر قديم استُبدل بعد تعديل السعر؟
  bool isRetiredSerial(String serial) => _retiredSerials.contains(serial);

  /// الأرقام القديمة الملغاة (للنسخ الاحتياطي).
  Set<String> get retiredSerials => Set.unmodifiable(_retiredSerials);

  int _serialNumberOf(String serial) {
    final i = serial.lastIndexOf('-');
    return int.tryParse(i >= 0 ? serial.substring(i + 1) : serial) ?? 0;
  }

    /// الرقم التسلسلي القادم بدون حفظ (للمعاينة فقط)
  String peekNextSerial() => 'TA1-${_serialCounter + 1}';
  Operation? addOperation({required String customerId, required int amount, bool isGift = false}) {
    final idx = _customers.indexWhere((c) => c.id == customerId);
    if (idx == -1) return null;
    _serialCounter++;
    _idCounter++;
    final now = DateTime.now();
    final key = _openGroupKey(customerId, OperationStatus.unconfirmed, start: now);
    final op = Operation(
      id: 'op$_idCounter',
      serial: 'TA1-$_serialCounter',
      customerId: customerId,
      customerName: _customers[idx].primaryName,
      amount: amount,
      isGift: isGift,
      status: OperationStatus.unconfirmed,
      createdAt: now,
      newGroupKey: key,
    );
    _operations.add(op);
    _customers[idx] = _customers[idx].copyWith(lastUsedAt: now);
    _recalculateStatsForCustomer(customerId);
    notifyListeners();
    return op;
  }

  void deleteOperation(String opId) {
    final idx = _operations.indexWhere((o) => o.id == opId);
    if (idx == -1) return;
    final op = _operations.removeAt(idx);
    _previousStatuses[op.id] = op.status;
    _operationBatchMap.remove(op.id);
    _deletedOperations.add(op.copyWith(status: OperationStatus.deleted, deletedAt: DateTime.now()));
    _recalculateStatsForCustomer(op.customerId);
    notifyListeners();
  }

  void cancelDeliveryOrder(String opId) {
    final idx = _operations.indexWhere((o) => o.id == opId);
    if (idx == -1) return;
    final op = _operations.removeAt(idx);
    _previousStatuses[op.id] = op.status;
    _operationBatchMap.remove(op.id);
    _deletedOperations.add(op.copyWith(status: OperationStatus.deleted, deletedAt: DateTime.now()));
    _recalculateStatsForCustomer(op.customerId);
    notifyListeners();
  }

  /// حذف بطاقة كاملة: كل طلباتها تنتقل للسلة معاً بوقت ومعرّف حذف واحد،
  /// فتظهر بالسلة عنصراً واحداً وتُستعاد كلها معاً.
  void deleteOperationsAsCard(List<String> opIds) {
    final now = DateTime.now();
    final batchId = 'dcard_${now.microsecondsSinceEpoch}';
    final customerIds = <String>{};
    for (final opId in opIds) {
      final idx = _operations.indexWhere((o) => o.id == opId);
      if (idx == -1) continue;
      final op = _operations.removeAt(idx);
      _previousStatuses[op.id] = op.status;
      _operationBatchMap.remove(op.id);
      _deletedOperations.add(op.copyWith(
        status: OperationStatus.deleted,
        deletedAt: now,
        deletedBatchId: batchId,
      ));
      customerIds.add(op.customerId);
    }
    if (customerIds.isEmpty) return;
    for (final c in customerIds) {
      _recalculateStatsForCustomer(c);
    }
    notifyListeners();
  }

  Operation? updateOperation(String oldOpId, {required int newAmount, String? newCustomerId}) {
    final idx = _operations.indexWhere((o) => o.id == oldOpId);
    if (idx == -1) return null;
    final oldOp = _operations.removeAt(idx);
    final custId = newCustomerId ?? oldOp.customerId;
    final custIdx = _customers.indexWhere((c) => c.id == custId);
    final custName = custIdx >= 0 ? _customers[custIdx].primaryName : oldOp.customerName;

    // copyWith يحافظ على كل الحقول (createdAt, confirmedAt, outForDeliveryAt,
    // deliveredAt, deletedAt, مفاتيح المجموعات...) ولا يفقد أي تاريخ.
    Operation updated = oldOp.copyWith(
      customerId: custId,
      customerName: custName,
      amount: newAmount,
    );

    // تعديل السعر: رقم جديد، والرقم القديم يُلغى نهائياً
    if (newAmount != oldOp.amount) {
      _serialCounter++;
      _retiredSerials.add(oldOp.serial);
      updated = updated.copyWith(serial: 'TA1-$_serialCounter');
    }

    if (custId != oldOp.customerId) {
      // نقل الطلب لعميل آخر: ينضم إلى مجموعة ذلك العميل المفتوحة في نفس المرحلة.
      final st = oldOp.status;
      if (st != OperationStatus.deleted) {
        final key = _openGroupKey(custId, st, start: _fallbackStart(oldOp, st));
        updated = _copyWithStageKey(updated, st, key);
        if (st == OperationStatus.confirmed) {
          _operationBatchMap[updated.id] = key;
        }
      }
    }

    _operations.add(updated);
    _recalculateStatsForCustomer(oldOp.customerId);
    if (custId != oldOp.customerId) _recalculateStatsForCustomer(custId);
    notifyListeners();
    return updated;
  }

  List<Operation> getRecentOperations() {
    final now = DateTime.now();
    return _operations
        .where((o) => now.difference(o.createdAt).inHours < 24)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  bool restoreOperation(String opId) {
    final idx = _deletedOperations.indexWhere((o) => o.id == opId);
    if (idx == -1) return false;
    final op = _deletedOperations[idx];
    if (getCustomerById(op.customerId) == null) return false;
    _deletedOperations.removeAt(idx);
    final previous = _previousStatuses.remove(op.id) ?? OperationStatus.unconfirmed;
    Operation restored = op.copyWith(status: previous, clearDeletedAt: true, clearDeletedBatchId: true);
    // يرجع إلى مجموعته الأصلية وتاريخها الأصلي (لا مجموعة جديدة)
    restored = _attachStageKeyOnRestore(restored, previous);
    if (previous == OperationStatus.confirmed && restored.readyGroupKey != null) {
      _operationBatchMap[op.id] = restored.readyGroupKey!;
    }
    _operations.add(restored);
    _recalculateStatsForCustomer(op.customerId);
    notifyListeners();
    return true;
  }

  /// استعادة بطاقة محذوفة كاملة: كل طلباتها ترجع لحالتها السابقة ومجموعتها الأصلية.
  bool restoreCardBatch(String batchId) {
    final ops = _deletedOperations.where((o) => o.deletedBatchId == batchId).toList();
    if (ops.isEmpty) return false;
    if (getCustomerById(ops.first.customerId) == null) return false;
    final customerIds = <String>{};
    for (final deleted in ops) {
      _deletedOperations.removeWhere((o) => o.id == deleted.id);
      final previous = _previousStatuses.remove(deleted.id) ?? OperationStatus.unconfirmed;
      Operation restored = deleted.copyWith(
        status: previous,
        clearDeletedAt: true,
        clearDeletedBatchId: true,
      );
      restored = _attachStageKeyOnRestore(restored, previous);
      if (previous == OperationStatus.confirmed && restored.readyGroupKey != null) {
        _operationBatchMap[deleted.id] = restored.readyGroupKey!;
      }
      _operations.add(restored);
      customerIds.add(deleted.customerId);
    }
    for (final c in customerIds) {
      _recalculateStatsForCustomer(c);
    }
    notifyListeners();
    return true;
  }

  bool restoreCustomer(String customerId) {
    final idx = _deletedCustomers.indexWhere((c) => c.id == customerId);
    if (idx == -1) return false;
    final customer = _deletedCustomers.removeAt(idx);
    _customers.add(customer);
    for (int i = _deletedOperations.length - 1; i >= 0; i--) {
      if (_deletedOperations[i].customerId == customerId) {
        final op = _deletedOperations.removeAt(i);
        final previous = _previousStatuses.remove(op.id) ?? OperationStatus.unconfirmed;
        Operation restored = op.copyWith(status: previous, clearDeletedAt: true, clearDeletedBatchId: true);
        restored = _attachStageKeyOnRestore(restored, previous);
        if (previous == OperationStatus.confirmed && restored.readyGroupKey != null) {
          _operationBatchMap[op.id] = restored.readyGroupKey!;
        }
        _operations.add(restored);
      }
    }
    _recalculateStatsForCustomer(customerId);
    notifyListeners();
    return true;
  }

  void permanentlyDeleteOperation(String opId) {
    final idx = _deletedOperations.indexWhere((o) => o.id == opId);
    if (idx != -1) {
      final op = _deletedOperations.removeAt(idx);
      _previousStatuses.remove(op.id);
      _operationBatchMap.remove(op.id);
      _pruneGroupStarts();
      notifyListeners();
    }
  }

  /// حذف بطاقة محذوفة نهائياً (كل طلباتها معاً).
  void permanentlyDeleteBatch(String batchId) {
    bool changed = false;
    for (int i = _deletedOperations.length - 1; i >= 0; i--) {
      if (_deletedOperations[i].deletedBatchId == batchId) {
        final op = _deletedOperations.removeAt(i);
        _previousStatuses.remove(op.id);
        _operationBatchMap.remove(op.id);
        changed = true;
      }
    }
    if (changed) {
      _pruneGroupStarts();
      notifyListeners();
    }
  }

  void permanentlyDeleteCustomer(String customerId) {
    final idx = _deletedCustomers.indexWhere((c) => c.id == customerId);
    if (idx != -1) {
      _deletedCustomers.removeAt(idx);
      for (int i = _deletedOperations.length - 1; i >= 0; i--) {
        if (_deletedOperations[i].customerId == customerId) {
          _operationBatchMap.remove(_deletedOperations[i].id);
          _previousStatuses.remove(_deletedOperations[i].id);
          _deletedOperations.removeAt(i);
        }
      }
      _pruneGroupStarts();
      notifyListeners();
    }
  }

  void _recalculateStatsForCustomer(String customerId) {
    final idx = _customers.indexWhere((c) => c.id == customerId);
    if (idx == -1) return;
    final ops = _operations.where((o) => o.customerId == customerId).toList();
    final pending = ops
        .where((o) => o.status != OperationStatus.delivered && o.status != OperationStatus.deleted)
        .toList();

    _customers[idx] = _customers[idx].copyWith(
      totalOps: ops.length,
      totalAmount: ops.fold<int>(0, (sum, o) => sum + o.amount),
      pendingOps: pending.length,
      pendingAmount: pending.fold<int>(0, (sum, o) => sum + o.amount),
    );
  }

  String normalizeArabic(String input) {
    if (input.isEmpty) return '';
    String s = input.trim();
    s = s.replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '');
    s = s.replaceAll(RegExp('[إأآا]'), 'ا');
    s = s.replaceAll('ى', 'ي');
    s = s.replaceAll('ة', 'ه');
    s = s.replaceAll('ؤ', 'و');
    s = s.replaceAll('ئ', 'ي');
    s = s.replaceAll(RegExp(r'\s+'), ' ');
    return s.toLowerCase();
  }

  bool isPrimaryNameTaken(String name, {String? excludeCustomerId}) {
    final norm = normalizeArabic(name);
    if (norm.isEmpty) return false;
    for (final c in _customers) {
      if (excludeCustomerId != null && c.id == excludeCustomerId) continue;
      if (normalizeArabic(c.primaryName) == norm) return true;
    }
    return false;
  }

  List<MockCustomer> searchCustomers(String query, {bool onlyVip = false, bool includePhone = true}) {
    final q = normalizeArabic(query);
    final phoneQuery = query.trim();
    return _customers.where((c) {
      if (onlyVip && !c.isVip) return false;
      if (q.isEmpty) return true;
      // الاسم الأساسي: يطابق البداية فقط
      if (normalizeArabic(c.primaryName).startsWith(q)) return true;
      // الكنية: تطابق بداية أي كنية
      for (final a in c.aliases) {
        if (normalizeArabic(a).startsWith(q)) return true;
      }
      // الأرقام: أي جزء من الرقم الأساسي أو الأرقام الاحتياطية (يمكن تعطيله)
      if (includePhone) {
        if ((c.primaryPhone ?? '').contains(phoneQuery)) return true;
        for (final p in c.secondaryPhones) {
          if (p.contains(phoneQuery)) return true;
        }
      }
      return false;
    }).toList();
  }

  List<MockCustomer> searchCustomersByRecency(String query, {bool onlyVip = false, bool includePhone = true}) {
    final results = searchCustomers(query, onlyVip: onlyVip, includePhone: includePhone);
    final q = normalizeArabic(query);

    // 0 = الاسم الأساسي، 1 = الكنية، 2 = الرقم
    int matchRank(MockCustomer c) {
      if (q.isEmpty) return 0;
      if (normalizeArabic(c.primaryName).startsWith(q)) return 0;
      for (final a in c.aliases) {
        if (normalizeArabic(a).startsWith(q)) return 1;
      }
      return 2;
    }

    results.sort((a, b) {
      final ra = matchRank(a);
      final rb = matchRank(b);
      if (ra != rb) return ra.compareTo(rb);

      final aTime = a.lastUsedAt;
      final bTime = b.lastUsedAt;
      if (aTime == null && bTime == null) return 0;
      if (aTime == null) return 1;
      if (bTime == null) return -1;
      return bTime.compareTo(aTime);
    });
    return results;
  }

  String getStoreName() => _storeName;
  void setStoreName(String name) {
    if (name.trim().isEmpty || name.trim().length > 50) return;
    _storeName = name.trim();
    notifyListeners();
  }

  String getWhatsAppTemplate() => _whatsappTemplate;
  void setWhatsAppTemplate(String template) {
    _whatsappTemplate = template;
    notifyListeners();
  }

  void addCustomer(MockCustomer c) {
    _customers.add(c.copyWith(lastUsedAt: DateTime.now()));
    notifyListeners();
  }

  void updateCustomer(MockCustomer c) {
    final idx = _customers.indexWhere((x) => x.id == c.id);
    if (idx == -1) return;
    _customers[idx] = c.copyWith(lastUsedAt: DateTime.now());
    notifyListeners();
  }

  void toggleVip(String customerId) {
    final idx = _customers.indexWhere((c) => c.id == customerId);
    if (idx == -1) return;
    _customers[idx] = _customers[idx].copyWith(isVip: !_customers[idx].isVip);
    notifyListeners();
  }

  void deleteCustomer(String customerId) {
    final idx = _customers.indexWhere((c) => c.id == customerId);
    if (idx == -1) return;
    final customer = _customers.removeAt(idx);
    _deletedCustomers.add(customer);
    for (int i = _operations.length - 1; i >= 0; i--) {
      if (_operations[i].customerId == customerId) {
        final op = _operations.removeAt(i);
        _previousStatuses[op.id] = op.status;
        _operationBatchMap.remove(op.id);
        _deletedOperations.add(op.copyWith(status: OperationStatus.deleted, deletedAt: DateTime.now()));
      }
    }
    notifyListeners();
  }

  MockCustomer? getCustomerAtShelf(int batchId, int shelfNumber) {
    for (final c in _customers) {
      if (c.assignedBatch == batchId && c.shelfNumbers.contains(shelfNumber)) return c;
    }
    return null;
  }

  Map<int, String> getOccupiedShelves(int batchId) {
    final map = <int, String>{};
    for (final c in _customers) {
      if (c.assignedBatch == batchId) {
        for (final s in c.shelfNumbers) {
          map[s] = c.primaryName;
        }
      }
    }
    return map;
  }

  List<String> assignShelf(String customerId, int batchId, int shelfNumber) {
    final displaced = <String>[];
    for (int i = 0; i < _customers.length; i++) {
      final c = _customers[i];
      if (c.id == customerId) continue;
      if (c.shelfNumbers.contains(shelfNumber) && c.assignedBatch == batchId) {
        displaced.add(c.primaryName);
        _displacedLog.add(c.id);
        // يُزاح الرف المأخوذ فقط، وتبقى بقية رفوف العميل
        final remaining = c.shelfNumbers.where((x) => x != shelfNumber).toList();
        _customers[i] = c.copyWith(shelfNumbers: remaining, clearAssignedBatch: remaining.isEmpty);
      }
    }
    final idx = _customers.indexWhere((c) => c.id == customerId);
    if (idx != -1) {
      final c = _customers[idx];
      final newShelves = [...c.shelfNumbers];
      if (!newShelves.contains(shelfNumber)) newShelves.add(shelfNumber);
      _customers[idx] = c.copyWith(shelfNumbers: newShelves..sort(), assignedBatch: batchId);
    }
    notifyListeners();
    return displaced;
  }

  void removeShelf(String customerId, int shelfNumber) {
    final idx = _customers.indexWhere((c) => c.id == customerId);
    if (idx == -1) return;
    final c = _customers[idx];
    final newShelves = c.shelfNumbers.where((s) => s != shelfNumber).toList();
    _customers[idx] = c.copyWith(shelfNumbers: newShelves, clearAssignedBatch: newShelves.isEmpty);
    notifyListeners();
  }

  BatchModel? addBatch({String? name}) {
    if (_batches.length >= _maxBatches) return null;
    final newId = _batches.isEmpty ? 0 : _batches.last.id + 1;
    final batch = BatchModel(
      id: newId,
      name: name ?? 'الوجبة ${newId + 1}',
      shelvesCount: _shelvesPerBatch,
      createdAt: DateTime.now(),
    );
    _batches.add(batch);
    notifyListeners();
    return batch;
  }

  /// يرجع معرّفات العملاء الذين أُزيحت رفوفهم منذ آخر استدعاء (بدون تكرار) ويفرّغ السجل.
  List<String> takeDisplacedCustomerIds() {
    final ids = _displacedLog.toSet().toList();
    _displacedLog.clear();
    return ids;
  }

  /// يعيد توزيع عميل أُزيح رفه: إن بقيت له رفوف لا يتغير شيء (يرجع null).
  /// وإلا يأخذ أول رف فارغ بنفس وجبته، ثم بأول وجبة فيها مكان.
  /// يرجع نصاً يصف النتيجة، أو "(بلا رف)" إذا كانت كل الوجبات ممتلئة.
  String? reseatCustomer(String customerId, {required int preferredBatchId}) {
    final idx = _customers.indexWhere((c) => c.id == customerId);
    if (idx == -1) return null;
    final c = _customers[idx];
    if (c.shelfNumbers.isNotEmpty) return null;

    final order = <int>[
      preferredBatchId,
      ..._batches.map((b) => b.id).where((id) => id != preferredBatchId),
    ];
    for (final bId in order) {
      final shelf = getFirstFreeShelf(bId);
      if (shelf == null) continue;
      _customers[idx] = _customers[idx].copyWith(shelfNumbers: [shelf], assignedBatch: bId);
      notifyListeners();
      if (bId == preferredBatchId) return '${c.primaryName} ← رف $shelf';
      String batchName = 'وجبة أخرى';
      for (final b in _batches) {
        if (b.id == bId) {
          batchName = b.name;
          break;
        }
      }
      return '${c.primaryName} ← $batchName رف $shelf';
    }
    return '${c.primaryName} (بلا رف)';
  }

  /// أول رف فارغ بالوجبة، أو null إذا كانت الوجبة ممتلئة أو غير موجودة.
  int? getFirstFreeShelf(int batchId) {
    BatchModel? batch;
    for (final b in _batches) {
      if (b.id == batchId) {
        batch = b;
        break;
      }
    }
    if (batch == null) return null;
    final occupied = getOccupiedShelves(batchId);
    for (int s = 1; s <= batch.shelvesCount; s++) {
      if (!occupied.containsKey(s)) return s;
    }
    return null;
  }

  int getVisibleOpsCount(String customerId) {
    return _operations
        .where((o) =>
            o.customerId == customerId &&
            (o.status == OperationStatus.unconfirmed || o.status == OperationStatus.confirmed))
        .length;
  }

  void autoAssignUnassigned() {
    final unassigned = _customers
        .where((c) => c.shelfNumbers.isEmpty && !c.isPinned && _hasVisibleOps(c.id))
        .toList();
    if (unassigned.isEmpty) return;
    for (final c in unassigned) {
      bool placed = false;
      for (final batch in _batches) {
        if (placed) break;
        final occupied = getOccupiedShelves(batch.id);
        for (int s = 1; s <= batch.shelvesCount; s++) {
          if (!occupied.containsKey(s)) {
            final idx = _customers.indexWhere((x) => x.id == c.id);
            if (idx != -1) {
              _customers[idx] = _customers[idx].copyWith(shelfNumbers: [s], assignedBatch: batch.id);
            }
            placed = true;
            break;
          }
        }
      }
    }
    notifyListeners();
  }

  void fillGaps() {
    for (int i = 0; i < _customers.length; i++) {
      final c = _customers[i];
      if (c.isPinned || c.shelfNumbers.isEmpty || c.assignedBatch == null) continue;
      final currentShelf = c.shelfNumbers.first;
      final occupied = getOccupiedShelves(c.assignedBatch!);
      for (int s = 1; s < currentShelf; s++) {
        if (!occupied.containsKey(s)) {
          _customers[i] = c.copyWith(shelfNumbers: [s]);
          break;
        }
      }
    }
    autoAssignUnassigned();
    notifyListeners();
  }

  void reorderFullNonPinned() {
    for (int i = 0; i < _customers.length; i++) {
      if (!_customers[i].isPinned) {
        _customers[i] = _customers[i].copyWith(shelfNumbers: const [], clearAssignedBatch: true);
      }
    }
    autoAssignUnassigned();
    notifyListeners();
  }

  void reorderFullAll() {
    for (int i = 0; i < _customers.length; i++) {
      _customers[i] = _customers[i].copyWith(shelfNumbers: const [], clearAssignedBatch: true, isPinned: false);
    }
    autoAssignUnassigned();
    notifyListeners();
  }

  void resetDistribution() {
    for (int i = 0; i < _customers.length; i++) {
      _customers[i] = _customers[i].copyWith(shelfNumbers: const [], clearAssignedBatch: true, isPinned: false);
    }
    notifyListeners();
  }

  void setShelvesPerBatch(int count) {
    if (count >= 1) {
      _shelvesPerBatch = count;
      notifyListeners();
    }
  }

  void setSortMethod(SortMethod method) {
    _sortMethod = method;
    notifyListeners();
  }

  List<MockCustomer> getSortingCustomers() {
    final visible = _customers.where((c) => _hasVisibleOps(c.id)).toList();
    visible.sort((a, b) {
      if (a.isPinned && !b.isPinned) return -1;
      if (!a.isPinned && b.isPinned) return 1;
      final aHas = a.shelfNumbers.isNotEmpty;
      final bHas = b.shelfNumbers.isNotEmpty;
      if (aHas && bHas) return a.shelfNumbers.first.compareTo(b.shelfNumbers.first);
      if (aHas && !bHas) return -1;
      if (!aHas && bHas) return 1;
      return 0;
    });
    return visible;
  }

  void pinCustomer(String customerId) {
    final idx = _customers.indexWhere((c) => c.id == customerId);
    if (idx != -1) {
      _customers[idx] = _customers[idx].copyWith(isPinned: true);
      notifyListeners();
    }
  }

  void unpinCustomer(String customerId) {
    final idx = _customers.indexWhere((c) => c.id == customerId);
    if (idx != -1) {
      _customers[idx] = _customers[idx].copyWith(isPinned: false);
      notifyListeners();
    }
  }

  bool _hasVisibleOps(String customerId) => _operations.any((o) =>
      o.customerId == customerId &&
      (o.status == OperationStatus.unconfirmed || o.status == OperationStatus.confirmed));

  /// يستبدل كل البيانات. المعاملان الاختياريان [groupStarts] و[previousStatuses]
  /// يأتيان من النسخة الاحتياطية الجديدة؛ إن غابا (نسخة قديمة) تُرحَّل
  /// المجموعات من البيانات مرة واحدة عبر _migrateGroups دون المساس بما هو موجود.
  Future<bool> replaceAllData({
    required List<MockCustomer> customers,
    required List<Operation> operations,
    required List<MockCustomer> deletedCustomers,
    required List<Operation> deletedOperations,
    required String storeName,
    required String whatsappTemplate,
    Map<String, DateTime>? groupStarts,
    Map<String, OperationStatus>? previousStatuses,
    Set<String>? retiredSerials,
  }) async {
    _customers.clear();
    _customers.addAll(customers);
    _operations.clear();
    _operations.addAll(operations);
    _deletedCustomers.clear();
    _deletedCustomers.addAll(deletedCustomers);
    _deletedOperations.clear();
    _deletedOperations.addAll(deletedOperations);

    _groupStarts.clear();
    if (groupStarts != null) _groupStarts.addAll(groupStarts);
    if (previousStatuses != null) {
      _previousStatuses.clear();
      _previousStatuses.addAll(previousStatuses);
    }

    // يحافظ على المفاتيح والتواريخ المحفوظة، ويملأ الناقص فقط (نسخ قديمة)،
    // ويعيد بناء مرآة _operationBatchMap من readyGroupKey.
    _migrateGroups();

    _retiredSerials.clear();
    if (retiredSerials != null) _retiredSerials.addAll(retiredSerials);
    int maxSerial = _serialCounter;
    for (final o in [..._operations, ..._deletedOperations]) {
      final n = _serialNumberOf(o.serial);
      if (n > maxSerial) maxSerial = n;
    }
    for (final s in _retiredSerials) {
      final n = _serialNumberOf(s);
      if (n > maxSerial) maxSerial = n;
    }
    _serialCounter = maxSerial;

    if (storeName.isNotEmpty) _storeName = storeName;
    if (whatsappTemplate.isNotEmpty) _whatsappTemplate = whatsappTemplate;
    for (final c in _customers) {
      _recalculateStatsForCustomer(c.id);
    }
    notifyListeners();
    return true;
  }
}
