import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import '../utils/constants.dart';
import '../models/customer_model.dart';
import '../models/operation_model.dart';
import '../services/data_service.dart';
import '../services/template_service.dart';

class SortingCameraScreen extends StatefulWidget {
  const SortingCameraScreen({Key? key}) : super(key: key);

  @override
  State<SortingCameraScreen> createState() => _SortingCameraScreenState();
}

class _SortingCameraScreenState extends State<SortingCameraScreen>
    with WidgetsBindingObserver {
  late final MobileScannerController _controller;

  bool _torchOn = false;
  bool _permissionChecked = false;
  bool _hasCameraPermission = false;
  bool _permanentlyDenied = false;
  bool _isHandlingScan = false;

  MockCustomer? _scannedCustomer;
  Operation? _scannedOperation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = MobileScannerController(
      facing: CameraFacing.back,
      torchEnabled: false,
      autoStart: false,
      detectionSpeed: DetectionSpeed.unrestricted,
      formats: const [BarcodeFormat.qrCode],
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
    _controller.dispose();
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
      final state = _controller.value.torchState;
      if (state == TorchState.unavailable) {
        setState(() => _torchOn = false);
        _showSnack('الفلاش غير متاح على هذا الجهاز', kScaffoldBg);
        return;
      }
      setState(() {
        _torchOn = state == TorchState.on ||
            (state == TorchState.auto && !_torchOn) ||
            (!_torchOn && state != TorchState.off);
      });
    } catch (_) {
      if (mounted) {
        setState(() => _torchOn = false);
        _showSnack('تعذر تبديل الفلاش', kScaffoldBg);
      }
    }
  }

  void _showSnack(String msg, Color bg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: bg,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isHandlingScan) return;
    if (capture.barcodes.isEmpty) return;
    final raw = capture.barcodes.first.rawValue?.trim();
    if (raw == null || raw.isEmpty) return;

    final decoded = TemplateService.instance.tryDecodeQrPayload(raw);
    if (decoded.status != QrDecodeStatus.valid) {
      _showSnack('الرمز تالف. جرّب زاوية أخرى.', const Color(0xFFE53935));
      return;
    }

    final serial = decoded.serial!;
    _isHandlingScan = true;

    final op = DataService.instance.getOperationBySerial(serial);
    MockCustomer? customer;
    if (op != null && op.status == OperationStatus.unconfirmed) {
      try {
        customer = DataService.instance.customers
            .firstWhere((c) => c.id == op.customerId);
      } catch (_) {
        customer = null;
      }
    }

    setState(() {
      if (op != null && op.status == OperationStatus.unconfirmed) {
        _scannedOperation = op;
        _scannedCustomer = customer;
      } else {
        _scannedOperation = null;
        _scannedCustomer = null;
      }
    });

    if (op == null) {
      _showSnack('الرقم غير مسجل في التطبيق.', const Color(0xFFE53935));
    } else if (op.status == OperationStatus.deleted) {
      _showSnack('هذه العملية في سلة المحذوفات.', const Color(0xFFE53935));
    } else if (op.status == OperationStatus.confirmed) {
      _showSnack('هذا الطلب جاهز — ليس جديداً.', kPrimary);
    } else if (op.status == OperationStatus.outForDelivery) {
      _showSnack('هذا الطلب جاري التوصيل — ليس جديداً.', kPrimary);
    } else if (op.status == OperationStatus.delivered) {
      _showSnack('هذا الطلب تم توصيله — ليس جديداً.', kPrimary);
    }

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _isHandlingScan = false;
    });
  }

  String _batchName(int? batchId) {
    const arabic = ['الأولى', 'الثانية', 'الثالثة', 'الرابعة', 'الخامسة'];
    final id = batchId ?? 0;
    if (id >= 0 && id < arabic.length) return 'الوجبة ${arabic[id]}';
    return 'الوجبة ${id + 1}';
  }

  String _formatAmount(int amount) {
    final s = amount.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  String _shelfDisplayText() {
    final shelves = _scannedCustomer?.shelfNumbers ?? const <int>[];
    if (shelves.isEmpty) return 'بدون رف';
    return 'رف ${shelves.join('، ')}';
  }

  String _batchAndAmountText() {
    final batchLabel = _batchName(_scannedCustomer?.assignedBatch);
    final amountVal = _scannedOperation?.amount ?? 25000;
    return '$batchLabel + ${_formatAmount(amountVal)} د.ع';
  }

  String _statusDisplayText() {
    final status = _scannedOperation?.status;
    if (status == OperationStatus.confirmed) return '🟢 مؤكدة';
    if (status == OperationStatus.delivered) return '🔵 مسلمة';
    return '🟠 غير مؤكدة';
  }

  Color _statusDisplayColor() {
    final status = _scannedOperation?.status;
    if (status == OperationStatus.confirmed) return const Color(0xFF3FB950);
    if (status == OperationStatus.delivered) return kPrimary;
    return const Color(0xFFF0883E);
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
                  : 'يتطلب الفرز منح صلاحية استخدام الكاميرا.',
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
    final customerName = _scannedCustomer?.primaryName ?? 'أحمد علي';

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
            'بدء الفرز',
            style: TextStyle(
                color: kTextPrimary, fontWeight: FontWeight.bold, fontSize: 16),
          ),
          actions: [
            IconButton(
              icon: Icon(
                _torchOn ? Icons.flash_on : Icons.flash_off,
                color: _torchOn ? kPrimary : Colors.white70,
                size: 28,
              ),
              onPressed: _toggleTorch,
            ),
          ],
        ),
        body: Stack(
          children: [
            if (!_permissionChecked)
              const Center(child: CircularProgressIndicator())
            else if (_hasCameraPermission)
              MobileScanner(
                controller: _controller,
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

            Center(
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white54, width: 2),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),

            Positioned(
              bottom: 40,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: kSurfaceColor,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                      color: Colors.white.withOpacity(0.05), width: 1),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.5),
                        blurRadius: 10,
                        offset: const Offset(0, 5)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _shelfDisplayText(),
                      style: const TextStyle(
                          color: kPrimary,
                          fontSize: 36,
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    Divider(color: Colors.white.withOpacity(0.1)),
                    const SizedBox(height: 10),
                    Text(
                      customerName,
                      style: const TextStyle(
                          color: kTextPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _batchAndAmountText(),
                      style: const TextStyle(
                          color: kTextSecondary, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _statusDisplayText(),
                      style: TextStyle(
                          color: _statusDisplayColor(),
                          fontSize: 14,
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
