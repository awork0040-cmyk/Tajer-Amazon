/// أحجام الملصقات المدعومة (الأكبر أولاً).
/// الطابعة: 8 نقاط لكل ملم، وأقصى عرض لرأس الطباعة 384 نقطة (48 ملم).
class StickerSize {
  final String id;
  final int widthMm;
  final int heightMm;

  const StickerSize(this.id, this.widthMm, this.heightMm);

  static const int headDots = 384;

  int get widthPx => (widthMm * 8) > headDots ? headDots : widthMm * 8;
  int get heightPx => heightMm * 8;
  int get offsetX => (headDots - widthPx) ~/ 2;
  bool get isPortrait => heightMm > widthMm;
  String get label => '$widthMm×$heightMm مم';
}

class StickerSizes {
  StickerSizes._();

  static const StickerSize s50x30 = StickerSize('50x30', 50, 30);
  static const StickerSize s40x30 = StickerSize('40x30', 40, 30);

  static const List<StickerSize> all = [s50x30, s40x30];

  /// الحجم الفعّال حالياً: يقرأه الرسم والمعاينة والطباعة.
  static StickerSize active = s50x30;

  static StickerSize byId(String? id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return s50x30;
  }
}
