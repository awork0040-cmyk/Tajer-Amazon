import '../theme/app_theme.dart' show snackColor;
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../utils/constants.dart';
import '../database/backup_files.dart';

class RestoreScreen extends StatefulWidget {
  const RestoreScreen({Key? key}) : super(key: key);

  @override
  State<RestoreScreen> createState() => _RestoreScreenState();
}

class _RestoreScreenState extends State<RestoreScreen> {
  static const Color _red = Color(0xFFE53935);
  static const Color _green = Color(0xFF3FB950);
  static const Color _orange = Color(0xFFF0883E);

  bool _isLoading = true;
  bool _isRestoring = false;
  File? _backup;
  File? _safety;

  @override
  void initState() {
    super.initState();
    _loadBackups();
  }

  Future<void> _loadBackups() async {
    final backup = await latestBackup(kBackupKind);
    final safety = await latestBackup(kBeforeRestoreKind);
    if (!mounted) return;
    setState(() {
      _backup = backup;
      _safety = safety;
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

  // ═══════════════════════════════════════════════════════════
  // تدفق الاستعادة
  // ═══════════════════════════════════════════════════════════

  Future<void> _onPickExternalFile() async {
    if (_isRestoring) return;
    if (kIsWeb) {
      _showSnack('اختيار ملف خارجي متاح على التطبيق الأصلي فقط', _orange);
      return;
    }
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.any);
      final path = result?.files.single.path;
      if (path == null) return;
      await _startRestoreFlow(File(path));
    } catch (_) {
      if (mounted) _showSnack('تعذّر فتح الملف', _red);
    }
  }

  Future<void> _startRestoreFlow(File file) async {
    if (_isRestoring) return;
    String content = '';
    BackupDiff? diff;
    try {
      content = await file.readAsString();
      diff = await compareBackup(content);
    } catch (_) {}
    if (!mounted) return;
    if (diff == null) {
      await _showMessage('ملف غير صالح', 'الملف تالف أو ليس نسخة من هذا التطبيق.');
      return;
    }
    if (await _showCompare(diff) != true || !mounted) return;
    if (await _showReplaceConfirmDialog() != true || !mounted) return;
    setState(() => _isRestoring = true);
    var ok = false;
    try {
      ok = await restoreWithSafety(content);
    } catch (_) {}
    await _loadBackups();
    if (!mounted) return;
    setState(() => _isRestoring = false);
    if (!ok) {
      await _showMessage('لم تتم الاستعادة', 'بياناتك لم تتغير، يرجى المحاولة مرة أخرى.');
      return;
    }
    await _showMessage('تمت الاستعادة', 'يمكنك التراجع من خيار «التراجع عن آخر استعادة».');
    if (mounted) Navigator.pop(context, true);
  }

  Future<bool?> _showReplaceConfirmDialog() async {
    final controller = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        bool matches = false;
        return StatefulBuilder(
          builder: (ctx, setInnerState) {
            return AlertDialog(
              backgroundColor: kSurfaceColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: const Text(
                'تأكيد الاستبدال',
                style: TextStyle(color: kTextPrimary, fontSize: 18, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'اكتب كلمة "استبدال" للمتابعة:',
                    style: TextStyle(color: kTextSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: kScaffoldBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withOpacity(0.05), width: 1),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: TextField(
                      controller: controller,
                      autofocus: true,
                      style: const TextStyle(color: kTextPrimary, fontSize: 15),
                      onChanged: (v) {
                        setInnerState(() => matches = v.trim() == 'استبدال');
                      },
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: 'استبدال',
                        hintStyle: TextStyle(color: kTextSecondary, fontSize: 14),
                        contentPadding: EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
              actionsPadding: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('إلغاء', style: TextStyle(color: kTextSecondary, fontSize: 15)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: matches ? () => Navigator.pop(ctx, true) : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _red,
                          disabledBackgroundColor: _red.withOpacity(0.25),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text(
                          'استبدال',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
    controller.dispose();
    return result;
  }

  Future<void> _showMessage(String title, String message) => showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: kSurfaceColor,
          title: Text(title, textAlign: TextAlign.center, style: const TextStyle(color: kTextPrimary, fontSize: 17)),
          content: Text(message, textAlign: TextAlign.center, style: const TextStyle(color: kTextSecondary, height: 1.5)),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('حسناً'))],
        ),
      );

  Widget _section(String title, List<String> items, Color color) => ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text(title, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.bold)),
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(item, style: const TextStyle(color: kTextSecondary, fontSize: 12)),
              ),
            ),
        ],
      );

