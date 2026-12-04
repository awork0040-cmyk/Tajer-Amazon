enum OperationStatus {
  unconfirmed,
  confirmed,
  outForDelivery,
  delivered,
  deleted,
}

class Operation {
  final String id;
  final String serial;
  final String customerId;
  final String customerName;
  final int amount;
  final bool isGift;
  final OperationStatus status;
  final DateTime createdAt;
  final DateTime? deliveredAt;
  final List<String> racks;
  final int batchIndex;
  final DateTime? deletedAt;

  /// وقت انتقال الطلب إلى حالة "جاهز" (confirmed).
  final DateTime? confirmedAt;

  /// وقت تسليم الطلب للسائق (outForDelivery).
  final DateTime? outForDeliveryAt;

  /// مفاتيح مجموعات البطاقات لكل مرحلة. تاريخ بداية كل مجموعة
  /// محفوظ بشكل مستقل في DataService (groupStarts) وليس مشتقاً من العمليات.
  final String? newGroupKey;
  final String? readyGroupKey;
  final String? deliveryGroupKey;
  final String? deliveredGroupKey;

  /// معرّف "حذف بطاقة": الطلبات المحذوفة معاً كبطاقة واحدة تشترك فيه،
  /// فتظهر بالسلة عنصراً واحداً وتُستعاد كلها معاً. null = حذف طلب مفرد.
  final String? deletedBatchId;

  const Operation({
    required this.id,
    required this.serial,
    required this.customerId,
    required this.customerName,
    required this.amount,
    this.isGift = false,
    required this.status,
    required this.createdAt,
    this.deliveredAt,
    this.racks = const [],
    this.batchIndex = 0,
    this.deletedAt,
    this.confirmedAt,
    this.outForDeliveryAt,
    this.newGroupKey,
    this.readyGroupKey,
    this.deliveryGroupKey,
    this.deliveredGroupKey,
    this.deletedBatchId,
  });

  Operation copyWith({
    String? id,
    String? serial,
    String? customerId,
    String? customerName,
    int? amount,
    bool? isGift,
    OperationStatus? status,
    DateTime? createdAt,
    DateTime? deliveredAt,
    List<String>? racks,
    int? batchIndex,
    DateTime? deletedAt,
    DateTime? confirmedAt,
    DateTime? outForDeliveryAt,
    String? newGroupKey,
    String? readyGroupKey,
    String? deliveryGroupKey,
    String? deliveredGroupKey,
    bool clearDeletedAt = false,
    String? deletedBatchId,
    bool clearDeletedBatchId = false,
  }) {
    return Operation(
      id: id ?? this.id,
      serial: serial ?? this.serial,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      amount: amount ?? this.amount,
      isGift: isGift ?? this.isGift,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      racks: racks ?? this.racks,
      batchIndex: batchIndex ?? this.batchIndex,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      confirmedAt: confirmedAt ?? this.confirmedAt,
      outForDeliveryAt: outForDeliveryAt ?? this.outForDeliveryAt,
      newGroupKey: newGroupKey ?? this.newGroupKey,
      readyGroupKey: readyGroupKey ?? this.readyGroupKey,
      deliveryGroupKey: deliveryGroupKey ?? this.deliveryGroupKey,
      deliveredGroupKey: deliveredGroupKey ?? this.deliveredGroupKey,
      deletedBatchId: clearDeletedBatchId ? null : (deletedBatchId ?? this.deletedBatchId),
    );
  }
}
