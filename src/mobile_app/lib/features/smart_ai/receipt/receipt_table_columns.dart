part of 'vietnamese_receipt_parser.dart';

typedef _NumericTrack = ({double center, double right});

/// Infer one role assignment for the table. Explicit multiplication syntax
/// takes precedence. For a sparse row use the established column positions.
void _assignTableColumns(
    List<_SpatialRow> rows, List<_ColumnLabel> headers, ReceiptLayout layout) {
  final height = layout.glyphHeight;
  final labeled = headers
      .where((label) => _numericRoles.contains(label.role))
      .toList()
    ..sort((a, b) => a.x.compareTo(b.x));
  final adjustment =
      headers.where((label) => label.role == _Role.adjustment).firstOrNull;
  if (adjustment != null) {
    for (final row in rows.where((r) => r.numbers.length > labeled.length)) {
      final cells = row.numbers
          .where((cell) =>
              cell.role == null &&
              (cell.center - adjustment.x).abs() <= height &&
              labeled.every((label) =>
                  (cell.center - adjustment.x).abs() <
                  (cell.center - label.x).abs()))
          .toList();
      if (cells.length == 1) row.numbers.remove(cells.single);
    }
  }
  final plain = rows
      .where((row) =>
          row.numbers.isNotEmpty &&
          row.numbers.length <= _numericRoles.length &&
          row.numbers.every((number) => number.role == null))
      .toList();
  if (plain.isEmpty || labeled.isEmpty) return;
  final named = plain.where((row) => row.name.isNotEmpty).toList();
  final sample = named.isEmpty ? plain : named;
  final count = sample.map((row) => row.numbers.length).reduce(math.max);
  final complete = sample.where((row) => row.numbers.length == count).toList();
  final tracks = [
    for (var i = 0; i < count; i++)
      (
        center: medianLayoutValue(
            complete.map((row) => row.numbers[i].center).toList()),
        right:
            medianLayoutValue(complete.map((row) => row.numbers[i].x).toList()),
      ),
  ];
  double offset(_NumberCell cell, _NumericTrack track) => math.min(
      (cell.center - track.center).abs(), (cell.x - track.right).abs());
  final tolerance = math.max(height * 1.7, layout.width * .022);
  final coherent = complete
      .where((row) => row.numbers.indexed
          .every((entry) => offset(entry.$2, tracks[entry.$1]) <= tolerance))
      .toList();
  if (coherent.isEmpty ||
      coherent.length * 2 < complete.length ||
      tracks.indexed.skip(1).any((entry) =>
          entry.$2.center - tracks[entry.$1 - 1].center < height * .55)) {
    _assignAnchoredCells(plain, labeled, height);
    return;
  }

  final anchors =
      tracks.map((track) => _headingAt(track, labeled, height)).toList();

  final hypotheses = <(List<_Role>, double)>[];
  for (final roles in _roleOrders(count)) {
    var position = 0.0;
    for (final (i, role) in roles.indexed) {
      final heading = labeled.where((label) => label.role == role).firstOrNull;
      if (heading == null) continue;
      final track = tracks[i];
      final gap = math.min(
          (heading.x - track.center).abs(), (heading.x - track.right).abs());
      position += math.max(0, 2.0 - gap / height);
      if (labeled.length == count && labeled[i].role == role) position += 3.0;
    }
    final anchored =
        roles.indexed.where((entry) => anchors[entry.$1] == entry.$2).length;
    final fullOrder = count == 3 &&
        labeled.length == count &&
        roles.indexed.every((entry) => labeled[entry.$1].role == entry.$2);
    var exact = 0, conflict = 0, parsable = 0;
    for (final row in coherent) {
      final values = {
        for (final (i, role) in roles.indexed) role: row.numbers[i].text
      };
      final quantityText = values[_Role.quantity];
      final q = quantityText != null &&
              (!_thousandShape.hasMatch(quantityText) ||
                  anchors[roles.indexOf(_Role.quantity)] == _Role.quantity)
          ? _quantity(quantityText)
          : null;
      final p = _spatialMoney(values[_Role.unitPrice]);
      final t = _spatialMoney(values[_Role.lineTotal]);
      parsable += [q, p, t].where((value) => value != null).length;
      if (q == null || p == null || t == null) continue;
      if (_productMatches(q, p, t)) {
        exact++;
      } else {
        conflict++;
      }
    }
    // Incomplete rows cannot use header order to identify a missing slot.
    // A shifted full table needs independent arithmetic corroboration.
    final arithmeticSupport = exact > conflict &&
        (fullOrder && exact > 0 || count == 3 && anchored >= 2 && exact >= 2);
    if (anchored != count && !arithmeticSupport) continue;
    hypotheses.add((
      roles,
      position + (5 * exact - 5 * conflict + parsable * .4) / coherent.length
    ));
  }
  hypotheses.sort((a, b) => b.$2.compareTo(a.$2));
  if (hypotheses.isEmpty) {
    _assignAnchoredCells(plain, labeled, height);
    return;
  }
  final contenders = hypotheses
      .where((entry) => hypotheses.first.$2 - entry.$2 < 1.15)
      .toList();
  for (final row in plain) {
    final placements = <int, List<_NumberCell>>{};
    for (final entry in row.numbers) {
      final distances = tracks.indexed
          .map((track) => (track.$1, offset(entry, track.$2)))
          .toList()
        ..sort((a, b) => a.$2.compareTo(b.$2));
      final closest = distances.first;
      if (closest.$2 > tolerance ||
          distances.length > 1 && distances[1].$2 - closest.$2 < height * .28) {
        row.issues.add('column_alignment_ambiguous');
        continue;
      }
      (placements[closest.$1] ??= []).add(entry);
    }
    for (final entry in placements.entries) {
      if (entry.value.length != 1) {
        row.issues.add('column_alignment_ambiguous');
        continue;
      }
      final possible = contenders.map((choice) => choice.$1[entry.key]).toSet();
      if (possible.length == 1) {
        final cell = entry.value.single;
        final role = possible.single;
        if (role == _Role.quantity &&
            _thousandShape.hasMatch(cell.text) &&
            _headingAt((center: cell.center, right: cell.x), labeled, height) !=
                role) {
          row.issues.add('quantity_without_column_evidence');
        } else {
          cell.role = role;
        }
      } else {
        row.issues.add('column_role_ambiguous');
      }
    }
  }
}

