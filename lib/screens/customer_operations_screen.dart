import '../theme/app_theme.dart' show snackColor;
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/constants.dart';
import '../models/operation_model.dart';
import '../database/backup_data.dart';
import '../database/customer_ops_view.dart';
import '../database/customer_store.dart';
import '../database/database_gate.dart';
import '../database/order_rules.dart';
import '../database/order_store.dart';
import '../database/read_queries.dart';
import '../services/printer_service.dart';
import '../utils/amount_rule.dart';
import '../widgets/db_feedback.dart';
import '../widgets/saving_confirm_dialog.dart';
import '../services/sticker_print_helper.dart';
import 'delivery_receipt_screen.dart';
import 'scanner_screen.dart';

const Color _kOrange = Color(0xFFF0883E);
const Color _kGreen = Color(0xFF3FB950);
const Color kSilver = Color(0xFFB0BEC5);
const Color _kDanger = Color(0xFFE53935);

class CustomerOperationsScreen extends StatefulWidget {
  final String customerId;
  final String customerName;
  final bool autoOpenScanner;
  final bool hideScanner;
  final String? highlightedOperationId;
  final String? batchKey;

  const CustomerOperationsScreen({
    Key? key,
    required this.customerId,
    required this.customerName,
    this.autoOpenScanner = false,
    this.hideScanner = false,
    this.batchKey,
    this.highlightedOperationId,
  }) : super(key: key);

  @override
  State<CustomerOperationsScreen> createState() => _CustomerOperationsScreenState();
}

class _CustomerOperationsScreenState extends State<CustomerOperationsScreen> {
  final ScrollController _scrollController = ScrollController();
  String? _highlightedOpId;
  late final Stream<CustomerOpsView> _stream = watchCustomerOps(widget.customerId, widget.batchKey);
  CustomerOpsView? _data;
  String? _scannedKey;
  bool _scrolled = false;

