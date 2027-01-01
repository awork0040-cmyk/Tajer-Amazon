import '../theme/app_theme.dart' show snackColor;
import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../models/operation_model.dart';
import '../database/backup_data.dart';
import '../database/database_gate.dart';
import '../database/order_rules.dart';
import '../database/order_store.dart';
import '../database/orders_view.dart';
import '../database/read_queries.dart';
import '../database/settings_queries.dart';
import '../widgets/saving_confirm_dialog.dart';
import '../widgets/animated_list_item.dart';
import 'customer_operations_screen.dart' as cust_ops;
import 'customer_profile_screen.dart';
import 'scanner_screen.dart';
import 'trash_screen.dart';

const Color kOrange = Color(0xFFF0883E);
const Color kGreen = Color(0xFF3FB950);
const Color kSilver = Color(0xFFB0BEC5);
const Color kSoftWhite = Color(0xFFE0E0E0);
const Color kDanger = Color(0xFFE53935);

class OrderManagementScreen extends StatefulWidget {
  const OrderManagementScreen({Key? key}) : super(key: key);

  @override
  State<OrderManagementScreen> createState() => _OrderManagementScreenState();
}

class _OrderManagementScreenState extends State<OrderManagementScreen> {
  int _currentTab = 0;
  late int _deliverySubTab;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  final Stream<OrdersView> _view = watchOrdersView();
  final Stream<int> _trashCount = watchTrashCount();
  late OrdersView _data;

  @override
  void initState() {
    super.initState();
    _deliverySubTab = 0;
    appDb.getLastDeliverySubTab().then((v) {
      if (mounted) setState(() => _deliverySubTab = v);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  BoxDecoration _neumorphicDecoration({Color? color, double radius = 16}) {
    return BoxDecoration(
      color: color ?? kSurfaceColor,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white.withOpacity(0.05), width: 1),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 10, offset: const Offset(0, 5))],
    );
  }

