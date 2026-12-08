import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/printer_service.dart';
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
  static const String _prefTimeout = 'printer_timeout';
  static const String _prefPrintMethod = 'printer_print_method';

  bool _isSearching = false;
  bool _isTestingPrint = false;
  List<ScanResult> _discoveredPrinters = [];

  double _density = 8.0;
  double _timeout = 10.0;
  int _printMethod = 0;

  @override
  void initState() {
    super.initState();
    _loadSettingsAndPrinter();
  }

  Future<void> _loadSettingsAndPrinter() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _density = (prefs.getDouble(_prefDensity) ?? 8.0).clamp(1.0, 15.0);
      _timeout = (prefs.getDouble(_prefTimeout) ?? 10.0).clamp(2.0, 15.0);
      _printMethod = (prefs.getInt(_prefPrintMethod) ?? 0).clamp(0, 1);
    });

    await PrinterService.instance.loadSavedPrinter(
      autoConnect: !PrinterService.instance.isConnected,
      timeoutSeconds: _timeout.toInt(),
    );
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_prefDensity, _density.clamp(1.0, 15.0));
    await prefs.setDouble(_prefTimeout, _timeout);
    await prefs.setInt(_prefPrintMethod, _printMethod);
  }

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _toggleConnection() async {
    final service = PrinterService.instance;
    if (service.isConnected) {
      await service.disconnect();
      _showSnackBar('تم قطع الاتصال', kTextSecondary);
      return;
    }

    if (service.savedPrinterName != null) {
      await service.loadSavedPrinter(
        autoConnect: true,
        timeoutSeconds: _timeout.toInt(),
      );
      if (service.isConnected) {
        _showSnackBar('تم الاتصال بـ ${service.connectedPrinterName ?? "الطابعة"}', Colors.green);
      } else {
        _showSnackBar('تعذر الاتصال تلقائياً، جرّب البحث عن الطابعة', Colors.red);
      }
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

    final results = await PrinterService.instance.scanPrinters(timeoutSeconds: 5);
    if (!mounted) return;

    setState(() {
      _isSearching = false;
      _discoveredPrinters = results;
    });

    if (results.isEmpty) {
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
    final report =
        await service.runPrintDiagnostics(density: _density.toInt());
    if (!mounted) return;
    setState(() => _isTestingPrint = false);

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('نتيجة التجارب'),
        content: SingleChildScrollView(child: SelectableText(report)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('تم'),
          ),
        ],
      ),
    );
  }

  Future<void> _forgetPrinter() async {
    await PrinterService.instance.forgetPrinter();
    if (!mounted) return;
    setState(() => _discoveredPrinters = []);
    _showSnackBar('تم نسيان الطابعة', Colors.red);
  }

  Future<void> _connectToPrinter(ScanResult result) async {
    final name = result.device.platformName.trim().isNotEmpty
        ? result.device.platformName.trim()
        : result.device.remoteId.str;

    final ok = await PrinterService.instance.connect(
      result.device,
      timeoutSeconds: _timeout.toInt(),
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
    setState(() {}); // تحديث عرض معلومات القالب بعد العودة
  }

  Future<void> _resetTemplate() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kSurfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('استعادة القالب الافتراضي',
            style: TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
        content: const Text(
            'سيتم حذف كل تعديلات القالب والعودة للتصميم الأصلي. هل تريد المتابعة؟',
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
    await TemplateService.instance.load();
    await TemplateService.instance.resetToDefaults();
    if (!mounted) return;
    setState(() {});
    _showSnackBar('تمت استعادة القالب الافتراضي', Colors.green);
  }

  BoxDecoration _neumorphicDecoration({Color? color, double radius = 16}) {
    return BoxDecoration(
      color: color ?? kSurfaceColor,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white.withValues(alpha: 0.05), width: 1),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.5),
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

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isDestructive ? Colors.red.withValues(alpha: 0.15) : kScaffoldBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDestructive
                  ? Colors.red.withValues(alpha: 0.35)
                  : Colors.white.withValues(alpha: 0.05),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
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
        child: Container(
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: isActive ? kPrimary.withValues(alpha: 0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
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

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ListenableBuilder(
        listenable: PrinterService.instance,
        builder: (context, _) {
          final service = PrinterService.instance;
          final isConnected = service.isConnected;
          final printerLabel = service.connectedPrinterName ?? service.savedPrinterName ?? 'الطابعة';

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
                style: TextStyle(color: kTextPrimary, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ============ قسم الاتصال ============
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: _neumorphicDecoration(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('حالة الاتصال', style: TextStyle(color: kTextSecondary, fontSize: 13)),
                          const SizedBox(height: 12),

                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: service.isBusy ? null : _toggleConnection,
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                                decoration: BoxDecoration(
                                  color: isConnected
                                      ? Colors.green.withValues(alpha: 0.15)
                                      : Colors.red.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isConnected
                                        ? Colors.green.withValues(alpha: 0.4)
                                        : Colors.red.withValues(alpha: 0.4),
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (service.isBusy)
                                      const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: kPrimary),
                                      )
                                    else
                                      Icon(
                                        isConnected ? Icons.print : Icons.print_disabled,
                                        color: isConnected ? Colors.green : Colors.red,
                                        size: 24,
                                      ),
                                    const SizedBox(width: 12),
                                    Flexible(
                                      child: Text(
                                        isConnected
                                            ? 'متصل بـ $printerLabel'
                                            : (service.savedPrinterName != null
                                                ? 'اتصال بـ $printerLabel'
                                                : 'اتصال بالطابعة'),
                                        style: TextStyle(
                                          color: isConnected ? Colors.green : Colors.red,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          Row(
                            children: [
                              Expanded(
                                child: _buildActionButton(
                                  icon: Icons.search,
                                  label: 'بحث',
                                  color: kPrimary,
                                  onTap: _startSearch,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildActionButton(
                                  icon: Icons.print,
                                  label: _isTestingPrint ? 'جاري...' : 'اختبار',
                                  color: kPrimary,
                                  onTap: _testPrint,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildActionButton(
                                  icon: Icons.delete_sweep,
                                  label: 'نسيان',
                                  color: Colors.red,
                                  isDestructive: true,
                                  onTap: _forgetPrinter,
                                ),
                              ),
                            ],
                          ),

                          if (_isSearching) ...[
                            const SizedBox(height: 16),
                            const Center(child: CircularProgressIndicator(color: kPrimary)),
                          ] else if (_discoveredPrinters.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            const Divider(color: Colors.white12, height: 1, thickness: 0.5),
                            const SizedBox(height: 12),
                            ..._discoveredPrinters.map((result) {
                              final name = result.device.platformName.trim().isNotEmpty
                                  ? result.device.platformName.trim()
                                  : result.device.remoteId.str;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: kScaffoldBg,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.white12),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          name,
                                          style: const TextStyle(color: kTextPrimary, fontSize: 14),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () => _connectToPrinter(result),
                                        child: const Text(
                                          'اتصال',
                                          style: TextStyle(color: kPrimary, fontWeight: FontWeight.bold),
                                        ),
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

                    // ============ قسم إعدادات الطباعة ============
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: _neumorphicDecoration(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'إعدادات الطباعة',
                            style: TextStyle(color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('كثافة الطباعة', style: TextStyle(color: kTextSecondary, fontSize: 14)),
                              Text(
                                '${_density.toInt()}',
                                style: const TextStyle(color: kPrimary, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          Slider(
                            value: _density,
                            min: 1,
                            max: 15,
                            divisions: 14,
                            activeColor: kPrimary,
                            inactiveColor: kScaffoldBg,
                            onChanged: (v) => setState(() => _density = v),
                            onChangeEnd: (_) => _saveSettings(),
                          ),

                          const Divider(color: Colors.white12, height: 16, thickness: 0.5),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('مهلة الاتصال (ثانية)', style: TextStyle(color: kTextSecondary, fontSize: 14)),
                              Text(
                                '${_timeout.toInt()}s',
                                style: const TextStyle(color: kPrimary, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          Slider(
                            value: _timeout,
                            min: 2,
                            max: 15,
                            divisions: 13,
                            activeColor: kPrimary,
                            inactiveColor: kScaffoldBg,
                            onChanged: (v) => setState(() => _timeout = v),
                            onChangeEnd: (_) => _saveSettings(),
                          ),

                          const Divider(color: Colors.white12, height: 16, thickness: 0.5),

                          const Text('طريقة الطباعة', style: TextStyle(color: kTextSecondary, fontSize: 14)),
                          const SizedBox(height: 12),
                          Container(
                            height: 45,
                            decoration: BoxDecoration(
                              color: kScaffoldBg,
                              borderRadius: BorderRadius.circular(12),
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

                    // ============ قسم قالب الملصق (جديد) ============
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: _neumorphicDecoration(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Icon(Icons.receipt_long, color: kPrimary, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'قالب الملصق',
                                style: TextStyle(
                                    color: kTextPrimary, fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'خصّص شكل الملصق: موقع العناصر، أحجامها، الشفافية، والسمك.',
                            style: TextStyle(color: kTextSecondary, fontSize: 12),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'المقاس الثابت: 50×30 مم · 384×240 بكسل',
                            style: TextStyle(
                                color: kTextSecondary.withValues(alpha: 0.7), fontSize: 11),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _buildActionButton(
                                  icon: Icons.edit,
                                  label: 'تحرير القالب',
                                  color: kPrimary,
                                  onTap: _openTemplateEditor,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildActionButton(
                                  icon: Icons.restore,
                                  label: 'استعادة الافتراضي',
                                  color: Colors.orange,
                                  onTap: _resetTemplate,
                                ),
                              ),
                            ],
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
