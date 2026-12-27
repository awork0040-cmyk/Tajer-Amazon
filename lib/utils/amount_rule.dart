/// أصغر عملة 250، فالمبلغ لازم يكون من مضاعفاتها.
String? amountError(int amount) => amount >= 250 && amount % 250 == 0
    ? null
    : 'المبلغ لازم يكون 250 أو من مضاعفاتها';
