import 'dart:typed_data';
import 'printer_profile.dart';
import '../sticker_size.dart';

/// تعريف طابعة Phomemo M110.
///
/// المواصفات:
/// - ورق 50×30 ملم، دقة 203 DPI = 8 نقاط/ملم → 384×240 بكسل
/// - 48 بايت لكل صف (384 ~/ 8)
/// - كثافة قابلة للضبط من 1 إلى 15 (افتراضي 8)
/// - أوامر TSPL مباشرة
class PhomemoM110Profile extends PrinterProfile {
  const PhomemoM110Profile();

  @override
  String get id => 'phomemo_m110';

  @override
  String get displayName => 'Phomemo M110';

  @override
  double get paperWidthMm => 50;

  @override
  double get paperHeightMm => 30;

  @override
  int get dotsPerMm => 8;

  @override
  int get densityMin => 1;

  @override
  int get densityMax => 15;

  @override
  int get densityDefault => 8;

  @override
  bool matchesDeviceName(String name) {
    final lower = name.toLowerCase();
    return lower.contains('m110') || lower.contains('phomemo');
  }

  @override
  Uint8List buildPrintCommand({
    required Uint8List bitmapBytes,
    required int density,
  }) {
    final clamped = density.clamp(densityMin, densityMax);
    const width = 48; // عرض رأس الطباعة كاملاً (الملصق في وسطه)
    final rows = StickerSizes.active.heightPx;

    final builder = BytesBuilder(copy: false);
    builder.add([0x1B, 0x4E, 0x0D, 0x05]); // السرعة 5 (الأسرع)
    builder.add([0x1B, 0x4E, 0x04, clamped]); // الغمقان
    builder.add([0x1F, 0x11, 0x0A]); // ورق ملصقات بفواصل
    builder.add([
      0x1D, 0x76, 0x30, 0x00,
      width & 0xFF, (width >> 8) & 0xFF,
      rows & 0xFF, (rows >> 8) & 0xFF,
    ]); // ترويسة الصورة
    builder.add(bitmapBytes); // الصورة نفسها
    builder.add([0x1F, 0xF0, 0x05, 0x00]); // إنهاء
    builder.add([0x1F, 0xF0, 0x03, 0x00]); // سحب الورق للستيكر الجاي
    return builder.toBytes();
  }
}
