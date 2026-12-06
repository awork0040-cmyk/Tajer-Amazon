import 'dart:typed_data';
import 'printer_profile.dart';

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

    final header = 'SIZE 50 mm,30 mm\r\n'
        'GAP 2 mm,0\r\n'
        'DIRECTION 1\r\n'
        'REFERENCE 0,0\r\n'
        'DENSITY $clamped\r\n'
        'CLS\r\n'
        'BITMAP 0,0,$bytesPerRow,$heightPx,1,';
    const footer = '\r\nPRINT 1,1\r\n';

    final builder = BytesBuilder(copy: false);
    builder.add(header.codeUnits);
    builder.add(bitmapBytes);
    builder.add(footer.codeUnits);
    return builder.toBytes();
  }
}