import 'dart:io';

import 'package:exma_mobile/features/smart_ai/category/keyword_category_classifier.dart';
import 'package:exma_mobile/features/smart_ai/receipt/vietnamese_receipt_parser.dart';
import 'package:exma_mobile/features/smart_ai/text/normalize_vietnamese.dart';
import 'package:flutter_test/flutter_test.dart';

import 'vietnamese_receipt_parser_test.dart' show rawText;

void main() {
  final source = File(categoryKeywordsAsset).readAsStringSync();
  final classifier = KeywordCategoryClassifier.fromJson(source);

  test('HD07 handles case, punctuation, đ and decomposed Vietnamese', () {
    expect(normalizeVietnameseText('  ĐIỆN — Ca\u0300-PHÊ HẠT!  '),
        'dien ca phe hat');
    for (final text in ['CÀ PHÊ HẠT', 'ca phe hat', 'Ca\u0300-phê hạt']) {
      final suggestion = classifier.classify(text);
      expect(suggestion.categoryCode, 'GROCERIES');
      expect(suggestion.matchedKeyword, 'cà phê hạt');
    }
  });

  test('whole phrases win and ties follow the dictionary order', () {
    expect(classifier.classify('nước rửa chén').categoryCode, 'UTILITIES');
    expect(classifier.classify('taxi giày').categoryCode, 'TRANSPORT');
    expect(classifier.classify('giày taxi').categoryCode, 'TRANSPORT');
    expect(classifier.classify('tàu du lịch').categoryCode, 'TRAVEL');
    expect(classifier.classify('người').isFallback, isTrue);
    expect(classifier.classify('extra tràm').categoryCode, 'UNCATEGORIZED');
  });

  test('checks the dictionary against HD01', () {
    expect(
        () => KeywordCategoryClassifier.fromJson('{}'), throwsFormatException);
    expect(
        () => KeywordCategoryClassifier.fromJson(
            source.replaceFirst('TRAVEL', 'OTHER')),
        throwsFormatException);
  });

  test('real parser classifies the recognized item name only', () {
    final parsed = VietnameseReceiptParser(classifier: classifier)
        .parse(rawText('Nước rửa chén chai 1 x 45000\nPhở 1 x 40000'));
    expect(parsed.items.map((item) => item.suggestedCategoryCode),
        ['UTILITIES', 'FOOD_DRINK']);
  });
}
