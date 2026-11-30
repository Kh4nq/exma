import '../../../core/domain/vi_text_normalizer.dart' as core_normalizer;

/// HD07 §1.1 normalization shared across Smart AI and Guest/Core search.
String normalizeVietnameseText(String raw) =>
    core_normalizer.normalizeVietnameseText(raw);
