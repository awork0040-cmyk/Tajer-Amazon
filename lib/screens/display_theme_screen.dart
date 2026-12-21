import 'package:flutter/material.dart';
import '../utils/constants.dart';
import '../services/settings_service.dart';

class DisplayThemeScreen extends StatefulWidget {
  const DisplayThemeScreen({Key? key}) : super(key: key);
  @override
  State<DisplayThemeScreen> createState() => _DisplayThemeScreenState();
}

class _DisplayThemeScreenState extends State<DisplayThemeScreen> {
  final _s = SettingsService.instance;

  @override
  void initState() {
    super.initState();
    _s.addListener(_onChanged);
  }

  @override
  void dispose() {
    _s.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  BoxDecoration _neumorphicDecoration({Color? color, double radius = 16}) {
    return BoxDecoration(
      color: color ?? kSurfaceColor,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white.withOpacity(0.05), width: 1),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 10, offset: const Offset(0, 5))],
    );
  }

  Widget _buildFloatingButton({required IconData icon, required VoidCallback onTap}) {
    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: const Color(0xFF1C2733),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.05), width: 1),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
        ),
      ),
    );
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
          title: const Text('الشاشة والمظهر',
              style: TextStyle(color: kTextPrimary, fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildSection('الوضع', Icons.brightness_6, [
                _buildRadio(ThemeMode.system, 'تلقائي (حسب النظام)'),
                _buildRadio(ThemeMode.light, 'فاتح'),
                _buildRadio(ThemeMode.dark, 'داكن'),
              ]),
              const SizedBox(height: 12),
              _buildSection('الشاشة', Icons.phone_android, [
                Theme(
                  data: Theme.of(context).copyWith(
                    switchTheme: SwitchThemeData(
                      thumbColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.selected)) return kPrimary;
                        return kTextSecondary;
                      }),
                      trackColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.selected)) return kPrimary.withOpacity(0.5);
                        return Colors.transparent;
                      }),
                      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
                        return kTextSecondary;
                      }),
                    ),
                  ),
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('إبقاء الشاشة مضاءة', style: TextStyle(color: kTextPrimary)),
                    value: _s.keepScreenOn,
                    onChanged: (v) => _s.setKeepScreenOn(v),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(String title, IconData icon, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _neumorphicDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: kPrimary, size: 22),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(color: kTextPrimary, fontSize: 15, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  Widget _buildRadio(ThemeMode mode, String label) {
    return Theme(
      data: Theme.of(context).copyWith(
        radioTheme: RadioThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return kPrimary;
            return kTextSecondary;
          }),
        ),
      ),
      child: RadioListTile<ThemeMode>(
        contentPadding: EdgeInsets.zero,
        title: Text(label, style: const TextStyle(color: kTextPrimary)),
        value: mode,
        groupValue: _s.themeMode,
        onChanged: (v) {
          if (v != null) _s.setThemeMode(v);
        },
      ),
    );
  }
}
