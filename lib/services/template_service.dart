import 'dart:convert';
import 'dart:math' as math;
import 'package:shared_preferences/shared_preferences.dart';
import 'printer_service.dart';
import 'sticker_size.dart';

/// نتيجة فك تشفير حمولة QR.
enum QrDecodeStatus {
  valid,
  invalid,
  malformed,
}

class QrDecodeResult {
  final QrDecodeStatus status;
  final String? serial;
  const QrDecodeResult(this.status, [this.serial]);
}

class TemplateElement {
  final String id;
  final String type;
  double x;
  double y;
  double scale;
  double opacity;
  bool isBold;
  final bool isQr;

  TemplateElement({
    required this.id,
    required this.type,
    required this.x,
    required this.y,
    this.scale = 1.0,
    this.opacity = 1.0,
    this.isBold = false,
    this.isQr = false,
  });

  TemplateElement copyWith({
    String? id,
    String? type,
    double? x,
    double? y,
    double? scale,
    double? opacity,
    bool? isBold,
    bool? isQr,
  }) {
    return TemplateElement(
      id: id ?? this.id,
      type: type ?? this.type,
      x: x ?? this.x,
      y: y ?? this.y,
      scale: scale ?? this.scale,
      opacity: opacity ?? this.opacity,
      isBold: isBold ?? this.isBold,
      isQr: isQr ?? this.isQr,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'x': x,
        'y': y,
        'scale': scale,
        'opacity': opacity,
        'isBold': isBold,
        'isQr': isQr,
      };

  factory TemplateElement.fromJson(Map<String, dynamic> j) => TemplateElement(
        id: j['id'] as String,
        type: j['type'] as String,
        x: (j['x'] as num).toDouble(),
        y: (j['y'] as num).toDouble(),
        scale: (j['scale'] as num?)?.toDouble() ?? 1.0,
        opacity: (j['opacity'] as num?)?.toDouble() ?? 1.0,
        isBold: j['isBold'] as bool? ?? false,
        isQr: j['isQr'] as bool? ?? false,
      );
}

class StickerTemplate {
  final List<TemplateElement> elements;

  StickerTemplate({required this.elements});

  StickerTemplate copyWith({List<TemplateElement>? elements}) {
    return StickerTemplate(elements: elements ?? this.elements);
  }

  factory StickerTemplate.defaults([StickerSize? size]) {
    return StickerTemplate(elements: _defaultElements(size ?? StickerSizes.s50x30));
  }

  Map<String, dynamic> toJson() => {
        'elements': elements.map((e) => e.toJson()).toList(),
      };

