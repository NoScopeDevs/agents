// Copyright (c) 2022, the Ledger authors.
// SPDX-License-Identifier: MIT

import 'package:ledger/ledger.dart';
import 'package:test/test.dart';

void main() {
  group(Ledger, () {
    test('balance sums the posted entries', () {
      // Create a ledger
      final ledger = Ledger();
      final now = DateTime.utc(2025, 3, 10);

      ledger
        ..post(Entry(id: 'a', amountCents: 1250, postedAt: now))
        ..post(Entry(id: 'b', amountCents: -250, postedAt: now));

      // Check the balance
      expect(ledger.balance, 1000);
    });

    test('rejects an entry of zero', () {
      final ledger = Ledger();

      expect(
        () => ledger.post(
          Entry(id: 'a', amountCents: 0, postedAt: DateTime.utc(2025)),
        ),
        throwsArgumentError,
      );
    });

    test('keeps only the newest entry per id', () {
      final ledger = Ledger()
        ..post(
          Entry(id: 'a', amountCents: 100, postedAt: DateTime.utc(2025, 1, 1)),
        )
        ..post(
          Entry(id: 'a', amountCents: 200, postedAt: DateTime.utc(2025, 1, 2)),
        );

      expect(ledger.entries.single.amountCents, 200);
    });

    test('refuses to reverse an entry older than the window', () {
      // A fixed clock: canReverse counts whole days, so a real clock makes
      // this test fail when it runs near midnight.
      final now = DateTime.utc(2025, 3, 10, 12);
      final ledger = Ledger(now: () => now);
      final old = Entry(
        id: 'a',
        amountCents: 100,
        postedAt: now.subtract(const Duration(days: 31)),
      );

      expect(() => ledger.reverse(old), throwsStateError);
    });
  });
}
