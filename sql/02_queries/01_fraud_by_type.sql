SELECT
    type,
    COUNT(*) AS n_txns,
    SUM(is_fraud) AS n_fraud,
    ROUND(100.0 * SUM(is_fraud) / COUNT(*), 4) AS fraud_pct
FROM raw.paysim
GROUP BY type
ORDER BY fraud_pct DESC;
