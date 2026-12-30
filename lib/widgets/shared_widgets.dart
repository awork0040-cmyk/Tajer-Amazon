import '../theme/app_theme.dart' show snackColor;
import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../models/operation_model.dart';
import '../services/sound_service.dart';

// ═══════════════════════════════════════════════════════════
// 📌 1. زخرفة البطاقات الموحدة (Neumorphic)
// ═══════════════════════════════════════════════════════════

/// زخرفة موحدة للبطاقات في كل التطبيق.
/// استبدال بديل لـ `_neumorphicDecoration` المتكررة.
BoxDecoration appCardDecoration({
  Color? color,
  double radius = 16,
}) {
  return BoxDecoration(
    color: color ?? kSurfaceColor,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: Colors.white.withOpacity(0.05), width: 1),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.5),
        blurRadius: 10,
        offset: const Offset(0, 5),
      ),
    ],
  );
}

// ═══════════════════════════════════════════════════════════
// 📌 2. تنسيق المبالغ
// ═══════════════════════════════════════════════════════════

/// يحوّل 25000 → "25,000"
String formatAmount(int amount) {
  final s = amount.toString();
  final buffer = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buffer.write(',');
    buffer.write(s[i]);
  }
  return buffer.toString();
}

// ═══════════════════════════════════════════════════════════
// 📌 3. تنسيق التاريخ
// ═══════════════════════════════════════════════════════════

