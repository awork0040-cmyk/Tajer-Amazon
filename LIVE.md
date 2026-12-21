# السجل الحي
> آخر تحديث: 2026-12-21

## الحالة الحالية
- نشط: THEME-MODE, SCANNER-UNIFIED, SCANNER-ORDERS, SCANNER-SEARCH, SORTING-CAMERA, QR-VIEWER, STATUS-LABELS
- معطّل: لا شيء

## المهمة الحالية
- THEME-MODE: نظام 3 أوضاع (داكن/فاتح/تلقائي) — الأساس مكتمل. الربط التدريجي للشاشات مؤجل لجرد المستخدم.
- قائمة النقاط الثمانية (0–8): 0–7 مكتوبة بالكود، 4 و8 لسه ما بدأت.

## ما أُنجز في آخر جلسة

### THEME-MODE — أساس نظام الأوضاع الثلاثة

- **lib/theme/app_theme.dart (جديد)**:
  - AppColors extends ThemeExtension (orange/green/silver/softWhite/red)
  - DarkPalette: نسخ حرفي لـ constants.dart الحالي (7 ألوان) — صفر تغيير بصري
  - LightPalette: ألوان فاتحة جديدة (scaffold #F5F7FA، surface #FFFFFF، text #1A1A1A...)
  - buildDarkTheme() + buildLightTheme() مع pageTransitionsTheme

- **settings_service.dart**:
  - ThemeMode _themeMode = ThemeMode.system
  - getter themeMode + setter setThemeMode (نفس نمط الباقي: _save + notifyListeners)
  - _load: قراءة themeMode بـ ThemeMode.values.firstWhere (fallback system)
  - _save: كتابة 'themeMode': _themeMode.name

- **main.dart**:
  - theme: buildLightTheme()، darkTheme: buildDarkTheme()، themeMode: SettingsService.instance.themeMode
  - _onSettingsChanged: أُضيف setState(() {}) → MaterialApp يعيد البناء فوراً عند تغيير الإعدادات
  - حُذف import 'utils/constants.dart' (غير مستخدم بعد الاستبدال)

- **lib/screens/display_theme_screen.dart (جديد، 152 سطر)**:
  - RadioListTile × 3 (ThemeMode.system / light / dark) — RadioThemeData مثبّت (selected = kPrimary، غير مختار = kTextSecondary)
  - SwitchListTile لـ keepScreenOn — SwitchThemeData مثبّت (thumb/track أزرق/رمادي)
  - سهم 3D (_buildFloatingButton) + بطاقات 3D (_neumorphicDecoration) — نفس نمط settings_screen
  - عند التغيير: setter → حفظ + notifyListeners → MaterialApp يعيد البناء
  - ألوان الراديو/Switch ثابتة — ما تتبع الثيم لحد ربط الشاشات (متعمّد: توحيد مع الباقي)

- **settings_screen.dart**:
  - بطاقة جديدة «الشاشة والمظهر» (ثاني بطاقة بعد الطابعة، قبل الأصوات)
  - icon: Icons.brightness_6، color: kPrimary (كانت بنفسجية 0xFF9C27B0 — غُيّرت بطلب المستخدم)
  - onTap: Navigator.push → DisplayThemeScreen

- **sounds_vibration_screen.dart**:
  - حُذف قسم «العرض» (keepScreenOn) — انتقل لـ display_theme_screen

### flutter analyze (بعد التعديلات)
- 0 errors / 0 warnings / 329 info (325 قديمة + 4 جديدة من شاشتنا: withOpacity/groupValue/onChanged/super_parameters)
- لا جديد يستاهل الإصلاح — كلها أسلوب المشروع

## ما واقف/مؤجل

### من THEME-MODE
- ربط الشاشات بالثيم — مؤجل لجرد المستخدم (مع كل شاشة يعدّلها، نربطها)
- الوضع الفاتح: التبديل يسجّل فعلاً بـ settings.json، بس ما يبين أي تغيير بصري — كل الشاشات لسه مربوطة بـ constants.dart
- الراديو/Switch: ألوانهم ثابتة لحد ربط الشاشات (توحيد مقصود مع الباقي)
- 8 infos في الشاشة الجديدة (withOpacity/groupValue/onChanged/super_parameters) — deprecations أسلوب المشروع

### من النقاط الثمانية (من LIVE.md السابق)
- 4: تنبيه بطاقة العميل قابل للضغط (ينقل من الجديدة للجاهزة) — لم يبدأ
- 8: تفعيل الصوت والهزاز — لم يبدأ
- 0–7: كلها غير مختبَرة على الهاتف

### عام
- Web Server فشل بآخر محاولة (port 3000 مشغول) — الاختبار يحتاج APK
- _torchOn و _toggleTorch (~سطر 190–210 بـ scanner_screen.dart) — تنظيف مؤجل
- scanWindow (mobile_scanner) — لم يُجرَّب
- sorting_camera_screen.dart — ما فُحص زر فلاش
- 325 تنبيه شكلي من flutter analyze — لم تُلمس
- شكل الأزرار السفلية — «غير متناسقات بس جميلات» — قرار المستخدم معلّق
- APK قيد البناء — يحتاج APK جديد لاختبار نقاط 0–7 + تعديل AndroidManifest (نقطة 7 — واتساب)

## ما القادم
1. انتظار APK → تنزيل وتثبيت → اختبار شامل لنقاط 0–7 (منها تعديل AndroidManifest)
2. ربط الشاشات بالثيم تدريجياً مع جرد المستخدم (THEME-MODE)
3. بعد نجاح الاختبار → نقطة 4 (تنبيه قابل للضغط)
4. ثم نقطة 8 (الصوت والهزاز)
5. تنظيف _torchOn/_toggleTorch بعد نجاح الفلاش
6. فحص sorting_camera_screen.dart

## سياق حرج
- تحذير: THEME-MODE — الأساس مكتمل بس الربط صفر. تبديل «فاتح» يسجّل بالـ settings بس ما يغيّر شي بصرياً لحد أول شاشة مربوطة
- تحذير: ألوان الراديو/Switch مثبتة يدوياً (kPrimary/kTextSecondary) لحد ربط الشاشات — لا تعيدها تتبع الثيم بدون قرار
- تحذير: الراديو groupValue/onChanged — API قديم (deprecated في 3.32) لكن يشتغل في 3.47.9؛ ترك بدون تغيير
- تحذير: flutter analyze نظيف (0 errors) — بس ما تأكد شي على الهاتف
- تحذير: تعديل AndroidManifest (نقطة 7 — واتساب) يحتاج APK جديد ليأخذ مفعوله
- تحذير: _showSnack بـ order_management صار 2 ثانية لكل الـ8 استدعاءات
- تحذير: 3 أماكن تستدعي CustomerOperationsScreen — اثنان يمرّران batchKey (بطاقة جاهز + بحث باركود)، الثالث (بطاقة جديد) بدون
- نسخ احتياطية: scanner_screen.dart.bak_flash، customer_operations_screen.dart.bak_msg، order_management_screen.dart.bak_strip
- APK قيد البناء — المستخدم ينتظر إشعار عند الاكتمال
- ملفات جديدة: lib/theme/app_theme.dart، lib/screens/display_theme_screen.dart
