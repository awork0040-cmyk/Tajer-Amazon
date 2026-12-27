import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import '../utils/constants.dart';
import '../models/operation_model.dart';
import '../services/data_service.dart';
import '../services/settings_service.dart';
import '../services/sound_service.dart';
import '../services/template_service.dart';

/// نتيجة معالجة الشاشة المستدعية للستيكر الممسوح.
/// success: نجح أو فشل (يحدد لون الإطار والصوت).
/// close: إغلاق الكاميرا بعد هذه النتيجة.
/// message: نص النتيجة (يظهر في البطاقة إن وُجدت، وإلا برسالة صغيرة عند الفشل).
class ScanOutcome {
  final bool success;
  final bool close;
  final String message;

  /// عمل يُنفَّذ بعد الصوت واللون وتحديث البطاقة (مثل نافذة تنبيه).
  /// الكاميرا لا تقرأ شيئاً جديداً حتى ينتهي.
  final Future<void> Function()? after;

  const ScanOutcome.ok({this.message = '', this.close = false, this.after})
      : success = true;

  const ScanOutcome.fail(this.message, {this.after})
      : success = false,
        close = false;
}

typedef ScanHandler = Future<ScanOutcome> Function(String serial);
typedef ScanCardBuilder = Widget Function(
    BuildContext context, ScanOutcome? last);

class ScannerScreen extends StatefulWidget {
  /// عنوان الشاشة (يوضح سبب فتح الكاميرا).
  final String title;

  /// إذا كانت null: تُغلق الكاميرا بعد أول مسح صحيح وترجع رقم الستيكر (مثل البحث).
  /// إذا وُجدت: تبقى الكاميرا مفتوحة، وتُستدعى لكل ستيكر صحيح.
  final ScanHandler? onScan;

  /// بطاقة معلومات اختيارية تحت المربع. إذا كانت null لا تظهر بطاقة.
  final ScanCardBuilder? cardBuilder;

  /// السماح للطلبات المحذوفة بالوصول إلى الشاشة المستدعية (الفرز يعرض حالتها).
  final bool allowDeleted;
  /// فحص الرقم من مصدر الشاشة المستدعية: يرجع سبب الرفض أو null.
  final Future<String?> Function(String serial)? lookup;
  const ScannerScreen({
    Key? key,
    this.title = 'مسح QR',
    this.onScan,
    this.cardBuilder,
    this.allowDeleted = false,
    this.lookup,
  }) : super(key: key);

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const double _boxSize = 220.0;
  static const double _boxLift = 40.0;

  late final MobileScannerController _controller;
  late final AnimationController _scanLineController;
  late final AnimationController _pulseController;

  bool _isProcessing = false;
  bool _torchOn = false;
  bool _looking = false;
  bool _permissionChecked = false;
  bool _hasCameraPermission = false;
  bool _permanentlyDenied = false;
  DateTime? _lastInvalidScan;
  String? _lastSerial;
  DateTime? _lastSerialTime;
  ScanOutcome? _lastOutcome;

  Color _frameColor = Colors.white;
  double _pulseScale = 1.0;
  Timer? _colorResetTimer;

  static const String _unreadableMessage =
      'تعذر قراءة الرمز. تأكد من وضوحه أو اقترب أكثر.';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = MobileScannerController(
      facing: CameraFacing.back,
      torchEnabled: false,
      autoStart: false,
      formats: const [BarcodeFormat.qrCode],
      detectionSpeed: DetectionSpeed.unrestricted,
    );

    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _pulseController.addListener(() {
      setState(() => _pulseScale = 1.0 + (_pulseController.value * 0.08));
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _requestCameraPermission();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _permanentlyDenied &&
        !_hasCameraPermission) {
      _recheckPermissionOnResume();
    }
  }

  Future<void> _recheckPermissionOnResume() async {
    final status = await Permission.camera.status;
    if (!mounted) return;
    if (status.isGranted) {
      setState(() {
        _hasCameraPermission = true;
        _permanentlyDenied = false;
        _permissionChecked = true;
      });
      try {
        await _startWithRetry();
      } catch (_) {}
    } else {
      setState(() {
        _hasCameraPermission = false;
        _permanentlyDenied = status.isPermanentlyDenied;
        _permissionChecked = true;
      });
    }
  }

  Future<void> _requestCameraPermission() async {
    var status = await Permission.camera.status;
    if (!status.isGranted) {
      status = await Permission.camera.request();
    }
    if (!mounted) return;
    setState(() {
      _hasCameraPermission = status.isGranted;
      _permanentlyDenied = status.isPermanentlyDenied;
      _permissionChecked = true;
    });
    if (status.isGranted) {
      try {
        await _startWithRetry();
      } catch (_) {}
    }
  }

