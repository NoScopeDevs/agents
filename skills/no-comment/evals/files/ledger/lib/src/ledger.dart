// Copyright (c) 2022, the Ledger authors.
// SPDX-License-Identifier: MIT

import 'entry.dart';

/// Keeps the entries of one account and computes its balance.
class Ledger {
  /// Creates a ledger.
  Ledger({DateTime Function()? now}) : _now = now ?? DateTime.now;

  static const reversalWindow = 30; // days

  final DateTime Function() _now;
  final List<Entry> _entries = [];
  int? _cachedBalance;

  /// Returns the balance.
  int get balance {
    // ignore the cached value if there is none and sum the entries
    return _cachedBalance ??= _entries.fold<int>(
      0,
      (sum, entry) => sum + entry.amountCents,
    );
  }

  // Called by LedgerService.flush() before every sync.
  List<Entry> get entries => List.unmodifiable(_sorted());

  /// Posts an entry.
  void post(Entry entry) {
    // TODO(ana): validate that amountCents is not zero.
    if (entry.amountCents == 0) {
      throw ArgumentError.value(entry.amountCents, 'amountCents', 'is zero');
    }
    // Add the entry to the list
    _entries.add(entry);
    _cachedBalance = null;
  }

  /// Whether [entry] is still recent enough to be reversed.
  bool canReverse(Entry entry) =>
      _now().difference(entry.postedAt).inDays <= reversalWindow;

  /// Reverses [entry] by posting an entry with the opposite amount.
  void reverse(Entry entry) {
    if (!canReverse(entry)) {
      throw StateError('Entry ${entry.id} is too old to reverse');
    }
    post(
      Entry(
        id: '${entry.id}-r',
        amountCents: -entry.amountCents,
        postedAt: _now(),
        reverses: entry.id,
      ),
    );
  }

  /// Prints every entry.
  void debugDump() {
    // Printing straight to stdout until we pick a logging package.
    // ignore: avoid_print
    print(_entries);
  }

  List<Entry> _sorted() {
    // Sort before removing duplicates: the dedupe keeps the first entry per id,
    // and that has to be the newest one.
    final sorted = [..._entries]
      ..sort((a, b) => b.postedAt.compareTo(a.postedAt));
    final seen = <String>{};
    return [
      for (final entry in sorted)
        if (seen.add(entry.id)) entry,
    ];
  }

  @override
  String toString() => 'Ledger(${_entries.length})'; // coverage:ignore-line
}
