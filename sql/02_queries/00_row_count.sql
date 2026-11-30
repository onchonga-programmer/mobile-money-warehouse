SELECT
    COUNT(*) AS n_rows,
    COUNT(DISTINCT name_orig) AS n_senders,
    COUNT(DISTINCT name_dest) AS n_receivers,
    MIN(step) AS first_step,
    MAX(step) AS last_step
FROM raw.paysim;
