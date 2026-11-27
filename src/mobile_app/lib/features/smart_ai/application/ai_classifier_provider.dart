import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bills/application/bill_providers.dart';
import '../category/keyword_category_classifier.dart';
import '../domain/suggestions.dart';

Future<KeywordCategoryClassifier> loadAiCategoryClassifier(
        {AssetBundle? bundle}) async =>
    KeywordCategoryClassifier.fromJson(
        await (bundle ?? rootBundle).loadString(categoryKeywordsAsset));

final aiCategoryClassifierProvider = Provider<CategoryClassifier>(
  (ref) => throw StateError('Load and inject the category keyword asset first'),
);

List<Override> aiCategoryOverrides(CategoryClassifier classifier) => [
      aiCategoryClassifierProvider.overrideWithValue(classifier),
      categoryClassifierProvider
          .overrideWith((ref) => ref.watch(aiCategoryClassifierProvider)),
    ];
