import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import '../utils/constants.dart';
import '../models/operation_model.dart';
import '../services/data_service.dart';
import '../services/template_service.dart';

enum _ScanState { idle, valid, deleted, unknown, invalid }

class QrDisplayScreen extends StatefulWidget {
  const QrDisplayScreen({Key? key}) : super(key: key);

  @override
  State<QrDisplayScreen> createState() => _QrDisplayScreenState();
}

class _QrDisplayScreenState extends State<QrDisplayScreen>
    with WidgetsBindingObserver {
  static const Color _red = Color(0xFFE53935);
  static const Color _green = Color(0xFF3FB950);
  static const Color _orange = Color(0xFFF0883E);
  static const Color _gray = Color(0xFF8B949E);

  late final MobileScannerController _scannerController;

  _ScanState _scanState = _ScanState.idle;
  Operation? _scannedOp;
  bool _flashOn = false;
  bool _permissionChecked = false;
  bool _hasCameraPermission = false;
  bool _permanentlyDenied = false;
  bool _isHandlingScan = false;
  String? _lastScannedSerial;
  DateTime? _lastScanTime;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scannerController = MobileScannerController(
      facing: CameraFacing.back,
      torchEnabled: false,
      autoStart: false,
      detectionSpeed: DetectionSpeed.normal,
    );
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
        await _scannerController.start();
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
    _scannerController.dispose();
    super.dispose();
  }

  Widget _buildFloatingButton({
    required IconData icon,
    required VoidCallback onTap,
    Color? iconColor,
  }) {
    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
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
              border: Border.all(
                color: Colors.white.withOpacity(0.05),
                width: 1,
              ),
            ),
            child: Icon(icon, color: iconColor ?? Colors.white, size: 24),
          ),
        ),
      ),
    );
  }

  void _showSnack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  String _formatAmount(int amount) {
    final s = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write(',');
      buffer.write(s[i]);
    }
    return buffer.toString();
  }

  Color get _frameColor {
    switch (_scanState) {
      case _ScanState.valid:
        return _green;
      case _ScanState.deleted:
      case _ScanState.unknown:
        return _red;
      case _ScanState.invalid:
        return _orange;
      case _ScanState.idle:
        return Colors.white;
    }
  }

  /// يبحث عن عملية بالرقم التسلسلي النظيف (بدون مفتاح).
  /// يُستخدم من الإدخال اليدوي وبعد فك تشفير QR.
  void _lookupSerial(String rawSerial) {
    final serial = rawSerial.trim();
    if (serial.isEmpty) return;

    final ok = RegExp(r'^TA1-\d+$').hasMatch(serial);
    if (!ok) {
      setState(() {
        _scanState = _ScanState.invalid;
        _scannedOp = null;
      });
      return;
    }

    final op = DataService.instance.getOperationBySerial(serial);
    if (op == null) {
      setState(() {
        _scanState = _ScanState.unknown;
        _scannedOp = null;
      });
      return;
    }

    if (op.status == OperationStatus.deleted || op.deletedAt != null) {
      setState(() {
        _scanState = _ScanState.deleted;
        _scannedOp = op;
      });
      return;
    }

    setState(() {
      _scanState = _ScanState.valid;
      _scannedOp = op;
    });
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isHandlingScan) return;
    if (capture.barcodes.isEmpty) return;
    final raw = capture.barcodes.first.rawValue?.trim();
    if (raw == null || raw.isEmpty) return;

    // debounce على النص الخام
    final now = DateTime.now();
    if (_lastScannedSerial == raw &&
        _lastScanTime != null &&
        now.difference(_lastScanTime!).inMilliseconds < 1200) {
      return;
    }

    _isHandlingScan = true;
    _lastScannedSerial = raw;
    _lastScanTime = now;

    // فك تشفير حمولة QR والتحقق من المفتاح
    final decoded = TemplateService.instance.tryDecodeQrPayload(raw);
    if (decoded.status == QrDecodeStatus.malformed ||
        decoded.status == QrDecodeStatus.invalid) {
      setState(() {
        _scanState = _ScanState.invalid;
        _scannedOp = null;
      });
    } else {
      _lookupSerial(decoded.serial!);
    }

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _isHandlingScan = false;
    });
  }

  Future<void> _showManualInput() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kSurfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'إدخال رقم التسلسل',
          style: TextStyle(
              color: kTextPrimary, fontSize: 18, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        content: Container(
          decoration: BoxDecoration(
            color: kScaffoldBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.05), width: 1),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: TextField(
            controller: controller,
            autofocus: true,
            textDirection: TextDirection.ltr,
            style: const TextStyle(color: kTextPrimary, fontSize: 15),
            decoration: const InputDecoration(
              hintText: 'TA1-1051',
              hintStyle: TextStyle(color: kTextSecondary, fontSize: 14),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        actionsPadding: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('إلغاء',
                      style: TextStyle(color: kTextSecondary, fontSize: 15)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, controller.text),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryDark,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text(
                    'بحث',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (result != null && result.trim().isNotEmpty && mounted) {
      _lookupSerial(result);
    }
  }

  Future<void> _toggleFlash() async {
    if (!_hasCameraPermission) {
      await _requestCameraPermission();
      if (!_hasCameraPermission) return;
    }
    try {
      await _scannerController.toggleTorch();
      if (!mounted) return;
      final state = _scannerController.value.torchState;
      if (state == TorchState.unavailable) {
        setState(() => _flashOn = false);
        _showSnack('الفلاش غير متاح على هذا الجهاز', _orange);
        return;
      }
      setState(() {
        _flashOn = state == TorchState.on ||
            (state == TorchState.auto && !_flashOn) ||
            (!_flashOn && state != TorchState.off);
      });
    } catch (_) {
      if (mounted) {
        setState(() => _flashOn = false);
        _showSnack('تعذر تبديل الفلاش', _orange);
      }
    }
  }

  String _displayCustomerName() {
    if (_scannedOp == null) return '';
    final current = DataService.instance.getCustomerById(_scannedOp!.customerId);
    return current?.primaryName ?? _scannedOp!.customerName;
  }

  Widget _buildPermissionView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.camera_alt, color: Colors.white38, size: 72),
            const SizedBox(height: 16),
            Text(
              _permanentlyDenied
                  ? 'صلاحية الكاميرا مرفوضة بشكل دائم. يرجى تفعيلها من الإعدادات.'
                  : 'يتطلب عرض الملصق منح صلاحية استخدام الكاميرا.',
              style: const TextStyle(color: Colors.white, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _permanentlyDenied
                  ? () => openAppSettings()
                  : _requestCameraPermission,
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(_permanentlyDenied ? 'فتح الإعدادات' : 'منح الصلاحية'),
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
          title: const Text(
            'عرض الملصق',
            style: TextStyle(
                color: kTextPrimary, fontWeight: FontWeight.bold, fontSize: 16),
          ),
          actions: [
            Center(
              child: _buildFloatingButton(
                icon: Icons.keyboard,
                iconColor: kPrimary,
                onTap: _showManualInput,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Center(
                child: _buildFloatingButton(
                  icon: _flashOn ? Icons.flash_on : Icons.flash_off,
                  iconColor: _flashOn ? kPrimary : Colors.white,
                  onTap: _toggleFlash,
                ),
              ),
            ),
          ],
        ),
        body: Stack(
          children: [
            if (!_permissionChecked)
              const Center(child: CircularProgressIndicator())
            else if (_hasCameraPermission)
              MobileScanner(
                controller: _scannerController,
                onDetect: _onDetect,
                errorBuilder: (context, error, child) {
                  return Center(
                    child: Text(
                      'تعذر فتح الكاميرا: ${error.errorCode.name}',
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                  );
                },
              )
            else
              _buildPermissionView(),
            _buildScanOverlay(),
            _buildScanFrame(),
            if (_scanState != _ScanState.idle) _buildInfoCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildScanOverlay() {
    const double frameSize = 250;
    const double radius = 20;

    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _ScanDimPainter(
          frameSize: frameSize,
          borderRadius: radius,
          dimColor: Colors.black.withOpacity(0.42),
        ),
      ),
    );
  }

  Widget _buildScanFrame() {
    const double frameSize = 250;
    const double radius = 20;
    const double cornerLength = 28;
    const double cornerWidth = 3.5;

    return Center(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: frameSize,
        height: frameSize,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: _frameColor.withOpacity(_scanState == _ScanState.idle ? 0.25 : 0.45),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: _frameColor
                  .withOpacity(_scanState == _ScanState.idle ? 0.0 : 0.35),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Stack(
          children: [
            _buildCorner(Alignment.topRight, cornerLength, cornerWidth, radius,
                top: true, right: true),
            _buildCorner(Alignment.topLeft, cornerLength, cornerWidth, radius,
                top: true, right: false),
            _buildCorner(Alignment.bottomRight, cornerLength, cornerWidth, radius,
                top: false, right: true),
            _buildCorner(Alignment.bottomLeft, cornerLength, cornerWidth, radius,
                top: false, right: false),
          ],
        ),
      ),
    );
  }

  Widget _buildCorner(
    Alignment alignment,
    double length,
    double width,
    double radius, {
    required bool top,
    required bool right,
  }) {
    return Align(
      alignment: alignment,
      child: Container(
        width: length,
        height: length,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.only(
            topRight: top && right ? Radius.circular(radius) : Radius.zero,
            topLeft: top && !right ? Radius.circular(radius) : Radius.zero,
            bottomRight: !top && right ? Radius.circular(radius) : Radius.zero,
            bottomLeft: !top && !right ? Radius.circular(radius) : Radius.zero,
          ),
          border: Border(
            top: top ? BorderSide(color: _frameColor, width: width) : BorderSide.none,
            bottom: !top ? BorderSide(color: _frameColor, width: width) : BorderSide.none,
            right: right ? BorderSide(color: _frameColor, width: width) : BorderSide.none,
            left: !right ? BorderSide(color: _frameColor, width: width) : BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 32, left: 16, right: 16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.75),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _frameColor.withOpacity(0.4), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: _frameColor.withOpacity(0.25),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: _scanState == _ScanState.unknown
              ? _buildUnknownContent()
              : _scanState == _ScanState.invalid
                  ? _buildInvalidContent()
                  : _buildOperationContent(),
        ),
      ),
    );
  }

  Widget _buildUnknownContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.error_outline, color: _red, size: 32),
        const SizedBox(height: 8),
        const Text(
          'هذا الملصق مجهول غير تابع للنظام',
          style: TextStyle(color: _red, fontSize: 15, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: _showManualInput,
          icon: const Icon(Icons.keyboard, color: kPrimary, size: 16),
          label: const Text('إدخال رقم آخر',
              style: TextStyle(color: kPrimary, fontSize: 13)),
        ),
      ],
    );
  }

  Widget _buildInvalidContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.warning_amber_rounded, color: _orange, size: 32),
        const SizedBox(height: 8),
        const Text(
          'الرمز تالف أو غير صالح',
          style:
              TextStyle(color: _orange, fontSize: 15, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        const Text(
          'جرّب زاوية أخرى، أو أدخل الرقم يدوياً',
          style: TextStyle(color: kTextSecondary, fontSize: 12),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: _showManualInput,
          icon: const Icon(Icons.keyboard, color: kPrimary, size: 16),
          label: const Text('إدخال رقم آخر',
              style: TextStyle(color: kPrimary, fontSize: 13)),
        ),
      ],
    );
  }

  Widget _buildOperationContent() {
    final op = _scannedOp!;
    final isDeleted = _scanState == _ScanState.deleted;
    final statusColor = isDeleted
        ? _red
        : op.status == OperationStatus.confirmed
            ? _green
            : _orange;
    final statusLabel = isDeleted
        ? 'محذوف'
        : op.status == OperationStatus.confirmed
            ? 'مؤكد'
            : op.status == OperationStatus.delivered
                ? 'تم التوصيل'
                : 'غير مؤكد';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _displayCustomerName(),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: statusColor.withOpacity(0.4), width: 1),
              ),
              child: Text(
                statusLabel,
                style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _formatAmount(op.amount),
              style: const TextStyle(
                  color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 4),
            const Padding(
              padding: EdgeInsets.only(bottom: 2),
              child: Text('د.ع', style: TextStyle(color: _gray, fontSize: 13)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Divider(color: Colors.white.withOpacity(0.2), height: 1, thickness: 1),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.qr_code_2, color: _gray, size: 14),
            const SizedBox(width: 4),
            Text(
              op.serial,
              style: const TextStyle(
                  color: kTextSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.bold),
              textDirection: TextDirection.ltr,
            ),
          ],
        ),
        if (isDeleted) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
            decoration: BoxDecoration(
              color: _red.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _red.withOpacity(0.35), width: 1),
            ),
            child: const Text(
              'هذا الطلب في سلة المحذوفات',
              style: TextStyle(
                  color: _red, fontSize: 12, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ),
        ],
        const SizedBox(height: 12),
        Center(
          child: TextButton.icon(
            onPressed: _showManualInput,
            icon: const Icon(Icons.keyboard, color: kPrimary, size: 16),
            label: const Text('إدخال رقم آخر',
                style: TextStyle(color: kPrimary, fontSize: 13)),
          ),
        ),
      ],
    );
  }
}

class _ScanDimPainter extends CustomPainter {
  final double frameSize;
  final double borderRadius;
  final Color dimColor;

  const _ScanDimPainter({
    required this.frameSize,
    required this.borderRadius,
    required this.dimColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;
    final left = (size.width - frameSize) / 2;
    final top = (size.height - frameSize) / 2;
    final holeRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, frameSize, frameSize),
      Radius.circular(borderRadius),
    );

    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(fullRect)
      ..addRRect(holeRRect);

    final paint = Paint()
      ..color = dimColor
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ScanDimPainter oldDelegate) {
    return oldDelegate.frameSize != frameSize ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.dimColor != dimColor;
  }
}
