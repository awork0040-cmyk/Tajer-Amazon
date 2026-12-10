import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:qr/qr.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'printers/printer_profile.dart';
import 'printers/printer_registry.dart';
import 'sticker_size.dart';
import 'template_service.dart';

class StickerElementConfig {
  final String id;
  final String type; // 'qr', 'customerName', 'serialNumber', 'price', 'storeName'
  final String value;
  final bool enabled;
  final double x; // نسبة أو إحداثي ضمن 0..384
  final double y; // ضمن 0..240
  final double scale; // حجم العنصر
  final double opacity; // 0.0 .. 1.0
  final bool isBold;

  const StickerElementConfig({
    required this.id,
    required this.type,
    required this.value,
    this.enabled = true,
    this.x = 0,
    this.y = 0,
    this.scale = 1.0,
    this.opacity = 1.0,
    this.isBold = false,
  });
}

class PrinterService extends ChangeNotifier {
  PrinterService._();
  static final PrinterService instance = PrinterService._();

  static const String _prefPrinterId = 'saved_printer_id';
  static const String _prefPrinterName = 'saved_printer_name';

  static const int stickerWidthPx = 384; // 50mm * 8 dots/mm (203 DPI)
  static const int stickerHeightPx = 240; // 30mm * 8 dots/mm (203 DPI)
  static const int bytesPerRow = stickerWidthPx ~/ 8; // 48 bytes

  BluetoothDevice? _connectedDevice;
  BluetoothCharacteristic? _writeCharacteristic;
  StreamSubscription<BluetoothConnectionState>? _connectionSubscription;

  /// البروفايل النشط للطابعة المتصلة حالياً.
  PrinterProfile? _activeProfile;

  String? _savedPrinterId;
  String? _savedPrinterName;
  bool _isBusy = false;
  bool _isPrinting = false;
  bool _userInitiatedDisconnect = false;
  bool _reconnecting = false;
  bool _disposed = false;

  bool get isConnected => _connectedDevice != null && _writeCharacteristic != null;
  bool get isBusy => _isBusy;
  bool get isPrinting => _isPrinting;
  String? get connectedPrinterName => _connectedDevice?.platformName.isNotEmpty == true
      ? _connectedDevice!.platformName
      : (_savedPrinterName ?? (isConnected ? 'Phomemo M110' : null));
  String? get savedPrinterName => _savedPrinterName;

  PrinterProfile? get activeProfile => _activeProfile;

  void _clearConnectionState({bool notify = true}) {
    _connectionSubscription?.cancel();
    _connectionSubscription = null;
    _connectedDevice = null;
    _writeCharacteristic = null;
    _activeProfile = null;
    if (notify) {
      notifyListeners();
    }
  }

  Future<void> loadSavedPrinter({bool autoConnect = false, int timeoutSeconds = 8}) async {
    final prefs = await SharedPreferences.getInstance();
    _savedPrinterId = prefs.getString(_prefPrinterId);
    _savedPrinterName = prefs.getString(_prefPrinterName);
    notifyListeners();

    if (autoConnect && _savedPrinterId != null && _savedPrinterId!.isNotEmpty) {
      final device = BluetoothDevice.fromId(_savedPrinterId!);
      await connect(device, timeoutSeconds: timeoutSeconds, showBusy: false);
    }
  }

  Future<bool> requestPermissions() async {
    if (kIsWeb) return true;
    if (defaultTargetPlatform != TargetPlatform.android) return true;

    int sdkInt = 0;
    try {
      final info = await DeviceInfoPlugin().androidInfo;
      sdkInt = info.version.sdkInt;
    } catch (_) {
      final statuses = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.locationWhenInUse,
      ].request();
      return (statuses[Permission.bluetoothScan]?.isGranted ?? false) &&
          (statuses[Permission.bluetoothConnect]?.isGranted ?? false);
    }

