# ledger

An in-memory ledger that tracks balances in cents and exports them as CSV.

```dart
final ledger = Ledger()
  ..post(Entry(id: 'e1', amountCents: 1250, postedAt: DateTime.now()));
print(ledger.balance); // 1250
print(const CsvExporter().export(ledger.entries));
```
