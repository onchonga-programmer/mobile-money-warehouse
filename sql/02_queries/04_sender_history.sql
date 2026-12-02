-- QUESTION: How many transactions does each sender have?
-- WHY:      Sender-based velocity features need senders that repeat.
-- METHOD:   Count per sender, then count senders per transaction-count.
WITH per_sender AS (
    SELECT
        name_orig,
        COUNT(*) AS txn_count
    FROM raw.paysim
    GROUP BY name_orig
)

SELECT
    txn_count AS txns_per_sender,
    COUNT(*) AS senders,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 4) AS pct_of_senders
FROM per_sender
GROUP BY txn_count
ORDER BY txn_count;
