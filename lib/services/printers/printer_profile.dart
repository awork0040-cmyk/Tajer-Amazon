import 'dart:typed_data';

/// عقد (Interface) لكل طابعة يدعمها التطبيق.
///
/// أي طابعة جديدة تُضاف لاحقاً (Phomemo M120، Xprinter، Zebra، ...)
/// ترث من هذا الصنف وتُسجَّل في PrinterRegistry.
/// لا يجب أن يعرف PrinterService أي تفاصيل خاصة بطابعة معينة بعد اليوم.
abstract class PrinterProfile {
  const PrinterProfile();

  /// معرّف داخلي فريد، لا يظهر للمستخدم. أمثلة: 'phomemo_m110'.
  
  /// معرّف داخلي فريد، لا يظهر للمستخدم. أمثلة: 'phomemo_m110'.
  String get id;

  /// اسم واضح يظهر في السجلات/الواجهة. مثال: 'Phomemo M110'.
  String get displayName;

  /// عرض الورق بالمليمتر (مثال M110: 50).
  double get paperWidthMm;

  /// طول الورق بالمليمتر (مثال M110: 30).
  double get paperHeightMm;

  /// دقة الطباعة (نقاط/ملم). الحراري القياسي: 8.
  int get dotsPerMm;

  /// أقل كثافة مدعومة (M110: 1).
  int get densityMin;

  /// أعلى كثافة مدعومة (M110: 15).
  int get densityMax;

  /// الكثافة الافتراضية (M110: 8).
  int get densityDefault;

  /// عرض الصورة بالبكسل = paperWidthMm * dotsPerMm.
  int get widthPx => (paperWidthMm * dotsPerMm).round();

  /// طول الصورة بالبكسل = paperHeightMm * dotsPerMm.
  int get heightPx => (paperHeightMm * dotsPerMm).round();

  /// عدد البايتات في كل صف من صورة 1-bit = widthPx / 8.
  int get bytesPerRow => widthPx ~/ 8;

  /// هل اسم الجهاز المكتشف يطابق هذه الطابعة؟
  /// يُستخدم لترجيح الجهاز في قائمة البحث (وضع M110 فوق الأجهزة الأخرى).
  bool matchesDeviceName(String name);

  /// يبني حزمة البايتات الجاهزة للإرسال للطابعة.
  /// [bitmapBytes] صورة 1-bit بأبعاد widthPx × heightPx (أسود=1، أبيض=0).
  /// [density] يجب أن يكون محصوراً بين densityMin و densityMax.
  Uint8List buildPrintCommand({
    required Uint8List bitmapBytes,
    required int density,
  });
}