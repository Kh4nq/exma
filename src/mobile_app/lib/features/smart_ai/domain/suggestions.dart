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
  final double confidence;
  const BeneficiarySuggestion(
      {required this.beneficiaryIds,
      required this.matchCount,
      required this.reasonText,
      this.confidence = 1.0});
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

/// Optional batch extension of [BeneficiarySuggester] implemented by
/// cache-backed suggesters to score all draft items in a single local pass.
abstract class BatchBeneficiarySuggester implements BeneficiarySuggester {
  Future<Map<int, BeneficiarySuggestion>> suggestBatch({
    required List<String> itemNames,
    required String scopeNamespace,
    String? groupId,
    required List<String> allowedParticipantIds,
    List<String?>? categoryCodes,
  });
}

/// Backward-compatible batch API for every [BeneficiarySuggester] consumer.
extension BeneficiarySuggesterBatch on BeneficiarySuggester {
  Future<Map<int, BeneficiarySuggestion>> suggestBatch({
    required List<String> itemNames,
    required String scopeNamespace,
    String? groupId,
    required List<String> allowedParticipantIds,
    List<String?>? categoryCodes,
  }) async {
    if (this is BatchBeneficiarySuggester) {
      return (this as BatchBeneficiarySuggester).suggestBatch(
        itemNames: itemNames,
        scopeNamespace: scopeNamespace,
        groupId: groupId,
        allowedParticipantIds: allowedParticipantIds,
        categoryCodes: categoryCodes,
      );
    }
    final results = <int, BeneficiarySuggestion>{};
    for (var index = 0; index < itemNames.length; index++) {
      final suggestion = await suggest(
        itemName: itemNames[index],
        scopeNamespace: scopeNamespace,
        groupId: groupId,
        allowedParticipantIds: allowedParticipantIds,
      );
      if (suggestion != null) {
        results[index] = suggestion;
      }
    }
    return Map<int, BeneficiarySuggestion>.unmodifiable(results);
  }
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
