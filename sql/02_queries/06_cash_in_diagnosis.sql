-- QUESTION: Why do 213,177 CASH_IN rows fail exact balance reconciliation?
-- METHOD:   Compute the gap (actual - expected) and classify direction and size.
-- WHY:      Decides whether exact equality or a tolerance is the right test.
WITH cash_in AS (
    SELECT
        newbalance_orig,
        oldbalance_org,
        newbalance_orig - (oldbalance_org + amount) AS diff  -- 0 means it reconciles
    FROM raw.paysim
    WHERE type = 'CASH_IN'
)

SELECT
    CASE
        WHEN diff = 0 THEN 'reconciles'
        WHEN newbalance_orig = oldbalance_org THEN 'unchanged'  -- must come BEFORE new_too_low
        WHEN diff < 0 THEN 'new_too_low'
        ELSE 'new_too_high'
    END AS outcome,
    CASE
        WHEN ABS(diff) <= 0.01 THEN 'within_one_cent'
        ELSE 'larger_than_cent'
    END AS size_of_gap,
    COUNT(*) AS row_count
FROM cash_in
GROUP BY outcome, size_of_gap
ORDER BY outcome, size_of_gap;
