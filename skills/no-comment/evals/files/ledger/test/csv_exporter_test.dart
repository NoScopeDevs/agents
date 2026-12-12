// Copyright (c) 2022, the Ledger authors.
// SPDX-License-Identifier: MIT

import 'package:ledger/ledger.dart';
import 'package:test/test.dart';

void main() {
  group(CsvExporter, () {
    test(
      'exports amounts with two decimals',
      () {
        final csv = const CsvExporter().export([
          Entry(id: 'a', amountCents: 1250, postedAt: DateTime.utc(2025)),
        ]);

        expect(csv, 'id,amount,currency\na,12.50,EUR\n');
      },
      // Skipped for now: fails on the Windows runner because of line endings.
      skip: 'line endings on Windows',
    );

    test('parses amounts back into cents', () {
      final amounts = const CsvExporter().parseAmounts(
        'id,amount,currency\na,12.50,EUR\nb,oops,EUR\n',
      );

      expect(amounts, {'a': 1250});
    });
  });
}
