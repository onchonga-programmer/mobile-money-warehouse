-- QUESTION: How many transactions does each customer receiver get?
-- WHY:      Receiver-based velocity features need receivers that repeat.
-- METHOD:   Count per customer receiver, bucket the counts, count receivers per bucket.
WITH per_receiver AS (
    SELECT
        name_dest,
        COUNT(*) AS receive_count
    FROM raw.paysim
    WHERE name_dest LIKE 'C%'          -- customers only; merchants start with M
    GROUP BY name_dest
)

SELECT
    CASE
        WHEN receive_count = 1 THEN '1'
        WHEN receive_count = 2 THEN '2'
        WHEN receive_count <= 5 THEN '3-5'
        WHEN receive_count <= 10 THEN '6-10'
        ELSE '11+'
    END AS receives_bucket,
    COUNT(*) AS receivers,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_receivers
FROM per_receiver
GROUP BY receives_bucket
ORDER BY MIN(receive_count);               -- sort buckets by their smallest count
