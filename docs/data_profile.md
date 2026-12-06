# Data profile: PaySim (`raw.paysim`)

Source: PaySim synthetic mobile-money dataset, 6,362,620 rows, loaded unchanged
into `raw.paysim` with a generated `row_id`. One row = one transaction.
`step` = one hour (1-743, about 31 days). `C...` = customer, `M...` = merchant.

## 1. Sender balance reconciliation

**Question:** Do sender balances add up (old - amount = new) for outgoing types?
**Evidence:** `sql/02_queries/03_reconciliation.sql`, output in `docs/outputs/`.

| type | rows | exact mismatches | mismatches within ±0.01 tolerance |
|---|---|---|---|
| CASH_OUT | 2,237,500 | 1,998,093 | 1,981,123 |
| DEBIT | 41,432 | 12,895 | 11,786 |
| PAYMENT | 2,151,495 | 1,205,652 | 1,101,124 |
| TRANSFER | 532,909 | 509,628 | 507,529 |

**Conclusion:** Exact equality counts cent-level rounding noise as mismatch
(124,706 rows rescued by the tolerance). Even with the tolerance, ~72.6% of
outgoing rows still fail, so the balance columns are unreliable.
**Decision:** Use a 0.01 tolerance when testing balances, and build the ledger
from `amount`, not from the balance columns. (See ADR: balance columns.)
 ## 2. CASH_IN balance diagnosis

**Question:** Why do 213,177 of the 1,399,284 CASH_IN rows fail exact balance
reconciliation (`oldbalance_org + amount = newbalance_orig`)?
**Evidence:** `sql/02_queries/06_cash_in_diagnosis.sql`

| outcome | size of gap | rows |
|---|---|---|
| reconciles | within one cent | 1,186,107 |
| new_too_low | within one cent | 106,690 |
| new_too_high | within one cent | 106,454 |
| unchanged | larger than one cent | 33 |

**Conclusion:**
- 213,144 of the 213,177 failing rows (99.98%) are off by one cent or less.
  `numeric(14,2)` stores whole cents, so "within one cent" means exactly ±0.01.
- The errors are split almost evenly between too low (106,690) and too high
  (106,454). That is consistent with rounding noise from the simulator and not
  with a systematic bias in one direction.
- 33 rows are different: the balance did not change at all despite a positive
  deposit. These are the only real CASH_IN anomalies found. We have not
  investigated what they are beyond this.

**Decision:** Test balances with a tolerance (`ABS(diff) <= 0.01`), never exact
equality. Under the tolerance, CASH_IN has exactly 33 failures. The
`balance_reconciles` flag is named `balance_reconciles_within_cent` so the
tolerance is visible in the column name. (See ADR: balance columns and
tolerance, to be written.)

## 3. Zero-amount transactions

**Question:** Which transactions have `amount = 0`, and how much of the fraud
label set do they hold?
**Evidence:** `sql/02_queries/07_zero_amount_rows.sql`

| measure | value |
|---|---|
| zero-amount rows | 16 |
| type of those rows | all CASH_OUT |
| `is_fraud` of those rows | all 1 |
| share of all fraud rows | 16 of 8,213 (0.19%) |

**Observations from the 16 rows:**
- Every row has `oldbalance_org = newbalance_orig = 0.00`: the sender had
  nothing and moved nothing.
- The destination balance is unchanged in every row (`oldbalance_dest =
  newbalance_dest`), which is consistent with an amount of zero. Ten
  destinations hold a non-zero balance, six hold zero.
- The rows are spread across the whole month (steps 212 to 741), not clustered.

**Conclusion:** These are not ordinary transfers of value. They contain no
money movement, yet all carry a positive fraud label.

**Decision:** Flag them in staging (`is_zero_amount`), log them to
`audit.dq_failures`, and exclude them from the core ledger, using the one flag
for both the log and the exclusion so they cannot drift apart. We did not add
`CHECK (amount > 0)`, because that would reject 16 of the 8,213 positive
labels at load time. (See ADR: zero-amount handling, to be written.)

**Open question:** The decision covers the core ledger. Whether these 16 rows
stay in the ML marts as labelled examples is not decided yet.
## 4. Sender history

**Question:** How many transactions does each sender have? Sender-based
velocity features need senders that appear more than once.
**Evidence:** `sql/02_queries/04_sender_history.sql`

| transactions per sender | senders | % of senders |
|---|---|---|
| 1 | 6,344,009 | 99.85% |
| 2 | 9,283 | 0.15% |
| 3 | 15 | 0.00% |

Check: 6,344,009 + 2 × 9,283 + 3 × 15 = 6,362,620 = total rows, so each
transaction is counted once. There are 6,353,307 distinct senders.

**Conclusion:**
- 99.85% of senders appear exactly once, and no sender appears more than 3 times.
- Only 9,298 senders (0.15%) have any repeat, and they account for 18,611
  transactions, about 0.29% of all rows.
- A feature like "transactions by this sender in the previous N hours" would
  be empty for virtually every row, so it carries almost no signal.

**Decision:** Do not build sender-history features. Sender identity is not
used as the modeling entity. (See ADR: receiver-based entity choice, to be
written.)

## 5. Receiver history (customer receivers)

**Question:** How many transactions does each customer receiver get? Receiver
features need receivers with repeat history.
**Evidence:** `sql/02_queries/05_receiver_history.sql`
**Scope:** `name_dest LIKE 'C%'` (merchants excluded), **all transaction types,
whole 31 days**.

| receives | receivers | % of receivers |
|---|---|---|
| 1 | 113,396 | 19.83% |
| 2 | 75,962 | 13.28% |
| 3-5 | 139,224 | 24.34% |
| 6-10 | 113,093 | 19.77% |
| 11+ | 130,286 | 22.78% |

Check: the buckets sum to 571,961 customer receivers.

**Conclusion:**
- 80.17% of customer receivers (458,565) receive two or more transactions, and
  66.89% (382,603) receive three or more.
- This is the opposite of the sender picture (0.15% repeat), so receivers are
  the entity that has history.

**Limits of this evidence:**
- Counts cover all types over the full month. They show that history *exists*,
  not that it falls inside the short windows (e.g. 24 hours) that velocity
  features use. That needs its own check.
- Counts over the whole period include future rows, so they are for profiling
  only and must never be used as features (leakage).
- The same table restricted to `type IN ('TRANSFER', 'CASH_OUT')`, the scored
  population, has not been run yet.

**Decision:** Use the receiver (`name_dest`, customers only) as the primary
entity for history features. Features will be computed only from rows strictly
before the current one. (See ADR: receiver-based entity choice, to be written.)
