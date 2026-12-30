import '../theme/app_theme.dart' show snackColor;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../utils/constants.dart';
import 'dart:io';
import 'package:share_plus/share_plus.dart';
import '../database/backup_data.dart';
import '../database/backup_files.dart';
import '../database/database_gate.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({Key? key}) : super(key: key);

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  static const Color _red = Color(0xFFE53935);
  static const Color _orange = Color(0xFFF0883E);

  bool _isLoading = true;
  bool _isCreating = false;
  DateTime? _lastAt;

  @override
  void initState() {
    super.initState();
    _loadLast();
  }

  Future<void> _loadLast() async {
    final file = await latestBackup(kBackupKind);
    if (!mounted) return;
    setState(() {
      _lastAt = file?.lastModifiedSync();
      _isLoading = false;
    });
  }

  BoxDecoration _neumorphicDecoration({Color? color, double radius = 16}) {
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

  Widget _buildFloatingButton({required IconData icon, required VoidCallback onTap}) {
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

  String _formatDateTime(DateTime dt) {
    final y = dt.year;
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  String _relativeDays(DateTime dt) {
    final days = DateTime.now().difference(dt).inDays;
    if (days <= 0) return 'اليوم';
    if (days == 1) return 'منذ يوم';
    if (days == 2) return 'منذ يومين';
    if (days <= 10) return 'منذ $days أيام';
    return 'منذ $days يوماً';
  }

  Future<void> _onCreateBackup({bool share = false}) async {
    if (_isCreating) return;
    if (kIsWeb) {
      _showSnack('النسخ الاحتياطي متاح على التطبيق الأصلي فقط', _orange);
      return;
    }
    setState(() => _isCreating = true);
    SavedBackup? saved;
    try {
      final old = await latestBackup(kBackupKind);
      if (old != null) {
        final before = await liveOrdersIn(await old.readAsString());
        final now = await liveOrdersIn(await appDb.exportBackup());
        if (before != null && now != null && now * 2 < before) {
          if (!mounted) return;
          final go = await _ask('انتبه', 'النسخة الجديدة فيها ($now) طلبات، والسابقة ($before). هل تريد استبدالها؟', 'استبدال', 'تراجع');
          if (!go) {
            if (mounted) setState(() => _isCreating = false);
            return;
          }
        }
      }
      saved = await saveBackup(kBackupKind);
    } catch (_) {}
    if (!mounted) return;
    setState(() => _isCreating = false);
    if (saved == null) {
      _showSnack('لم يتم النسخ، يرجى المحاولة مرة أخرى.', _red);
      return;
    }
    await _loadLast();
    if (!mounted) return;
    if (share) {
      await _share(saved.file);
      return;
    }
    final send = await _ask(
      'تم النسخ بنجاح',
      saved.inDocuments
          ? 'حُفظت النسخة في المستندات داخل مجلد TajerAmazon. أرسلها إلى مكان خارج الهاتف حتى لا تضيع.'
          : 'تعذر الحفظ في المستندات، والنسخة محفوظة داخل التطبيق فقط. أرسلها إلى مكان خارج الهاتف.',
      'مشاركة',
      'لاحقاً',
    );
    if (send && mounted) await _share(saved.file);
  }

  Future<bool> _ask(String title, String message, String yes, String no) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kSurfaceColor,
        title: Text(title, textAlign: TextAlign.center, style: const TextStyle(color: kTextPrimary, fontSize: 17)),
        content: Text(message, textAlign: TextAlign.center, style: const TextStyle(color: kTextSecondary, height: 1.5)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(no)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(yes)),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _share(File file) async {
    try {
      await Share.shareXFiles([XFile(file.path)], subject: 'نسخة احتياطية');
    } catch (_) {
      if (mounted) _showSnack('تعذرت المشاركة', _red);
    }
  }

  Future<void> _onShareLast() async {
    await _onCreateBackup(share: true);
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
          leading: Center(
            child: _buildFloatingButton(
              icon: Icons.arrow_back,
              onTap: () => Navigator.pop(context),
            ),
          ),
          title: const Text(
            'النسخ الاحتياطي',
            style: TextStyle(color: kTextPrimary, fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
        body: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: kPrimary))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (kIsWeb) _buildWebNotice(),
                    _buildLastBackupCard(),
                    const SizedBox(height: 12),
                    _buildCreateButton(),
                    const SizedBox(height: 10),
                    _buildShareLastButton(),
                    ],
                ),
        ),
      ),
    );
  }

  Widget _buildWebNotice() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _orange.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _orange.withOpacity(0.35), width: 1),
      ),
      child: Row(
        children: const [
          Icon(Icons.info_outline, color: _orange, size: 20),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'النسخ الاحتياطي متاح على التطبيق الأصلي (Android) فقط. على المتصفح، الأزرار ستعرض تنبيهاً بدل الحفظ.',
              style: TextStyle(color: _orange, fontSize: 12, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLastBackupCard() {
    final last = _lastAt;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _neumorphicDecoration(),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: kPrimary.withOpacity(0.15),
              shape: BoxShape.circle,
              border: Border.all(color: kPrimary.withOpacity(0.3), width: 1.5),
            ),
            child: Icon(
              Icons.cloud_upload_outlined,
              color: last != null ? kPrimary : kTextSecondary.withOpacity(0.5),
              size: 30,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'آخر نسخة احتياطية',
            style: TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (last == null)
            const Text(
              'لا توجد نسخة احتياطية بعد',
              style: TextStyle(color: kTextSecondary, fontSize: 13),
            )
          else ...[
            Text(
              _formatDateTime(last),
              style: const TextStyle(color: kTextSecondary, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFFC107).withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFFC107).withOpacity(0.35), width: 1),
              ),
              child: Text(
                _relativeDays(last),
                style: const TextStyle(
                  color: Color(0xFFFFC107),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCreateButton() {
    return SizedBox(
      height: 55,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: kPrimary.withOpacity(0.35),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: _isCreating ? null : _onCreateBackup,
          style: ElevatedButton.styleFrom(
            backgroundColor: kPrimary,
            disabledBackgroundColor: kPrimary.withOpacity(0.4),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.white.withOpacity(0.2), width: 1),
            ),
          ),
          child: _isCreating
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2),
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_circle_outline, color: Colors.black, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'إنشاء نسخة الآن',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildShareLastButton() {
    final enabled = !_isCreating;
    return SizedBox(
      height: 55,
      child: OutlinedButton.icon(
        onPressed: enabled ? _onShareLast : null,
        icon: Icon(
          Icons.share_outlined,
          color: enabled ? kPrimary : kTextSecondary.withOpacity(0.4),
          size: 20,
        ),
        label: Text(
          'مشاركة نسخة من بياناتي الآن',
          style: TextStyle(
            color: enabled ? kPrimary : kTextSecondary.withOpacity(0.4),
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: BorderSide(
            color: enabled ? kPrimary.withOpacity(0.7) : kTextSecondary.withOpacity(0.2),
            width: 1,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}
