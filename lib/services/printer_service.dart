import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrinterService extends ChangeNotifier {
  PrinterService._();
  static final PrinterService instance = PrinterService._();

  static const String _prefPrinterId = 'saved_printer_id';
  static const String _prefPrinterName = 'saved_printer_name';

  BluetoothDevice? _connectedDevice;
  BluetoothCharacteristic? _writeCharacteristic;
  String? _savedPrinterId;
  String? _savedPrinterName;
  bool _isBusy = false;

  bool get isConnected => _connectedDevice != null && _writeCharacteristic != null;
  bool get isBusy => _isBusy;
  String? get connectedPrinterName => _connectedDevice?.platformName.isNotEmpty == true
      ? _connectedDevice!.platformName
      : (_savedPrinterName ?? (isConnected ? 'Phomemo M110' : null));
  String? get savedPrinterName => _savedPrinterName;

  /// تحميل الطابعة المحفوظة مسبقاً (اختيارياً محاولة اتصال صامت)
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

  /// طلب صلاحيات البلوتوث المطلوبة في أندرويد
  Future<bool> requestPermissions() async {
    final statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();

    final scanOk = statuses[Permission.bluetoothScan]?.isGranted ?? false;
    final connectOk = statuses[Permission.bluetoothConnect]?.isGranted ?? false;
    return scanOk && connectOk;
  }

  /// البحث عن أجهزة البلوتوث القريبة
  Future<List<ScanResult>> scanPrinters({int timeoutSeconds = 5}) async {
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

    final Map<String, ScanResult> found = {};
    final subscription = FlutterBluePlus.scanResults.listen((results) {
      for (final r in results) {
        final name = r.device.platformName.trim();
        if (name.isNotEmpty) {
          found[r.device.remoteId.str] = r;
        }
      }
    });

    try {
      await FlutterBluePlus.startScan(timeout: Duration(seconds: timeoutSeconds));
      await Future.delayed(Duration(seconds: timeoutSeconds));
    } finally {
      try {
        await FlutterBluePlus.stopScan();
      } catch (_) {}
      await subscription.cancel();
    }

    final list = found.values.toList();
    // تقديم طابعات M110 / Phomemo لأعلى القائمة
    list.sort((a, b) {
      final aName = a.device.platformName.toLowerCase();
      final bName = b.device.platformName.toLowerCase();
      final aIsM110 = aName.contains('m110') || aName.contains('phomemo');
      final bIsM110 = bName.contains('m110') || bName.contains('phomemo');
      if (aIsM110 && !bIsM110) return -1;
      if (!aIsM110 && bIsM110) return 1;
      return aName.compareTo(bName);
    });
    return list;
  }

  /// الاتصال بطابعة البلوتوث واكتشاف قناة الكتابة (خصوصاً M110)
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

      await device.connect(
        timeout: Duration(seconds: timeoutSeconds),
        autoConnect: false,
      );

      final services = await device.discoverServices();
      BluetoothCharacteristic? preferredChar;
      BluetoothCharacteristic? fallbackChar;

      for (final service in services) {
        for (final char in service.characteristics) {
          final uuid = char.uuid.toString().toLowerCase();
          final canWrite = char.properties.write || char.properties.writeWithoutResponse;
          if (!canWrite) continue;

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
        await device.disconnect();
        _connectedDevice = null;
        _writeCharacteristic = null;
        return false;
      }

      _connectedDevice = device;
      _writeCharacteristic = targetChar;

      final name = device.platformName.trim().isNotEmpty
          ? device.platformName.trim()
          : 'Phomemo M110';
      _savedPrinterId = device.remoteId.str;
      _savedPrinterName = name;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefPrinterId, _savedPrinterId!);
      await prefs.setString(_prefPrinterName, _savedPrinterName!);

      return true;
    } catch (_) {
      _connectedDevice = null;
      _writeCharacteristic = null;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// قطع الاتصال الحالي فقط (مع بقاء الطابعة محفوظة)
  Future<void> disconnect() async {
    _isBusy = true;
    notifyListeners();
    try {
      await _connectedDevice?.disconnect();
    } catch (_) {}
    _connectedDevice = null;
    _writeCharacteristic = null;
    _isBusy = false;
    notifyListeners();
  }

  /// نسيان الطابعة المحفوظة وقطع الاتصال
  Future<void> forgetPrinter() async {
    await disconnect();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefPrinterId);
    await prefs.remove(_prefPrinterName);
    _savedPrinterId = null;
    _savedPrinterName = null;
    notifyListeners();
  }

  /// إرسال بايتات للطابعة على دفعات صغيرة لضمان الاستقرار
  Future<bool> writeBytes(Uint8List data) async {
    if (!isConnected) return false;
    try {
      const int chunkSize = 128;
      final char = _writeCharacteristic!;
      for (int i = 0; i < data.length; i += chunkSize) {
        final end = (i + chunkSize < data.length) ? i + chunkSize : data.length;
        final chunk = data.sublist(i, end);
        await char.write(
          chunk,
          withoutResponse: char.properties.writeWithoutResponse,
        );
        await Future.delayed(const Duration(milliseconds: 15));
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// طباعة اختبار بسيطة لطابعة Phomemo M110
  Future<bool> printTestLabel({int density = 3}) async {
    if (!isConnected) return false;

    final clampedDensity = density.clamp(1, 5);
    final List<int> bytes = [
      0x1B, 0x40, // Initialize
      0x1B, 0x4E, 0x04, clampedDensity, // Density (1..5)
      0x1F, 0x11, 0x02, 0x04, // M110 header
      0x1D, 0x76, 0x30, 0x00, // Raster bit image
      0x30, 0x00, // Width: 48 bytes (384 dots)
      0x14, 0x00, // Height: 20 lines
      ...List.filled(48 * 20, 0xFF), // شريط اختبار
      0x1B, 0x64, 0x02, // Feed paper
    ];

    return writeBytes(Uint8List.fromList(bytes));
  }
}
