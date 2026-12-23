# السجل الحي
> آخر تحديث: 2026-12-23

## الحالة الحالية
- نشط: THEME-MODE, SCANNER-UNIFIED, SCANNER-ORDERS, SCANNER-SEARCH, SORTING-CAMERA, QR-VIEWER, STATUS-LABELS, LIST-ANIMATION, PRICE-LIMIT, SOUND-VIBRATION
- معطّل: لا شيء

## المهمة الحالية
- لا توجد مهمة مفتوحة. تم إغلاق تعديلات SOUND-VIBRATION بالكود، وبانتظار بناء APK واختبارها فعلياً على الموبايل مع باقي النقاط المؤجلة.

## ما أُنجز في آخر جلسة

### SOUND-VIBRATION (نقطة 8)
- الملفات المعدلة: `lib/services/sound_service.dart`، `lib/screens/sounds_vibration_screen.dart`، `lib/screens/home_screen.dart`، `lib/widgets/shared_widgets.dart`، وإضافة `assets/audio/tap.mp3` (1536 بايت) وحذف `transition.mp3`
- نتيجة الفحص: `volumeLevel` و `vibrationLevel` و `scanSound`/`scanVibration`/`errorVibration` كانت مربوطة أصلاً، والمشاكل الفعلية كانت غياب المعاينة الفورية، تجاهل `vibrateLight()` للشدة، الحد الأدنى `1%`، وتعطّل `buttonSound`/`playTap()`
- السلايدرات: ضبط الحد من `0.1` إلى `1.0` (`10%–100%`) بخطوات `10%` (`divisions: 9`) لأن `1%` غير محسوس/غير مسموع مع وجود سويتش إيقاف منفصل، مع إضافة معاينة `onChangeEnd` (`playScan()` للصوت و `vibrateMedium()` للاهتزاز)
- الاهتزاز: ربط `vibrateLight()` بـ `_strength` وتأمين `amplitude` داخل `.clamp(1, 255)`
- صوت الضغط (`buttonSound` / `playTap`): تفعيل `playTap()` على `audio/tap.mp3` مستقلاً عن `_enabled` (يفحص `buttonSound` مباشرة حتى لا يكتمه إطفاء صوت المسح). استخدمت 3 مشغّلات بالتناوب (`_tapPlayers`) مع `PlayerMode.lowLatency` لأندرويد وحماية زمنية `45ms` لتفادي التعلّق عند الضغط السريع المتكرر (ظهر التعليق بالمتصفح قبل هذا الإصلاح)
- نقاط استدعاء `playTap()`: معاينة تشغيل سويتش `buttonSound` بـ `sounds_vibration_screen.dart`، أزرار الرئيسية الـ 6 عبر الدالة المشتركة بـ `home_screen.dart`، وفي `shared_widgets.dart` (زر الأيقونة المشترك، زري الإلغاء والتأكيد، وعناصر القوائم المشتركة)
- تنظيف: حذف `_transitionPlayer` و `playTransition()` من `sound_service.dart` بعد حذف `transition.mp3` (لا توجد استدعاءات أخرى في `lib/`)
- الفحص والحالة: `flutter analyze` نظيف (أخطاء 0، تحذيرات 0) على تعديلات السلايدرات و `home_screen` و `shared_widgets`؛ آخر خطوتين (تجميع المشغّلات وحذف `playTransition`) أكد المستخدم نجاحهما بـ «تم» دون لصق مخرجات `analyze`. الحالة: مكتمل بالكود / غير مختبَر على APK والموبايل بعد (الصوت جُرّب على المتصفح فقط)

## ما واقف/مؤجل
- اختبار على الموبايل (APK): `SOUND-VIBRATION`، `LIST-ANIMATION` (خطوة 5)، نافذة تعديل السعر بآخر الطلبات، `PRICE-LIMIT`، طلب هدية
- تحذير analyze واحد: `quick_sale_screen.dart:387` (`unnecessary_null_comparison`) خارج الأسطر المعدلة، لم يُفحص
- `THEME-MODE`: ربط الشاشات بالثيم مؤجل لجرد المستخدم، الوضع الفاتح ينحفظ بلا تغيير بصري
- نقطة 4: تنبيه بطاقة العميل قابل للضغط (ينقل من الجديدة للجاهزة) لم تبدأ
- نقاط 0–7: غير مختبرة على الهاتف (تعديل `AndroidManifest` للواتساب يحتاج APK جديد)
- `_torchOn` و `_toggleTorch` بـ `scanner_screen.dart`: تنظيف مؤجل
- `scanWindow` لم يُجرَّب، وزر الفلاش بـ `sorting_camera_screen.dart` لم يُفحص
- شكل الأزرار السفلية: قرار المستخدم معلّق
- تحديث `README.md` و `Change Log` للجلسة السابقة وهذه الجلسة (لم يُكتبا بعد)

## ما القادم
1. بناء APK واختبار `SOUND-VIBRATION` (الصوت، الاهتزاز بمختلف الدرجات، الضغط السريع المتكرر على `tap.mp3`) مع `LIST-ANIMATION` و `PRICE-LIMIT` ونقاط 0–7
2. نقطة 4 (تنبيه بطاقة العميل القابل للضغط)
3. تحديث `README.md` و `Change Log`

## سياق حرج
- تحذير: ألوان الراديو/Switch بشاشة المظهر مثبتة يدوياً لحد ربط الشاشات
- تحذير: 3 أماكن تستدعي `CustomerOperationsScreen`، اثنان يمرران `batchKey` والثالث بدون
- نسخ احتياطية بمجلد HOME: `animated_list_item.dart.bak`، `recent_operations_screen.dart.bak_price`، `quick_sale.bak_limit`، `recent_operations.bak_limit`، `customer_operations.bak_limit`، `sound_service.dart.bak_snd`، `sounds_vibration_screen.dart.bak_snd`، `sound_service.dart.bak_tap`، `sounds_vibration_screen.dart.bak_tap`، `sound_service.dart.bak_dbg`، `sound_service.dart.bak_tap2`، `sounds_vibration_screen.dart.bak_tap2`، `sound_service.dart.bak_pool`، `home_screen.dart.bak_tap`، `shared_widgets.dart.bak_tap`، `sound_service.dart.bak_tr`