  @override
  void initState() {
    super.initState();
    _highlightedOpId = widget.highlightedOperationId;

    if (widget.autoOpenScanner) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openScanner());
    }

    if (_highlightedOpId != null) {
      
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
    final d = _data;
    if (d == null) return [];
    if (widget.hideScanner && widget.batchKey != null) return [...d.batch];
    final want = widget.hideScanner ? OperationStatus.confirmed : OperationStatus.unconfirmed;
    return d.ops.where((o) => o.status == want).toList();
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
      backgroundColor: snackColor(color),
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

  Future<String?> _lookupSerial(String serial) async {
    if (await appDb.isLostSerial(serial)) {
      return 'هذا الطلب مفقود من النسخة الاحتياطية. سجّله من جديد واطبع له ملصق جديد، والملصق القديم ملغي.';
    }
    return checkSerial(serial);
  }

  Future<void> _openScanner() async {
    Future<int> countNew() async => (await appDb.getOperationsForCustomer(widget.customerId))
        .where((o) => o.status == OperationStatus.unconfirmed)
        .length;
    final total = await countNew();
    if (!mounted) return;
    if (total == 0) {
      _showSnack('تم تجهيز جميع الطلبات', _kGreen);
      return;
    }
    var remaining = total;
    Operation? lastOp;
    bool allDone = false;
    String fmt(int a) => _formatAmount(a);

    Future<ScanOutcome> handleScan(String serial) async {
      final op = await appDb.getOperationBySerial(serial);
      if (op == null || op.status == OperationStatus.deleted) {
        return const ScanOutcome.fail('لا يوجد طلب بهذا الرمز');
      }
      if (op.customerId != widget.customerId) {
        return const ScanOutcome.fail('هذا الطلب لا يخص هذا العميل');
      }
      lastOp = op;
      if (op.status == OperationStatus.confirmed) {
        return const ScanOutcome.fail('هذا الطلب جاهز مسبقاً.');
      }
      if (op.status == OperationStatus.outForDelivery) {
        return const ScanOutcome.fail('هذا الطلب مع السائق.');
      }
      if (op.status == OperationStatus.delivered) {
        return const ScanOutcome.fail('هذا الطلب تم توصيله للعميل.');
      }
      try {
        await appDb.confirmOperation(op.id);
        final saved = await appDb.getOperationBySerial(serial);
        if (saved != null) _scannedKey = appDb.getStageGroupKey(saved);
        remaining = await countNew();
      } catch (_) {
        return const ScanOutcome.fail('لم يتم الحفظ، يرجى المحاولة مرة أخرى.');
      }
      if (remaining == 0) {
        allDone = true;
        return ScanOutcome.ok(message: 'تم تأكيد الطلب ${op.serial}', close: true);
      }
      return ScanOutcome.ok(message: 'تم تأكيد الطلب ${op.serial}');
    }

    Widget buildCard(BuildContext ctx, ScanOutcome? last) {
      final done = total - remaining;
      final op = lastOp;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('تم تجهيز $done من $total', style: const TextStyle(color: kPrimary, fontSize: 18, fontWeight: FontWeight.bold)),
          if (op == null && last == null) ...[
            const SizedBox(height: 8),
            const Text('وجّه الكاميرا نحو ستيكر الطلب', style: TextStyle(color: kTextSecondary, fontSize: 13)),
          ],
          if (op != null) ...[
            const SizedBox(height: 10),
            Divider(color: Colors.white.withOpacity(0.1), height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: Text(widget.customerName, style: const TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.bold))),
                Text('${fmt(op.amount)} د.ع', style: const TextStyle(color: kTextPrimary, fontSize: 15, fontWeight: FontWeight.bold)),
              ],
            ),
          ],
          if (last != null && last.message.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(last.message, style: TextStyle(color: last.success ? _kGreen : _kDanger, fontSize: 14, fontWeight: FontWeight.bold)),
          ],
        ],
      );
    }

    await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ScannerScreen(
          title: 'طلبات ${widget.customerName}',
          lookup: _lookupSerial,
          onScan: handleScan,
          cardBuilder: buildCard,
        ),
      ),
    );
    if (!mounted) return;
    if (allDone) _showCompletionDialog();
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
                        if (mounted) _showReceiptNow(exitAfterClose: true, batchKey: _scannedKey);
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

  Future<void> _showReceiptNow({bool exitAfterClose = false, String? batchKey}) async {
    final row = await appDb.getCustomerById(widget.customerId);
    if (row == null) return;
    final key = batchKey ?? widget.batchKey;
    final ops = key != null
        ? await appDb.getConfirmedOperationsInBatch(widget.customerId, key)
        : (await appDb.getOperationsForCustomer(widget.customerId))
            .where((o) => o.status == OperationStatus.confirmed)
            .toList();
    if (ops.isEmpty || !mounted) return;
    final total = ops.fold<int>(0, (s, o) => s + o.amount);
    final latest = ops.map((o) => o.createdAt).reduce((a, b) => a.isAfter(b) ? a : b);
    await showDialog(
      context: context,
      builder: (_) => DeliveryReceiptScreen(
        customer: row.toModel(),
        operations: ops,
        totalAmount: total,
        dateTime: latest,
      ),
    );
    if (exitAfterClose && mounted) Navigator.pop(context);
  }

  Future<void> _onDeliverToDriver(String customerName) async {
    final confirmedOps = _getVisibleOps().where((o) => o.status == OperationStatus.confirmed).toList();
    if (confirmedOps.isEmpty) return;
    final ids = confirmedOps.map((o) => o.id).toList();
    final total = confirmedOps.fold<int>(0, (s, o) => s + o.amount);
    final ok = await confirmSave(context,
        title: 'تسليم للسائق',
        message: 'هل تريد تسليم طلبات العميل "$customerName" للسائق؟\nسيتم نقل ${ids.length} طلب (${_formatAmount(total)} د.ع) إلى حالة "جاري التوصيل".',
        confirmLabel: 'تسليم',
        color: kPrimary.withOpacity(0.78),
        action: () => appDb.deliverOperationsToDriver(ids));
    if (ok && mounted) Navigator.pop(context, true);
  }

  Future<void> _editOperationPrice(Operation op) async {
    final controller = TextEditingController(text: op.amount.toString());
    final priceError = ValueNotifier<String?>(null);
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
          content: ValueListenableBuilder<String?>(
            valueListenable: priceError,
            builder: (_, error, __) => TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(7)],
              autofocus: true,
              style: const TextStyle(color: kTextPrimary),
              onChanged: (_) => priceError.value = null,
              decoration: InputDecoration(
                labelText: 'السعر الجديد',
                labelStyle: const TextStyle(color: kTextSecondary),
                errorText: error,
                errorMaxLines: 3,
              ),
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
                if (parsed == null) {
                  priceError.value = amountError(0);
                  return;
                }
                if (parsed == op.amount) {
                  Navigator.pop(ctx);
                  return;
                }
                final error = amountError(parsed);
                if (error != null) {
                  priceError.value = error;
                  return;
                }
                if (!PrinterService.instance.isConnected) {
                  priceError.value = 'الطابعة غير متصلة، لم يتم تغيير السعر.';
                  return;
                }
                Navigator.pop(ctx, parsed);
              },
              style: ElevatedButton.styleFrom(backgroundColor: kPrimary),
              child: const Text('حفظ', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );

    if (newPrice == null || !mounted) return;
    Operation? updated;
    final done = await runDb(context, () async {
      updated = (await appDb.updateOperation(op.id, newAmount: newPrice))?.toModel();
    });
    if (!done || !mounted) return;
    final saved = updated;
    if (saved == null) {
      _showSnack('تعذر تحديث الطلب', _kDanger);
      return;
    }
    var printed = false;
    try {
      printed = await StickerPrintHelper.printOperation(context, saved, confirmInDirectMode: false);
    } catch (_) {}
    if (!mounted) return;
    if (printed) {
      _showSnack('تم تحديث السعر برقم تسلسل جديد', _kGreen);
    } else {
      _showSnack('الملصق القديم ملغي، اطبع الملصق الجديد من «إعادة طباعة»', _kDanger);
    }
  }

  Future<void> _confirmReprintOperation(Operation op) async {
    await StickerPrintHelper.printOperation(context, op, confirmInDirectMode: true);
  }

  Future<void> _confirmUnconfirmOperation(Operation op) async {
    final ok = await confirmSave(context,
        title: 'إلغاء التأكيد',
        message: 'هل تريد إلغاء تأكيد الطلب ${op.serial} وإرجاعه إلى "الطلبات الجديدة"؟',
        confirmLabel: 'تأكيد الإلغاء',
        color: _kOrange,
        action: () => appDb.unconfirmOperation(op.id));
    if (ok && mounted) _showSnack('تم إلغاء تأكيد ${op.serial}', _kOrange);
  }

  Future<void> _confirmDeleteOperation(Operation op) async {
    final name = _data?.customer?.primaryName ?? widget.customerName;
    final ok = await confirmSave(context,
        title: 'حذف الطلب',
        message: 'سيتم نقل الطلب ${op.serial} إلى سلة المحذوفات\nوقد لا تتمكن من استرجاعه بعد تسليم باقي طلبات $name للسائق',
        confirmLabel: 'حذف',
        color: _kDanger,
        action: () => appDb.deleteOperation(op.id));
    if (ok && mounted) _showSnack('تم الحذف', _kDanger);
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
      return _data!.hasUnconfirmedOrders(widget.customerId);
    } else {
      return _data!.hasConfirmedOrders(widget.customerId);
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
      child: StreamBuilder<CustomerOpsView>(
        stream: _stream,
        builder: (context, snap) {
          final data = snap.data;
          if (data == null) {
            return Scaffold(backgroundColor: kScaffoldBg, body: Center(child: snap.hasError ? const Text('تعذر تحميل الطلبات', style: TextStyle(color: _kDanger)) : const CircularProgressIndicator()));
          }
          _data = data;
          if (!_scrolled && _highlightedOpId != null) {
            _scrolled = true;
            WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToHighlighted());
          }
          final customer = data.customer;
          if (customer == null) return const Scaffold(backgroundColor: kScaffoldBg, body: Center(child: Text('العميل غير موجود')));

          final ops = _getVisibleOps();
          ops.sort((a, b) => b.createdAt.compareTo(a.createdAt));

          final unconfirmedCount = _data!
              .getOperationsForCustomer(widget.customerId)
              .where((o) => o.status == OperationStatus.unconfirmed)
              .length;
          final confirmedCount = _data!
              .getOperationsForCustomer(widget.customerId)
              .where((o) => o.status == OperationStatus.confirmed)
              .length;
          final totalAmount = ops.fold<int>(0, (sum, o) => sum + o.amount);
          final bool canViewReceipt = ops.any((o) => o.status == OperationStatus.confirmed);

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
                        child: Row(
                          children: [
                            Expanded(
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
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: canViewReceipt ? () => _onDeliverToDriver(widget.customerName) : null,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: canViewReceipt ? kPrimary.withOpacity(0.78) : const Color(0xFF1C2733),
                                  disabledBackgroundColor: const Color(0xFF1C2733),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                                child: Text(
                                  'تسليم للسائق',
                                  style: TextStyle(
                                    color: canViewReceipt ? Colors.white : Colors.white38,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ),
                          ],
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
