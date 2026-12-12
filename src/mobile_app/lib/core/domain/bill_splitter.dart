String normalizeBeneficiaryId(String value) {
  final id = value.toLowerCase();
  if (!RegExp(r'^[a-z0-9_-]+$').hasMatch(id))
    throw ArgumentError('ID must be nonempty ASCII');
  return id;
}

Map<String, int> splitAmountVnd({
  required int lineTotalVnd,
  required List<String> beneficiaryIds,
  String splitMode = 'EQUAL',
  Map<String, int>? beneficiaryWeights,
}) {
  if (lineTotalVnd < 0 || beneficiaryIds.isEmpty) {
    throw ArgumentError('Invalid split');
  }
  final ids = beneficiaryIds.map(normalizeBeneficiaryId).toList()
    ..sort((a, b) => a.compareTo(b));
  if (ids.toSet().length != ids.length) {
    throw ArgumentError('Duplicate beneficiary');
  }

  final mode = splitMode.trim().toUpperCase();
  if (mode == 'EQUAL') {
    return Map.unmodifiable({
      for (var i = 0; i < ids.length; i++)
        ids[i]:
            lineTotalVnd ~/ ids.length + (i < lineTotalVnd % ids.length ? 1 : 0),
    });
  }

  if (mode != 'PERCENT' && mode != 'RATIO') {
    throw ArgumentError('Invalid split mode: $splitMode');
  }

  final rawWeights = beneficiaryWeights ?? const <String, int>{};
  final normWeights = <String, int>{};
  for (final entry in rawWeights.entries) {
    final nid = normalizeBeneficiaryId(entry.key);
    if (entry.value <= 0) {
      throw ArgumentError('Split weights must be positive');
    }
    normWeights[nid] = entry.value;
  }
  if (normWeights.length != ids.length ||
      !ids.every(normWeights.containsKey)) {
    throw ArgumentError('Weights must match beneficiary IDs');
  }

  // The final VND shares fit in int64 even when the weighted product does not.
  final totalWeight = ids.fold<BigInt>(
      BigInt.zero, (sum, id) => sum + BigInt.from(normWeights[id]!));
  if (mode == 'PERCENT' && totalWeight != BigInt.from(100)) {
    throw ArgumentError('Percent split weights must sum to 100');
  }

  final shares = <String, int>{};
  final remainders = <String, BigInt>{};
  var allocated = 0;
  for (final id in ids) {
    final num = BigInt.from(lineTotalVnd) * BigInt.from(normWeights[id]!);
    final floorVal = (num ~/ totalWeight).toInt();
    shares[id] = floorVal;
    remainders[id] = num % totalWeight;
    allocated += floorVal;
  }

  final leftover = lineTotalVnd - allocated;
  final ranked = [...ids]..sort((a, b) {
      final cmp = remainders[b]!.compareTo(remainders[a]!);
      return cmp != 0 ? cmp : a.compareTo(b);
    });
  for (var i = 0; i < leftover; i++) {
    final id = ranked[i];
    shares[id] = shares[id]! + 1;
  }

  return Map.unmodifiable({
    for (final id in ids) id: shares[id]!,
  });
}
