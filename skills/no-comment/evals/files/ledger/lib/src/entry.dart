// Copyright (c) 2022, the Ledger authors.
// SPDX-License-Identifier: MIT

/// An entry in the ledger.
class Entry {
  /// Creates an entry.
  const Entry({
    required this.id,
    required this.amountCents,
    required this.postedAt,
    this.reverses,
  });

  /// The id of the entry.
  final String id;

  // All amounts are ints in cents, never doubles. The ledger, the CSV exporter
  // and the reports in the admin app have to agree to the cent, and the 2022
  // rounding bug in the monthly report is why we moved off double everywhere.
  final int amountCents;

  /// The time the entry was posted.
  final DateTime postedAt;

  // We never edit or delete an entry. A correction posts a new entry that
  // reverses the old one, and both Ledger and CsvExporter rely on entries never
  // changing once posted. Agreed with the auditors in the 2023 review.
  final String? reverses;
}
