-- =============================================================================
-- create_tables.hql
-- Creates external Hive tables pointing to HDFS output from the MapReduce jobs.
--
-- External tables: Hive reads the data but does NOT own it.
-- Dropping the table only removes the metadata from the metastore —
-- the actual files in HDFS are untouched.
-- =============================================================================

CREATE DATABASE IF NOT EXISTS fraud;
USE fraud;

-- Drop existing tables so this script is safe to re-run
DROP TABLE IF EXISTS transactions;
DROP TABLE IF EXISTS rule_flagged;
DROP TABLE IF EXISTS anomaly_flagged;

-- -----------------------------------------------------------------------------
-- transactions
-- All 284,807 cleaned records from the Preprocessing MapReduce job.
-- Source: /user/hadoop/fraud/processed/
-- Schema: Time, V1-V28 (PCA features), Amount, Class (0=legit, 1=fraud)
-- -----------------------------------------------------------------------------
CREATE EXTERNAL TABLE transactions (
    tx_time DOUBLE,
    v1      DOUBLE, v2  DOUBLE, v3  DOUBLE, v4  DOUBLE,
    v5      DOUBLE, v6  DOUBLE, v7  DOUBLE, v8  DOUBLE,
    v9      DOUBLE, v10 DOUBLE, v11 DOUBLE, v12 DOUBLE,
    v13     DOUBLE, v14 DOUBLE, v15 DOUBLE, v16 DOUBLE,
    v17     DOUBLE, v18 DOUBLE, v19 DOUBLE, v20 DOUBLE,
    v21     DOUBLE, v22 DOUBLE, v23 DOUBLE, v24 DOUBLE,
    v25     DOUBLE, v26 DOUBLE, v27 DOUBLE, v28 DOUBLE,
    amount  DOUBLE,
    class   INT
)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION 'hdfs://namenode:9000/user/hadoop/fraud/processed';

-- -----------------------------------------------------------------------------
-- rule_flagged
-- 55 transactions flagged by the high-amount rule (Amount > $5,000).
-- Source: /user/hadoop/fraud/flagged/rules/
-- Extra column: detection_type (always "HIGH_AMOUNT")
-- -----------------------------------------------------------------------------
CREATE EXTERNAL TABLE rule_flagged (
    detection_type  STRING,
    tx_time         DOUBLE,
    v1  DOUBLE, v2  DOUBLE, v3  DOUBLE, v4  DOUBLE,
    v5  DOUBLE, v6  DOUBLE, v7  DOUBLE, v8  DOUBLE,
    v9  DOUBLE, v10 DOUBLE, v11 DOUBLE, v12 DOUBLE,
    v13 DOUBLE, v14 DOUBLE, v15 DOUBLE, v16 DOUBLE,
    v17 DOUBLE, v18 DOUBLE, v19 DOUBLE, v20 DOUBLE,
    v21 DOUBLE, v22 DOUBLE, v23 DOUBLE, v24 DOUBLE,
    v25 DOUBLE, v26 DOUBLE, v27 DOUBLE, v28 DOUBLE,
    amount  DOUBLE,
    class   INT
)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION 'hdfs://namenode:9000/user/hadoop/fraud/flagged/rules';

-- -----------------------------------------------------------------------------
-- anomaly_flagged
-- 4,076 transactions flagged by z-score anomaly detection (z > 3.0, ~Amount > $838).
-- Source: /user/hadoop/fraud/flagged/anomaly/
-- Extra columns: detection_type ("ANOMALY"), z_score_tag ("z=3.45")
-- -----------------------------------------------------------------------------
CREATE EXTERNAL TABLE anomaly_flagged (
    detection_type  STRING,
    z_score_tag     STRING,
    tx_time         DOUBLE,
    v1  DOUBLE, v2  DOUBLE, v3  DOUBLE, v4  DOUBLE,
    v5  DOUBLE, v6  DOUBLE, v7  DOUBLE, v8  DOUBLE,
    v9  DOUBLE, v10 DOUBLE, v11 DOUBLE, v12 DOUBLE,
    v13 DOUBLE, v14 DOUBLE, v15 DOUBLE, v16 DOUBLE,
    v17 DOUBLE, v18 DOUBLE, v19 DOUBLE, v20 DOUBLE,
    v21 DOUBLE, v22 DOUBLE, v23 DOUBLE, v24 DOUBLE,
    v25 DOUBLE, v26 DOUBLE, v27 DOUBLE, v28 DOUBLE,
    amount  DOUBLE,
    class   INT
)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION 'hdfs://namenode:9000/user/hadoop/fraud/flagged/anomaly';