  factory StickerTemplate.fromJson(Map<String, dynamic> j) {
    return StickerTemplate(
      elements: (j['elements'] as List)
          .map((e) => TemplateElement.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

// التصميم الأساسي للأحجام العريضة (مقاس 384x240 نقطة).
List<TemplateElement> _baseWideElements() => [
      TemplateElement(id: 'qr', type: 'qr', x: 192, y: 4, scale: 2.0, isQr: true),
      TemplateElement(id: 'serial', type: 'serialNumber', x: 234, y: 188, scale: 0.95),
      TemplateElement(id: 'store', type: 'storeName', x: 50, y: 14, scale: 1.0),
      TemplateElement(id: 'customer', type: 'customerName', x: 40, y: 70, scale: 1.25),
      TemplateElement(id: 'price', type: 'price', x: 52, y: 136, scale: 1.5, isBold: true),
    ];

List<TemplateElement> _defaultElements(StickerSize size) {
  final base = _baseWideElements();
  final k = math.min(size.widthPx / 384.0, size.heightPx / 240.0);
  if ((k - 1.0).abs() < 0.001) return base;
  final dx = (size.widthPx - 384.0 * k) / 2;
  final dy = (size.heightPx - 240.0 * k) / 2;
  return base
      .map((e) => e.copyWith(
            x: (e.x * k + dx).roundToDouble(),
            y: (e.y * k + dy).roundToDouble(),
            scale: (e.scale * k).clamp(e.isQr ? 0.4 : 0.5, 3.0).toDouble(),
          ))
      .toList();
}

class TemplateService {
  TemplateService._();
  static final TemplateService instance = TemplateService._();

  static const String _prefKeyV1 = 'sticker_template_v1';
  static const String _prefKeyPrefix = 'sticker_template_v2_';
  static const String _prefActiveSize = 'sticker_active_size';

  // عرض رأس الطباعة (ثابت). أما مقاس كل ملصق فيأتي من الحجم المختار.
  static const int stickerWidth = 384;
  static const int stickerHeight = 240;
  static const int bytesPerRow = stickerWidth ~/ 8;

  static const double minScale = 0.4;
  static const double maxScale = 3.0;

  final Map<String, StickerTemplate> _templates = {};
  Future<void>? _loading;

  StickerTemplate get template => templateFor(StickerSizes.active);

  StickerTemplate templateFor(StickerSize size) =>
      _templates[size.id] ?? StickerTemplate.defaults(size);

  Future<void> load() => _loading ??= _doLoad();

  Future<void> _doLoad() async {
    final prefs = await SharedPreferences.getInstance();
    StickerSizes.active = StickerSizes.byId(prefs.getString(_prefActiveSize));
    for (final size in StickerSizes.all) {
      String? raw = prefs.getString('$_prefKeyPrefix${size.id}');
      // القالب القديم (قبل الأحجام) يصير قالب 50x30.
      if (raw == null && size.id == '50x30') {
        raw = prefs.getString(_prefKeyV1);
      }
      StickerTemplate? t;
      if (raw != null && raw.isNotEmpty) {
        try {
          t = StickerTemplate.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        } catch (_) {
          t = null;
        }
      }
      _templates[size.id] = t ?? StickerTemplate.defaults(size);
    }
  }

  Future<void> setActiveSize(StickerSize size) async {
    StickerSizes.active = size;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefActiveSize, size.id);
  }

  Future<void> save(StickerTemplate t, {StickerSize? size}) async {
    final s = size ?? StickerSizes.active;
    _templates[s.id] = t;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefKeyPrefix${s.id}', jsonEncode(t.toJson()));
  }

  Future<void> resetToDefaults({StickerSize? size}) async {
    final s = size ?? StickerSizes.active;
    await save(StickerTemplate.defaults(s), size: s);
  }

  String computeChecksum(String serial) {
    int sum = 0;
    for (final codeUnit in serial.codeUnits) {
      sum += codeUnit;
    }
    final mod = sum % 1000;
    return mod.toString().padLeft(3, '0');
  }

  String encodeQrPayload(String serial) {
    return '$serial-${computeChecksum(serial)}';
  }

  QrDecodeResult tryDecodeQrPayload(String payload) {
    if (payload.isEmpty) {
      return const QrDecodeResult(QrDecodeStatus.malformed);
    }
    final lastDash = payload.lastIndexOf('-');
    if (lastDash <= 0 || lastDash >= payload.length - 1) {
      return const QrDecodeResult(QrDecodeStatus.malformed);
    }
    final serial = payload.substring(0, lastDash);
    final checksum = payload.substring(lastDash + 1);
    if (checksum.length != 3 || int.tryParse(checksum) == null) {
      return const QrDecodeResult(QrDecodeStatus.malformed);
    }
    final expected = computeChecksum(serial);
    if (expected != checksum) {
      return const QrDecodeResult(QrDecodeStatus.invalid);
    }
    return QrDecodeResult(QrDecodeStatus.valid, serial);
  }

  List<StickerElementConfig> buildElementsForOperation({
    required String serial,
    required String customerName,
    required int amount,
    required String storeName,
    required bool isGift,
  }) {
    final result = <StickerElementConfig>[];
    for (final el in template.elements) {
      String value;
      switch (el.type) {
        case 'qr':
          value = encodeQrPayload(serial);
          break;
        case 'customerName':
          value = customerName;
          break;
        case 'serialNumber':
          value = serial;
          break;
        case 'price':
          value = isGift ? 'هدية' : amount.toString();
          break;
        case 'storeName':
          value = storeName;
          break;
        default:
          value = '';
      }
      result.add(StickerElementConfig(
        id: el.id,
        type: el.type,
        value: value,
        enabled: true,
        x: el.x,
        y: el.y,
        scale: el.scale,
        opacity: el.opacity,
        isBold: el.isBold,
      ));
    }
    return result;
  }
}
