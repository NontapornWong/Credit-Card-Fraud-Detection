#!/bin/bash
# =============================================================================
# setup_hdfs.sh
# Creates the HDFS directory structure and uploads the raw dataset.
# Safe to re-run — directories and uploads are skipped if already present.
# =============================================================================

set -e

echo "=== Setting up HDFS directories ==="

# Create all required directories (mkdir -p is a no-op if they exist)
hdfs dfs -mkdir -p /user/hadoop/fraud/raw
hdfs dfs -mkdir -p /user/hadoop/fraud/processed
hdfs dfs -mkdir -p /user/hadoop/fraud/stats
hdfs dfs -mkdir -p /user/hadoop/fraud/flagged/rules
hdfs dfs -mkdir -p /user/hadoop/fraud/flagged/anomaly
hdfs dfs -mkdir -p /user/hadoop/fraud/reports
hdfs dfs -mkdir -p /user/hive/warehouse

echo "Directories created."

echo "=== Uploading raw dataset ==="

# Only upload if the file is not already in HDFS
if hdfs dfs -test -e /user/hadoop/fraud/raw/creditcard.csv; then
    echo "creditcard.csv already in HDFS — skipping upload."
else
    hdfs dfs -put /data/creditcard.csv /user/hadoop/fraud/raw/
    echo "Uploaded creditcard.csv to /user/hadoop/fraud/raw/"
fi

echo "=== HDFS setup complete ==="
hdfs dfs -ls /user/hadoop/fraud/
