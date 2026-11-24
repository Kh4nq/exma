class CategorySuggestion {
  final String categoryCode, displayName;
  final String? matchedKeyword;
  final bool isFallback;
  const CategorySuggestion(
      {required this.categoryCode,
      required this.displayName,
      this.matchedKeyword,
      required this.isFallback});
}

class BeneficiarySuggestion {
  final List<String> beneficiaryIds;
  final int matchCount;
  final String reasonText;
  const BeneficiarySuggestion(
      {required this.beneficiaryIds,
      required this.matchCount,
      required this.reasonText});
}

abstract class CategoryClassifier {
  CategorySuggestion classify(String itemName);
}

abstract class BeneficiarySuggester {
  Future<BeneficiarySuggestion?> suggest(
      {required String itemName,
      required String scopeNamespace,
      String? groupId,
      required List<String> allowedParticipantIds});
}

/// Conservative stubs: replace these providers with AI4/AI5 implementations.
class StubCategoryClassifier implements CategoryClassifier {
  @override
  CategorySuggestion classify(String itemName) => const CategorySuggestion(
      categoryCode: 'UNCATEGORIZED',
      displayName: 'Chưa phân loại',
      isFallback: true);
}

class StubBeneficiarySuggester implements BeneficiarySuggester {
  @override
  Future<BeneficiarySuggestion?> suggest(
          {required String itemName,
          required String scopeNamespace,
          String? groupId,
          required List<String> allowedParticipantIds}) async =>
      null;
}
