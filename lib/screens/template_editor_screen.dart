import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:qr/qr.dart' show QrErrorCorrectLevel;
import 'package:qr_flutter/qr_flutter.dart';
import '../utils/constants.dart';
import '../services/template_service.dart';
import '../services/sticker_size.dart';

class TemplateEditorScreen extends StatefulWidget {
  const TemplateEditorScreen({Key? key}) : super(key: key);
  @override
  State<TemplateEditorScreen> createState() => _TemplateEditorScreenState();
}

class _TemplateEditorScreenState extends State<TemplateEditorScreen> {
  // نسخة عمل لكل حجم، فتنتقل بين الأحجام وتبقى تعديلاتك قبل الحفظ.
  final Map<String, List<TemplateElement>> _work = {};
  StickerSize _size = StickerSizes.active;
  String? _selectedId;
  bool _loaded = false;
  bool _saving = false;

  List<TemplateElement> get _elements => _work[_size.id] ?? [];
  double get _w => _size.widthPx.toDouble();
  double get _h => _size.heightPx.toDouble();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await TemplateService.instance.load();
    _size = StickerSizes.active;
    for (final s in StickerSizes.all) {
      _work[s.id] =
          TemplateService.instance.templateFor(s).elements.map(_clone).toList();
    }
    if (!mounted) return;
    setState(() => _loaded = true);
  }

  TemplateElement _clone(TemplateElement e) => TemplateElement(
        id: e.id,
        type: e.type,
        x: e.x,
        y: e.y,
        scale: e.scale,
        opacity: 1.0,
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

  Future<void> _changeSize(StickerSize s) async {
    if (s.id == _size.id) return;
    await TemplateService.instance.setActiveSize(s);
    if (!mounted) return;
    setState(() {
      _size = s;
      _selectedId = null;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    await TemplateService.instance.save(
      StickerTemplate(elements: _elements.map(_clone).toList()),
      size: _size,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('تم حفظ قالب ${_size.label}'),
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
        content: Text(
            'سيتم حذف كل تعديلات قالب ${_size.label} والعودة للتصميم الأصلي. هل تريد المتابعة؟',
            style: const TextStyle(color: kTextSecondary, fontSize: 13)),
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
    await TemplateService.instance.resetToDefaults(size: _size);
    _work[_size.id] = TemplateService.instance
        .templateFor(_size)
        .elements
        .map(_clone)
        .toList();
    if (!mounted) return;
    setState(() => _selectedId = null);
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

  double _qrSize(TemplateElement el) =>
      (88 * el.scale.clamp(0.4, 3.0)).clamp(24.0, _h - 16.0).toDouble();

  /// قياس الحجم الحقيقي للعنصر بوحدات الملصق (وليس الشاشة).
  Size _measure(TemplateElement el) {
    if (el.isQr) {
      final s = _qrSize(el);
      return Size(s, s);
    }
    final fontSize = (22 * el.scale.clamp(0.5, 3.0)).clamp(10.0, 72.0).toDouble();
    final tp = TextPainter(
      text: TextSpan(
        text: _previewLabel(el.type),
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: el.isBold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      textDirection: TextDirection.rtl,
      maxLines: 2,
    )..layout(maxWidth: _w);
    return Size(tp.width, tp.height);
  }

  void _reclamp(TemplateElement el) {
    final size = _measure(el);
    el.x = el.x.clamp(0.0, math.max(0.0, _w - size.width)).toDouble();
    el.y = el.y.clamp(0.0, math.max(0.0, _h - size.height)).toDouble();
  }

  void _onDrag(TemplateElement el, DragUpdateDetails d, double ratio) {
    final size = _measure(el);
    final maxX = math.max(0.0, _w - size.width);
    final maxY = math.max(0.0, _h - size.height);
    setState(() {
      el.x = (el.x + d.delta.dx / ratio).clamp(0.0, maxX).toDouble();
      el.y = (el.y + d.delta.dy / ratio).clamp(0.0, maxY).toDouble();
    });
  }

  void _nudge(double dx, double dy) {
    final el = _selected;
    if (el == null) return;
    setState(() {
      el.x += dx;
      el.y += dy;
      _reclamp(el);
    });
  }

  void _align(String mode) {
    final el = _selected;
    if (el == null) return;
    final size = _measure(el);
    setState(() {
      switch (mode) {
        case 'left':
          el.x = 4;
          break;
        case 'right':
          el.x = _w - size.width - 4;
          break;
        case 'hcenter':
          el.x = (_w - size.width) / 2;
          break;
        case 'vcenter':
          el.y = (_h - size.height) / 2;
          break;
      }
      _reclamp(el);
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
    final el = TemplateElement(
      id: id,
      type: type,
      x: _w * 0.45,
      y: _h * 0.7,
      scale: 1.0,
    );
    setState(() {
      _elements.add(el);
      _reclamp(el);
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

  Widget _sizeMenu() {
    return PopupMenuButton<StickerSize>(
      tooltip: 'حجم الملصق',
      color: kSurfaceColor,
      onSelected: _changeSize,
      itemBuilder: (ctx) => [
        for (final s in StickerSizes.all)
          PopupMenuItem<StickerSize>(
            value: s,
            child: Row(
              children: [
                Icon(
                  s.id == _size.id ? Icons.check_circle : Icons.circle_outlined,
                  color: s.id == _size.id ? kPrimary : kTextSecondary,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Text(
                  s.label,
                  style: TextStyle(
                    color: s.id == _size.id ? kPrimary : kTextPrimary,
                    fontWeight:
                        s.id == _size.id ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: kSurfaceColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.12)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _size.label,
              style: const TextStyle(
                  color: kTextPrimary, fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const Icon(Icons.arrow_drop_down, color: kPrimary),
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
          title: _sizeMenu(),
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
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: kPrimary))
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
                      final ratio = math.min(maxW / _w, maxH / _h);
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
      width: _w * ratio,
      height: _h * ratio,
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
    final selectedBorder = isSelected
        ? BoxDecoration(border: Border.all(color: kPrimary, width: 1.5))
        : null;

    if (el.isQr) {
      final sizeDisplay = _qrSize(el) * ratio;
      return Positioned(
        left: el.x * ratio,
        top: el.y * ratio,
        child: GestureDetector(
          onTap: () => setState(() => _selectedId = el.id),
          onPanUpdate: (d) => _onDrag(el, d, ratio),
          child: Container(
            width: sizeDisplay,
            height: sizeDisplay,
            color: Colors.white,
            foregroundDecoration: selectedBorder,
            child: QrImageView(
              data: TemplateService.instance.encodeQrPayload('TA1-0000'),
              backgroundColor: Colors.white,
              padding: EdgeInsets.zero,
              gapless: true,
              errorCorrectionLevel: QrErrorCorrectLevel.M,
            ),
          ),
        ),
      );
    }

    final fontSize =
        (22 * el.scale.clamp(0.5, 3.0)).clamp(10.0, 72.0).toDouble() * ratio;

    return Positioned(
      left: el.x * ratio,
      top: el.y * ratio,
      child: GestureDetector(
        onTap: () => setState(() => _selectedId = el.id),
        onPanUpdate: (d) => _onDrag(el, d, ratio),
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxWidth: math.max(40.0, _w - el.x) * ratio),
          child: Container(
            foregroundDecoration: selectedBorder,
            child: Text(
              _previewLabel(el.type),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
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

  Widget _miniButton(IconData icon, String tip, VoidCallback? onTap,
      {Color? color}) {
    return IconButton(
      tooltip: tip,
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      padding: EdgeInsets.zero,
      icon: Icon(icon, color: color ?? kPrimary, size: 22),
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

    final double minS = sel.isQr ? 0.4 : 0.5;

    return Container(
      color: kSurfaceColor,
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Padding(
                  padding: EdgeInsets.only(right: 6),
                  child: Text('الحجم',
                      style: TextStyle(color: kTextSecondary, fontSize: 12)),
                ),
                Expanded(
                  child: Slider(
                    value: sel.scale.clamp(minS, 3.0).toDouble(),
                    min: minS,
                    max: 3.0,
                    divisions: ((3.0 - minS) * 10).round(),
                    activeColor: kPrimary,
                    inactiveColor: kScaffoldBg,
                    onChanged: (v) => setState(() {
                      sel.scale = double.parse(v.toStringAsFixed(2));
                      _reclamp(sel);
                    }),
                  ),
                ),
                SizedBox(
                  width: 46,
                  child: Text('${(sel.scale * 100).toInt()}%',
                      style: const TextStyle(
                          color: kPrimary, fontSize: 13, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _miniButton(Icons.align_horizontal_left, 'محاذاة لليسار',
                    () => _align('left')),
                _miniButton(Icons.align_horizontal_center, 'توسيط أفقي',
                    () => _align('hcenter')),
                _miniButton(Icons.align_horizontal_right, 'محاذاة لليمين',
                    () => _align('right')),
                _miniButton(Icons.align_vertical_center, 'توسيط عمودي',
                    () => _align('vcenter')),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _miniButton(Icons.arrow_back, 'يسار', () => _nudge(-2, 0)),
                _miniButton(Icons.arrow_upward, 'أعلى', () => _nudge(0, -2)),
                _miniButton(Icons.arrow_downward, 'أسفل', () => _nudge(0, 2)),
                _miniButton(Icons.arrow_forward, 'يمين', () => _nudge(2, 0)),
                _miniButton(
                  Icons.format_bold,
                  'سميك',
                  () => setState(() => sel.isBold = !sel.isBold),
                  color: sel.isBold ? kPrimary : kTextSecondary,
                ),
                _miniButton(
                  Icons.delete_outline,
                  sel.isQr ? 'QR لا يمكن حذفه' : 'حذف',
                  sel.isQr ? null : _deleteSelected,
                  color: sel.isQr
                      ? kTextSecondary.withOpacity(0.3)
                      : Colors.red,
                ),
                _miniButton(Icons.close, 'إلغاء التحديد',
                    () => setState(() => _selectedId = null),
                    color: kTextSecondary),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
