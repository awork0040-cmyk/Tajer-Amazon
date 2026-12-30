import '../theme/app_theme.dart' show snackColor;
import '../utils/store_info.dart';
import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import '../models/operation_model.dart';
import '../database/database_gate.dart';
import '../database/read_queries.dart';
import 'printer_service.dart';
import 'template_service.dart';
import 'sticker_size.dart';

class StickerPrintHelper {
  StickerPrintHelper._();

  /// طباعة ستيكر لعملية موجودة.
  /// معاينة: تطلع صورة الستيكر (طباعة أو إلغاء).
  /// مباشر: تطلع نافذة تأكيد عادية إذا confirmInDirectMode = true، وإلا تطبع فوراً.
  static Future<bool> printOperation(
    BuildContext context,
    Operation op, {
    required bool confirmInDirectMode,
  }) async {
    final printer = PrinterService.instance;
    if (!printer.isConnected) {
      _snack(context, 'الطابعة غير متصلة', Colors.red);
      return false;
    }

    final prefs = await SharedPreferences.getInstance();
    final density = (prefs.getDouble('printer_density') ?? 8.0).clamp(1.0, 15.0).toInt();
    final printMethod = prefs.getInt('printer_print_method') ?? 1;
    await TemplateService.instance.load();

    final customerName =
        (await appDb.getCustomerById(op.customerId))?.primaryName ?? op.customerName;
    final elements = TemplateService.instance.buildElementsForOperation(
      serial: op.serial,
      customerName: customerName,
      amount: op.amount,
      storeName: kStoreName,
      isGift: op.isGift,
    );

    if (!context.mounted) return false;

    if (printMethod == 1) {
      final mono = await printer.renderStickerMonochrome384x240(elements);
      final img = await printer.monoToPreviewImage(mono);
      if (!context.mounted) return false;
      final ok = await _confirmDialog(context, op.serial, image: img);
      if (ok != true) return false;
    } else if (confirmInDirectMode) {
      final ok = await _confirmDialog(context, op.serial);
      if (ok != true) return false;
    }

    final sent = await printer.printStickerElements(elements, density: density);
    if (!context.mounted) return sent;
    _snack(
      context,
      sent ? 'تمت الطباعة' : 'فشلت الطباعة، تحقق من الطابعة',
      sent ? const Color(0xFF3FB950) : Colors.red,
    );
    return sent;
  }

  static void _snack(BuildContext context, String msg, Color color) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: snackColor(color),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  static Future<bool?> _confirmDialog(
    BuildContext context,
    String serial, {
    ui.Image? image,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: kSurfaceColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            image != null ? 'معاينة الملصق · $serial' : 'إعادة طباعة',
            style: const TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          content: image != null
              ? AspectRatio(
                  aspectRatio: StickerSizes.active.widthPx / StickerSizes.active.heightPx,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: RawImage(
                      image: image,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.none,
                    ),
                  ),
                )
              : Text(
                  'هل تريد إعادة طباعة ملصق الطلب $serial؟',
                  style: const TextStyle(color: kTextSecondary, fontSize: 14, height: 1.5),
                  textAlign: TextAlign.center,
                ),
          actionsPadding: const EdgeInsets.only(bottom: 12, left: 12, right: 12),
          actions: [
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('إلغاء', style: TextStyle(color: kTextSecondary)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: ElevatedButton.styleFrom(backgroundColor: kPrimaryDark),
                    child: const Text(
                      'طباعة',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
