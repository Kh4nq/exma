import 'dart:convert';

import '../../../shared/enums.dart';
import '../domain/suggestions.dart';
import '../text/normalize_vietnamese.dart';

const categoryKeywordsAsset = 'assets/config/category_keywords.json';

typedef _Rule = ({
  String phrase,
  int wordCount,
  CategorySuggestion suggestion,
});

class KeywordCategoryClassifier implements CategoryClassifier {
  KeywordCategoryClassifier._(this._rules, this._fallback);

  final List<_Rule> _rules;
  final CategorySuggestion _fallback;

  factory KeywordCategoryClassifier.fromJson(String source) {
    final document = jsonDecode(source);
    if (document is! Map ||
        document['schema_version'] != '1.0.0' ||
        document['categories'] is! List) {
      throw const FormatException('Invalid category keyword schema');
    }
    final validCodes =
        ItemCategory.values.map((item) => item.jsonValue).toSet();
    final seen = <String>{};
    final rules = <_Rule>[];
    CategorySuggestion? fallback;

    for (final category in document['categories'] as List) {
      if (category is! Map ||
          category['code'] is! String ||
          category['display_name'] is! String ||
          category['keywords'] is! List) {
        throw const FormatException('Invalid category keyword entry');
      }
      final code = category['code'] as String;
      final label = (category['display_name'] as String).trim();
      final keywords = category['keywords'] as List;
      final isFallback = code == ItemCategory.uncategorized.jsonValue;
      if (!validCodes.contains(code) ||
          !seen.add(code) ||
          label.isEmpty ||
          isFallback != keywords.isEmpty) {
        throw FormatException('Invalid keyword category $code');
      }
      if (isFallback) {
        fallback = CategorySuggestion(
            categoryCode: code, displayName: label, isFallback: true);
      }
      final seenKeywords = <String>{};
      for (final keyword in keywords) {
        if (keyword is! String) throw const FormatException('Invalid keyword');
        final normalized = normalizeVietnameseText(keyword);
        if (normalized.isEmpty || !seenKeywords.add(normalized)) {
          throw FormatException('Empty or duplicate keyword in $code');
        }
        rules.add((
          phrase: ' $normalized ',
          wordCount: normalized.split(' ').length,
          suggestion: CategorySuggestion(
            categoryCode: code,
            displayName: label,
            matchedKeyword: keyword,
            isFallback: false,
          ),
        ));
      }
    }

    if (fallback == null || seen.length != validCodes.length) {
      throw const FormatException('Missing HD01 category');
    }
    return KeywordCategoryClassifier._(List.unmodifiable(rules), fallback);
  }

  @override
  CategorySuggestion classify(String itemName) {
    final normalized = ' ${normalizeVietnameseText(itemName)} ';
    _Rule? best;
    for (final rule in _rules) {
      if (best != null &&
          (rule.wordCount < best.wordCount ||
              (rule.wordCount == best.wordCount &&
                  rule.phrase.length <= best.phrase.length))) {
        continue;
      }
      if (normalized.contains(rule.phrase)) best = rule;
    }
    return best?.suggestion ?? _fallback;
  }
}
