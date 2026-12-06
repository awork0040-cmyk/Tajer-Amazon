import 'printer_profile.dart';
import 'phomemo_m110_profile.dart';

/// السجل المركزي لكل الطابعات المدعومة.
///
/// لإضافة طابعة جديدة:
/// 1. أنشئ ملف بروفايل جديد يرث من PrinterProfile.
/// 2. أضفه إلى _profiles هنا بسطر واحد.
/// 3. لا تلمس PrinterService ولا أي شاشة.
class PrinterRegistry {
  PrinterRegistry._();

  static final List<PrinterProfile> _profiles = [
    const PhomemoM110Profile(),
    // أضف طابعات جديدة هنا لاحقاً:
    // const XprinterXP365BProfile(),
    // const PhomemoM120Profile(),
  ];

  /// كل الطابعات المدعومة.
  static List<PrinterProfile> get allProfiles => List.unmodifiable(_profiles);

  /// الطابعة الافتراضية (تُستخدم عند عدم التعرف على اسم الجهاز).
  static PrinterProfile get defaultProfile => _profiles.first;

  /// تجد البروفايل المطابق لاسم جهاز بلوتوث.
  /// إن لم تُطابق أي طابعة، تُرجع M110 كافتراضي.
  static PrinterProfile findProfileForDevice(String deviceName) {
    for (final profile in _profiles) {
      if (profile.matchesDeviceName(deviceName)) {
        return profile;
      }
    }
    return defaultProfile;
  }

  /// تجد البروفايل بمعرّفه الداخلي (مفيد للنسخ الاحتياطي/الاستعادة مستقبلاً).
  static PrinterProfile? findProfileById(String id) {
    for (final profile in _profiles) {
      if (profile.id == id) return profile;
    }
    return null;
  }
}