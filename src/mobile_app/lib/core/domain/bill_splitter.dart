String normalizeBeneficiaryId(String value) {
  final id = value.toLowerCase();
  if (!RegExp(r'^[a-z0-9_-]+$').hasMatch(id))
    throw ArgumentError('ID must be nonempty ASCII');
  return id;
}

Map<String, int> splitAmountVnd({
  required int lineTotalVnd,
  required List<String> beneficiaryIds,
}) {
  if (lineTotalVnd < 0 || beneficiaryIds.isEmpty)
    throw ArgumentError('Invalid split');
  final ids = beneficiaryIds.map(normalizeBeneficiaryId).toList()
    ..sort((a, b) => a.compareTo(b));
  if (ids.toSet().length != ids.length)
    throw ArgumentError('Duplicate beneficiary');
  return Map.unmodifiable({
    for (var i = 0; i < ids.length; i++)
      ids[i]:
          lineTotalVnd ~/ ids.length + (i < lineTotalVnd % ids.length ? 1 : 0),
  });
}
