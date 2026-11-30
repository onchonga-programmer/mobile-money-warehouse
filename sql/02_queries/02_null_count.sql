SELECT
    COUNT(*) FILTER (WHERE amount IS NULL) AS null_amount,
    COUNT(*) FILTER (WHERE name_orig IS NULL) AS null_orig,
    COUNT(*) FILTER (WHERE amount = 0) AS zero_amount,
    COUNT(*) FILTER (
        WHERE oldbalance_dest = 0
        AND newbalance_dest = 0
    ) AS dest_balance_both_zero
FROM raw.paysim;
