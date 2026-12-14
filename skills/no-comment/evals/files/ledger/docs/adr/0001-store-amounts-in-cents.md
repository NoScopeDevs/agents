# 0001. Store amounts in cents

Date: 2022-06-14

## Status

Accepted

## Context

Amounts were stored as `double`, and sums drifted by a cent in long ledgers.

## Decision

- Every amount is an `int` number of cents.

## Consequences

- Formatting to a currency string happens only at the edges, such as the CSV export.
