-- =============================================================================
-- hourly_fraud_rate.hql
-- Buckets transactions by hour of the dataset (time column = seconds elapsed
-- from the first transaction). Shows whether fraud concentrates at certain hours.
-- =============================================================================

USE fraud;

SELECT
    FLOOR(tx_time / 3600)                           AS hour_bucket,
    COUNT(*)                                        AS total_transactions,
    SUM(class)                                      AS fraud_count,
    ROUND(SUM(class) * 100.0 / COUNT(*), 4)         AS fraud_rate_pct
FROM transactions
GROUP BY FLOOR(tx_time / 3600)
ORDER BY hour_bucket;
