-- QUESTION: What are the zero-amount transactions, and how much fraud do they hold?
-- WHY:      Backs the ADR on flagging and excluding them from the ledger.

-- 7a. The rows themselves
SELECT
    row_id,
    step,
    type,
    amount,
    name_orig,
    name_dest,
    oldbalance_org,
    newbalance_orig,
    oldbalance_dest,
    newbalance_dest,
    is_fraud
FROM raw.paysim
WHERE amount = 0
ORDER BY row_id;

-- 7b. Their shape: type and label
SELECT
    type,
    is_fraud,
    COUNT(*) AS row_count
FROM raw.paysim
WHERE amount = 0
GROUP BY type, is_fraud;

-- 7c. How big a slice of all fraud labels is this?
SELECT
    COUNT(*) FILTER (WHERE amount = 0) AS zero_amount_fraud,
    COUNT(*) AS all_fraud
FROM raw.paysim
WHERE is_fraud = 1;
