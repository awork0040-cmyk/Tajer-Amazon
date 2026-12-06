import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'printer_service.dart';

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

  factory StickerTemplate.defaults() {
    return StickerTemplate(
      elements: [
        TemplateElement(id: 'qr', type: 'qr', x: 16, y: 36, scale: 1.5, isQr: true),
        TemplateElement(id: 'store', type: 'storeName', x: 170, y: 22, scale: 1.0, isBold: true),
        TemplateElement(id: 'customer', type: 'customerName', x: 170, y: 62, scale: 1.1),
        TemplateElement(id: 'serial', type: 'serialNumber', x: 170, y: 102, scale: 0.85),
        TemplateElement(id: 'price', type: 'price', x: 170, y: 140, scale: 1.3, isBold: true),
      ],
    );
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

class TemplateService {
  TemplateService._();
  static final TemplateService instance = TemplateService._();

  static const String _prefKey = 'sticker_template_v1';

  static const int stickerWidth = 384;
  static const int stickerHeight = 240;
  static const int bytesPerRow = stickerWidth ~/ 8;

  static const double minScale = 0.4;
  static const double maxScale = 3.0;

  StickerTemplate _template = StickerTemplate.defaults();
  bool _loaded = false;

  StickerTemplate get template => _template;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _template = StickerTemplate.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        _template = StickerTemplate.defaults();
      }
    }
  }

  Future<void> save(StickerTemplate t) async {
    _template = t;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, jsonEncode(t.toJson()));
  }

  Future<void> resetToDefaults() async {
    _template = StickerTemplate.defaults();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, jsonEncode(_template.toJson()));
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
    for (final el in _template.elements) {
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