  Widget _buildFloatingButton({required IconData icon, required VoidCallback onTap, double borderOpacity = 0.15}) {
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
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withOpacity(borderOpacity), width: 1.5)),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
        ),
      ),
    );
  }

  /// زر سلة المحذوفات (الزاوية اليسرى بالشريط العلوي) مع رقم أحمر صغير
  /// بعدد العناصر المحذوفة، يختفي لما تكون السلة فارغة.
  Widget _buildTrashButton() {
    return StreamBuilder<int>(
      stream: _trashCount,
      builder: (context, snap) {
        final count = snap.data ?? 0;
        return SizedBox(
          width: 70,
          child: Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                _buildFloatingButton(
                  icon: Icons.delete_outline,
                  borderOpacity: 0.02,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const TrashScreen()),
                    );
                  },
                ),
                if (count > 0)
                  Positioned(
                    top: 5,
                    right: 3,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18),
                      height: 18,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFF3B1D22),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: kDanger.withOpacity(0.15), width: 1),
                      ),
                      child: Text(
                        count > 99 ? '99+' : '$count',
                        style: const TextStyle(color: Color(0xFFFF9A97), fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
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

  String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final isAm = dt.hour < 12;
    final period = isAm ? 'ص' : 'م';
    int hour12 = dt.hour % 12;
    if (hour12 == 0) hour12 = 12;
    final min = dt.minute.toString().padLeft(2, '0');
    return '$y/$m/$d  $hour12:$min $period';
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

  Future<String?> _lookupSerial(String serial) async {
    if (await appDb.isLostSerial(serial)) {
      return 'هذا الطلب مفقود من النسخة الاحتياطية. سجّله من جديد واطبع له ملصق جديد، والملصق القديم ملغي.';
    }
    return checkSerial(serial);
  }

  Future<void> _openScannerForSearch() async {
    final serial = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => ScannerScreen(title: 'بحث عن طلب', lookup: _lookupSerial)),
    );
    if (serial == null || serial.isEmpty) return;
    _data = await loadOrdersView();
    final info = await appDb.getOperationCardInfo(serial);
    if (!mounted) return;
    if (info == null) {
      _showSnack('لا يوجد طلب بهذا الرمز', kDanger);
      return;
    }
    if (info.isDelivery || info.isDelivered) {
      _showDeliveryWarning(info);
      return;
    }
    final r = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => cust_ops.CustomerOperationsScreen(
          customerId: info.customerId,
          customerName: info.customerName,
          highlightedOperationId: info.operation.id,
          hideScanner: info.isConfirmed,
          batchKey: info.batchKey,
        ),
      ),
    );
    if (r == true && mounted) _showSnack('تم التسليم للسائق', kGreen);
  }

  void _showDeliveryWarning(OperationCardInfo info) {
    final isDelivered = info.isDelivered;
    final targetStatus = isDelivered ? OperationStatus.delivered : OperationStatus.outForDelivery;
    // بطاقة المرحلة الصحيحة للطلب الممسوح (مجموعته)، وليس كل طلبات العميل
    final groupKey = _data.getStageGroupKey(info.operation);
    final custOps = _data.getOperationsForCustomer(info.customerId);
    final List<Operation> targetOps = custOps
        .where((o) =>
            o.status == targetStatus &&
            (groupKey == null || _data.getStageGroupKey(o) == groupKey))
        .toList();

    // تاريخ بداية البطاقة في مرحلة التوصيل (ثابت)، وليس أحدث createdAt أو deliveredAt
    final DateTime? date = _data.getStageStartForOperation(info.operation);

    final totalAmount = targetOps.fold<int>(0, (s, o) => s + o.amount);
    final dateStr = date != null ? _formatDate(date) : '—';

    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: kSurfaceColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(
            isDelivered ? 'الطلب تم توصيله' : 'الطلب جاري التوصيل',
            style: const TextStyle(color: kTextPrimary, fontSize: 17, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isDelivered
                    ? 'هذا الطلب رقم ${info.operation.serial} يخص العميل "${info.customerName}"، وقد سُلّم للعميل بتاريخ $dateStr.'
                    : 'هذا الطلب رقم ${info.operation.serial} يخص العميل "${info.customerName}"، ويجب أن يكون قد سُلّم للسائق مع باقي الطلبات بتاريخ $dateStr.',
                style: const TextStyle(color: kTextSecondary, fontSize: 13.5, height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  Navigator.pop(ctx);
                  _openFullDeliveryScreen(
                    info.customerId,
                    info.customerName,
                    isDeliveredTab: isDelivered,
                    groupKey: groupKey,
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: _neumorphicDecoration(radius: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 6, height: 40,
                        decoration: BoxDecoration(
                          color: isDelivered ? kSoftWhite : kSilver,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(info.customerName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                            const SizedBox(height: 4),
                            Text('${targetOps.length} طلبات — ${_formatAmount(totalAmount)} د.ع', style: const TextStyle(color: kSilver, fontSize: 12.5)),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_left, color: kTextSecondary, size: 20),
                    ],
                  ),
                ),
              ),
            ],
          ),
          actionsPadding: const EdgeInsets.only(bottom: 12, left: 16, right: 16),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('حسناً', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openFullDeliveryScreen(String customerId, String customerName, {required bool isDeliveredTab, String? groupKey}) {
    final stream = watchOrdersView();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _DeliveryFullScreen(
          customerId: customerId,
          customerName: customerName,
          isDeliveredTab: isDeliveredTab,
          formatAmount: _formatAmount,
          formatDate: _formatDate,
          onOptions: _onSingleOrderOptions,
          stream: stream,
          groupKey: groupKey,
        ),
      ),
    );
  }

  Future<bool> _onCancelSingleOrder(String opId) async {
    final ok = await confirmSave(context,
        title: 'إلغاء الطلب',
        message: 'سيُنقل هذا الطلب إلى سلة المحذوفات.\nوعند استعادته سيرجع لنفس حالته السابقة.',
        confirmLabel: 'تأكيد الإلغاء',
        cancelLabel: 'إغلاق',
        color: kDanger,
        action: () => appDb.cancelDeliveryOrder(opId));
    if (ok && mounted) _showSnack('تم نقل الطلب لسلة المحذوفات', kDanger);
    return ok;
  }

  Future<bool> _onReturnSingleOrder(String opId) async {
    final ok = await confirmSave(context,
        title: 'إرجاع من السائق',
        message: 'هل تريد إرجاع هذا الطلب من السائق؟ سيعود إلى الطلبات الجاهزة.',
        confirmLabel: 'إرجاع',
        cancelLabel: 'إغلاق',
        color: kPrimary.withOpacity(0.78),
        action: () => appDb.returnOperationsFromDriver([opId]));
    if (ok && mounted) _showSnack('تم الإرجاع إلى الطلبات الجاهزة', kGreen);
    return ok;
  }

  Future<void> _onReturnOrders(List<Operation> targetOps) async {
    if (targetOps.isEmpty) return;
    final ids = targetOps.map((o) => o.id).toList();
    final ok = await confirmSave(context,
        title: 'إرجاع من السائق',
        message: 'هل تريد إرجاع جميع طلبات العميل من السائق؟ ستعود إلى الطلبات الجاهزة.',
        confirmLabel: 'إرجاع',
        cancelLabel: 'إغلاق',
        color: kPrimary.withOpacity(0.78),
        action: () => appDb.returnOperationsFromDriver(ids));
    if (ok && mounted) _showSnack('تم الإرجاع إلى الطلبات الجاهزة', kGreen);
  }

  /// true = إرجاع، false = إلغاء، null = أُغلقت القائمة.
  Future<bool?> _showUndoSheet(String title, {TextDirection? titleDirection}) {
    return showModalBottomSheet<bool>(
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
                Text(title, style: const TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.w400), textDirection: titleDirection),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.undo, color: kPrimary),
                  title: const Text('إرجاع من السائق', style: TextStyle(color: kTextPrimary)),
                  onTap: () => Navigator.pop(ctx, true),
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: kDanger),
                  title: const Text('إلغاء الطلب', style: TextStyle(color: kDanger)),
                  onTap: () => Navigator.pop(ctx, false),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _onUndoCard(String customerId, String customerName, List<Operation> ops) async {
    final back = await _showUndoSheet(customerName);
    if (back == null || !mounted) return;
    if (back) {
      await _onReturnOrders(ops);
    } else {
      await _onCancelOrder(customerId, targetOps: ops);
    }
  }

  Future<bool> _onSingleOrderOptions(Operation op) async {
    final back = await _showUndoSheet(op.serial, titleDirection: TextDirection.ltr);
    if (back == null || !mounted) return false;
    return back ? _onReturnSingleOrder(op.id) : _onCancelSingleOrder(op.id);
  }

  Future<void> _onMarkAsDelivered(String customerId, String customerName, {required List<Operation> targetOps}) async {
    if (targetOps.isEmpty) return;
    final ids = targetOps.map((o) => o.id).toList();
    final ok = await confirmSave(context,
        title: 'تأكيد التوصيل',
        message: 'هل تم توصيل طلبات $customerName بنجاح؟\nسيتم نقل ${ids.length} طلب إلى الأرشيف (تم التوصيل).',
        confirmLabel: 'تم التوصيل',
        color: kPrimary.withOpacity(0.78),
        action: () => appDb.markOperationsDelivered(ids));
    if (ok && mounted) _showSnack('تم التوصيل بنجاح', kGreen);
  }

  Future<void> _onCancelOrder(String customerId, {required List<Operation> targetOps}) async {
    if (targetOps.isEmpty) return;
    final ids = targetOps.map((o) => o.id).toList();
    final ok = await confirmSave(context,
        title: 'إلغاء الطلب',
        message: 'سيتم نقل ${ids.length} طلب إلى سلة المحذوفات.\nوعند استعادتها سترجع لنفس حالتها السابقة.',
        confirmLabel: 'تأكيد الإلغاء',
        cancelLabel: 'إغلاق',
        color: kDanger,
        action: () => appDb.deleteOperationsAsCard(ids));
    if (ok && mounted) _showSnack('تم نقل الطلبات لسلة المحذوفات', kDanger);
  }

  Future<void> _confirmDeleteCustomerCard(String customerId, String customerName, List<Operation> ops) async {
    final ids = ops.map((o) => o.id).toList();
    final ok = await confirmSave(context,
        title: 'حذف الطلبات',
        message: 'سيتم حذف ${ids.length} طلب للعميل ($customerName) ونقلها إلى سلة المحذوفات. هل تريد المتابعة؟',
        confirmLabel: 'حذف',
        color: kDanger,
        plain: true,
        action: () => appDb.deleteOperationsAsCard(ids));
    if (ok && mounted) _showSnack('تم نقل الطلبات إلى سلة المحذوفات', kDanger);
  }

  void _showCardLongPressSheet({
    required String customerId,
    required String customerName,
    required List<Operation> cardOps,
    bool showDelete = true,
  }) {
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
                const SizedBox(height: 14),
                Text(customerName, style: const TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.w400)),
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(Icons.person_outline, color: kPrimary),
                  title: const Text('ملف العميل', style: TextStyle(color: kTextPrimary)),
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => CustomerProfileScreen(customerId: customerId)),
                    );
                  },
                ),
                if (showDelete)
                  ListTile(
                    leading: const Icon(Icons.delete_outline, color: kDanger),
                    title: const Text('حذف', style: TextStyle(color: kDanger, fontWeight: FontWeight.w600)),
                    onTap: () {
                      Navigator.pop(ctx);
                      _confirmDeleteCustomerCard(customerId, customerName, cardOps);
                    },
                  ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// [alertColor] غير null يعني وجود تنبيه: تُعرض علامة صغيرة بجانب اسم العميل،
  /// والنص الكامل للتنبيه يظهر داخل البطاقة بعد فتحها (شاشة طلبات العميل).
  Widget _buildCardHeader({
    required String customerName,
    required int ordersCount,
    required int totalAmount,
    required Color accentColor,
    DateTime? date,
    Color? alertColor,
    IconData? alertIcon,
    int alertCount = 0,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(customerName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                  if (alertColor != null) ...[
                    const SizedBox(width: 8),
                    _buildAlertBadge(
                      color: alertColor,
                      icon: alertIcon ?? Icons.info_outline,
                      count: alertCount,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Text('${_formatAmount(totalAmount)} د.ع — $ordersCount طلبات', style: TextStyle(color: accentColor, fontSize: 13, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        if (date != null) ...[
          const SizedBox(width: 8),
          Text(
            _formatDate(date),
            style: TextStyle(color: Colors.white.withOpacity(0.65), fontSize: 13),
          ),
        ],
      ],
    );
  }

  int _countOps(String customerId, OperationStatus status) {
    return _data
        .getOperationsForCustomer(customerId)
        .where((o) => o.status == status)
        .length;
  }

  /// شارة بنفس أسلوب شارات الحالة في التطبيق: خلفية شفافة وإطار رفيع وحواف مدورة.
  Widget _buildAlertBadge({required Color color, required IconData icon, required int count}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 12),
          if (count > 0) ...[
            const SizedBox(width: 4),
            Text(
              '$count',
              style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: kScaffoldBg,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0, centerTitle: true, toolbarHeight: 70, leadingWidth: 70,
          leading: Center(child: _buildFloatingButton(icon: Icons.arrow_back, onTap: () => Navigator.pop(context))),
          title: const Text('إدارة الطلبات', style: TextStyle(color: kTextPrimary, fontWeight: FontWeight.bold, fontSize: 16)),
          actions: [_buildTrashButton()],
        ),
        body: StreamBuilder<OrdersView>(
          stream: _view,
          builder: (context, snap) {
            final view = snap.data;
            if (view == null) {
              return Center(child: snap.hasError ? const Text('تعذر تحميل الطلبات', style: TextStyle(color: kDanger)) : const CircularProgressIndicator());
            }
            _data = view;
            List<Operation> currentOps;
            if (_currentTab == 0) {
              currentOps = _data.getUnconfirmedOperations();
            } else if (_currentTab == 1) {
              currentOps = _data.getConfirmedOperations();
            } else {
              currentOps = _deliverySubTab == 0
                  ? _data.getOutForDeliveryOperations()
                  : _data.getDeliveredOperations();
            }

            final filteredOps = _searchQuery.isEmpty
                ? currentOps
                : currentOps.where((o) => normalizeArabic(o.customerName).contains(normalizeArabic(_searchQuery))).toList();

            final grouped = _groupByCustomer(filteredOps);
            final totalAmount = filteredOps.fold<int>(0, (sum, o) => sum + o.amount);

            return Column(
              children: [
                const SizedBox(height: 10),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: _buildMainTabs()),
                const SizedBox(height: 10),
                if (_currentTab == 2) ...[
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: _buildDeliverySubTabs()),
                  const SizedBox(height: 10),
                ],
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: _neumorphicDecoration(radius: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildStatItem('العملاء', '${grouped.length}'),
                        Container(width: 1, height: 20, color: Colors.white12),
                        _buildStatItem('الطلبات', '${filteredOps.length}'),
                        Container(width: 1, height: 20, color: Colors.white12),
                        _buildStatItem('المبلغ', _formatAmount(totalAmount)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: _buildSearchBar(),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: _buildOrdersList(
                    grouped,
                    tabIndex: _currentTab,
                    isConfirmed: _currentTab == 1,
                    isDelivery: _currentTab == 2 && _deliverySubTab == 0,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    final showScan = _currentTab != 2;
    return Container(
      height: 48,
      decoration: _neumorphicDecoration(),
      child: Row(
        children: [
          if (showScan) ...[
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: const BorderRadius.horizontal(right: Radius.circular(16)),
                onTap: _openScannerForSearch,
                child: Container(
                  width: 130,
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
          ],
          Expanded(
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: kTextPrimary, fontSize: 14),
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'ابحث بالاسم...',
                hintStyle: const TextStyle(color: kTextSecondary, fontSize: 13),
                prefixIcon: const Icon(Icons.search, color: kTextSecondary, size: 20),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, size: 16, color: kTextSecondary),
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
    );
  }

  Widget _buildMainTabs() {
    const titles = ['الطلبات الجديدة', 'الطلبات الجاهزة', 'حالة التوصيل'];
    const colors = [kOrange, kGreen, kSilver];
    return LayoutBuilder(
      builder: (context, constraints) {
        final double w = constraints.maxWidth;
        const int count = 3;
        final double tabWidth = w / count;
        final double indicatorWidth = tabWidth - 8;
        final double rightPos = _currentTab * tabWidth + 4;
        final Color activeColor = colors[_currentTab];

        return Container(
          height: 50,
          decoration: _neumorphicDecoration(radius: 12),
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeInOutCubic,
                right: rightPos, top: 4, bottom: 4, width: indicatorWidth,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeInOutCubic,
                  decoration: BoxDecoration(
                    color: activeColor.withOpacity(0.24),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              Positioned.fill(
                child: Row(
                  children: List.generate(count, (i) {
                    final isActive = _currentTab == i;
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          setState(() {
                            _currentTab = i;
                            _searchController.clear();
                            _searchQuery = '';
                          });
                        },
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeInOutCubic,
                            style: TextStyle(
                              color: isActive ? colors[i] : kTextSecondary.withOpacity(0.72),
                              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                              fontSize: 13,
                            ),
                            child: Text(titles[i]),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDeliverySubTabs() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double w = constraints.maxWidth;
        final double tabWidth = w / 2;
        final double indicatorWidth = tabWidth - 8;
        final double rightPos = _deliverySubTab * tabWidth + 4;

        return Container(
          height: 45,
          decoration: _neumorphicDecoration(radius: 12),
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeInOutCubic,
                right: rightPos, top: 4, bottom: 4, width: indicatorWidth,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeInOutCubic,
                  decoration: BoxDecoration(
                    color: kSilver.withOpacity(0.24),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              Positioned.fill(
                child: Row(
                  children: [
                    _buildSubTabBtn('جاري التوصيل', 0),
                    _buildSubTabBtn('تم التوصيل', 1),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSubTabBtn(String title, int index) {
    final isActive = _deliverySubTab == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          appDb.setLastDeliverySubTab(index);
          setState(() {
            _deliverySubTab = index;
            _searchController.clear();
            _searchQuery = '';
          });
        },
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeInOutCubic,
            style: TextStyle(
              color: isActive ? kSilver : Colors.white.withOpacity(0.68),
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              fontSize: 13,
            ),
            child: Text(title),
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: kTextSecondary, fontSize: 11)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }

  Map<String, List<Operation>> _groupByCustomer(List<Operation> ops) {
    final map = <String, List<Operation>>{};
    for (final op in ops) {
      map.putIfAbsent(op.customerId, () => []).add(op);
    }
    return map;
  }

  /// تاريخ بداية البطاقة: يُقرأ من تاريخ المجموعة المحفوظ. الاحتياط فقط
  /// لبيانات لم تُرحَّل (لا يحدث عملياً بعد التهيئة/الاستعادة).
  DateTime _groupStartFor(String groupKey, List<Operation> ops) {
    final stored = _data.getGroupStart(groupKey);
    if (stored != null) return stored;
    return ops.map((o) => o.createdAt).reduce((a, b) => a.isBefore(b) ? a : b);
  }

  Widget _buildOrdersList(
    Map<String, List<Operation>> grouped, {
    required int tabIndex,
    required bool isConfirmed,
    required bool isDelivery,
  }) {
    if (grouped.isEmpty) {
      return Center(
        child: Text(
          isConfirmed
              ? 'لا توجد طلبات جاهزة'
              : isDelivery
                  ? 'لا توجد طلبات جاري توصيلها'
                  : 'لا توجد طلبات جديدة',
          style: const TextStyle(color: kTextSecondary, fontSize: 14),
        ),
      );
    }

    if (isConfirmed) {
      final List<ConfirmedOrderCardData> confirmedCards = [];
      for (final customerId in grouped.keys) {
        confirmedCards.addAll(_data.getConfirmedCardsForCustomer(customerId));
      }
      confirmedCards.sort((a, b) => b.date.compareTo(a.date));

      return ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        itemCount: confirmedCards.length,
        itemBuilder: (context, index) {
          final card = confirmedCards[index];
          final hasUnconfirmed = _data.hasUnconfirmedOrders(card.customerId);

          return AnimatedListItem(
            key: ValueKey('confirmed_${card.batchKey}'),
            index: index,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () async {
                    final r = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => cust_ops.CustomerOperationsScreen(
                          customerId: card.customerId,
                          customerName: card.customerName,
                          hideScanner: true,
                          batchKey: card.batchKey,
                        ),
                      ),
                    );
                    if (r == true && mounted) _showSnack('تم التسليم للسائق', kGreen);
                  },
                  onLongPress: () => _showCardLongPressSheet(
                    customerId: card.customerId,
                    customerName: card.customerName,
                    cardOps: card.operations,
                  ),
                  child: Container(
                    decoration: _neumorphicDecoration(),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 16, left: 12, top: 12, bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildCardHeader(
                                customerName: card.customerName,
                                ordersCount: card.ordersCount,
                                totalAmount: card.totalAmount,
                                accentColor: kGreen,
                                date: card.date,
                                alertColor: hasUnconfirmed ? kOrange : null,
                                alertIcon: Icons.hourglass_top,
                                alertCount: hasUnconfirmed ? _countOps(card.customerId, OperationStatus.unconfirmed) : 0,
                              ),
                            ],
                          ),
                        ),
                        Positioned(top: 0, bottom: 0, right: 0, child: Container(width: 6, color: kGreen)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
    }

    // بطاقات الجديدة / جاري التوصيل / تم التوصيل: بطاقة لكل مجموعة (مفتاح المجموعة)
    // حتى لا تختلط مجموعتان منفصلتان لنفس العميل في بطاقة واحدة.
    final Map<String, List<Operation>> groups = {};
    for (final list in grouped.values) {
      for (final op in list) {
        final key = _data.getStageGroupKey(op) ?? '${op.customerId}_nogroup';
        groups.putIfAbsent(key, () => []).add(op);
      }
    }

    final entries = groups.entries.toList();
    entries.sort((a, b) {
      final aStart = _groupStartFor(a.key, a.value);
      final bStart = _groupStartFor(b.key, b.value);
      return bStart.compareTo(aStart);
    });

    final isDeliveredSubTab = tabIndex == 2 && _deliverySubTab == 1;

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        final groupKey = entry.key;
        final ops = entry.value;
        final customerId = ops.first.customerId;
        final customerName = ops.first.customerName;
        final total = ops.fold<int>(0, (sum, o) => sum + o.amount);

        final hasConfirmedOps = _data.hasConfirmedOrders(customerId);

        // تاريخ بداية دخول البطاقة إلى المرحلة (ثابت)
        final cardDate = _groupStartFor(groupKey, ops);

        Color stripColor = isDelivery ? kSoftWhite : kOrange;
        if (isDeliveredSubTab) stripColor = kSoftWhite;

        // توحيد وضوح نصوص بطاقة «تم التوصيل» مع بطاقة «جاري التوصيل»
        final Color textAccent = (isDelivery || isDeliveredSubTab) ? kSilver : stripColor;

        return AnimatedListItem(
          key: ValueKey('${tabIndex}_${_deliverySubTab}_$groupKey'),
          index: index,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  if (tabIndex == 2) {
                    _openFullDeliveryScreen(customerId, customerName, isDeliveredTab: isDeliveredSubTab, groupKey: groupKey);
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => cust_ops.CustomerOperationsScreen(
                          customerId: customerId,
                          customerName: customerName,
                          hideScanner: false,
                        ),
                      ),
                    );
                  }
                },
                onLongPress: () {
                  if (tabIndex == 0) {
                    _showCardLongPressSheet(
                      customerId: customerId,
                      customerName: customerName,
                      cardOps: ops,
                    );
                  } else if (tabIndex == 2 && !isDeliveredSubTab) {
                    _showCardLongPressSheet(
                      customerId: customerId,
                      customerName: customerName,
                      cardOps: ops,
                      showDelete: false,
                    );
                  } else if (tabIndex == 2 && isDeliveredSubTab) {
                    _showCardLongPressSheet(
                      customerId: customerId,
                      customerName: customerName,
                      cardOps: ops,
                    );
                  }
                },
                child: Container(
                  decoration: _neumorphicDecoration(),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 16, left: 12, top: 12, bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildCardHeader(
                              customerName: customerName,
                              ordersCount: ops.length,
                              totalAmount: total,
                              accentColor: textAccent,
                              date: cardDate,
                              alertColor: (tabIndex == 0 && hasConfirmedOps) ? kGreen : null,
                              alertIcon: Icons.check,
                              alertCount: (tabIndex == 0 && hasConfirmedOps) ? _countOps(customerId, OperationStatus.confirmed) : 0,
                            ),
                            if (isDelivery) ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextButton(
                                      onPressed: () => _onUndoCard(customerId, customerName, ops),
                                      style: TextButton.styleFrom(
                                        backgroundColor: kOrange.withOpacity(0.15),
                                        padding: const EdgeInsets.symmetric(vertical: 14),
                                        minimumSize: const Size(0, 46),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                      child: Text('تراجع', style: TextStyle(color: kOrange, fontWeight: FontWeight.bold, fontSize: 13)),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => _onMarkAsDelivered(customerId, customerName, targetOps: ops),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: kPrimary.withOpacity(0.78),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 14),
                                        minimumSize: const Size(0, 46),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                        elevation: 0,
                                      ),
                                      child: const Text('تم التوصيل', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      Positioned(top: 0, bottom: 0, right: 0, child: Container(width: 6, color: stripColor)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DeliveryFullScreen extends StatelessWidget {
  final String customerId;
  final String customerName;
  final bool isDeliveredTab;
  final String Function(int) formatAmount;
  final String Function(DateTime) formatDate;
  final Future<bool> Function(Operation op) onOptions;
  final Stream<OrdersView> stream;

  /// إن وُجد: تُعرض عمليات هذه المجموعة (البطاقة) فقط.
  final String? groupKey;

  const _DeliveryFullScreen({
    required this.customerId,
    required this.customerName,
    required this.isDeliveredTab,
    required this.formatAmount,
    required this.formatDate,
    required this.onOptions,
    required this.stream,
    this.groupKey,
  });

  BoxDecoration _neumorphicDecoration({Color? color, double radius = 16}) {
    return BoxDecoration(
      color: color ?? kSurfaceColor,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white.withOpacity(0.05), width: 1),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 10, offset: const Offset(0, 5))],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: StreamBuilder<OrdersView>(
        stream: stream,
        builder: (context, snap) {
          final data = snap.data;
          if (data == null) {
            return Scaffold(backgroundColor: kScaffoldBg, body: Center(child: snap.hasError ? const Text('تعذر تحميل الطلبات', style: TextStyle(color: kDanger)) : const CircularProgressIndicator()));
          }
          final targetStatus = isDeliveredTab ? OperationStatus.delivered : OperationStatus.outForDelivery;
          final ops = data
              .getOperationsForCustomer(customerId)
              .where((o) =>
                  o.status == targetStatus &&
                  (groupKey == null || data.getStageGroupKey(o) == groupKey))
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

          final totalAmount = ops.fold<int>(0, (s, o) => s + o.amount);

          return Scaffold(
            backgroundColor: kScaffoldBg,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              centerTitle: true,
              toolbarHeight: 70,
              leadingWidth: 70,
              leading: Center(
                child: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Material(
                    color: const Color(0xFF1C2733),
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withOpacity(0.15), width: 1.5),
                        ),
                        child: const Icon(Icons.arrow_back, color: Colors.white, size: 24),
                      ),
                    ),
                  ),
                ),
              ),
              title: Text(
                customerName,
                style: const TextStyle(color: kTextPrimary, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            body: SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: _neumorphicDecoration(radius: 14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Column(
                            children: [
                              const Text('الطلبات', style: TextStyle(color: kTextSecondary, fontSize: 11)),
                              const SizedBox(height: 4),
                              Text('${ops.length}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                            ],
                          ),
                          Container(width: 1, height: 26, color: Colors.white12),
                          Column(
                            children: [
                              const Text('المبلغ', style: TextStyle(color: kTextSecondary, fontSize: 11)),
                              const SizedBox(height: 4),
                              Text('${formatAmount(totalAmount)} د.ع', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ops.isEmpty
                        ? const Center(child: Text('لا توجد طلبات', style: TextStyle(color: kTextSecondary)))
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: ops.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final op = ops[i];
                              return GestureDetector(
                                onLongPress: isDeliveredTab
                                    ? null
                                    : () async {
                                        final last = ops.length == 1;
                                        if (await onOptions(op) && last && context.mounted) Navigator.pop(context);
                                      },
                                child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: _neumorphicDecoration(radius: 12),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            op.serial,
                                            style: const TextStyle(color: kTextPrimary, fontWeight: FontWeight.bold, fontSize: 14),
                                            textDirection: TextDirection.ltr,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${formatAmount(op.amount)} د.ع',
                                            style: const TextStyle(color: kTextSecondary, fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      formatDate(op.createdAt),
                                      style: TextStyle(color: Colors.white.withOpacity(0.65), fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
