import '../theme/app_theme.dart' show snackColor;
import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../models/customer_model.dart';
import '../models/operation_model.dart';
import 'dart:async';
import '../database/database_gate.dart';
import '../database/order_rules.dart';
import '../database/read_queries.dart';
import '../database/trash_view.dart';
import '../widgets/saving_confirm_dialog.dart';

class TrashScreen extends StatefulWidget {
  const TrashScreen({Key? key}) : super(key: key);

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen> {
  static const Color _red = Color(0xFFE53935);
  static const Color _green = Color(0xFF3FB950);
  static const Color _orange = Color(0xFFF0883E);

  TrashData? _data;
  StreamSubscription<TrashData>? _sub;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _sub = watchTrash().listen((d) {
      if (mounted) setState(() => _data = d);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  BoxDecoration _neumorphicDecoration({Color? color, double radius = 16}) {
    return BoxDecoration(
      color: color ?? kSurfaceColor,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white.withOpacity(0.05), width: 1),
      boxShadow: [
        BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 10, offset: const Offset(0, 5)),
      ],
    );
  }

  Widget _buildFloatingButton({required IconData icon, required VoidCallback onTap}) {
    return Container(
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
          onTap: onTap,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.15), width: 1.5),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
        ),
      ),
    );
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: snackColor(color),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '—';
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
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

  String _remainingText(int days) {
    if (days <= 0) return 'سيُحذف قريباً';
    if (days == 1) return 'متبقي: يوم واحد';
    if (days == 2) return 'متبقي: يومان';
    if (days <= 10) return 'متبقي: $days أيام';
    return 'متبقي: $days يوماً';
  }

  /// تاريخ حذف العميل تقديرياً = أحدث deletedAt بين عملياته المحذوفة.
  /// يرجع null إذا لم تكن له عمليات (لا يمكن معرفة تاريخ حذفه بدقة).
  Future<bool> _ask(String title, String message, String label, Color color,
      Future<void> Function() action,
      {bool warn = false, int lock = 0}) {
    return confirmSave(
      context,
      title: title,
      message: message,
      confirmLabel: label,
      color: color,
      lockSeconds: lock,
      action: action,
      body: !warn
          ? null
          : (_) => Column(mainAxisSize: MainAxisSize.min, children: [
                Text(message, textAlign: TextAlign.center, style: const TextStyle(color: kTextSecondary)),
                const SizedBox(height: 12),
                const Text('تنبيه: بعد هذا الحذف لن تتمكن من استرجاع طلب آخر محذوف كان معه.',
                    textAlign: TextAlign.center, style: TextStyle(color: _red)),
              ]),
    );
  }

  Future<void> _info(String title, String message) => showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: kSurfaceColor,
          title: Text(title, textAlign: TextAlign.center, style: const TextStyle(color: kTextPrimary, fontSize: 16)),
          content: Text(message, textAlign: TextAlign.center, style: const TextStyle(color: kTextSecondary, height: 1.5)),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimaryDark,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(140, 46),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('تم', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ),
          ],
        ),
      );

  Future<bool> _hasCustomer(String id, String what) async {
    if (await appDb.getCustomerById(id) != null) return true;
    if (mounted) _showSnack('لا يمكن استعادة $what حتى تستعيد العميل أولاً', _orange);
    return false;
  }

  Future<void> _restoreCustomer(MockCustomer c) async {
    var name = c.primaryName;
    var ok = false;
    if (await appDb.restoreNameConflict(c.id) == null) {
      if (!mounted) return;
      final done = await _ask('استعادة العميل', 'هل تريد استعادة العميل "$name"؟', 'استعادة', kPrimaryDark,
          () async => ok = await appDb.restoreCustomer(c.id));
      if (!done) return;
    } else {
      String? error;
      if (!mounted) return;
      final done = await confirmSave(
        context,
        title: 'استعادة العميل',
        message: '',
        confirmLabel: 'استرجاع',
        color: kPrimaryDark,
        body: (setInner) => Column(mainAxisSize: MainAxisSize.min, children: [
          Text('يوجد عميل بنفس الاسم (${c.primaryName}). اكتب اسماً جديداً للعميل قبل الاسترجاع.',
              textAlign: TextAlign.center, style: const TextStyle(color: kTextSecondary)),
          TextFormField(
            initialValue: name,
            style: const TextStyle(color: kTextPrimary),
            onChanged: (v) {
              name = v;
              if (error != null) setInner(() => error = null);
            },
          ),
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: _red, fontSize: 13)),
          ],
        ]),
        check: () async {
          if (name.trim().isEmpty) {
            error = 'اكتب اسماً للعميل.';
          } else if (await appDb.isPrimaryNameTaken(name, excludeCustomerId: c.id)) {
            error = 'هذا الاسم مستخدم، اكتب اسماً آخر.';
          } else {
            error = null;
          }
          return error == null;
        },
        action: () async => ok = await appDb.restoreCustomer(c.id, newName: name),
      );
      if (!done) return;
    }
    if (!mounted) return;
    if (!ok) {
      _showSnack('تعذّرت الاستعادة', _red);
      return;
    }
    _showSnack('تم استعادة العميل ${name.trim()}', _green);
    final note = appDb.takeShelfNotice();
    if (note != null) await _info('تغير رف العميل', note);
  }

  Future<void> _restoreOperation(Operation op) async {
    if (!await _hasCustomer(op.customerId, 'الطلب')) return;
    final reason = await appDb.lockReason(op.id);
    if (!mounted) return;
    if (reason != null) {
      await _info('تنبيه', reason);
      return;
    }
    if (await appDb.needsDeliveredChoice(op.id)) {
      await _deliveredChoice(op);
      return;
    }
    if (!mounted) return;
    var ok = false;
    final done = await _ask('استعادة الطلب', 'هل تريد استعادة الطلب ${op.serial}؟', 'استعادة', kPrimaryDark,
        () async => ok = await appDb.restoreOperation(op.id));
    if (!done || !mounted) return;
    _showSnack(ok ? 'تم استعادة الطلب ${op.serial}' : 'تعذّرت الاستعادة', ok ? _green : _red);
  }

  Future<void> _deliveredChoice(Operation op) async {
    final date = _formatDate(await appDb.deliveredDateFor(op.id));
    if (!mounted) return;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kSurfaceColor,
        title: const Text('تنبيه', textAlign: TextAlign.center, style: TextStyle(color: kTextPrimary)),
        content: Text(
            'هذا الطلب كان ضمن طلبات (${op.customerName}) التي تم توصيلها بتاريخ ($date). إذا استرجعته فسيُحتسب واصلاً معها. هل استلمه الزبون فعلاً؟',
            textAlign: TextAlign.center, style: const TextStyle(color: kTextSecondary, height: 1.5)),
        actions: [
          Row(
            textDirection: TextDirection.rtl,
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, 'yes'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryDark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 46),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('نعم، استلمه', style: TextStyle(fontWeight: FontWeight.bold))),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('تراجع', style: TextStyle(color: kTextSecondary))),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, 'delete'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    side: const BorderSide(color: _red),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('حذف نهائي', style: TextStyle(color: _red))),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == 'delete') await _permanentlyDeleteOperation(op);
    if (choice != 'yes') return;
    setState(() => _busy = true);
    var ok = false;
    try {
      ok = await appDb.restoreToDeliveredCard(op.id);
    } catch (_) {}
    if (!mounted) return;
    setState(() => _busy = false);
    _showSnack(ok ? 'تم استعادة الطلب ${op.serial}' : 'لم يتم الحفظ، يرجى المحاولة مرة أخرى.', ok ? _green : _red);
  }

  Future<void> _restoreCard(DeletedCardData card) async {
    if (!await _hasCustomer(card.customerId, 'الطلبات') || !mounted) return;
    var ok = false;
    final done = await _ask('استعادة الطلبات',
        'هل تريد استعادة طلبات "${card.customerName}" (${card.ordersCount} طلبات)؟', 'استعادة', kPrimaryDark,
        () async => ok = await appDb.restoreCardBatch(card.batchId));
    if (!done) return;
    if (!ok) {
      final reason = await appDb.lockReason(card.operations.first.id);
      if (mounted) await _info('تنبيه', reason ?? 'تعذّرت الاستعادة');
      return;
    }
    final left = (await appDb.getDeletedCards(DateTime.now()))
        .where((x) => x.batchId == card.batchId)
        .fold<int>(0, (n, x) => n + x.ordersCount);
    if (!mounted) return;
    _showSnack(left == 0 ? 'تم استعادة الطلبات' : 'تم الاسترجاع، وبقي في السلة $left لا يمكن استرجاعها', _green);
  }

  Future<void> _permanentlyDeleteCustomer(MockCustomer c) async {
    final done = await _ask('حذف نهائي',
        'سيتم حذف العميل "${c.primaryName}" وكل طلباته نهائياً.\nلا يمكن التراجع عن هذا الإجراء.',
        'حذف نهائي', _red, () => appDb.permanentlyDeleteCustomer(c.id));
    if (done && mounted) _showSnack('تم الحذف النهائي', _red);
  }

  Future<void> _permanentlyDeleteOperation(Operation op) async {
    final warn = await appDb.locksOthers({op.id});
    if (!mounted) return;
    final done = await _ask('حذف نهائي', 'سيتم حذف الطلب ${op.serial} نهائياً. لا يمكن التراجع.',
        'حذف نهائي', _red, () => appDb.permanentlyDeleteOperation(op.id), warn: warn);
    if (done && mounted) _showSnack('تم الحذف النهائي', _red);
  }

  Future<void> _permanentlyDeleteCard(DeletedCardData card) async {
    final warn = await appDb.locksOthers(card.operations.map((o) => o.id).toSet());
    if (!mounted) return;
    final done = await _ask('حذف نهائي',
        'سيتم حذف طلبات "${card.customerName}" (${card.ordersCount} طلبات) نهائياً. لا يمكن التراجع.',
        'حذف نهائي', _red, () => appDb.permanentlyDeleteBatch(card.batchId), warn: warn);
    if (done && mounted) _showSnack('تم الحذف النهائي', _red);
  }

  Future<void> _deleteAll() async {
    final data = _data;
    if (data == null) return;
    final done = await _ask(
      'حذف كل السلة',
      'سيتم حذف كل ما في السلة نهائياً: عملاء (${data.customers.length})، مجموعات طلبات (${data.cards.length})، طلبات مفردة (${data.singles.length}). لا يمكن التراجع.',
      'حذف الكل',
      _red,
      () => appDb.transaction(() async {
        for (final c in data.customers) {
          await appDb.permanentlyDeleteCustomer(c.customer.id);
        }
        for (final card in data.cards) {
          await appDb.permanentlyDeleteBatch(card.batchId);
        }
        for (final o in data.singles) {
          await appDb.permanentlyDeleteOperation(o.operation.id);
        }
      }),
      lock: 3,
    );
    if (done && mounted) _showSnack('تم تفريغ السلة', _red);
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_busy,
        child: AbsorbPointer(
          absorbing: _busy,
          child: Stack(textDirection: TextDirection.ltr, children: [
            _page(context),
            if (_busy) const Center(child: CircularProgressIndicator()),
          ]),
        ),
      );

  Widget _page(BuildContext context) {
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
          leading: Center(
            child: _buildFloatingButton(
              icon: Icons.arrow_back,
              onTap: () => Navigator.pop(context),
            ),
          ),
          title: const Text(
            'سلة المحذوفات',
            style: TextStyle(color: kTextPrimary, fontWeight: FontWeight.bold, fontSize: 16),
          ),
          actions: [
            Builder(
              builder: (context) {
                final hasItems = !(_data?.isEmpty ?? true);
                if (!hasItems) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Center(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: _deleteAll,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: _red.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _red.withOpacity(0.35), width: 1),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(Icons.delete_sweep, color: _red, size: 18),
                              SizedBox(width: 4),
                              Text(
                                'حذف الكل',
                                style: TextStyle(color: _red, fontSize: 13, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        body: SafeArea(
          child: Builder(
            builder: (context) {
              if (_data == null) return const Center(child: CircularProgressIndicator());
              final deletedCustomers = _data!.customers;
              final deletedCards = _data!.cards;
              final deletedOps = _data!.singles;
              if (deletedCustomers.isEmpty && deletedCards.isEmpty && deletedOps.isEmpty) {
                return _buildEmptyState();
              }
              return ListView(
                padding: const EdgeInsets.all(10),
                children: [
                  if (deletedCustomers.isNotEmpty) ...[
                    _buildSectionHeader('العملاء المحذوفون', deletedCustomers.length),
                    ...deletedCustomers.map((c) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _buildCustomerCard(c),
                    )),
                    const SizedBox(height: 8),
                  ],
                  if (deletedCards.isNotEmpty) ...[
                    _buildSectionHeader('البطاقات المحذوفة', deletedCards.length),
                    ...deletedCards.map((card) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _buildDeletedCardItem(card),
                    )),
                    const SizedBox(height: 8),
                  ],
                  if (deletedOps.isNotEmpty) ...[
                    _buildSectionHeader('الطلبات المحذوفة', deletedOps.length),
                    ...deletedOps.map((op) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _buildOperationCard(op),
                    )),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        children: [
          Text(title, style: const TextStyle(color: kTextPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: kPrimary.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
            child: Text('$count', style: const TextStyle(color: kPrimary, fontSize: 11, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerCard(TrashedCustomer entry) {
    final c = entry.customer;
    final deletionDate = entry.deletedAt;
    final daysLeft = entry.daysLeft;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _neumorphicDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(color: kPrimary.withOpacity(0.15), shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(
                  c.primaryName.isNotEmpty ? c.primaryName[0] : '?',
                  style: const TextStyle(color: kPrimary, fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.primaryName, style: const TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
                    if (c.aliases.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(c.aliases.join('، '), style: const TextStyle(color: kTextSecondary, fontSize: 12)),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.access_time, color: _orange, size: 14),
              const SizedBox(width: 4),
              Text('تاريخ الحذف: ${_formatDate(deletionDate)}', style: const TextStyle(color: kTextSecondary, fontSize: 12)),
              const Spacer(),
              if (deletionDate != null)
                Text(_remainingText(daysLeft), style: TextStyle(color: daysLeft <= 1 ? _red : _orange, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildActionButton(label: 'استعادة', color: _green, icon: Icons.restore, onTap: () => _restoreCustomer(c))),
              const SizedBox(width: 8),
              Expanded(child: _buildActionButton(label: 'حذف نهائي', color: _red, icon: Icons.delete_forever, onTap: () => _permanentlyDeleteCustomer(c))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDeletedCardItem(DeletedCardData card) {
    final daysLeft = card.daysLeft;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _neumorphicDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(card.customerName, style: const TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Row(
            children: [
              Text('${_formatAmount(card.totalAmount)} د.ع', style: const TextStyle(color: kTextPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              Text('|', style: TextStyle(color: kTextSecondary.withOpacity(0.5), fontSize: 12)),
              const SizedBox(width: 8),
              Text('${card.ordersCount} طلبات', style: const TextStyle(color: kTextSecondary, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.access_time, color: _orange, size: 14),
              const SizedBox(width: 4),
              Text('تاريخ الحذف: ${_formatDate(card.deletedAt)}', style: const TextStyle(color: kTextSecondary, fontSize: 12)),
              const Spacer(),
              Text(_remainingText(daysLeft), style: TextStyle(color: daysLeft <= 1 ? _red : _orange, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildActionButton(label: 'استعادة', color: _green, icon: Icons.restore, onTap: () => _restoreCard(card))),
              const SizedBox(width: 8),
              Expanded(child: _buildActionButton(label: 'حذف نهائي', color: _red, icon: Icons.delete_forever, onTap: () => _permanentlyDeleteCard(card))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOperationCard(TrashOrder entry) {
    final op = entry.operation;
    final daysLeft = entry.daysLeft;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _neumorphicDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(op.customerName, style: const TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Row(
            children: [
              Text('${_formatAmount(op.amount)} د.ع', style: const TextStyle(color: kTextPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              Text('|', style: TextStyle(color: kTextSecondary.withOpacity(0.5), fontSize: 12)),
              const SizedBox(width: 8),
              Text(op.serial, style: const TextStyle(color: kTextSecondary, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.access_time, color: _orange, size: 14),
              const SizedBox(width: 4),
              Text('تاريخ الحذف: ${_formatDate(op.deletedAt)}', style: const TextStyle(color: kTextSecondary, fontSize: 12)),
              const Spacer(),
              Text(_remainingText(daysLeft), style: TextStyle(color: daysLeft <= 1 ? _red : _orange, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildActionButton(label: 'استعادة', color: _green, icon: Icons.restore, onTap: () => _restoreOperation(op))),
              const SizedBox(width: 8),
              Expanded(child: _buildActionButton(label: 'حذف نهائي', color: _red, icon: Icons.delete_forever, onTap: () => _permanentlyDeleteOperation(op))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.35), width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.delete_outline, size: 64, color: kTextSecondary.withOpacity(0.5)),
          const SizedBox(height: 12),
          const Text('سلة المحذوفات فارغة', style: TextStyle(color: kTextSecondary, fontSize: 14)),
        ],
      ),
    );
  }
}
