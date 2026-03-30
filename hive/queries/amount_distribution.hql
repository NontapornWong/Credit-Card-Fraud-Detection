-- =============================================================================
-- amount_distribution.hql
-- Buckets all transactions by amount range and shows the fraud rate per bucket.
-- Helps identify which amount ranges have the highest concentration of fraud.
-- =============================================================================

USE fraud;

SELECT
    CASE
        WHEN amount < 10   THEN '1_under_$10'
        WHEN amount < 50   THEN '2_$10_to_$50'
        WHEN amount < 100  THEN '3_$50_to_$100'
        WHEN amount < 500  THEN '4_$100_to_$500'
        WHEN amount < 1000 THEN '5_$500_to_$1000'
        ELSE                    '6_over_$1000'
    END                                             AS amount_bucket,
    COUNT(*)                                        AS total_transactions,
    SUM(class)                                      AS fraud_count,
    ROUND(SUM(class) * 100.0 / COUNT(*), 4)         AS fraud_rate_pct
FROM transactions
GROUP BY
    CASE
        WHEN amount < 10   THEN '1_under_$10'
        WHEN amount < 50   THEN '2_$10_to_$50'
        WHEN amount < 100  THEN '3_$50_to_$100'
        WHEN amount < 500  THEN '4_$100_to_$500'
        WHEN amount < 1000 THEN '5_$500_to_$1000'
        ELSE                    '6_over_$1000'
    END
ORDER BY amount_bucket;
