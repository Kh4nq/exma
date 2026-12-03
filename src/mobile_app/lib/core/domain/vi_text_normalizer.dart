/// Vietnamese text normalization & trigram similarity matching HD07 §1.
const double fuzzyMatchThreshold = 0.30;

const _viCharMap = <String, String>{
  'à': 'a', 'á': 'a', 'ả': 'a', 'ã': 'a', 'ạ': 'a',
  'ă': 'a', 'ằ': 'a', 'ắ': 'a', 'ẳ': 'a', 'ẵ': 'a', 'ặ': 'a',
  'â': 'a', 'ầ': 'a', 'ấ': 'a', 'ẩ': 'a', 'ẫ': 'a', 'ậ': 'a',
  'đ': 'd',
  'è': 'e', 'é': 'e', 'ẻ': 'e', 'ẽ': 'e', 'ẹ': 'e',
  'ê': 'e', 'ề': 'e', 'ế': 'e', 'ể': 'e', 'ễ': 'e', 'ệ': 'e',
  'ì': 'i', 'í': 'i', 'ỉ': 'i', 'ĩ': 'i', 'ị': 'i',
  'ò': 'o', 'ó': 'o', 'ỏ': 'o', 'õ': 'o', 'ọ': 'o',
  'ô': 'o', 'ồ': 'o', 'ố': 'o', 'ổ': 'o', 'ỗ': 'o', 'ộ': 'o',
  'ơ': 'o', 'ờ': 'o', 'ớ': 'o', 'ở': 'o', 'ỡ': 'o', 'ợ': 'o',
  'ù': 'u', 'ú': 'u', 'ủ': 'u', 'ũ': 'u', 'ụ': 'u',
  'ư': 'u', 'ừ': 'u', 'ứ': 'u', 'ử': 'u', 'ữ': 'u', 'ự': 'u',
  'ỳ': 'y', 'ý': 'y', 'ỷ': 'y', 'ỹ': 'y', 'ỵ': 'y',
};

/// Normalizes Vietnamese text (HD07 §1.1):
/// 1. Lowercase
/// 2. Map 'đ' -> 'd' and precomposed Vietnamese vowels -> ASCII
/// 3. Strip combining diacritical marks (\u0300–\u036F)
/// 4. Replace any non-`[a-z0-9]` sequence with a single space `' '`
/// 5. Collapse spaces and trim both ends
String normalizeVietnameseText(String raw) {
  final buf = StringBuffer();
  for (final rune in raw.toLowerCase().runes) {
    if (rune >= 0x0300 && rune <= 0x036f) continue;
    final ch = String.fromCharCode(rune);
    buf.write(_viCharMap[ch] ?? ch);
  }
  return buf
      .toString()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim();
}

/// Computes Jaccard 3-gram similarity (rounded to 4 decimals) on normalized text.
double trigramSimilarity(String a, String b) {
  final s1 = normalizeVietnameseText(a);
  final s2 = normalizeVietnameseText(b);
  if (s1.isEmpty || s2.isEmpty) return 0.0;
  if (s1 == s2) return 1.0;
  final g1 = _trigrams(s1);
  final g2 = _trigrams(s2);
  final intersection = g1.intersection(g2).length;
  final union = g1.union(g2).length;
  if (union == 0) return 0.0;
  return double.parse((intersection / union).toStringAsFixed(4));
}

Set<String> _trigrams(String text) {
  final padded = '  $text ';
  return {
    for (var i = 0; i <= padded.length - 3; i++) padded.substring(i, i + 3),
  };
}
