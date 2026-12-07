import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import '../models/operation_model.dart';
import 'data_service.dart';
import 'printer_service.dart';
import 'template_service.dart';

class StickerPrintHelper {
  StickerPrintHelper._();

  /// طباعة ستيكر لعملية موجودة.
  /// معاينة: تطلع صورة الستيكر (طباعة أو إلغاء).
  /// مباشر: تطلع نافذة تأكيد عادية إذا confirmInDirectMode = true، وإلا تطبع فوراً.
  static Future<void> printOperation(
    BuildContext context,
    Operation op, {
    required bool confirmInDirectMode,
  }) async {
    final printer = PrinterService.instance;
    if (!printer.isConnected) {
      _snack(context, 'الطابعة غير متصلة', Colors.red);
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final density = (prefs.getDouble('printer_density') ?? 8.0).clamp(1.0, 15.0).toInt();
    final printMethod = prefs.getInt('printer_print_method') ?? 0;
    await TemplateService.instance.load();

    final customerName =
        DataService.instance.getCustomerById(op.customerId)?.primaryName ?? op.customerName;
    final elements = TemplateService.instance.buildElementsForOperation(
      serial: op.serial,
      customerName: customerName,
      amount: op.amount,
      storeName: DataService.instance.getStoreName(),
      isGift: op.isGift,
    );

    if (!context.mounted) return;

    if (printMethod == 1) {
      final mono = await printer.renderStickerMonochrome384x240(elements);
      final img = await _toImage(mono);
      if (!context.mounted) return;
      final ok = await _confirmDialog(context, op.serial, image: img);
      if (ok != true) return;
    } else if (confirmInDirectMode) {
      final ok = await _confirmDialog(context, op.serial);
      if (ok != true) return;
    }

    final sent = await printer.printStickerElements(elements, density: density);
    if (!context.mounted) return;
    _snack(
      context,
      sent ? 'تمت الطباعة' : 'فشلت الطباعة، تحقق من الطابعة',
      sent ? const Color(0xFF3FB950) : Colors.red,
    );
  }

  static void _snack(BuildContext context, String msg, Color color) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  static Future<ui.Image> _toImage(Uint8List mono) {
    const int w = PrinterService.stickerWidthPx;
    const int h = PrinterService.stickerHeightPx;
    const int bpr = PrinterService.bytesPerRow;
    final rgba = Uint8List(w * h * 4);
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final isBlack = ((mono[y * bpr + (x ~/ 8)] >> (7 - (x % 8))) & 1) == 1;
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
                  aspectRatio: 384 / 240,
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