// Copyright (c) 2022, the Ledger authors.
// SPDX-License-Identifier: MIT

import 'entry.dart';

/// Writes entries as CSV.
class CsvExporter {
  /// Creates an exporter.
  const CsvExporter();

  /// Exports [entries].
  String export(List<Entry> entries) {
    // TODO: support other currencies. Everything is EUR for now.
    final buffer = StringBuffer('id,amount,currency\n');
    for (final entry in entries) {
      // Format cents as euros with two decimals
      final amount = (entry.amountCents / 100).toStringAsFixed(2);
      buffer.writeln('${entry.id},$amount,EUR');
    }
    return buffer.toString();
  }

  /// Reads the amount in cents of every row of [csv], by entry id.
  Map<String, int> parseAmounts(String csv) {
    final amounts = <String, int>{};
    for (final line in csv.split('\n').skip(1)) {
      if (line.isEmpty) continue;
      final cells = line.split(',');
      try {
        amounts[cells[0]] = (double.parse(cells[1]) * 100).round();
      } on FormatException {
        // Bad rows are dropped for now; nobody has complained yet.
      }
    }
    return amounts;
  }
}
