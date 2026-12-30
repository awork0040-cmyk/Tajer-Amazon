import '../theme/app_theme.dart' show snackColor;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/customer_model.dart';
import '../models/operation_model.dart';
import '../database/database_gate.dart';
import '../database/settings_queries.dart';
import '../utils/store_info.dart';
import '../utils/constants.dart';

class DeliveryReceiptScreen extends StatelessWidget {
  final MockCustomer customer;
  final List<Operation> operations;
  final int totalAmount;
  final DateTime dateTime;

  const DeliveryReceiptScreen({
    super.key,
    required this.customer,
    required this.operations,
    required this.totalAmount,
    required this.dateTime,
  });

  String _formatNumber(int amount) {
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
    return '$y/$m/$d';
  }

  Future<String> _buildWhatsAppMessage() async {
    final template = await appDb.getWhatsAppTemplate();
    final format = await appDb.getWhatsAppOpsList();final firstSerial = operations.isNotEmpty ? operations.first.serial : '';
    final today = DateTime.now();
    final dateStr =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    String msg = template;
    msg = msg.replaceAll('[اسم العميل]', customer.primaryName);
    msg = msg.replaceAll('[المبلغ]', _formatNumber(totalAmount));
    msg = msg.replaceAll('[عدد الطلبات]', '${operations.length}');
    msg = msg.replaceAll('[التاريخ]', dateStr);
    msg = msg.replaceAll('[اسم المتجر]', kStoreName);
    msg = msg.replaceAll('[رقم التسلسل]', firstSerial);
    return msg +
        opsText(format, [for (final o in operations) o.serial],
            [for (final o in operations) o.amount]);
  }

  Future<void> _sendToWhatsApp(BuildContext context) async {
    String rawPhone = englishDigits(customer.primaryPhone ?? '').replaceAll(RegExp(r'[^0-9+]'), '');
    if (rawPhone.startsWith('07') && rawPhone.length == 11) {
      rawPhone = '964${rawPhone.substring(1)}';
    } else if (rawPhone.startsWith('+')) {
      rawPhone = rawPhone.substring(1);
    }

    final encodedText = Uri.encodeComponent(await _buildWhatsAppMessage());
    final uri = rawPhone.isNotEmpty
        ? Uri.parse('https://wa.me/$rawPhone?text=$encodedText')
        : Uri.parse('https://wa.me/?text=$encodedText');

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('تعذر فتح واتساب'),
          backgroundColor: snackColor(const Color(0xFFE53935)),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryPhone = (customer.primaryPhone != null && customer.primaryPhone!.isNotEmpty)
        ? customer.primaryPhone!
        : 'لا يوجد';
    final secondaryPhone = customer.secondaryPhones.isNotEmpty
        ? customer.secondaryPhones.join(' • ')
        : 'لا يوجد';
    final address = (customer.address != null && customer.address!.isNotEmpty)
        ? customer.address!
        : 'لا يوجد';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.92, end: 1.0),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          builder: (context, scale, child) => Transform.scale(
            scale: scale,
            child: Opacity(
              opacity: ((scale - 0.92) / 0.08).clamp(0.0, 1.0),
              child: child,
            ),
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            decoration: BoxDecoration(
              color: kSurfaceColor,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.45),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'وصل التوصيل',
                    style: TextStyle(
                      color: kTextPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'هذا الوصل يتحدّث تلقائياً بعد كل مسح لطلب جديد',
                    style: TextStyle(
                      color: kTextSecondary.withOpacity(0.85),
                      fontSize: 11.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  _buildLine('العميل', customer.primaryName, isPrimary: true, icon: Icons.person),
                  const SizedBox(height: 8),
                  _buildLine('الأساسي', primaryPhone, isLtr: true, icon: Icons.phone),
                  const SizedBox(height: 8),
                  _buildLine('الاحتياطي', secondaryPhone, isLtr: true, icon: Icons.phone),
                  const SizedBox(height: 8),
                  _buildLine('العنوان', address, icon: Icons.location_on, iconColor: const Color(0xFFE53935)),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Divider(color: Colors.white12, height: 1),
                  ),
                  _buildLine('المبلغ', '${_formatNumber(totalAmount)} د.ع', isPrimary: true),
                  const SizedBox(height: 8),
                  _buildLine('عدد الطلبات', '${operations.length}'),
                  const SizedBox(height: 8),
                  _buildLine('التاريخ', _formatDate(DateTime.now()), isLtr: true),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: kTextPrimary,
                            side: BorderSide(color: Colors.white.withOpacity(0.18)),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'إغلاق',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 6,
                        child: ElevatedButton(
                          onPressed: () => _sendToWhatsApp(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF10B981),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Text(
                                'واتساب',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                              SizedBox(width: 8),
                              Icon(Icons.send, color: Colors.white, size: 18),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLine(
    String label,
    String value, {
    bool isPrimary = false,
    bool isLtr = false,
    IconData? icon,
    Color? iconColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Icon(icon, color: iconColor ?? kTextSecondary, size: 17),
          const SizedBox(width: 8),
        ],
        Text(
          '$label ',
          style: const TextStyle(
            color: kTextSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w400,
          ),
        ),
        if (icon != null) const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            textDirection: isLtr ? TextDirection.ltr : null,
            textAlign: isLtr ? TextAlign.right : TextAlign.start,
            style: TextStyle(
              color: isPrimary ? kTextPrimary : kTextPrimary.withOpacity(0.85),
              fontSize: isPrimary ? 14 : 13.5,
              fontWeight: isPrimary ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}