    if (sdkInt >= 31) {
      final statuses = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
      ].request();
      return (statuses[Permission.bluetoothScan]?.isGranted ?? false) &&
          (statuses[Permission.bluetoothConnect]?.isGranted ?? false);
    }

    if (sdkInt >= 23) {
      final status = await Permission.locationWhenInUse.request();
      return status.isGranted;
    }

    return true;
  }

  bool _cancelScan = false;

  /// يوقف البحث الجاري فوراً (يُستدعى عند الاتصال بطابعة).
  Future<void> cancelScan() async {
    _cancelScan = true;
    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}
  }

  Future<List<ScanResult>> scanPrinters({
    int timeoutSeconds = 5,
    void Function(List<ScanResult>)? onUpdate,
  }) async {
    final granted = await requestPermissions();
    if (!granted) return [];

    final adapterState = await FlutterBluePlus.adapterState.first;
    if (adapterState != BluetoothAdapterState.on) {
      try {
        await FlutterBluePlus.turnOn();
      } catch (_) {
        return [];
      }
    }

    _cancelScan = false;
    final Map<String, ScanResult> found = {};

    List<ScanResult> sortedList() {
      final list = found.values.toList();
      list.sort((a, b) {
        final aName = a.device.platformName.toLowerCase();
        final bName = b.device.platformName.toLowerCase();
        final aMatch = PrinterRegistry.allProfiles.any((p) => p.matchesDeviceName(aName));
        final bMatch = PrinterRegistry.allProfiles.any((p) => p.matchesDeviceName(bName));
        if (aMatch && !bMatch) return -1;
        if (!aMatch && bMatch) return 1;
        return aName.compareTo(bName);
      });
      return list;
    }

    final subscription = FlutterBluePlus.scanResults.listen((results) {
      bool changed = false;
      for (final r in results) {
        final name = r.device.platformName.trim();
        if (name.isEmpty) continue;
        if (!found.containsKey(r.device.remoteId.str)) changed = true;
        found[r.device.remoteId.str] = r;
      }
      if (changed && onUpdate != null) onUpdate(sortedList());
    });

    try {
      await FlutterBluePlus.startScan(timeout: Duration(seconds: timeoutSeconds));
      final end = DateTime.now().add(Duration(seconds: timeoutSeconds));
      while (!_cancelScan && DateTime.now().isBefore(end)) {
        await Future.delayed(const Duration(milliseconds: 200));
      }
    } finally {
      try {
        await FlutterBluePlus.stopScan();
      } catch (_) {}
      await subscription.cancel();
    }

    return sortedList();
  }

  Future<bool> connect(
    BluetoothDevice device, {
    int timeoutSeconds = 10,
    bool showBusy = true,
  }) async {
    if (showBusy) {
      _isBusy = true;
      notifyListeners();
    }

    try {
      if (_connectedDevice != null && _connectedDevice!.remoteId != device.remoteId) {
        try {
          await _connectedDevice!.disconnect();
        } catch (_) {}
      }

      _clearConnectionState(notify: false);

      await device.connect(
        timeout: Duration(seconds: timeoutSeconds),
        autoConnect: false,
      );

      final services = await device.discoverServices();
      final List<String> writableList = [];
      BluetoothCharacteristic? preferredChar;
      BluetoothCharacteristic? fallbackChar;

      for (final service in services) {
        for (final char in service.characteristics) {
          final uuid = char.uuid.toString().toLowerCase();
          final canWrite = char.properties.write || char.properties.writeWithoutResponse;
          if (!canWrite) continue;
          writableList.add(uuid);

          if (uuid.contains('ff02') || uuid.contains('2af1')) {
            preferredChar = char;
            break;
          }
          fallbackChar ??= char;
        }
        if (preferredChar != null) break;
      }

      final targetChar = preferredChar ?? fallbackChar;
      if (targetChar == null) {
        try {
          await device.disconnect();
        } catch (_) {}
        _clearConnectionState(notify: false);
        return false;
      }

      _connectedDevice = device;
      _writeCharacteristic = targetChar;
      // الاستماع للقناة ff03: مطلوب حتى تقبل الطابعة الأوامر
      try {
        for (final s in services) {
          for (final c in s.characteristics) {
            if (c.uuid.toString().toLowerCase().contains('ff03') &&
                c.properties.notify) {
              await c.setNotifyValue(true);
            }
          }
        }
        await Future.delayed(const Duration(milliseconds: 300));
      } catch (_) {}
      _channelInfo = 'الباب المستخدم: ${targetChar.uuid.toString()}\nكل الأبواب القابلة للكتابة: ${writableList.join(' , ')}\nإرسال بدون رد: ${targetChar.properties.writeWithoutResponse}';

      final name = device.platformName.trim().isNotEmpty
          ? device.platformName.trim()
          : 'Phomemo M110';

      _activeProfile = PrinterRegistry.findProfileForDevice(name);

      _connectionSubscription = device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          if (_connectedDevice?.remoteId == device.remoteId) {
            final wasUserInitiated = _userInitiatedDisconnect;
            _clearConnectionState(notify: true);
            if (!wasUserInitiated && !_reconnecting) {
              _tryReconnect(device, timeoutSeconds: timeoutSeconds);
            }
          }
        }
      });

      _savedPrinterId = device.remoteId.str;
      _savedPrinterName = name;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefPrinterId, _savedPrinterId!);
      await prefs.setString(_prefPrinterName, _savedPrinterName!);

      return true;
    } catch (_) {
      _clearConnectionState(notify: false);
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// محاولة إعادة الاتصال التلقائي بعد انقطاع غير متوقع.
  /// 3 محاولات بفاصل 3 ثوانٍ. تفشل بصمت، والمستخدم يستطيع البحث يدوياً.
  Future<void> _tryReconnect(
    BluetoothDevice device, {
    int timeoutSeconds = 10,
  }) async {
    if (_reconnecting) return;
    _reconnecting = true;
    try {
      for (int attempt = 1; attempt <= 3; attempt++) {
        await Future.delayed(const Duration(seconds: 3));
        if (_disposed) return;
        if (_connectedDevice != null) break; // عاد الاتصال بطريقة أخرى
        final ok = await connect(
          device,
          timeoutSeconds: timeoutSeconds,
          showBusy: false,
        );
        if (ok) break;
      }
    } finally {
      _reconnecting = false;
    }
  }

  Future<void> disconnect() async {
    _isBusy = true;
    _userInitiatedDisconnect = true;
    notifyListeners();
    try {
      await _connectedDevice?.disconnect();
    } catch (_) {}
    _clearConnectionState(notify: false);
    _isBusy = false;
    _userInitiatedDisconnect = false;
    notifyListeners();
  }

  Future<void> forgetPrinter() async {
    _userInitiatedDisconnect = true;
    await disconnect();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefPrinterId);
    await prefs.remove(_prefPrinterName);
    _savedPrinterId = null;
    _savedPrinterName = null;
    notifyListeners();
  }

  String? _lastError;
  String? get lastError => _lastError;
  String? _channelInfo;
  String? get channelInfo => _channelInfo;

  Future<bool> writeBytes(
    Uint8List data, {
    int headLen = 0,
    int tailLen = 0,
  }) async {
    _lastError = null;
    final char = _writeCharacteristic;
    final device = _connectedDevice;
    if (!isConnected || char == null || device == null) {
      _lastError = 'الطابعة غير متصلة';
      return false;
    }
    try {
      // الاستماع لـ ff03 قبل كل طباعة (مثل التجربة الناجحة T4)
      final services = await device.discoverServices();
      for (final s in services) {
        for (final c in s.characteristics) {
          if (c.uuid.toString().toLowerCase().contains('ff03') &&
              c.properties.notify) {
            await c.setNotifyValue(true);
          }
        }
      }
      await Future.delayed(const Duration(milliseconds: 300));

      final withoutResponse = char.properties.writeWithoutResponse;

      Future<void> sendPart(Uint8List part) async {
        for (int i = 0; i < part.length; i += 128) {
          final end = (i + 128 < part.length) ? i + 128 : part.length;
          await char.write(
            part.sublist(i, end),
            withoutResponse: withoutResponse,
          );
          await Future.delayed(const Duration(milliseconds: 20));
        }
      }

      if (headLen > 0 && tailLen > 0 && data.length > headLen + tailLen) {
        await sendPart(data.sublist(0, headLen));
        await Future.delayed(const Duration(milliseconds: 300));
        await sendPart(data.sublist(headLen, data.length - tailLen));
        await Future.delayed(const Duration(milliseconds: 300));
        await sendPart(data.sublist(data.length - tailLen));
      } else {
        await sendPart(data);
      }
      return true;
    } catch (e) {
      _lastError = e.toString();
      try {
        final state = await _connectedDevice?.connectionState.first;
        if (state == BluetoothConnectionState.disconnected) {
          _clearConnectionState(notify: true);
        }
      } catch (_) {}
      return false;
    }
  }

  Future<Uint8List> renderStickerMonochrome384x240(
    List<StickerElementConfig> elements, {
    int luminanceThreshold = 190,
  }) async {
    final size = StickerSizes.active;
    final int w = size.widthPx;
    final int h = size.heightPx;
    final int offX = size.offsetX;

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(
      recorder,
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
    );

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Paint()..color = const Color(0xFFFFFFFF),
    );

    for (final el in elements) {
      if (!el.enabled) continue;
      final clampedOpacity = el.opacity.clamp(0.0, 1.0);
      if (clampedOpacity <= 0) continue;

      final paintColor = Color.fromRGBO(0, 0, 0, clampedOpacity);

      if (el.type == 'qr') {
        if (el.value.trim().isEmpty) continue;
        final qrCode = QrCode.fromData(
          data: el.value.trim(),
          errorCorrectLevel: QrErrorCorrectLevel.M,
        );
        final qrImage = QrImage(qrCode);
        final moduleCount = qrImage.moduleCount;
        final double qrSize = (88.0 * el.scale.clamp(0.4, 3.0))
            .clamp(24.0, h.toDouble() - 16.0)
            .toDouble();
        final double moduleSize = qrSize / moduleCount;
        final double startX =
            el.x.clamp(0.0, math.max(0.0, w - qrSize)).toDouble();
        final double startY =
            el.y.clamp(0.0, math.max(0.0, h - qrSize)).toDouble();

        canvas.drawRect(
          Rect.fromLTWH(startX - 2, startY - 2, qrSize + 4, qrSize + 4),
          Paint()..color = const Color(0xFFFFFFFF),
        );

        final modulePaint = Paint()..color = paintColor;
        for (int row = 0; row < moduleCount; row++) {
          for (int col = 0; col < moduleCount; col++) {
            if (qrImage.isDark(row, col)) {
              canvas.drawRect(
                Rect.fromLTWH(
                  startX + col * moduleSize,
                  startY + row * moduleSize,
                  moduleSize + 0.35,
                  moduleSize + 0.35,
                ),
                modulePaint,
              );
            }
          }
        }
      } else {
        if (el.value.trim().isEmpty) continue;
        final double fontSize =
            (22.0 * el.scale.clamp(0.5, 3.0)).clamp(10.0, 72.0).toDouble();
        final textPainter = TextPainter(
          text: TextSpan(
            text: el.value.trim(),
            style: TextStyle(
              color: paintColor,
              fontSize: fontSize,
              fontWeight: el.isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          textDirection: TextDirection.rtl,
          maxLines: 2,
          ellipsis: '...',
        )..layout(
            maxWidth: math.max(
                40.0, w - el.x.clamp(0.0, math.max(0.0, w - 40.0)).toDouble()));

        final Offset pos = Offset(
          el.x.clamp(0.0, math.max(0.0, w - textPainter.width)).toDouble(),
          el.y.clamp(0.0, math.max(0.0, h - textPainter.height)).toDouble(),
        );
        // رسم النص مرتين بفارق نصف نقطة لتثخينه قليلاً حتى لا تضيع نقاطه
        textPainter.paint(canvas, pos);
        textPainter.paint(canvas, pos + const Offset(0.6, 0));
      }
    }

    final picture = recorder.endRecording();
    final ui.Image image = await picture.toImage(w, h);
    final ByteData? rgbaData =
        await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();

    // الصورة المرسلة للطابعة بعرض الرأس كاملاً (48 بايت)، والملصق في وسطها.
    final Uint8List monoBytes = Uint8List(bytesPerRow * h);
    if (rgbaData == null) return monoBytes;

    final Uint8List rgba = rgbaData.buffer.asUint8List();
    for (int y = 0; y < h; y++) {
      for (int xByte = 0; xByte < bytesPerRow; xByte++) {
        int byteVal = 0;
        for (int bit = 0; bit < 8; bit++) {
          final int px = xByte * 8 + bit - offX;
          if (px < 0 || px >= w) continue;
          final int idx = (y * w + px) * 4;
          final int r = rgba[idx];
          final int g = rgba[idx + 1];
          final int b = rgba[idx + 2];
          final int a = rgba[idx + 3];

          final double lum = (0.299 * r + 0.587 * g + 0.114 * b) * (a / 255.0) +
              255.0 * (1.0 - a / 255.0);

          if (lum < luminanceThreshold) {
            byteVal |= (1 << (7 - bit));
          }
        }
        monoBytes[y * bytesPerRow + xByte] = byteVal;
      }
    }

    return monoBytes;
  }

  /// يحوّل الصورة المرسلة للطابعة إلى صورة معاينة بحجم الملصق الفعلي.
  /// المعاينة والطباعة تأخذان نفس النقاط، فيتطابقان تماماً.
  Future<ui.Image> monoToPreviewImage(Uint8List mono) {
    final size = StickerSizes.active;
    final int w = size.widthPx;
    final int h = size.heightPx;
    final int offX = size.offsetX;
    final rgba = Uint8List(w * h * 4);
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final int bx = x + offX;
        final isBlack =
            ((mono[y * bytesPerRow + (bx ~/ 8)] >> (7 - (bx % 8))) & 1) == 1;
        final int v = isBlack ? 0 : 255;
        final int idx = (y * w + x) * 4;
        rgba[idx] = v;
        rgba[idx + 1] = v;
        rgba[idx + 2] = v;
        rgba[idx + 3] = 255;
      }
    }
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(rgba, w, h, ui.PixelFormat.rgba8888, completer.complete);
    return completer.future;
  }

  /// طباعة ملصق فعلي عبر قائمة العناصر والكثافة (1..15).
  /// يطبّق خيارات القلب من القالب المحفوظ قبل إرسال البايتات.
  Future<bool> printStickerElements(
    List<StickerElementConfig> elements, {
    int density = 8,
  }) async {
    if (!isConnected) return false;
    if (_isPrinting) return false; // منع تراكب طبعات متتالية

    _isPrinting = true;
    notifyListeners();
    try {
      final profile = _activeProfile ?? PrinterRegistry.defaultProfile;
      final clampedDensity = density.clamp(profile.densityMin, profile.densityMax);
      final mono = await renderStickerMonochrome384x240(elements);
      final payload = profile.buildPrintCommand(
        bitmapBytes: mono,
        density: clampedDensity,
      );
      return await writeBytes(payload, headLen: 11, tailLen: 8);
    } finally {
      _isPrinting = false;
      notifyListeners();
    }
  }

  /// تجارب تشخيص: تطبع 6 ملصقات بـ 6 طرق مختلفة، على كل ملصق رمز (T1..T6).
  Future<String> runPrintDiagnostics({int density = 8}) async {
    final char = _writeCharacteristic;
    final device = _connectedDevice;
    if (!isConnected || char == null || device == null) {
      return 'الطابعة غير متصلة';
    }
    if (_isPrinting) return 'الطابعة مشغولة';

    _isPrinting = true;
    notifyListeners();
    final log = StringBuffer();
    try {
      final d = density.clamp(1, 15);
      final header = Uint8List.fromList(
          [0x1B, 0x4E, 0x0D, 0x05, 0x1B, 0x4E, 0x04, d, 0x1F, 0x11, 0x0A]);
      final headerNoMedia =
          Uint8List.fromList([0x1B, 0x4E, 0x0D, 0x05, 0x1B, 0x4E, 0x04, d]);
      final footer =
          Uint8List.fromList([0x1F, 0xF0, 0x05, 0x00, 0x1F, 0xF0, 0x03, 0x00]);
      final wake = Uint8List.fromList([0x1B, 0x40]);

      Future<Uint8List> raster(String label) async {
        final mono = await renderStickerMonochrome384x240([
          StickerElementConfig(
            id: 'diag',
            type: 'storeName',
            value: label,
            x: 30,
            y: 60,
            scale: 3.0,
            isBold: true,
          ),
        ]);
        final head = Uint8List.fromList([
          0x1D, 0x76, 0x30, 0x00,
          bytesPerRow & 0xFF, (bytesPerRow >> 8) & 0xFF,
          stickerHeightPx & 0xFF, (stickerHeightPx >> 8) & 0xFF,
        ]);
        return Uint8List.fromList([...head, ...mono]);
      }

      Future<String?> send(Uint8List data,
          {int chunk = 128, int delayMs = 20, bool? noResp}) async {
        try {
          final wo = noResp ?? char.properties.writeWithoutResponse;
          for (int i = 0; i < data.length; i += chunk) {
            final end = (i + chunk < data.length) ? i + chunk : data.length;
            await char.write(data.sublist(i, end), withoutResponse: wo);
            await Future.delayed(Duration(milliseconds: delayMs));
          }
          return null;
        } catch (e) {
          return e.toString();
        }
      }

      Future<String?> threeBatch(String label,
          {int pauseMs = 300,
          bool withWake = false,
          Uint8List? hdr,
          bool? noResp}) async {
        String? e;
        if (withWake) {
          e = await send(wake, noResp: noResp);
          if (e != null) return e;
          await Future.delayed(const Duration(milliseconds: 500));
        }
        e = await send(hdr ?? header, noResp: noResp);
        if (e != null) return e;
        await Future.delayed(Duration(milliseconds: pauseMs));
        e = await send(await raster(label), noResp: noResp);
        if (e != null) return e;
        await Future.delayed(Duration(milliseconds: pauseMs));
        return await send(footer, noResp: noResp);
      }

      Future<void> step(
          int n, String title, Future<String?> Function() body) async {
        final err = await body();
        log.writeln('$n) $title: ${err == null ? "أُرسلت" : "فشلت: $err"}');
        await Future.delayed(const Duration(seconds: 5));
      }

      await step(1, 'ثلاث دفعات مع وقفات', () => threeBatch('T1'));

      await step(2, 'دفعة وحدة بطيئة', () async {
        final all = Uint8List.fromList(
            [...header, ...(await raster('T2')), ...footer]);
        return await send(all, chunk: 100, delayMs: 30);
      });

      await step(3, 'أمر إيقاظ + وقفات طويلة',
          () => threeBatch('T3', pauseMs: 800, withWake: true));

      await step(4, 'مع الاستماع للقناة ff03', () async {
        try {
          final services = await device.discoverServices();
          for (final s in services) {
            for (final c in s.characteristics) {
              if (c.uuid.toString().toLowerCase().contains('ff03') &&
                  c.properties.notify) {
                await c.setNotifyValue(true);
              }
            }
          }
        } catch (e) {
          log.writeln('   (تعذر الاستماع: $e)');
        }
        await Future.delayed(const Duration(milliseconds: 300));
        return await threeBatch('T4');
      });

      await step(5, 'بدون أمر نوع الورق',
          () => threeBatch('T5', hdr: headerNoMedia));

      await step(6, 'إرسال مع رد', () async {
        if (!char.properties.write) return 'غير مدعوم من الطابعة';
        return await threeBatch('T6', noResp: false);
      });

      return log.toString();
    } finally {
      _isPrinting = false;
      notifyListeners();
    }
  }

  /// طباعة ملصق اختبار: نفس قالب الحجم المختار بقيم تجريبية.
  Future<bool> printTestLabel({int density = 8}) async {
    if (!isConnected) return false;
    if (_isPrinting) return false;

    _isPrinting = true;
    notifyListeners();
    try {
      await TemplateService.instance.load();
      final profile = _activeProfile ?? PrinterRegistry.defaultProfile;
      final clampedDensity = density.clamp(profile.densityMin, profile.densityMax);
      final testElements = TemplateService.instance.buildElementsForOperation(
        serial: 'TA1-0000',
        customerName: 'اسم العميل',
        amount: 25000,
        storeName: 'اسم المتجر',
        isGift: false,
      );
      final mono = await renderStickerMonochrome384x240(testElements);
      final payload = profile.buildPrintCommand(
        bitmapBytes: mono,
        density: clampedDensity,
      );
      return await writeBytes(payload, headLen: 11, tailLen: 8);
    } finally {
      _isPrinting = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _connectionSubscription?.cancel();
    super.dispose();
  }
}
