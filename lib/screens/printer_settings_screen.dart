import '../theme/app_theme.dart' show snackColor;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:qr/qr.dart' show QrErrorCorrectLevel;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/printer_service.dart';
import '../services/sticker_size.dart';
import '../services/template_service.dart';
import '../utils/constants.dart';
import 'template_editor_screen.dart';

class PrinterSettingsScreen extends StatefulWidget {
  const PrinterSettingsScreen({super.key});

  @override
  State<PrinterSettingsScreen> createState() => _PrinterSettingsScreenState();
}

class _PrinterSettingsScreenState extends State<PrinterSettingsScreen> {
  static const String _prefDensity = 'printer_density';
  static const String _prefPrintMethod = 'printer_print_method';
  static const int _connectTimeoutSec = 10;
  static const int _searchSeconds = 20;

  bool _isSearching = false;
  bool _isTestingPrint = false;
  List<ScanResult> _discoveredPrinters = [];

  double _density = 8.0;
  int _printMethod = 1;

  @override
  void initState() {
    super.initState();
    _loadSettingsAndPrinter();
  }

  Future<void> _loadSettingsAndPrinter() async {
    final prefs = await SharedPreferences.getInstance();
    await TemplateService.instance.load();
    if (!mounted) return;
    setState(() {
      _density = (prefs.getDouble(_prefDensity) ?? 8.0).clamp(1.0, 15.0);
      _printMethod = (prefs.getInt(_prefPrintMethod) ?? 1).clamp(0, 1);
    });

    await PrinterService.instance.loadSavedPrinter(
      autoConnect: !PrinterService.instance.isConnected,
      timeoutSeconds: _connectTimeoutSec,
    );
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_prefDensity, _density.clamp(1.0, 15.0));
    await prefs.setInt(_prefPrintMethod, _printMethod);
  }

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: snackColor(color),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _onConnectTap() async {
    final service = PrinterService.instance;
    if (service.isBusy || _isSearching) return;
    if (service.isConnected) {
      await service.disconnect();
      _showSnackBar('تم قطع الاتصال', kTextSecondary);
      return;
    }
    await _startSearch();
  }

  Future<void> _startSearch() async {
    if (_isSearching) return;
    setState(() {
      _isSearching = true;
      _discoveredPrinters = [];
    });

    final results = await PrinterService.instance.scanPrinters(
      timeoutSeconds: _searchSeconds,
      onUpdate: (list) {
        if (!mounted) return;
        setState(() => _discoveredPrinters = list);
      },
    );
    if (!mounted) return;

    final connected = PrinterService.instance.isConnected;
    setState(() {
      _isSearching = false;
      if (!connected) _discoveredPrinters = results;
    });

    if (results.isEmpty && !connected) {
      _showSnackBar('لم يتم العثور على طابعات بلوتوث', kTextSecondary);
    }
  }

  Future<void> _testPrint() async {
    final service = PrinterService.instance;
    if (!service.isConnected) {
      _showSnackBar('الرجاء الاتصال بالطابعة أولاً', Colors.red);
      return;
    }
    if (_isTestingPrint) return;

    setState(() => _isTestingPrint = true);
    final ok = await service.printTestLabel(density: _density.toInt());
    if (!mounted) return;
    setState(() => _isTestingPrint = false);

    if (ok) {
      _showSnackBar('تم إرسال ملصق الاختبار بنجاح', Colors.green);
    } else {
      _showSnackBar('فشل الإرسال: ${service.lastError ?? "غير معروف"}', Colors.red);
    }
  }

  Future<void> _forgetPrinter() async {
    await PrinterService.instance.forgetPrinter();
    if (!mounted) return;
    setState(() => _discoveredPrinters = []);
    _showSnackBar('تم نسيان الطابعة', Colors.red);
  }

  Future<void> _connectToPrinter(ScanResult result) async {
    await PrinterService.instance.cancelScan();
    final name = result.device.platformName.trim().isNotEmpty
        ? result.device.platformName.trim()
        : result.device.remoteId.str;

    final ok = await PrinterService.instance.connect(
      result.device,
      timeoutSeconds: _connectTimeoutSec,
    );
    if (!mounted) return;

    if (ok) {
      setState(() => _discoveredPrinters = []);
      _showSnackBar('تم الاتصال بـ $name', Colors.green);
    } else {
      _showSnackBar('فشل الاتصال بـ $name', Colors.red);
    }
  }

  Future<void> _openTemplateEditor() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TemplateEditorScreen()),
    );
    if (!mounted) return;
    setState(() {}); // تحديث صورة القالب بعد العودة
  }

  // ===================== عناصر التصميم =====================

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: kSurfaceColor,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white.withValues(alpha: 0.06), width: 1),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.35),
          blurRadius: 12,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }

  Widget _sectionTitle(IconData icon, String title, {Widget? trailing}) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: kPrimary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: kPrimary, size: 18),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
              color: kTextPrimary, fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const Spacer(),
        if (trailing != null) trailing,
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
            color: Colors.black.withValues(alpha: 0.5),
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
              border: Border.all(color: Colors.white.withValues(alpha: 0.15), width: 1.5),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
        ),
      ),
    );
  }

  /// زر أفقي مدمج (أيقونة + نص).
  Widget _pillButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback? onTap,
    bool filled = false,
    double height = 44,
  }) {
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: filled
                  ? color.withValues(alpha: 0.18)
                  : color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color.withValues(alpha: 0.4), width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 19),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                      color: color, fontSize: 13.5, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConnectionButton(
      PrinterService service, bool isConnected, String printerLabel) {
    final Color color = isConnected ? const Color(0xFF3FB950) : kPrimary;
    final bool working = service.isBusy || _isSearching;
    final String text = isConnected
        ? 'متصل بـ $printerLabel'
        : (_isSearching ? 'جاري البحث...' : 'بحث');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: working ? null : _onConnectTap,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.45), width: 1.2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (working)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: color),
                )
              else
                Icon(
                  isConnected ? Icons.print : Icons.bluetooth_searching,
                  color: color,
                  size: 22,
                ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  text,
                  style: TextStyle(
                      color: color, fontWeight: FontWeight.bold, fontSize: 15),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrintMethodTab(String title, int index) {
    final isActive = _printMethod == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _printMethod = index);
          _saveSettings();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: isActive ? kPrimary.withValues(alpha: 0.16) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isActive ? kPrimary.withValues(alpha: 0.5) : Colors.transparent,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              color: isActive ? kPrimary : kTextSecondary,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDensitySlider() {
    return Column(
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            activeTrackColor: kPrimary,
            inactiveTrackColor: kScaffoldBg,
            thumbColor: kPrimary,
            overlayColor: kPrimary.withValues(alpha: 0.15),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
            tickMarkShape: SliderTickMarkShape.noTickMark,
          ),
          child: Slider(
            value: _density,
            min: 1,
            max: 15,
            divisions: 14,
            onChanged: (v) => setState(() => _density = v),
            onChangeEnd: (_) => _saveSettings(),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('فاتح', style: TextStyle(color: kTextSecondary, fontSize: 11)),
              Text('غامق', style: TextStyle(color: kTextSecondary, fontSize: 11)),
            ],
          ),
        ),
      ],
    );
  }

  // ===================== صورة القالب =====================

  String _sampleText(String type) {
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

  Widget _previewElement(TemplateElement el, double ratio, double w, double h) {
    if (el.isQr) {
      final s = (88 * el.scale.clamp(0.4, 3.0)).clamp(24.0, h - 16.0).toDouble() * ratio;
      return Positioned(
        left: el.x * ratio,
        top: el.y * ratio,
        child: SizedBox(
          width: s,
          height: s,
          child: QrImageView(
            data: TemplateService.instance.encodeQrPayload('TA1-0000'),
            backgroundColor: Colors.white,
            errorCorrectionLevel: QrErrorCorrectLevel.M,
            padding: EdgeInsets.zero,
            gapless: true,
          ),
        ),
      );
    }
    final fontSize =
        (22 * el.scale.clamp(0.5, 3.0)).clamp(10.0, 72.0).toDouble() * ratio;
    return Positioned(
      left: el.x * ratio,
      top: el.y * ratio,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: math.max(40.0, w - el.x) * ratio),
        child: Text(
          _sampleText(el.type),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.black,
            fontSize: fontSize,
            fontWeight: el.isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildTemplatePreview() {
    final size = StickerSizes.active;
    final w = size.widthPx.toDouble();
    final h = size.heightPx.toDouble();
    final elements = TemplateService.instance.template.elements;

    return LayoutBuilder(builder: (context, c) {
      final ratio = math.min(c.maxWidth, 280.0) / w;
      return Center(
        child: GestureDetector(
          onTap: _openTemplateEditor,
          child: Container(
            width: w * ratio,
            height: h * ratio,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Stack(
                children: [
                  for (final el in elements) _previewElement(el, ratio, w, h),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ListenableBuilder(
        listenable: PrinterService.instance,
        builder: (context, _) {
          final service = PrinterService.instance;
          final isConnected = service.isConnected;
          final printerLabel =
              service.connectedPrinterName ?? service.savedPrinterName ?? 'الطابعة';

          return Scaffold(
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
                'إعدادات الطابعة',
                style: TextStyle(
                    color: kTextPrimary, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ============ الاتصال ============
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: _cardDecoration(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _sectionTitle(Icons.bluetooth, 'الطابعة'),
                          const SizedBox(height: 14),
                          _buildConnectionButton(service, isConnected, printerLabel),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _pillButton(
                                  icon: Icons.print,
                                  label: _isTestingPrint ? 'جاري...' : 'اختبار',
                                  color: kPrimary,
                                  filled: true,
                                  onTap: isConnected ? _testPrint : null,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _pillButton(
                                  icon: Icons.delete_sweep,
                                  label: 'نسيان',
                                  color: Colors.red,
                                  onTap: _forgetPrinter,
                                ),
                              ),
                            ],
                          ),
                          if (_discoveredPrinters.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            const Divider(color: Colors.white12, height: 1, thickness: 0.5),
                            const SizedBox(height: 12),
                            ..._discoveredPrinters.map((result) {
                              final name = result.device.platformName.trim().isNotEmpty
                                  ? result.device.platformName.trim()
                                  : result.device.remoteId.str;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: kScaffoldBg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: Colors.white12),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          name,
                                          style: const TextStyle(
                                              color: kTextPrimary, fontSize: 14),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      _pillButton(
                                        icon: Icons.link,
                                        label: 'اتصال',
                                        color: kPrimary,
                                        height: 36,
                                        onTap: () => _connectToPrinter(result),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // ============ إعدادات الطباعة ============
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: _cardDecoration(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _sectionTitle(
                            Icons.tune,
                            'كثافة الطباعة',
                            trailing: Container(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: kPrimary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${_density.toInt()}',
                                style: const TextStyle(
                                    color: kPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildDensitySlider(),
                          const SizedBox(height: 12),
                          const Divider(color: Colors.white12, height: 1, thickness: 0.5),
                          const SizedBox(height: 14),
                          _sectionTitle(Icons.visibility_outlined, 'طريقة الطباعة'),
                          const SizedBox(height: 12),
                          Container(
                            height: 46,
                            decoration: BoxDecoration(
                              color: kScaffoldBg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                _buildPrintMethodTab('مباشرة', 0),
                                _buildPrintMethodTab('معاينة', 1),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // ============ قالب الملصق ============
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: _cardDecoration(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _sectionTitle(Icons.receipt_long, 'قالب الملصق'),
                          const SizedBox(height: 14),
                          _buildTemplatePreview(),
                          const SizedBox(height: 14),
                          Center(
                            child: SizedBox(
                              width: 170,
                              child: _pillButton(
                                icon: Icons.edit,
                                label: 'تعديل القالب',
                                color: kPrimary,
                                filled: true,
                                height: 42,
                                onTap: _openTemplateEditor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
