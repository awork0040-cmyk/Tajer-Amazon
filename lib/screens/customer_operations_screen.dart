import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import '../models/operation_model.dart';
import '../services/data_service.dart';
import '../services/printer_service.dart';
import '../services/template_service.dart';
import 'delivery_receipt_screen.dart';
import 'scanner_screen.dart';

const Color _kOrange = Color(0xFFF0883E);
const Color _kGreen = Color(0xFF3FB950);
const Color _kDanger = Color(0xFFE53935);

class CustomerOperationsScreen extends StatefulWidget {
  final String customerId;
  final String customerName;
  final bool autoOpenScanner;
  final bool hideScanner;
  final String? highlightedOperationId;

  const CustomerOperationsScreen({
    Key? key,
    required this.customerId,
    required this.customerName,
    this.autoOpenScanner = false,
    this.hideScanner = false,
    this.highlightedOperationId,
  }) : super(key: key);

  @override
  State<CustomerOperationsScreen> createState() => _CustomerOperationsScreenState();
}

class _CustomerOperationsScreenState extends State<CustomerOperationsScreen> {
  final ScrollController _scrollController = ScrollController();
  String? _highlightedOpId;

  @override
  void initState() {
    super.initState();
    _highlightedOpId = widget.highlightedOperationId;

    if (widget.autoOpenScanner) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openScanner());
    }

    if (_highlightedOpId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 100), _scrollToHighlighted);
      });
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) setState(() => _highlightedOpId = null);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  List<Operation> _getVisibleOps() {
    if (widget.hideScanner) {
      return DataService.instance
          .getOperationsForCustomer(widget.customerId)
          .where((o) => o.status == OperationStatus.confirmed)
          .toList();
    } else {
      return DataService.instance
          .getOperationsForCustomer(widget.customerId)
          .where((o) => o.status == OperationStatus.unconfirmed)
          .toList();
    }
  }

  void _scrollToHighlighted() {
    if (_highlightedOpId == null) return;
    final ops = _getVisibleOps();
    ops.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final idx = ops.indexWhere((o) => o.id == _highlightedOpId);
    if (idx < 0 || !_scrollController.hasClients) return;

    const estimatedCardHeight = 78.0;
    final targetOffset = idx * estimatedCardHeight;
    final maxExtent = _scrollController.position.maxScrollExtent;
    final target = targetOffset.clamp(0.0, maxExtent);

    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOut,
    );
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  BoxDecoration _neumorphicDecoration({Color? color, double radius = 16}) {
    return BoxDecoration(
      color: color ?? kSurfaceColor,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white.withOpacity(0.05), width: 1),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 10, offset: const Offset(0, 5))],
    );
  }

  Widget _buildFloatingButton({required IconData icon, required VoidCallback onTap}) {
    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 10, offset: const Offset(0, 4))]),
      child: Material(
        color: const Color(0xFF1C2733),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: 48, height: 48,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withOpacity(0.15), width: 1.5)),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
        ),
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

  Color _statusColor(OperationStatus s) {
    switch (s) {
      case OperationStatus.unconfirmed:
        return _kOrange;
      case OperationStatus.confirmed:
        return _kGreen;
      default:
        return kTextSecondary;
    }
  }

  String _statusLabel(OperationStatus s) {
    switch (s) {
      case OperationStatus.unconfirmed:
        return 'جديدة';
      case OperationStatus.confirmed:
        return 'جاهزة';
      default:
        return 'أخرى';
    }
  }

  Future<void> _openScanner() async {
    final unconfirmed = DataService.instance
        .getOperationsForCustomer(widget.customerId)
        .where((o) => o.status == OperationStatus.unconfirmed)
        .length;

    if (unconfirmed == 0) {
      _showSnack('تم تجهيز جميع الطلبات', _kGreen);
      return;
    }

    final serial = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const ScannerScreen()),
    );
    if (serial == null || serial.isEmpty || !mounted) return;

    final op = DataService.instance.getOperationBySerial(serial);
    if (op == null || op.status == OperationStatus.deleted) {
      _showSnack('لا توجد عملية بهذا الرمز', _kDanger);
      return;
    }

    if (op.customerId != widget.customerId) {
      _showSnack('هذا الطلب لا يخص هذا العميل', _kDanger);
      return;
    }

    if (op.status != OperationStatus.unconfirmed) {
      _showSnack('هذا الطلب ليس في حالة انتظار التأكيد', _kOrange);
      return;
    }

    DataService.instance.confirmOperation(op.id);

    final remaining = DataService.instance
        .getOperationsForCustomer(widget.customerId)
        .where((o) => o.status == OperationStatus.unconfirmed)
        .length;

    if (remaining == 0) {
      _showCompletionDialog();
    } else {
      _showSnack('تم تأكيد الطلب ${op.serial}', _kGreen);
    }
  }

  void _showCompletionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: kSurfaceColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text(
            'تم تجهيز الطلبات بنجاح',
            style: TextStyle(color: kTextPrimary, fontSize: 18, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          content: const Text(
            'تم تأكيد جميع طلبات هذا العميل ونقلها إلى "الطلبات الجاهزة".\n\nيمكنك عرض الوصل الآن، أو الإغلاق والمتابعة لاحقاً من "الطلبات الجاهزة".',
            style: TextStyle(color: kTextSecondary, fontSize: 14, height: 1.5),
            textAlign: TextAlign.center,
          ),
          actionsPadding: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
          actions: [
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      if (mounted) Navigator.pop(context);
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('إغلاق', style: TextStyle(color: kTextSecondary, fontSize: 15)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Future.delayed(const Duration(milliseconds: 150), () {
                        if (mounted) _showReceiptNow();
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kGreen,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: const Text('عرض الوصل', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showReceiptNow() {
    final customer = DataService.instance.getCustomerById(widget.customerId);
    if (customer == null) return;
    final ops = DataService.instance
        .getOperationsForCustomer(widget.customerId)
        .where((o) => o.status == OperationStatus.confirmed)
        .toList();
    if (ops.isEmpty) return;
    final total = ops.fold<int>(0, (s, o) => s + o.amount);
    final latest = ops.map((o) => o.createdAt).reduce((a, b) => a.isAfter(b) ? a : b);

    showDialog(
      context: context,
      builder: (_) => DeliveryReceiptScreen(
        customer: customer,
        operations: ops,
        totalAmount: total,
        dateTime: latest,
      ),
    );
  }

  Future<void> _editOperationPrice(Operation op) async {
    final controller = TextEditingController(text: op.amount.toString());
    final newPrice = await showDialog<int>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: kSurfaceColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'تعديل السعر',
            textAlign: TextAlign.center,
            style: TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.w500),
          ),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            style: const TextStyle(color: kTextPrimary),
            decoration: const InputDecoration(
              labelText: 'السعر الجديد',
              labelStyle: TextStyle(color: kTextSecondary),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء', style: TextStyle(color: kTextSecondary)),
            ),
            ElevatedButton(
              onPressed: () {
                final parsed = int.tryParse(controller.text.replaceAll(',', '').trim());
                if (parsed != null && parsed >= 0) {
                  Navigator.pop(ctx, parsed);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: kPrimary),
              child: const Text('حفظ', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );

    if (newPrice != null && mounted) {
      DataService.instance.updateOperation(op.id, newAmount: newPrice);
      _showSnack('تم تحديث السعر', _kGreen);
    }
  }

  // ─────────────────────────────────────────────────────────
  // طباعة الملصق (نفس بنية recent_operations_screen)
  // ─────────────────────────────────────────────────────────
  Future<ui.Image?> _buildPreviewImage(Uint8List mono) async {
    const int w = PrinterService.stickerWidthPx;
    const int h = PrinterService.stickerHeightPx;
    const int bpr = PrinterService.bytesPerRow;
    final rgba = Uint8List(w * h * 4);
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final byteIdx = y * bpr + (x ~/ 8);
        final bitIdx = 7 - (x % 8);
        final isBlack = ((mono[byteIdx] >> bitIdx) & 1) == 1;
        final v = isBlack ? 0 : 255;
        final idx = (y * w + x) * 4;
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

  Future<void> _showPreviewDialog(
    List<StickerElementConfig> elements,
    int density,
    String serial,
  ) async {
    final mono = await PrinterService.instance.renderStickerMonochrome384x240(elements);
    final img = await _buildPreviewImage(mono);
    if (!mounted || img == null) return;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kSurfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'معاينة الملصق · $serial',
          style: const TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        content: AspectRatio(
          aspectRatio: 384 / 240,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white24),
            ),
            child: RawImage(
              image: img,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.none,
            ),
          ),
        ),
        actionsPadding: const EdgeInsets.only(bottom: 12, left: 12, right: 12),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: const Text('إغلاق', style: TextStyle(color: kTextSecondary, fontSize: 14)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    if (!PrinterService.instance.isConnected) {
                      _showSnack('الطابعة غير متصلة', _kDanger);
                      return;
                    }
                    if (PrinterService.instance.isPrinting) {
                      _showSnack('الطابعة مشغولة، انتظر انتهاء الطباعة', _kOrange);
                      return;
                    }
                    final ok = await PrinterService.instance.printStickerElements(elements, density: density);
                    if (!mounted) return;
                    _showSnack(
                      ok ? 'تمت الطباعة بنجاح' : 'فشلت الطباعة',
                      ok ? _kGreen : _kDanger,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryDark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('طباعة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _printOperation(Operation op) async {
    if (PrinterService.instance.isPrinting) {
      _showSnack('الطابعة مشغولة، انتظر انتهاء الطباعة', _kOrange);
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final density = (prefs.getDouble('printer_density') ?? 8.0).clamp(1.0, 15.0).toInt();
    final printMethod = prefs.getInt('printer_print_method') ?? 0;

    final storeName = DataService.instance.getStoreName();
    await TemplateService.instance.load();
    final elements = TemplateService.instance.buildElementsForOperation(
      serial: op.serial,
      customerName: op.customerName,
      amount: op.amount,
      storeName: storeName,
      isGift: op.isGift,
    );

    if (!mounted) return;

    if (printMethod == 1) {
      await _showPreviewDialog(elements, density, op.serial);
    } else {
      if (!PrinterService.instance.isConnected) {
        _showSnack('الطابعة غير متصلة', _kOrange);
        return;
      }
      final ok = await PrinterService.instance.printStickerElements(elements, density: density);
      if (!mounted) return;
      _showSnack(
        ok ? 'تمت الطباعة بنجاح' : 'فشلت الطباعة، تحقق من الطابعة',
        ok ? _kGreen : _kDanger,
      );
    }
  }

  Future<void> _confirmReprintOperation(Operation op) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kSurfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('إعادة طباعة', style: TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
        content: Text('هل تريد إعادة طباعة ملصق الطلب ${op.serial}؟', style: const TextStyle(color: kTextSecondary, fontSize: 14, height: 1.5), textAlign: TextAlign.center),
        actionsPadding: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('إلغاء', style: TextStyle(color: kTextSecondary)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(backgroundColor: kPrimary),
                  child: const Text('طباعة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (ok == true) {
      await _printOperation(op);
    }
  }

  Future<void> _confirmUnconfirmOperation(Operation op) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kSurfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('إلغاء التأكيد', style: TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
        content: Text('هل تريد إلغاء تأكيد الطلب ${op.serial} وإرجاعه إلى "الطلبات الجديدة"؟', style: const TextStyle(color: kTextSecondary, fontSize: 14, height: 1.5), textAlign: TextAlign.center),
        actionsPadding: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('تراجع', style: TextStyle(color: kTextSecondary)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(backgroundColor: _kOrange),
                  child: const Text('تأكيد الإلغاء', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (ok == true) {
      DataService.instance.unconfirmOperation(op.id);
      _showSnack('تم إلغاء تأكيد ${op.serial}', _kOrange);
    }
  }

  Future<void> _confirmDeleteOperation(Operation op) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kSurfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('حذف الطلب', style: TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
        content: Text('سيتم نقل الطلب ${op.serial} إلى سلة المحذوفات.\nهل تريد المتابعة؟', style: const TextStyle(color: kTextSecondary, fontSize: 14, height: 1.5), textAlign: TextAlign.center),
        actionsPadding: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('تراجع', style: TextStyle(color: kTextSecondary, fontSize: 15)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kDanger,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: const Text('حذف', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (ok == true) {
      DataService.instance.deleteOperation(op.id);
      _showSnack('تم الحذف', _kDanger);
    }
  }

  void _showOperationOptions(Operation op) {
    final isConfirmedOp = op.status == OperationStatus.confirmed;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          decoration: const BoxDecoration(color: kSurfaceColor, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                const SizedBox(height: 16),
                Text(
                  op.serial,
                  style: const TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.w400),
                  textDirection: TextDirection.ltr,
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.edit_outlined, color: kPrimary),
                  title: const Text('تعديل السعر', style: TextStyle(color: kTextPrimary)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _editOperationPrice(op);
                  },
                ),
                if (isConfirmedOp)
                  ListTile(
                    leading: const Icon(Icons.undo, color: kPrimary),
                    title: const Text('إلغاء التأكيد', style: TextStyle(color: kTextPrimary)),
                    onTap: () {
                      Navigator.pop(ctx);
                      _confirmUnconfirmOperation(op);
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.print_outlined, color: kPrimary),
                  title: const Text('إعادة طباعة', style: TextStyle(color: kTextPrimary)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmReprintOperation(op);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: _kDanger),
                  title: const Text('حذف الطلب', style: TextStyle(color: _kDanger)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmDeleteOperation(op);
                  },
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool get _shouldShowBanner {
    if (widget.hideScanner) {
      return DataService.instance.hasUnconfirmedOrders(widget.customerId);
    } else {
      return DataService.instance.hasConfirmedOrders(widget.customerId);
    }
  }

  String get _bannerText {
    if (widget.hideScanner) {
      return 'لدى العميل طلبات جديدة غير جاهزة. أكّدها لتُضاف إلى هذه البطاقة، وسيتحدّث الوصل تلقائياً.';
    } else {
      return 'لدى العميل طلبات جاهزة. أكّد هذه الطلبات لتُضاف إليها، وسيتحدّث الوصل تلقائياً.';
    }
  }

  Color get _bannerColor => widget.hideScanner ? _kOrange : _kGreen;

  Widget _buildInfoBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _bannerColor.withOpacity(0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _bannerColor.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: _bannerColor, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _bannerText,
              style: TextStyle(color: _bannerColor, fontSize: 12, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ListenableBuilder(
        listenable: DataService.instance,
        builder: (context, _) {
          final customer = DataService.instance.getCustomerById(widget.customerId);
          if (customer == null) return const Scaffold(backgroundColor: kScaffoldBg, body: Center(child: Text('العميل غير موجود')));

          final ops = _getVisibleOps();
          ops.sort((a, b) => b.createdAt.compareTo(a.createdAt));

          final unconfirmedCount = DataService.instance
              .getOperationsForCustomer(widget.customerId)
              .where((o) => o.status == OperationStatus.unconfirmed)
              .length;
          final confirmedCount = DataService.instance
              .getOperationsForCustomer(widget.customerId)
              .where((o) => o.status == OperationStatus.confirmed)
              .length;
          final totalAmount = ops.fold<int>(0, (sum, o) => sum + o.amount);
          final bool canViewReceipt = confirmedCount > 0;

          return Scaffold(
            backgroundColor: kScaffoldBg,
            appBar: AppBar(
              backgroundColor: Colors.transparent, elevation: 0, centerTitle: true, toolbarHeight: 70, leadingWidth: 70,
              leading: Center(child: _buildFloatingButton(icon: Icons.arrow_back, onTap: () => Navigator.pop(context))),
              title: Text(customer.primaryName, style: const TextStyle(color: kTextPrimary, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            body: SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: _neumorphicDecoration(radius: 12),
                      child: widget.hideScanner
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _buildStatItem('الجاهزة', '$confirmedCount', kTextPrimary),
                                Container(width: 1, height: 30, color: Colors.white12),
                                _buildStatItem('الإجمالي', _formatAmount(totalAmount), kTextPrimary),
                              ],
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _buildStatItem('الجديدة', '$unconfirmedCount', _kOrange),
                                Container(width: 1, height: 30, color: Colors.white12),
                                _buildStatItem('الجاهزة', '$confirmedCount', _kGreen),
                                Container(width: 1, height: 30, color: Colors.white12),
                                _buildStatItem('الإجمالي', _formatAmount(totalAmount), kTextPrimary),
                              ],
                            ),
                    ),
                  ),
                  if (!widget.hideScanner) ...[
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: SizedBox(
                        width: double.infinity, height: 45,
                        child: ElevatedButton.icon(
                          onPressed: _openScanner,
                          icon: const Icon(Icons.qr_code_scanner, size: 20, color: kPrimary),
                          label: const Text('مسح الطلبات', style: TextStyle(color: kPrimary, fontWeight: FontWeight.bold, fontSize: 14)),
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1C2733), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                        ),
                      ),
                    ),
                  ],
                  if (_shouldShowBanner) ...[
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: _buildInfoBanner(),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Expanded(
                    child: ops.isEmpty
                        ? Center(
                            child: Text(
                              widget.hideScanner ? 'لا توجد طلبات جاهزة' : 'لا توجد طلبات جديدة',
                              style: const TextStyle(color: kTextSecondary),
                            ),
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            itemCount: ops.length,
                            itemBuilder: (context, index) => _buildOperationCard(ops[index]),
                          ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: !widget.hideScanner
                ? null
                : SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: SizedBox(
                        height: 55,
                        child: ElevatedButton(
                          onPressed: canViewReceipt ? _showReceiptNow : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: canViewReceipt ? _kGreen : const Color(0xFF1C2733),
                            disabledBackgroundColor: const Color(0xFF1C2733),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          child: Text(
                            'الوصل',
                            style: TextStyle(
                              color: canViewReceipt ? Colors.white : Colors.white38,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
          );
        },
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color valueColor) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: kTextSecondary, fontSize: 11)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(color: valueColor, fontWeight: FontWeight.bold, fontSize: 16)),
      ],
    );
  }

  Widget _buildOperationCard(Operation op) {
    final color = _statusColor(op.status);
    final isHighlighted = _highlightedOpId == op.id;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: isHighlighted
          ? BoxDecoration(
              color: Colors.white.withOpacity(0.10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.35), width: 2),
              boxShadow: [
                BoxShadow(color: Colors.white.withOpacity(0.18), blurRadius: 20, spreadRadius: 2),
              ],
            )
          : null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onLongPress: () => _showOperationOptions(op),
          child: Container(
            decoration: _neumorphicDecoration(),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 16, left: 12, top: 12, bottom: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(op.serial, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15), textDirection: TextDirection.ltr),
                            const SizedBox(height: 4),
                            Text('${_formatAmount(op.amount)} د.ع', style: const TextStyle(color: kTextSecondary, fontSize: 13)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(6), border: Border.all(color: color.withOpacity(0.3))),
                        child: Text(_statusLabel(op.status), style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
                Positioned(top: 0, bottom: 0, right: 0, child: Container(width: 6, color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
