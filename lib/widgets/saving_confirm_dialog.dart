import 'package:flutter/material.dart';
import '../utils/constants.dart';
import 'db_feedback.dart';

/// نافذة تأكيد تنتظر الحفظ الفعلي قبل ما تنسد.
Future<bool> confirmSave(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required Color color,
  required Future<void> Function() action,
  bool plain = false,
  String cancelLabel = 'تراجع',
  double? titleSize,
  Widget Function(StateSetter setState)? body,
  Color Function()? colorNow,
}) async {
  var saving = false;
  var failed = false;
  final padding = plain ? null : const EdgeInsets.symmetric(vertical: 14);
  final shape = plain ? null : RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  final size = plain ? null : 15.0;
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (ctx, setState) => PopScope(
        canPop: !saving,
        child: AlertDialog(
          scrollable: body != null,
          backgroundColor: kSurfaceColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(title, style: TextStyle(color: kTextPrimary, fontSize: titleSize ?? (plain ? 17 : 16), fontWeight: FontWeight.bold), textAlign: TextAlign.center),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (body == null)
                Text(message, style: const TextStyle(color: kTextSecondary, fontSize: 14, height: 1.5), textAlign: TextAlign.center)
              else
                body(setState),
              if (failed) ...[
                const SizedBox(height: 12),
                const Text('لم يتم الحفظ، يرجى المحاولة مرة أخرى.', style: TextStyle(color: Colors.redAccent, fontSize: 13), textAlign: TextAlign.center),
              ],
            ],
          ),
          actionsPadding: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
          actions: [
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: saving ? null : () => Navigator.pop(ctx),
                    style: TextButton.styleFrom(padding: padding, shape: shape),
                    child: Text(cancelLabel, style: TextStyle(color: kTextSecondary, fontSize: size)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: saving
                        ? null
                        : () async {
                            setState(() {
                              saving = true;
                              failed = false;
                            });
                            final done = await runDb(ctx, action);
                            if (!ctx.mounted) return;
                            if (done) {
                              Navigator.pop(ctx, true);
                            } else {
                              setState(() {
                                saving = false;
                                failed = true;
                              });
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorNow?.call() ?? color,
                      disabledBackgroundColor: colorNow?.call() ?? color,
                      padding: padding,
                      shape: shape,
                      elevation: plain ? null : 0,
                    ),
                    child: saving
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text(confirmLabel, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: size)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return ok == true;
}
