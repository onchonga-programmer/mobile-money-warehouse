SELECT
    type,
    COUNT(*) AS total_rows,
    SUM(CASE
        WHEN oldbalance_org - amount = newbalance_orig
            THEN 0
        ELSE 1
    END) AS exact_mismatches,
    SUM(CASE
        WHEN ABS(oldbalance_org - amount - newbalance_orig) <= 0.01
            THEN 0
        ELSE 1
    END) AS tolerance_mismatches
FROM raw.paysim
WHERE type <> 'CASH_IN'
GROUP BY type
ORDER BY type;
