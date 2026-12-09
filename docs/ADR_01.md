# ADR-00 Use the receiver as the primary entity for history features

**Status:** Accepted
**Date:** 2026-12-09

## Context

Fraud features in this project need an entity with transaction history, such
as "transfers received in the previous 24 hours". PaySim rows have two
account columns, `name_orig` (sender) and `name_dest` (receiver), and there
is no customer table. Profiling (`docs/data_profile.md`, sections 4 and 5)
found:

- **Senders have almost no history.** 6,353,307 distinct senders across
  6,362,620 rows; 99.85% appear exactly once and none appears more than
  3 times.
- **Customer receivers do.** Of 571,961 customer receivers (`name_dest LIKE
  'C%'`), 80.17% receive two or more transactions and 22.78% receive 11 or
  more over the 31 days.
- **Merchants are not fraud targets.** No fraud row has a merchant (`M...`)
  destination.

## Decision

The receiver (`name_dest`, customers only) is the primary entity for
history-based features. Sender-history features will not be built.

Features for a transaction use only rows strictly before it, ordered by
`step` and `row_id`. Counts taken over the whole period are for profiling
only and are never used as features.

## Alternatives considered

- **Sender as the entity.** Rejected: with 99.85% of senders appearing once,
  any sender-history feature would be empty for almost every row.
- **Build a synthetic customer layer first (Faker).** Postponed, not
  rejected. It adds scope before the core SQL is done, and PaySim's
  sender and receiver names would still need mapping onto it.
- **Include merchants as receivers.** Rejected for fraud features: merchants
  receive PAYMENT rows only, and none of those is fraud.

## Consequences

- Features such as received-count and received-amount over rolling windows
  become possible and have data behind them.
- The scored population is TRANSFER and CASH_OUT with a customer
  destination. Sender-side behaviour is not modeled.
- This reflects how the PaySim simulator generates data. In a real
  mobile-money system, senders would have history, so this decision should not
  be copied to other datasets without re-profiling.
- **Not yet verified:** the profiling shows receivers repeat across the full
  month, not that history exists inside short windows (e.g. 24 hours). That
  check is still to do once `event_ts` exists in staging, and the decision
  should be revisited if it shows most windows are empty.
- The profiling covered all transaction types. The same breakdown restricted
  to TRANSFER and CASH_OUT has not been run.

## Links

- Evidence: `docs/data_profile.md` sections 4 and 5;
  `sql/02_queries/04_sender_history.sql`, `05_receiver_history.sql`
