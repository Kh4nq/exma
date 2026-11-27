/// HD07 normalization for precomposed and decomposed Vietnamese text.
String normalizeVietnameseText(String raw) {
  final folded = StringBuffer();
  for (final codeUnit in raw.toLowerCase().codeUnits) {
    if (codeUnit >= 0x0300 && codeUnit <= 0x036f) continue;
    final char = String.fromCharCode(codeUnit);
    folded.write(_vietnameseLetters[char] ?? char);
  }
  return folded.toString().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

final _vietnameseLetters = {
  for (final entry in const {
    'a': 'àáảãạăằắẳẵặâầấẩẫậ',
    'e': 'èéẻẽẹêềếểễệ',
    'i': 'ìíỉĩị',
    'o': 'òóỏõọôồốổỗộơờớởỡợ',
    'u': 'ùúủũụưừứửữự',
    'y': 'ỳýỷỹỵ',
    'd': 'đ',
  }.entries)
    for (final char in entry.value.split('')) char: entry.key,
};