/// يحوّل التاريخ إلى "2026/11/24  3:30 م"
String formatDate(DateTime dt) {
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

/// نسخة مختصرة (بدون وقت): "2026/11/24"
String formatShortDate(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y/$m/$d';
}

// ═══════════════════════════════════════════════════════════
// 📌 4. SnackBar موحد
// ═══════════════════════════════════════════════════════════

/// يعرض SnackBar أسفل الشاشة بتصميم موحد.
void showAppSnackBar(
  BuildContext context,
  String message, {
  Color? backgroundColor,
  Duration duration = const Duration(seconds: 1),
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: snackColor(backgroundColor ?? kPrimaryDark),
      behavior: SnackBarBehavior.floating,
      duration: duration,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

// ═══════════════════════════════════════════════════════════
// 📌 5. زر دائري (Floating Button)
// ═══════════════════════════════════════════════════════════

/// زر دائري موحد للرجوع، الفلاش، إلخ.
class AppFloatingButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color iconColor;
  final double iconSize;
  final double buttonSize;

  const AppFloatingButton({
    Key? key,
    required this.icon,
    required this.onTap,
    this.iconColor = Colors.white,
    this.iconSize = 24,
    this.buttonSize = 48,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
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
          onTap: () {
            SoundService.instance.playTap();
            onTap();
          },
          child: Container(
            width: buttonSize,
            height: buttonSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.15), width: 1.5),
            ),
            child: Icon(icon, color: iconColor, size: iconSize),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 📌 6. عنصر إحصائي
// ═══════════════════════════════════════════════════════════

/// عنصر إحصائي (تسمية + قيمة) للاستخدام في رؤوس البطاقات.
class AppStatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final double valueFontSize;

  const AppStatItem({
    Key? key,
    required this.label,
    required this.value,
    this.valueColor = Colors.white,
    this.valueFontSize = 16,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: kTextSecondary, fontSize: 11)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontWeight: FontWeight.bold,
            fontSize: valueFontSize,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 📌 7. دوال الحالة (لون + تسمية)
// ═══════════════════════════════════════════════════════════

/// يرجع اللون المناسب لحالة العملية.
Color statusColor(OperationStatus status) {
  switch (status) {
    case OperationStatus.unconfirmed:
      return const Color(0xFFF0883E); // برتقالي
    case OperationStatus.confirmed:
      return const Color(0xFF3FB950); // أخضر
    case OperationStatus.outForDelivery:
      return const Color(0xFFB0BEC5); // فضي
    case OperationStatus.delivered:
      return const Color(0xFFE0E0E0); // أبيض فاتح
    case OperationStatus.deleted:
      return const Color(0xFFE53935); // أحمر
  }
}

/// يرجع التسمية القصيرة للحالة (للاستخدام في البطاقات).
String statusLabel(OperationStatus status) {
  switch (status) {
    case OperationStatus.unconfirmed:
      return 'جديدة';
    case OperationStatus.confirmed:
      return 'جاهزة';
    case OperationStatus.outForDelivery:
      return 'جاري التوصيل';
    case OperationStatus.delivered:
      return 'تم التوصيل';
    case OperationStatus.deleted:
      return 'محذوفة';
  }
}

// ═══════════════════════════════════════════════════════════
// 📌 8. نافذة تأكيد موحدة (بحذر — تُرجع bool)
// ═══════════════════════════════════════════════════════════

/// يعرض نافذة تأكيد موحدة ويُرجع `true` إذا أكد المستخدم، `false` إذا ألغى.
///
/// الاستخدام:
/// ```dart
/// final ok = await showConfirmDialog(
///   context: context,
///   title: 'تأكيد التوصيل',
///   content: 'هل تم توصيل الطلب؟',
///   confirmText: 'تم التوصيل',
///   confirmColor: kPrimary,
/// );
/// if (ok) {
///   // نفّذ الإجراء هنا
/// }
/// ```
Future<bool> showConfirmDialog({
  required BuildContext context,
  required String title,
  required String content,
  required String confirmText,
  String cancelText = 'تراجع',
  Color? confirmColor,
  Color? cancelColor,
  bool barrierDismissible = true,
  double contentFontSize = 14,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        backgroundColor: kSurfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          title,
          style: const TextStyle(
            color: kTextPrimary,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        content: Text(
          content,
          style: TextStyle(
            color: kTextSecondary,
            fontSize: contentFontSize,
            height: 1.5,
          ),
          textAlign: TextAlign.center,
        ),
        actionsPadding: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () {
                    SoundService.instance.playTap();
                    Navigator.pop(ctx, false);
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    cancelText,
                    style: TextStyle(color: cancelColor ?? kTextSecondary, fontSize: 15),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    SoundService.instance.playTap();
                    Navigator.pop(ctx, true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: confirmColor ?? kPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: Text(
                    confirmText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

// ═══════════════════════════════════════════════════════════
// 📌 9. بتن شيت موحد (بحذر — هيكل فقط)
// ═══════════════════════════════════════════════════════════

/// يعرض بتن شيت بتصميم موحد. تمرر له العنوان والمحتوى.
///
/// الاستخدام:
/// ```dart
/// showAppBottomSheet(
///   context: context,
///   title: 'اسم العميل',
///   children: [
///     ListTile(
///       leading: Icon(Icons.edit, color: kPrimary),
///       title: Text('تعديل السعر'),
///       onTap: () { ... },
///     ),
///     // ... المزيد من العناصر
///   ],
/// );
/// ```
void showAppBottomSheet({
  required BuildContext context,
  required String title,
  required List<Widget> children,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: const BoxDecoration(
          color: kSurfaceColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  color: kTextPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 8),
              ...children,
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    ),
  );
}

// ═══════════════════════════════════════════════════════════
// 📌 10. عنصر قائمة في بتن شيت (اختياري للاستخدام)
// ═══════════════════════════════════════════════════════════

/// عنصر قائمة موحد للاستخدام داخل `showAppBottomSheet`.
class AppSheetItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color iconColor;
  final Color textColor;
  final VoidCallback onTap;
  final FontWeight fontWeight;

  const AppSheetItem({
    Key? key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.iconColor = kPrimary,
    this.textColor = kTextPrimary,
    this.fontWeight = FontWeight.w500,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: iconColor),
      title: Text(
        title,
        style: TextStyle(color: textColor, fontWeight: fontWeight),
      ),
      onTap: () {
        SoundService.instance.playTap();
        onTap();
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 📌 11. حوار تعديل السعر (اختياري — للاستخدام العام)
// ═══════════════════════════════════════════════════════════

/// يعرض حوار تعديل السعر ويُرجع القيمة الجديدة أو `null` إذا ألغى المستخدم.
Future<int?> showPriceEditDialog({
  required BuildContext context,
  required int initialPrice,
  String title = 'تعديل السعر',
  String labelText = 'السعر الجديد',
}) async {
  final controller = TextEditingController(text: initialPrice.toString());
  final result = await showDialog<int>(
    context: context,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        backgroundColor: kSurfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: kTextPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          style: const TextStyle(color: kTextPrimary),
          decoration: InputDecoration(
            labelText: labelText,
            labelStyle: const TextStyle(color: kTextSecondary),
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
  return result;
}