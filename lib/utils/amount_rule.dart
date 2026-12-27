/// أصغر فئة 250، فالمبلغ لازم يكون من مضاعفاتها. الرسائل هنا لكل الشاشات.
String? amountError(int amount) {
  if (amount < 250) return 'المبلغ غير مقبول، أقل فئة هي 250 د.ع.';
  if (amount % 250 == 0) return null;
  final lower = amount - amount % 250;
  return 'لا توجد فئة تطابق هذا المبلغ، هل تقصد ${_withCommas(lower)} أم ${_withCommas(lower + 250)}؟';
}

String _withCommas(int n) =>
    n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
