const String _buildName = String.fromEnvironment('STORE_NAME');

/// يتحدد وقت بناء التطبيق لكل مشتري.
const String kStoreName = _buildName == '' ? 'متجر علي' : _buildName;

String englishDigits(String s) => String.fromCharCodes(s.runes.map((c) {
      if (c >= 0x660 && c <= 0x669) return c - 0x660 + 48;
      if (c >= 0x6F0 && c <= 0x6F9) return c - 0x6F0 + 48;
      return c;
    }));

String _money(int amount) => amount
    .toString()
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

/// 0 بدون قائمة، 1 رقم وسعر، 2 سعر فقط.
String opsText(int format, List<String> serials, List<int> amounts) {
  if (format == 0 || amounts.isEmpty) return '';
  final lines = [
    for (var i = 0; i < amounts.length; i++)
      format == 1
          ? '${serials[i]} — ${_money(amounts[i])} د.ع'
          : '${_money(amounts[i])} د.ع'
  ];
  return '\n\n${format == 1 ? 'الطلبات' : 'المبالغ'}:\n${lines.join('\n')}';
}
