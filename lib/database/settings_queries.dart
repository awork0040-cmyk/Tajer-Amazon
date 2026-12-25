import 'app_database.dart';

/// اسم المتجر مو هنا: يبقى بالكود.
extension SettingsQueries on AppDatabase {
  Future<String?> _setting(String key) async {
    final row = await (select(appSettings)..where((s) => s.name.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> _saveSetting(String key, String value) =>
      into(appSettings).insertOnConflictUpdate(
          AppSettingsCompanion.insert(name: key, value: value));

  Future<String> getWhatsAppTemplate() async =>
      await _setting('whatsappTemplate') ?? 'مرحباً [اسم العميل]...';

  Future<void> setWhatsAppTemplate(String template) =>
      _saveSetting('whatsappTemplate', template);

  Future<int> getLastDeliverySubTab() async =>
      await _setting('lastDeliverySubTab') == '1' ? 1 : 0;

  Future<void> setLastDeliverySubTab(int tab) async {
    if (tab == 0 || tab == 1) {
      await _saveSetting('lastDeliverySubTab', '$tab');
    }
  }
}
