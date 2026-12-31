import '../theme/app_theme.dart' show snackColor;
import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../database/database_gate.dart';
import '../database/settings_queries.dart';
import '../utils/store_info.dart';

class WhatsAppMessagesScreen extends StatefulWidget {
  const WhatsAppMessagesScreen({Key? key}) : super(key: key);

  @override
  State<WhatsAppMessagesScreen> createState() => _WhatsAppMessagesScreenState();
}

class _WhatsAppMessagesScreenState extends State<WhatsAppMessagesScreen> {
  static const String _defaultTemplate = defaultWhatsAppTemplate;

  static const List<String> _variables = [
    '[اسم العميل]',
    '[المبلغ]',
    '[عدد الطلبات]',
    '[التاريخ]',
    '[اسم المتجر]',
    '[رقم التسلسل]',
  ];

  late final TextEditingController _controller;
  bool _editing = false;
  String _savedText = '';
  bool _showOpsList = false;
  int _opsFormat = 0; // 0 = تسلسل+سعر، 1 = سعر فقط
  bool _isSaving = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _controller = _VarController(_variables);
    _controller.addListener(_onTextChanged);
    _load();
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final text = await appDb.getWhatsAppTemplate();
    final list = await appDb.getWhatsAppOpsList();
    if (!mounted) return;
    _controller.text = text;
    _savedText = text;
    setState(() {
      _showOpsList = list > 0;
      _opsFormat = list == 2 ? 1 : 0;
      _loaded = true;
    });
  }

  void _onTextChanged() {
    setState(() {});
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

  void _insertVariable(String variable) {
    final text = _controller.text;
    final selection = _controller.selection;
    final cursor = selection.start >= 0 ? selection.start : text.length;
    final newText = text.substring(0, cursor) + variable + text.substring(cursor);
    _controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: cursor + variable.length),
    );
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

  /// يبني نص المعاينة بقيم وهمية.
  String _buildPreviewText() {
    const storeName = kStoreName;
    final now = DateTime.now();
    final dateStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    String preview = _controller.text;
    preview = preview.replaceAll('[اسم العميل]', 'علي سالم');
    preview = preview.replaceAll('[المبلغ]', _formatAmount(25000));
    preview = preview.replaceAll('[عدد الطلبات]', '3');
    preview = preview.replaceAll('[التاريخ]', dateStr);
    preview = preview.replaceAll('[اسم المتجر]', storeName);
    preview = preview.replaceAll('[رقم التسلسل]', 'TA1-1051');

    if (_showOpsList) {
      preview += opsText(_opsFormat + 1, ['TA1-1051', 'TA1-1052', 'TA1-1053'],
          [25000, 15000, 10000]);
    }
    return preview;
  }

  Future<void> _onReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kSurfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'إعادة تعيين القالب',
          style: TextStyle(color: kTextPrimary, fontSize: 18, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        content: const Text(
          'سيتم استعادة القالب الافتراضي. هل تريد المتابعة؟',
          style: TextStyle(color: kTextSecondary, fontSize: 14),
          textAlign: TextAlign.center,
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
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryDark,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('إعادة تعيين', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    if (!await _persist(_defaultTemplate, 0) || !mounted) return;
    _controller.text = _defaultTemplate;
    setState(() {
      _savedText = _defaultTemplate;
      _showOpsList = false;
      _opsFormat = 0;
      _editing = false;
    });
    _showSnack('تم حفظ القالب', const Color(0xFF3FB950));
  }

  int get _listValue => _showOpsList ? _opsFormat + 1 : 0;

  Future<bool> _persist(String text, int list) async {
    try {
      await appDb.transaction(() async {
        await appDb.setWhatsAppTemplate(text);
        await appDb.setWhatsAppOpsList(list);
      });
      return true;
    } catch (_) {
      if (mounted) {
        _showSnack('لم يتم الحفظ، يرجى المحاولة مرة أخرى.', const Color(0xFFE53935));
      }
      return false;
    }
  }

  Future<void> _setOps(bool show, int format) async {
    if (!_loaded) return;
    final oldShow = _showOpsList;
    final oldFormat = _opsFormat;
    setState(() {
      _showOpsList = show;
      _opsFormat = format;
    });
    try {
      await appDb.setWhatsAppOpsList(_listValue);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _showOpsList = oldShow;
        _opsFormat = oldFormat;
      });
      _showSnack('لم يتم الحفظ، يرجى المحاولة مرة أخرى.', const Color(0xFFE53935));
    }
  }

  void _onCancelEdit() {
    _controller.text = _savedText;
    setState(() => _editing = false);
  }

  Future<void> _onSave() async {
    if (_isSaving || !_loaded) return;
    final text = _controller.text.trim();
    if (text.isEmpty) {
      _showSnack('لا يمكن حفظ قالب فارغ', const Color(0xFFE53935));
      return;
    }
    setState(() => _isSaving = true);
    final ok = await _persist(text, _listValue);
    if (!mounted) return;
    if (ok) {
      _savedText = text;
      _controller.text = text;
    }
    setState(() {
      _isSaving = false;
      if (ok) _editing = false;
    });
    if (ok) _showSnack('تم حفظ القالب', const Color(0xFF3FB950));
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
            'رسائل WhatsApp',
            style: TextStyle(color: kTextPrimary, fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildMessageCard(),
              const SizedBox(height: 16),
              _buildBottomButtons(),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessageCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _neumorphicDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _editing ? 'تعديل الرسالة' : 'معاينة',
                  style: const TextStyle(
                      color: kTextPrimary, fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
              if (!_editing)
                TextButton.icon(
                  onPressed: _loaded ? () => setState(() => _editing = true) : null,
                  icon: const Icon(Icons.edit, size: 18, color: kPrimary),
                  label: const Text('تعديل',
                      style: TextStyle(color: kPrimary, fontWeight: FontWeight.bold)),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (_editing) ..._editorParts() else _previewBubble(),
          const SizedBox(height: 16),
          Divider(color: Colors.white.withOpacity(0.05), height: 1, thickness: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'إظهار قائمة الطلبات',
                  style: TextStyle(color: kTextPrimary, fontSize: 14),
                ),
              ),
              Switch(
                value: _showOpsList,
                activeColor: kPrimary,
                onChanged: (v) => _setOps(v, _opsFormat),
              ),
            ],
          ),
          if (_showOpsList) ...[
            const SizedBox(height: 4),
            RadioListTile<int>(
              value: 0,
              groupValue: _opsFormat,
              activeColor: kPrimary,
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text(
                'التسلسل + السعر',
                style: TextStyle(color: kTextPrimary, fontSize: 13),
              ),
              onChanged: (v) => _setOps(true, v ?? 0),
            ),
            RadioListTile<int>(
              value: 1,
              groupValue: _opsFormat,
              activeColor: kPrimary,
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text(
                'السعر فقط',
                style: TextStyle(color: kTextPrimary, fontSize: 13),
              ),
              onChanged: (v) => _setOps(true, v ?? 1),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _editorParts() {
    return [
      Container(
        decoration: BoxDecoration(
          color: kScaffoldBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kPrimary.withOpacity(0.4), width: 1),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: TextField(
          controller: _controller,
          autofocus: true,
          maxLines: null,
          minLines: 6,
          style: const TextStyle(color: kTextPrimary, fontSize: 14, height: 1.5),
          decoration: const InputDecoration(
            border: InputBorder.none,
            hintText: 'اكتب نص الرسالة هنا...',
            hintStyle: TextStyle(color: kTextSecondary, fontSize: 14),
          ),
        ),
      ),
      const SizedBox(height: 14),
      const Text(
        'المتغيرات (اضغط للإدراج)',
        style: TextStyle(color: kTextSecondary, fontSize: 12),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _variables.map((v) {
          return Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _insertVariable(v),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: kPrimary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: kPrimary.withOpacity(0.3), width: 1),
                ),
                child: Text(
                  v,
                  style: const TextStyle(
                      color: kPrimary, fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    ];
  }

  Widget _previewBubble() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        color: Color(0xFF075E54),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(12),
          topRight: Radius.zero,
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
      ),
      child: Text(
        _buildPreviewText(),
        style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.5),
      ),
    );
  }

  Widget _buildBottomButtons() {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: Colors.white.withOpacity(0.1), width: 1),
    );
    if (!_editing) {
      return SizedBox(
        width: double.infinity,
        height: 55,
        child: TextButton(
          onPressed: _loaded ? _onReset : null,
          style: TextButton.styleFrom(shape: shape),
          child: const Text(
            'إعادة تعيين القالب',
            style: TextStyle(
                color: kTextSecondary, fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      );
    }
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 55,
            child: TextButton(
              onPressed: _isSaving ? null : _onCancelEdit,
              style: TextButton.styleFrom(shape: shape),
              child: const Text(
                'إلغاء',
                style: TextStyle(
                    color: kTextSecondary, fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 55,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _onSave,
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimaryDark,
                disabledBackgroundColor: const Color(0xFF1C2733),
                elevation: 0,
                shape: shape,
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Text(
                      'حفظ',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

/// حقل القالب: المتغيرات تظهر ملونة.
class _VarController extends TextEditingController {
  _VarController(this.variables);
  final List<String> variables;

  @override
  TextSpan buildTextSpan(
      {required BuildContext context, TextStyle? style, required bool withComposing}) {
    final pattern = RegExp(variables.map(RegExp.escape).join('|'));
    final spans = <TextSpan>[];
    text.splitMapJoin(
      pattern,
      onMatch: (m) {
        spans.add(TextSpan(
            text: m[0],
            style: const TextStyle(color: kPrimary, fontWeight: FontWeight.bold)));
        return '';
      },
      onNonMatch: (s) {
        spans.add(TextSpan(text: s));
        return '';
      },
    );
    return TextSpan(style: style, children: spans);
  }
}
