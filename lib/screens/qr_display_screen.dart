import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../models/operation_model.dart';
import '../database/backup_data.dart';
import '../database/database_gate.dart';
import '../database/order_rules.dart';
import '../database/read_queries.dart';
import 'scanner_screen.dart';

class QrDisplayScreen extends StatefulWidget {
  const QrDisplayScreen({Key? key}) : super(key: key);

  @override
  State<QrDisplayScreen> createState() => _QrDisplayScreenState();
}

class _QrDisplayScreenState extends State<QrDisplayScreen> {
  static const Color _red = Color(0xFFE53935);
  static const Color _green = Color(0xFF3FB950);
  static const Color _orange = Color(0xFFF0883E);
  static const Color _gray = Color(0xFF8B949E);

  Operation? _scannedOp;
  String? _scannedName;

  String _formatAmount(int amount) {
    final s = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write(',');
      buffer.write(s[i]);
    }
    return buffer.toString();
  }

  bool _isDeleted(Operation op) =>
      op.status == OperationStatus.deleted || op.deletedAt != null;

  String _statusText(Operation op) {
    if (_isDeleted(op)) return 'محذوف';
    switch (op.status) {
      case OperationStatus.unconfirmed:
        return 'جديد';
      case OperationStatus.confirmed:
        return 'جاهز';
      case OperationStatus.outForDelivery:
        return 'جاري التوصيل';
      case OperationStatus.delivered:
        return 'تم التوصيل';
      case OperationStatus.deleted:
        return 'محذوف';
    }
  }

  Color _statusColor(Operation op) {
    if (_isDeleted(op)) return _red;
    switch (op.status) {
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

  String _displayCustomerName(Operation op) => _scannedName ?? op.customerName;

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
    final customer = op == null ? null : await appDb.getCustomerById(op.customerId);
    _scannedOp = op;
    _scannedName = customer?.primaryName;
    if (op == null) {
      return const ScanOutcome.fail('الرقم غير مسجل في التطبيق.');
    }
    if (_isDeleted(op)) {
      return const ScanOutcome.fail('');
    }
    return const ScanOutcome.ok();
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

    final op = _scannedOp;
    if (op == null) {
      return const Text(
        'وجّه الكاميرا نحو الملصق',
        textAlign: TextAlign.center,
        style: TextStyle(color: kTextSecondary, fontSize: 15),
      );
    }

    final deleted = _isDeleted(op);
    final statusColor = _statusColor(op);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _displayCustomerName(op),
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
                border:
                    Border.all(color: statusColor.withOpacity(0.4), width: 1),
              ),
              child: Text(
                _statusText(op),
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
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold),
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
        if (deleted) ...[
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
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ScannerScreen(
      title: 'عرض الملصق',
      
      lookup: _lookupSerial,
      onScan: _handleScan,
      cardBuilder: _buildCard,
    );
  }
}
