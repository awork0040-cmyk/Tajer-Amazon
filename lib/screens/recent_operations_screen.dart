import '../theme/app_theme.dart' show snackColor;
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/constants.dart';
import '../models/operation_model.dart';
import '../database/database_gate.dart';
import '../database/order_rules.dart';
import '../database/order_store.dart';
import '../database/read_queries.dart';
import '../services/printer_service.dart';
import '../utils/amount_rule.dart';
import '../widgets/db_feedback.dart';
import '../services/sticker_print_helper.dart';
import '../widgets/animated_list_item.dart';
import 'scanner_screen.dart';

class RecentOperationsScreen extends StatefulWidget {
  const RecentOperationsScreen({Key? key}) : super(key: key);
  @override
  State<RecentOperationsScreen> createState() => _RecentOperationsScreenState();
}

class _RecentOperationsScreenState extends State<RecentOperationsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  late final Stream<List<Operation>> _recent = watchRecentOperations();

  void _onCardTap(Operation op) {
    if (op.status == OperationStatus.outForDelivery) {
      _showSnack('الطلب الآن مع السائق ولا يمكن تعديله', Colors.orange);
    } else if (op.status == OperationStatus.delivered) {
      _showSnack('الطلب تم توصيله ولا يمكن تعديله', Colors.orange);
    } else {
      _showOptionsSheet(op);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg), backgroundColor: snackColor(color), behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  Future<void> _openScanner() async {
    final serial = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => ScannerScreen(title: 'بحث بآخر الطلبات', lookup: checkSerial)),
    );
    if (serial != null && serial.isNotEmpty) {
      _searchController.text = serial;
      setState(() => _searchQuery = serial);
    }
  }

  void _showOptionsSheet(Operation op) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: kSurfaceColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(width: 36, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                const SizedBox(height: 16),
                Text(op.customerName, style: const TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Divider(color: Colors.white12, thickness: 0.5, height: 1),
                const SizedBox(height: 8),
                _buildSheetItem(
                  icon: Icons.edit,
                  title: 'تعديل السعر',
                  iconColor: kPrimary,
                  textColor: Colors.white,
                  onTap: () {
                    Navigator.pop(context);
                    _showEditDialog(op);
                  },
                ),
                _buildSheetItem(
                  icon: Icons.print,
                  title: 'إعادة طباعة',
                  iconColor: kPrimary,
                  textColor: Colors.white,
                  onTap: () {
                    Navigator.pop(context);
                    StickerPrintHelper.printOperation(
                      this.context,
                      op,
                      confirmInDirectMode: true,
                    );
                  },
                ),
                _buildSheetItem(
                  icon: Icons.delete_outline,
                  title: 'حذف',
                  iconColor: Colors.red,
                  textColor: Colors.red,
                  onTap: () {
                    Navigator.pop(context);
                    _confirmDelete(op);
                  },
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSheetItem({required IconData icon, required String title, required Color iconColor, required Color textColor, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: 16),
            Text(title, style: TextStyle(color: textColor, fontSize: 15, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  void _showEditDialog(Operation op) {
    final amountController = TextEditingController(text: op.amount.toString());
    final priceError = ValueNotifier<String?>(null);
    showDialog(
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
              controller: amountController,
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
              onPressed: () async {
                final newAmount = int.tryParse(amountController.text.trim());
                if (newAmount == null) { priceError.value = amountError(0); return; }
                if (newAmount == op.amount) { Navigator.pop(ctx); return; }
                final error = amountError(newAmount);
                if (error != null) { priceError.value = error; return; }
                if (!PrinterService.instance.isConnected) { priceError.value = 'الطابعة غير متصلة، لم يتم تغيير السعر.'; return; }
                Navigator.pop(ctx);
                Operation? updated;
                final done = await runDb(context, () async {
                  updated = (await appDb.updateOperation(op.id, newAmount: newAmount))?.toModel();
                });
                if (!done || !mounted) return;
                final saved = updated;
                if (saved == null) { _showSnack('تعذر تحديث الطلب', Colors.red); return; }
                var printed = false;
                try {
                  printed = await StickerPrintHelper.printOperation(context, saved, confirmInDirectMode: false);
                } catch (_) {}
                if (!printed && mounted) _showSnack('الملصق القديم ملغي، اطبع الجديد من إعادة طباعة', Colors.red);
              },
              style: ElevatedButton.styleFrom(backgroundColor: kPrimary),
              child: const Text('حفظ', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
  void _confirmDelete(Operation op) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kSurfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('حذف الطلب', style: TextStyle(color: kTextPrimary, fontSize: 18, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
        content: Text('سيتم نقل الطلب ${op.serial} إلى سلة المحذوفات. هل تريد المتابعة؟', style: const TextStyle(color: kTextSecondary, fontSize: 14), textAlign: TextAlign.center),
        actionsPadding: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: const Text('إلغاء', style: TextStyle(color: kTextSecondary, fontSize: 15)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final done = await runDb(context, () => appDb.deleteOperation(op.id));
                    if (done && mounted) _showSnack('تم نقل الطلب لسلة المحذوفات', Colors.red);
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, elevation: 0, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: const Text('حذف', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: kScaffoldBg,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          toolbarHeight: 70,
          leadingWidth: 70,
          leading: Center(child: _buildFloatingButton(icon: Icons.arrow_back, onTap: () => Navigator.pop(context))),
          title: const Text('آخر الطلبات', style: TextStyle(color: kTextPrimary, fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        body: StreamBuilder<List<Operation>>(
          stream: _recent,
          builder: (context, snapshot) {
            final ops = snapshot.data ?? const <Operation>[];
            final filtered = _searchQuery.isEmpty
                ? ops
                : ops.where((o) => normalizeArabic(o.customerName).contains(normalizeArabic(_searchQuery)) || o.serial.contains(_searchQuery)).toList();

            return Column(
              children: [
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Container(
                    height: 48,
                    decoration: _neumorphicDecoration(),
                    child: Row(
                      children: [
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: const BorderRadius.horizontal(right: Radius.circular(16)),
                            onTap: _openScanner,
                            child: Container(
                              width: 140,
                              height: 48,
                              alignment: Alignment.center,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Icon(Icons.qr_code_scanner, color: kPrimary, size: 20),
                                  SizedBox(width: 6),
                                  Text('مسح QR', style: TextStyle(color: kPrimary, fontSize: 13, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Container(width: 1, height: 24, color: Colors.white12),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            style: const TextStyle(color: kTextPrimary, fontSize: 14),
                            onChanged: (v) => setState(() => _searchQuery = v),
                            decoration: InputDecoration(
                              hintText: 'ابحث بالاسم أو التسلسل...',
                              hintStyle: const TextStyle(color: kTextSecondary, fontSize: 13),
                              prefixIcon: const Icon(Icons.search, color: kTextSecondary, size: 20),
                              suffixIcon: _searchQuery.isEmpty
                                  ? null
                                  : IconButton(
                                      icon: const Icon(Icons.close, color: kTextSecondary, size: 16),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _searchQuery = '');
                                      },
                                    ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(vertical: 14),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text('الطلبات من آخر 24 ساعة', style: TextStyle(color: kTextSecondary.withOpacity(0.7), fontSize: 12)),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: snapshot.hasError
                      ? Center(child: Text('تعذرت القراءة: ${snapshot.error}', style: const TextStyle(color: kTextSecondary)))
                      : !snapshot.hasData
                      ? const Center(child: CircularProgressIndicator())
                      : filtered.isEmpty
                      ? const Center(child: Text('لا توجد طلبات في آخر 24 ساعة', style: TextStyle(color: kTextSecondary, fontSize: 14)))
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final op = filtered[index];
                            return AnimatedListItem(
                              index: index,
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () => _onCardTap(op),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: _neumorphicDecoration(),
                                    foregroundDecoration: op.status == OperationStatus.outForDelivery || op.status == OperationStatus.delivered
                                        ? BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(16))
                                        : null,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(op.customerName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                                        const SizedBox(height: 4),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text('${_formatAmount(op.amount)} د.ع', style: const TextStyle(color: kTextPrimary, fontSize: 13)),
                                            Text(op.serial, style: const TextStyle(color: kTextSecondary, fontSize: 12)),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
