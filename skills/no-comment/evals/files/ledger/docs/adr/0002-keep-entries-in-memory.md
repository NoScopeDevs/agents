# 0002. Keep entries in memory

Date: 2022-09-02

## Status

Accepted

## Context

The ledger is embedded in apps that already own persistence.

## Decision

- The package keeps entries in memory and never reads or writes storage.

## Consequences

- Callers persist `Ledger.entries` themselves.
