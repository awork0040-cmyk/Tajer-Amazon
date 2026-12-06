import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../utils/constants.dart';
import '../services/template_service.dart';

class TemplateEditorScreen extends StatefulWidget {
  const TemplateEditorScreen({Key? key}) : super(key: key);
  @override
  State<TemplateEditorScreen> createState() => _TemplateEditorScreenState();
}

class _TemplateEditorScreenState extends State<TemplateEditorScreen> {
  List<TemplateElement> _elements = [];
  String? _selectedId;
  bool _loaded = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await TemplateService.instance.load();
    final t = TemplateService.instance.template;
    setState(() {
      _elements = t.elements.map(_clone).toList();
      _loaded = true;
    });
  }

  TemplateElement _clone(TemplateElement e) => TemplateElement(
        id: e.id,
        type: e.type,
        x: e.x,
        y: e.y,
        scale: e.scale,
        opacity: e.opacity,
        isBold: e.isBold,
        isQr: e.isQr,
      );

  TemplateElement? get _selected {
    if (_selectedId == null) return null;
    for (final e in _elements) {
      if (e.id == _selectedId) return e;
    }
    return null;
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    await TemplateService.instance.save(StickerTemplate(
      elements: _elements.map(_clone).toList(),
    ));
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text('تم حفظ القالب'),
      backgroundColor: const Color(0xFF3FB950),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  Future<void> _resetToDefaults() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kSurfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('استعادة الافتراضي',
            style: TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
        content: const Text(
            'سيتم حذف كل التعديلات والعودة للقالب الأصلي. هل تريد المتابعة؟',
            style: TextStyle(color: kTextSecondary, fontSize: 13)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء', style: TextStyle(color: kTextSecondary))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('استعادة',
                  style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold))),
        ],
      ),
    );
    if (ok != true) return;
    await TemplateService.instance.resetToDefaults();
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text('تمت الاستعادة'),
      backgroundColor: kPrimaryDark,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  String _previewLabel(String type) {
    switch (type) {
      case 'customerName':
        return 'اسم العميل';
      case 'serialNumber':
        return 'TA1-0000';
      case 'price':
        return '25000';
      case 'storeName':
        return 'اسم المتجر';
      default:
        return type;
    }
  }

  /// قياس الحجم الحقيقي للعنصر بوحدات الملصق (وليس الشاشة).
  Size _measureElementInStickerPx(TemplateElement el) {
    if (el.isQr) {
      final s = 88 * el.scale.clamp(0.4, 3.0);
      return Size(s, s);
    }
    final fontSize = (22 * el.scale.clamp(0.5, 3.0)).clamp(10.0, 72.0);
    final tp = TextPainter(
      text: TextSpan(
        text: _previewLabel(el.type),
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: el.isBold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    return Size(tp.width, tp.height);
  }

  void _onDrag(TemplateElement el, DragUpdateDetails d, double ratio) {
    final size = _measureElementInStickerPx(el);
    const double padX = 6;
    const double padY = 4;
    final maxX = (384.0 - size.width - padX).clamp(0.0, 384.0);
    final maxY = (240.0 - size.height - padY).clamp(0.0, 240.0);
    setState(() {
      el.x = (el.x + d.delta.dx / ratio).clamp(0.0, maxX);
      el.y = (el.y + d.delta.dy / ratio).clamp(0.0, maxY);
    });
  }

  void _deleteSelected() {
    final sel = _selected;
    if (sel == null || sel.isQr) return;
    setState(() {
      _elements.removeWhere((e) => e.id == sel.id);
      _selectedId = null;
    });
  }

  void _addElement(String type) {
    final id = '${type}_${DateTime.now().microsecondsSinceEpoch}';
    setState(() {
      _elements.add(TemplateElement(
        id: id,
        type: type,
        x: 170,
        y: 170,
        scale: 1.0,
      ));
      _selectedId = id;
    });
  }

  Future<void> _showAddSheet() async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: kSurfaceColor,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.white24, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 12),
            const Text('إضافة عنصر',
                style: TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _addItem(ctx, 'customerName', 'اسم العميل', Icons.person),
            _addItem(ctx, 'serialNumber', 'الرقم التسلسلي', Icons.numbers),
            _addItem(ctx, 'price', 'السعر', Icons.attach_money),
            _addItem(ctx, 'storeName', 'اسم المتجر', Icons.store),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _addItem(BuildContext ctx, String type, String label, IconData icon) {
    return InkWell(
      onTap: () {
        Navigator.pop(ctx);
        _addElement(type);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
        child: Row(
          children: [
            Icon(icon, color: kPrimary, size: 22),
            const SizedBox(width: 16),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 15)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(
        backgroundColor: kScaffoldBg,
        body: Center(child: CircularProgressIndicator(color: kPrimary)),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: kScaffoldBg,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          toolbarHeight: 70,
          title: const Text('تحرير الملصق',
              style: TextStyle(color: kTextPrimary, fontWeight: FontWeight.bold, fontSize: 16)),
          actions: [
            IconButton(
              tooltip: 'إضافة عنصر',
              icon: const Icon(Icons.add_circle_outline, color: kPrimary),
              onPressed: _showAddSheet,
            ),
            IconButton(
              tooltip: 'استعادة الافتراضي',
              icon: const Icon(Icons.restore, color: kTextSecondary),
              onPressed: _resetToDefaults,
            ),
            IconButton(
              tooltip: 'حفظ',
              icon: _saving
                  ? const SizedBox(
                      width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: kPrimary))
                  : const Icon(Icons.check, color: kPrimary),
              onPressed: _saving ? null : _save,
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 8),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'اسحب العناصر لتحريكها · اضغط للتحديد والتحكم',
                  style: TextStyle(color: kTextSecondary, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Center(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final maxW = constraints.maxWidth - 32;
                      final maxH = constraints.maxHeight - 32;
                      final ratio = (maxW / 384.0 < maxH / 240.0)
                          ? maxW / 384.0
                          : maxH / 240.0;
                      return _buildCanvas(ratio);
                    },
                  ),
                ),
              ),
              _buildControlPanel(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCanvas(double ratio) {
    return Container(
      width: 384 * ratio,
      height: 240 * ratio,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 12, offset: const Offset(0, 6))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Stack(
          children: [
            for (final el in _elements) _buildElement(el, ratio),
            if (_elements.isEmpty)
              const Center(
                child: Text('لا توجد عناصر',
                    style: TextStyle(color: Colors.black54, fontSize: 14)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildElement(TemplateElement el, double ratio) {
    final isSelected = el.id == _selectedId;

    if (el.isQr) {
      final sizeDisplay = 88 * el.scale.clamp(0.4, 3.0) * ratio;
      return Positioned(
        left: el.x * ratio,
        top: el.y * ratio,
        child: GestureDetector(
          onTap: () => setState(() => _selectedId = el.id),
          onPanUpdate: (d) => _onDrag(el, d, ratio),
          child: Opacity(
            opacity: el.opacity,
            child: Container(
              width: sizeDisplay,
              height: sizeDisplay,
              decoration: BoxDecoration(
                color: Colors.white,
                border: isSelected
                    ? Border.all(color: kPrimary, width: 2)
                    : Border.all(color: Colors.black12),
              ),
              child: QrImageView(
                // عرض QR بنفس الصيغة التي ستُطبع: serial-checksum
                data: TemplateService.instance.encodeQrPayload('TA1-0000'),
                backgroundColor: Colors.white,
                padding: EdgeInsets.all(sizeDisplay * 0.05),
                gapless: true,
              ),
            ),
          ),
        ),
      );
    }

    final fontSize = (22 * el.scale.clamp(0.5, 3.0)).clamp(10.0, 72.0) * ratio;
    final label = _previewLabel(el.type);

    return Positioned(
      left: el.x * ratio,
      top: el.y * ratio,
      child: GestureDetector(
        onTap: () => setState(() => _selectedId = el.id),
        onPanUpdate: (d) => _onDrag(el, d, ratio),
        child: Opacity(
          opacity: el.opacity,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
            decoration: BoxDecoration(
              border: isSelected
                  ? Border.all(color: kPrimary, width: 1.5)
                  : Border.all(color: Colors.transparent),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: Colors.black,
                fontSize: fontSize,
                fontWeight: el.isBold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildControlPanel() {
    final sel = _selected;
    if (sel == null) {
      return Container(
        color: kSurfaceColor,
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        child: const Text('اضغط على عنصر لتحريره',
            style: TextStyle(color: kTextSecondary, fontSize: 12)),
      );
    }

    return Container(
      color: kSurfaceColor,
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _stepButton(Icons.remove, () {
                  setState(() {
                    sel.scale = (sel.scale - 0.1).clamp(sel.isQr ? 0.4 : 0.5, 3.0);
                  });
                }),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Text(
                    '${(sel.scale * 100).toInt()}%',
                    style: const TextStyle(
                        color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                _stepButton(Icons.add, () {
                  setState(() {
                    sel.scale = (sel.scale + 0.1).clamp(sel.isQr ? 0.4 : 0.5, 3.0);
                  });
                }),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Padding(
                  padding: EdgeInsets.only(right: 6),
                  child: Text('شفافية',
                      style: TextStyle(color: kTextSecondary, fontSize: 12)),
                ),
                Expanded(
                  child: Slider(
                    value: sel.opacity.clamp(0.2, 1.0),
                    min: 0.2,
                    max: 1.0,
                    activeColor: kPrimary,
                    inactiveColor: kScaffoldBg,
                    onChanged: (v) => setState(() {
                      sel.opacity = v;
                    }),
                  ),
                ),
                SizedBox(
                  width: 42,
                  child: Text('${(sel.opacity * 100).toInt()}%',
                      style: const TextStyle(color: kPrimary, fontSize: 12)),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  tooltip: 'سميك',
                  onPressed: () => setState(() {
                    sel.isBold = !sel.isBold;
                  }),
                  icon: Icon(Icons.format_bold,
                      color: sel.isBold ? kPrimary : kTextSecondary),
                ),
                IconButton(
                  tooltip: sel.isQr ? 'QR لا يمكن حذفه' : 'حذف',
                  onPressed: sel.isQr ? null : _deleteSelected,
                  icon: Icon(Icons.delete_outline,
                      color: sel.isQr
                          ? kTextSecondary.withOpacity(0.3)
                          : Colors.red),
                ),
                IconButton(
                  tooltip: 'إلغاء التحديد',
                  onPressed: () => setState(() => _selectedId = null),
                  icon: const Icon(Icons.close, color: kTextSecondary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: kPrimary.withOpacity(0.12),
            border: Border.all(color: kPrimary.withOpacity(0.6), width: 1.5),
          ),
          child: Icon(icon, color: kPrimary, size: 26),
        ),
      ),
    );
  }
}
