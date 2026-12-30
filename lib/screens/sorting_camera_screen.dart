import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../models/customer_model.dart';
import '../models/operation_model.dart';
import '../database/backup_data.dart';
import '../database/customer_store.dart';
import '../database/database_gate.dart';
import '../database/order_rules.dart';
import '../database/read_queries.dart';
import 'scanner_screen.dart';

class SortingCameraScreen extends StatefulWidget {
  const SortingCameraScreen({Key? key}) : super(key: key);

  @override
  State<SortingCameraScreen> createState() => _SortingCameraScreenState();
}

class _SortingCameraScreenState extends State<SortingCameraScreen> {
  static const Color _orange = Color(0xFFF0883E);
  static const Color _green = Color(0xFF3FB950);
  static const Color _red = Color(0xFFE53935);

  MockCustomer? _scannedCustomer;
  Operation? _scannedOperation;

  String _batchName(int? batchId) {
    const arabic = ['الأولى', 'الثانية', 'الثالثة', 'الرابعة', 'الخامسة'];
    if (batchId == null) return 'بدون وجبة';
    final id = batchId;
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


  Color _statusColor(OperationStatus s) {
    switch (s) {
      case OperationStatus.unconfirmed:
        return _orange;
      case OperationStatus.confirmed:
        return _green;
      case OperationStatus.outForDelivery:
        return kPrimary;
      case OperationStatus.delivered:
        return kPrimary;
      case OperationStatus.deleted:
        return _red;
    }
  }

  Future<String?> _lookupSerial(String serial) async {
    if (await appDb.isLostSerial(serial)) {
      return 'هذا الطلب مفقود من النسخة الاحتياطية. سجّله من جديد واطبع له ملصق جديد، والملصق القديم ملغي.';
    }
    if (await appDb.isRetiredSerial(serial)) return 'هذا الملصق لم يعد صالحاً بعد آخر تعديل لسعر الطلب.';
    if (await appDb.getOperationBySerial(serial) == null) return 'الرقم غير مسجل في التطبيق.';
    return null;
  }

  Future<ScanOutcome> _handleScan(String serial) async {
    final op = await appDb.getOperationBySerial(serial);
    if (op == null) {
      _scannedOperation = null;
      _scannedCustomer = null;
      return const ScanOutcome.fail('الرقم غير مسجل في التطبيق.');
    }
    final customer = (await appDb.getCustomerById(op.customerId))?.toModel();
    _scannedOperation = op;
    _scannedCustomer = customer;
    if (op.status == OperationStatus.unconfirmed ||
        op.status == OperationStatus.confirmed) {
      return const ScanOutcome.ok();
    }
    return const ScanOutcome.fail('');
  }

  Widget _buildCard(BuildContext context, ScanOutcome? last) {
    // خطأ من الكاميرا (ستيكر تالف أو غير مسجل أو مستبدل): نعرض الرسالة فقط
    if (last != null && !last.success && last.message.isNotEmpty) {
      return Text(
        last.message,
        textAlign: TextAlign.center,
        style: const TextStyle(
            color: _red, fontSize: 15, fontWeight: FontWeight.bold),
      );
    }

    final op = _scannedOperation;
    if (op == null) {
      return const Text(
        'وجّه الكاميرا نحو ستيكر',
        textAlign: TextAlign.center,
        style: TextStyle(color: kTextSecondary, fontSize: 15),
      );
    }

    // طلب غير جديد ولا جاهز: الحالة فقط
    if (op.status != OperationStatus.unconfirmed &&
        op.status != OperationStatus.confirmed) {
      final first = switch (op.status) {
        OperationStatus.outForDelivery => 'هذا الطلب مع السائق.',
        OperationStatus.delivered => 'تم توصيل هذا الطلب.',
        _ => 'هذا الطلب في سلة المحذوفات.',
      };
      return Text(
        '$first\nوضع الفرز للطلبات الجديدة والجاهزة فقط.',
        textAlign: TextAlign.center,
        style: TextStyle(
            color: _statusColor(op.status),
            fontSize: 16, height: 1.6, fontWeight: FontWeight.bold),
      );
    }
    final shelves = _scannedCustomer?.shelfNumbers ?? const <int>[];
    final shelfText = shelves.isEmpty ? 'بدون رف' : 'رف ${shelves.join(' و ')}';
    final customerName = _scannedCustomer?.primaryName ?? op.customerName;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          shelfText,
          textAlign: TextAlign.center,
          style: const TextStyle(
              color: kPrimary, fontSize: 32, fontWeight: FontWeight.bold),
        ),
        if (shelves.isNotEmpty)
          Text(
            _batchName(_scannedCustomer?.assignedBatch),
            style: const TextStyle(color: kTextSecondary, fontSize: 12),
          ),
        const SizedBox(height: 10),
        Divider(color: Colors.white.withOpacity(0.1), height: 1),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                customerName,
                style: const TextStyle(
                    color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            Text(
              '${_formatAmount(op.amount)} د.ع',
              style: const TextStyle(
                  color: kTextPrimary, fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            op.status == OperationStatus.unconfirmed ? 'طلب جديد' : 'طلب جاهز',
            style: TextStyle(
                color: _statusColor(op.status),
                fontSize: 14,
                fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ScannerScreen(
      title: 'بدء الفرز',
      
      lookup: _lookupSerial,
      onScan: _handleScan,
      cardBuilder: _buildCard,
    );
  }
}