  Future<void> _startWithRetry() async {
    for (int i = 0; i < 4; i++) {
      try {
        await _controller.start();
        return;
      } catch (_) {
        if (!mounted) return;
        await Future.delayed(const Duration(milliseconds: 500));
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scanLineController.dispose();
    _pulseController.dispose();
    _controller.dispose();
    _colorResetTimer?.cancel();
    super.dispose();
  }

  Future<void> _toggleTorch() async {
    if (!_hasCameraPermission) {
      await _requestCameraPermission();
      if (!_hasCameraPermission) return;
    }
    try {
      await _controller.toggleTorch();
      if (!mounted) return;
      final newState = _controller.value.torchState;
      final isOn = newState == TorchState.on ||
          (newState == TorchState.auto && !_torchOn) ||
          (!_torchOn && newState != TorchState.off);
      setState(() => _torchOn = isOn);
      if (newState == TorchState.unavailable) {
        setState(() => _torchOn = false);
        _showInfoSnack('الفلاش غير متاح على هذه المنصة');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _torchOn = false);
        _showInfoSnack('الفلاش غير متاح على هذه المنصة');
      }
    }
  }

  void _showInfoSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: kPrimaryDark,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showNotFoundSnack({String? overrideMessage}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(overrideMessage ?? _unreadableMessage),
        backgroundColor: const Color(0xFFE53935),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _flashFrameColor(Color color) {
    _colorResetTimer?.cancel();
    setState(() => _frameColor = color);
    _pulseController.forward(from: 0).then((_) {
      _pulseController.reverse();
    });
    _colorResetTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _frameColor = Colors.white);
    });
  }

  void _playErrorFeedback() {
    SoundService.instance.setEnabled(SettingsService.instance.scanSound);
    SoundService.instance
        .setVibrationEnabled(SettingsService.instance.errorVibration);

    if (SettingsService.instance.scanSound) {
      SoundService.instance.playError();
    }
    if (SettingsService.instance.errorVibration) {
      SoundService.instance.vibrateStrong();
    }
  }

  void _playSuccessFeedback() {
    SoundService.instance.setEnabled(SettingsService.instance.scanSound);
    SoundService.instance
        .setVibrationEnabled(SettingsService.instance.scanVibration);

    if (SettingsService.instance.scanSound) {
      SoundService.instance.playScan();
    }
    if (SettingsService.instance.scanVibration) {
      SoundService.instance.vibrateMedium();
    }
  }

  /// معالجة المسح الخاطئ (تالف، محذوف، غير مسجل).
  /// تحوي debounce موحّد لمنع تكرار الرسائل.
  void _handleInvalidScan({required String message}) {
    final now = DateTime.now();
    if (_lastInvalidScan != null &&
        now.difference(_lastInvalidScan!).inMilliseconds < 2000) {
      return;
    }
    _lastInvalidScan = now;

    _playErrorFeedback();
    _flashFrameColor(const Color(0xFFE53935));

    if (widget.cardBuilder != null) {
      // مع وجود بطاقة: النتيجة تظهر في البطاقة بدل الرسالة الصغيرة.
      setState(() => _lastOutcome = ScanOutcome.fail(message));
    } else {
      _showNotFoundSnack(overrideMessage: message);
    }
  }

  /// معالجة المسح الناجح بدون شاشة مستدعية (بحث): تغلق الكاميرا وترجع الرقم.
  Future<void> _handleSuccessfulScan(String serial) async {
    _isProcessing = true;

    _playSuccessFeedback();
    _flashFrameColor(const Color(0xFF3FB950));

    await Future.delayed(const Duration(milliseconds: 300));

    if (!mounted) return;
    Navigator.pop(context, serial);
  }

  /// معالجة المسح الناجح مع شاشة مستدعية: تبقى الكاميرا مفتوحة إلا إذا طُلب الإغلاق.
  Future<void> _handleScanWithHandler(String serial) async {
    _isProcessing = true;

    ScanOutcome outcome;
    try {
      outcome = await widget.onScan!(serial);
    } catch (_) {
      outcome = const ScanOutcome.fail('حدث خطأ غير متوقع.');
    }
    if (!mounted) return;

    if (outcome.success) {
      _playSuccessFeedback();
      _flashFrameColor(const Color(0xFF3FB950));
    } else {
      _playErrorFeedback();
      _flashFrameColor(const Color(0xFFE53935));
      if (widget.cardBuilder == null && outcome.message.isNotEmpty) {
        _showNotFoundSnack(overrideMessage: outcome.message);
      }
    }
    setState(() => _lastOutcome = outcome);

    if (outcome.after != null) {
      try {
        await outcome.after!();
      } catch (_) {}
      if (!mounted) return;
    }

    if (outcome.close) {
      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      Navigator.pop(context, serial);
      return;
    }

    await Future.delayed(const Duration(milliseconds: 600));
    if (mounted) _isProcessing = false;
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;

    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final value = barcodes.first.rawValue;

    // 1. QR فارغ/غير قابل للقراءة
    if (value == null || value.isEmpty) {
      _handleInvalidScan(message: _unreadableMessage);
      return;
    }

    // 2. فك تشفير الحمولة والتحقق من المفتاح
    final decoded = TemplateService.instance.tryDecodeQrPayload(value);

    // 3. صيغة غير معروفة
    if (decoded.status == QrDecodeStatus.malformed) {
      _handleInvalidScan(message: 'الرمز تالف. جرّب زاوية أخرى.');
      return;
    }

    // 4. المفتاح لا يطابق (خطأ قراءة محتمل)
    if (decoded.status == QrDecodeStatus.invalid) {
      _handleInvalidScan(message: 'الرمز تالف. جرّب زاوية أخرى.');
      return;
    }

    // 5. الصيغة سليمة — تجاهل تكرار نفس الستيكر خلال لحظات (الكاميرا تبقى مفتوحة)
    final serial = decoded.serial!;
    final now = DateTime.now();
    if (_lastSerial == serial &&
        _lastSerialTime != null &&
        now.difference(_lastSerialTime!).inMilliseconds < 1500) {
      return;
    }
    _lastSerial = serial;
    _lastSerialTime = now;

    final lookup = widget.lookup;
    if (lookup != null) {
      if (_looking) return;
      _looking = true;
      String? reject;
      try {
        reject = await lookup(serial);
      } catch (e) {
        reject = 'تعذرت القراءة: $e';
      }
      _looking = false;
      if (!mounted) return;
      if (reject != null) {
        _handleInvalidScan(message: reject);
      } else if (widget.onScan == null) {
        await _handleSuccessfulScan(serial);
      } else {
        await _handleScanWithHandler(serial);
      }
      return;
    }
    if (DataService.instance.isRetiredSerial(serial)) {
      _handleInvalidScan(message: 'ستيكر محذوف، استبدل بستيكر جديد');
      return;
    }
    final op = DataService.instance.getOperationBySerial(serial);

    if (op == null) {
      _handleInvalidScan(message: 'الرقم غير مسجل في التطبيق.');
      return;
    }
    if (op.status == OperationStatus.deleted && !widget.allowDeleted) {
      _handleInvalidScan(message: 'هذا الطلب في سلة المحذوفات.');
      return;
    }

    // نجاح
    if (widget.onScan == null) {
      await _handleSuccessfulScan(serial);
    } else {
      await _handleScanWithHandler(serial);
    }
  }

  Widget _buildFloatingButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Material(
        color: const Color(0xFF1C2733),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border:
                  Border.all(color: Colors.white.withOpacity(0.15), width: 1.5),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
        ),
      ),
    );
  }

  Widget _buildCorner({
    required Alignment alignment,
    required BorderRadius radius,
  }) {
    return Align(
      alignment: alignment,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          border: Border(
            top: alignment == Alignment.topLeft ||
                    alignment == Alignment.topRight
                ? BorderSide(color: _frameColor, width: 4)
                : BorderSide.none,
            bottom: alignment == Alignment.bottomLeft ||
                    alignment == Alignment.bottomRight
                ? BorderSide(color: _frameColor, width: 4)
                : BorderSide.none,
            left: alignment == Alignment.topLeft ||
                    alignment == Alignment.bottomLeft
                ? BorderSide(color: _frameColor, width: 4)
                : BorderSide.none,
            right: alignment == Alignment.topRight ||
                    alignment == Alignment.bottomRight
                ? BorderSide(color: _frameColor, width: 4)
                : BorderSide.none,
          ),
          borderRadius: radius,
        ),
      ),
    );
  }

  Widget _buildScannerFrame(Rect frameRect) {
    final lineWidth = _boxSize * 0.75;

    return Positioned(
      left: frameRect.left,
      top: frameRect.top,
      width: _boxSize,
      height: _boxSize,
      child: ScaleTransition(
        scale: AlwaysStoppedAnimation(_pulseScale),
        child: Stack(
          children: [
            _buildCorner(
                alignment: Alignment.topLeft,
                radius: const BorderRadius.only(topLeft: Radius.circular(12))),
            _buildCorner(
                alignment: Alignment.topRight,
                radius: const BorderRadius.only(topRight: Radius.circular(12))),
            _buildCorner(
                alignment: Alignment.bottomLeft,
                radius:
                    const BorderRadius.only(bottomLeft: Radius.circular(12))),
            _buildCorner(
                alignment: Alignment.bottomRight,
                radius:
                    const BorderRadius.only(bottomRight: Radius.circular(12))),
            AnimatedBuilder(
              animation: _scanLineController,
              builder: (context, _) {
                final top = 20 + (_scanLineController.value * (_boxSize - 40));
                return Positioned(
                  top: top,
                  left: (_boxSize - lineWidth) / 2,
                  child: Container(
                    width: lineWidth,
                    height: 2,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _frameColor.withOpacity(0.0),
                          _frameColor,
                          _frameColor,
                          _frameColor.withOpacity(0.0),
                        ],
                        stops: const [0.0, 0.2, 0.8, 1.0],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _frameColor.withOpacity(0.6),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverlay(Rect frameRect) {
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(
          painter: _DimPainter(frameRect),
        ),
      ),
    );
  }

  Widget _buildInfoCard(Rect frameRect) {
    return Positioned(
      top: frameRect.bottom + 16,
      left: 16,
      right: 16,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: kSurfaceColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.05), width: 1),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.5),
                blurRadius: 10,
                offset: const Offset(0, 5)),
          ],
        ),
        child: widget.cardBuilder!(context, _lastOutcome),
      ),
    );
  }

  Widget _buildPermissionPrompt() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.camera_alt_outlined, color: Colors.white70, size: 52),
            const SizedBox(height: 16),
            Text(
              _permanentlyDenied
                  ? 'صلاحية الكاميرا مرفوضة بشكل دائم. يرجى تفعيلها من إعدادات التطبيق.'
                  : 'يتطلب مسح رمز QR منح صلاحية استخدام الكاميرا.',
              style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _permanentlyDenied
                  ? () => openAppSettings()
                  : _requestCameraPermission,
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimaryDark,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                _permanentlyDenied ? 'فتح الإعدادات' : 'منح الصلاحية',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.black,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          toolbarHeight: 70,
          leadingWidth: 70,
          leading: Center(
            child: _buildFloatingButton(
              icon: Icons.arrow_back,
              onTap: () => Navigator.pop(context),
            ),
          ),
          title: Text(
            widget.title,
            style: const TextStyle(
                color: kTextPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 16),
          ),
          actions: [
            SizedBox(
              width: 70,
              child: Center(
                child: ValueListenableBuilder(
                  valueListenable: _controller,
                  builder: (context, state, child) {
                    return _buildFloatingButton(
                      icon: state.torchState == TorchState.on
                          ? Icons.flash_on
                          : Icons.flash_off,
                      onTap: _toggleTorch,
                    );
                  },
                ),
              ),
            ),
          ],
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final frameRect = Rect.fromCenter(
              center: Offset(
                constraints.maxWidth / 2,
                constraints.maxHeight / 2 - _boxLift,
              ),
              width: _boxSize,
              height: _boxSize,
            );

            return Stack(
              children: [
                if (!_permissionChecked)
                  const Center(child: CircularProgressIndicator())
                else if (_hasCameraPermission)
                  MobileScanner(
                    controller: _controller,
                    onDetect: _onDetect,
                    scanWindow: frameRect,
                    errorBuilder: (context, error, child) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'تعذر فتح الكاميرا.\n${error.errorDetails?.message ?? error.errorCode.name}',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 14),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    },
                  )
                else
                  _buildPermissionPrompt(),
                _buildOverlay(frameRect),
                _buildScannerFrame(frameRect),
                if (widget.cardBuilder != null) _buildInfoCard(frameRect),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// تعتيم الشاشة كلها ما عدا المربع.
class _DimPainter extends CustomPainter {
  final Rect hole;

  _DimPainter(this.hole);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()
        ..addRRect(RRect.fromRectAndRadius(hole, const Radius.circular(16))),
    );
    canvas.drawPath(path, Paint()..color = Colors.black.withOpacity(0.5));
  }

  @override
  bool shouldRepaint(covariant _DimPainter oldDelegate) =>
      oldDelegate.hole != hole;
}
