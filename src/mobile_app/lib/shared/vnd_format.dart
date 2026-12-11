String formatVnd(int amount) {
  final digits = amount.abs().toString();
  final formatted = digits.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.');
  return '${amount < 0 ? '-' : ''}$formatted đ';
}

/// Parses non-negative VND input entered either as plain digits (`50000`)
/// or with standard thousand separators (`50.000`, `50,000`, `50 000`).
int? parseVndInput(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  if (!RegExp(r'^(?:\d+|\d{1,3}(?:[.,\s]\d{3})+)$').hasMatch(trimmed)) {
    return null;
  }
  final normalized = trimmed.replaceAll(RegExp(r'[.,\s]'), '');
  final parsed = int.tryParse(normalized);
  if (parsed == null || parsed < 0) return null;
  return parsed;
}

/// Normalizes a Vietnamese decimal quantity input (`1,5` -> `1.5`) before
/// passing to [ExactQuantity.parse]. Ambiguous inputs (`1.5,2`) are left raw
/// so [ExactQuantity.parse] still rejects them cleanly.
String normalizeDecimalInput(String raw) {
  final trimmed = raw.trim();
  if (trimmed.contains(',') && !trimmed.contains('.')) {
    return trimmed.replaceAll(',', '.');
  }
  return trimmed;
}