_Role? _headingAt(
    _NumericTrack track, List<_ColumnLabel> headers, double height) {
  final distances = headers
      .map((label) => (
            label.role,
            math.min(
                (label.x - track.center).abs(), (label.x - track.right).abs())
          ))
      .toList()
    ..sort((a, b) => a.$2.compareTo(b.$2));
  if (distances.isEmpty ||
      distances.first.$2 > height * 1.75 ||
      distances.length > 1 &&
          distances[1].$2 - distances.first.$2 < height * .33) return null;
  return distances.first.$1;
}

void _assignAnchoredCells(
    List<_SpatialRow> rows, List<_ColumnLabel> headers, double height) {
  for (final row in rows) {
    final slots = <_Role, List<_NumberCell>>{};
    for (final cell in row.numbers) {
      final role =
          _headingAt((center: cell.center, right: cell.x), headers, height);
      if (role != null) (slots[role] ??= []).add(cell);
    }
    for (final entry in slots.entries) {
      if (entry.value.length == 1) {
        entry.value.single.role = entry.key;
      } else {
        row.issues.add('column_alignment_ambiguous');
      }
    }
  }
}

final _thousandShape = RegExp(r'^\d{1,3}([., ])\d{3}(?:\1\d{3})*$');

Iterable<List<_Role>> _roleOrders(int count,
    [List<_Role> held = const []]) sync* {
  if (held.length == count) {
    yield held;
    return;
  }
  for (final role in _numericRoles.difference(held.toSet())) {
    yield* _roleOrders(count, [...held, role]);
  }
}
