-- =============================================================================
-- top_fraud_patterns.hql
-- Compares transaction amount statistics between legitimate and fraudulent
-- transactions. Shows whether fraud differs in amount size and spread.
-- =============================================================================

USE fraud;

SELECT
    class                           AS class,
    COUNT(*)                        AS transaction_count,
    ROUND(AVG(amount), 2)           AS avg_amount,
    ROUND(MIN(amount), 2)           AS min_amount,
    ROUND(MAX(amount), 2)           AS max_amount,
    ROUND(STDDEV(amount), 2)        AS stddev_amount
FROM transactions
GROUP BY class
ORDER BY class;