  Future<bool?> _showCompare(BackupDiff d) {
    final at = d.createdAt;
    final days = at == null ? 0 : DateTime.now().difference(at).inDays;
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kSurfaceColor,
        title: const Text('ماذا ستغيّر هذه النسخة؟', textAlign: TextAlign.center, style: TextStyle(color: kTextPrimary, fontSize: 17)),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (at != null)
                  Text('تاريخ النسخة: ${_formatDateTime(at)}${days > 0 ? ' (قبل $days يوم)' : ''}',
                      style: const TextStyle(color: kTextPrimary, fontSize: 13)),
                if (d.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text('النسخة مطابقة لبياناتك الحالية.', style: TextStyle(color: _green)),
                  ),
                if (d.lostOrders.isNotEmpty)
                  _section('ستفقد: ${d.lostOrders.length} طلب (${d.lostAmount} د.ع)', d.lostOrders, _red),
                if (d.lostCustomers.isNotEmpty)
                  _section('ستفقد: ${d.lostCustomers.length} عميل', d.lostCustomers, _red),
                if (d.backOrders.isNotEmpty)
                  _section('سيعود: ${d.backOrders.length} طلب', d.backOrders, _green),
                if (d.backCustomers.isNotEmpty)
                  _section('سيعود: ${d.backCustomers.length} عميل', d.backCustomers, _green),
                if (d.changedOrders.isNotEmpty)
                  _section('ستتغير: ${d.changedOrders.length} طلب', d.changedOrders, _orange),
                if (d.changedCustomers.isNotEmpty)
                  _section('ستتغير معلومات: ${d.changedCustomers.length} عميل', d.changedCustomers, _orange),
                if (d.messageChanged)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('ستتغير رسالة الواتساب.', style: TextStyle(color: _orange, fontSize: 13)),
                  ),
                if (d.lostStickers > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text('انتبه: ${d.lostStickers} ملصق مطبوع يجب تسجيل طلباتها من جديد.',
                        style: const TextStyle(color: _red, fontSize: 13, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('تراجع')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('متابعة', style: TextStyle(color: _red))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(canPop: !_isRestoring, child: Directionality(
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
              onTap: _isRestoring ? () {} : () => Navigator.pop(context),
            ),
          ),
          title: const Text(
            'استعادة نسخة',
            style: TextStyle(color: kTextPrimary, fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
        body: SafeArea(
          child: Stack(
            children: [
              _isLoading
                  ? const Center(child: CircularProgressIndicator(color: kPrimary))
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        if (kIsWeb) _buildWebNotice(),
                        _buildWarningCard(),
                        const SizedBox(height: 16),
                        _buildSectionTitle('النسخ المتاحة'),
                        const SizedBox(height: 10),
                        _buildBackupsList(),
                        const SizedBox(height: 16),
                        _buildPickFileButton(),
                        const SizedBox(height: 12),
                      ],
                    ),
              if (_isRestoring)
                Container(
                  color: Colors.black.withOpacity(0.55),
                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: kPrimary),
                        SizedBox(height: 12),
                        Text(
                          'جاري الاستعادة...',
                          style: TextStyle(color: kTextPrimary, fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ));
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
              'الاستعادة متاحة على التطبيق الأصلي (Android) فقط. على المتصفح، الأزرار ستعرض تنبيهاً.',
              style: TextStyle(color: _orange, fontSize: 12, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWarningCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kPrimary.withOpacity(0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kPrimary.withOpacity(0.25), width: 1),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline, color: kPrimary, size: 22),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'عند الاستعادة تحلّ بيانات النسخة مكان بياناتك الحالية. سترى أولاً ما الذي سيتغير، ويمكنك التراجع بعدها.',
              style: TextStyle(color: kTextPrimary, fontSize: 12, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(color: kTextPrimary, fontSize: 14, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildBackupsList() {
    final items = <(String, File)>[
      if (_backup != null) ('النسخة الاحتياطية', _backup!),
      if (_safety != null) ('التراجع عن آخر استعادة', _safety!),
    ];
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: Text('لا توجد نسخ احتياطية', style: TextStyle(color: kTextSecondary, fontSize: 13))),
      );
    }
    return Column(
      children: [
        for (final (title, file) in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: _neumorphicDecoration(),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: const TextStyle(color: kTextPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 3),
                        Text(
                            file.path == _safety?.path
                                ? 'يعيد بياناتك كما كانت قبل أن تستعيد\n${_formatDateTime(file.lastModifiedSync())}'
                                : _formatDateTime(file.lastModifiedSync()), style: const TextStyle(color: kTextSecondary, fontSize: 11)),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isRestoring ? null : () => _startRestoreFlow(file),
                    icon: const Icon(Icons.restore, size: 16, color: _red),
                    label: Text(file.path == _safety?.path ? 'تراجع' : 'استعادة',
                        style: const TextStyle(color: _red, fontSize: 13)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPickFileButton() {
    return SizedBox(
      height: 55,
      child: OutlinedButton.icon(
        onPressed: _isRestoring ? null : _onPickExternalFile,
        icon: const Icon(Icons.folder_open, color: kPrimary, size: 20),
        label: const Text(
          'اختيار ملف آخر',
          style: TextStyle(color: kPrimary, fontWeight: FontWeight.bold, fontSize: 15),
        ),
        style: OutlinedButton.styleFrom(
          side: BorderSide(
            color: kPrimary.withOpacity(0.7),
            width: 1,
            style: BorderStyle.solid,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}