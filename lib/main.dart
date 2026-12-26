import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'theme/app_theme.dart';
import 'services/data_service.dart';
import 'services/settings_service.dart';
import 'services/sound_service.dart';
import 'screens/home_screen.dart';
import 'database/database_gate.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  DataService.instance.initialize();
  SettingsService.instance.initialize();
  runApp(const TajerAmazonApp());
}

class TajerAmazonApp extends StatefulWidget {
  const TajerAmazonApp({Key? key}) : super(key: key);

  @override
  State<TajerAmazonApp> createState() => _TajerAmazonAppState();
}

class _TajerAmazonAppState extends State<TajerAmazonApp> {
  int? _downPointer;
  Offset? _downPos;
  DateTime? _downTime;
  @override
  void initState() {
    super.initState();
    SettingsService.instance.addListener(_onSettingsChanged);
    // تطبيق الإعداد الأولي بعد أول frame (بعد تحميل القيم من الملف)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyWakelock();
    });
  }

  @override
  void dispose() {
    SettingsService.instance.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    _applyWakelock();
    if (mounted) setState(() {});
  }

  Future<void> _applyWakelock() async {
    try {
      final keepOn = SettingsService.instance.keepScreenOn;
      if (keepOn) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {
      // تجاهل الأخطاء (مثلاً على منصات لا تدعم Wakelock)
    }
  }

  void _handlePointerDown(PointerDownEvent e) {
    _downPointer = e.pointer;
    _downPos = e.position;
    _downTime = DateTime.now();
  }

  void _handlePointerCancel(PointerCancelEvent e) {
    if (e.pointer == _downPointer) {
      _downPointer = null;
      _downPos = null;
      _downTime = null;
    }
  }

  void _handlePointerUp(PointerUpEvent e) {
    if (e.pointer != _downPointer || _downPos == null || _downTime == null) {
      return;
    }
    final downPos = _downPos!;
    final downTime = _downTime!;
    _downPointer = null;
    _downPos = null;
    _downTime = null;

    if (!SettingsService.instance.buttonSound) return;
    if ((e.position - downPos).distance > 18) return;
    if (DateTime.now().difference(downTime).inMilliseconds > 500) return;

    final result = HitTestResult();
    GestureBinding.instance.hitTestInView(result, e.position, e.viewId);
    for (final entry in result.path) {
      final t = entry.target;
      if (t is RenderSemanticsAnnotations) {
        final p = t.properties;
        final interactive = p.onTap != null ||
            p.button == true ||
            p.toggled != null ||
            p.checked != null;
        if (interactive && p.enabled != false) {
          SoundService.instance.playTap();
          return;
        }
      } else if (t is RenderSemanticsGestureHandler && t.onTap != null) {
        SoundService.instance.playTap();
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'تاجر أمازون',
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: SettingsService.instance.themeMode,
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: _handlePointerDown,
            onPointerUp: _handlePointerUp,
            onPointerCancel: _handlePointerCancel,
            child: DatabaseGate(child: child!),
          ),
        );
      },
      home: const HomeScreen(),
    );
  }
}
// 
// تجربة النسخ من تيرموكس الى ايكود بستخدام الملف المشترك
