#!/bin/bash
# =============================================================================
# run_pipeline.sh
# Runs the full fraud detection pipeline end-to-end in order.
# Assumes HDFS is set up (run setup_hdfs.sh first) and output directories
# do not exist (run cleanup.sh first if re-running).
# =============================================================================

set -e

echo "============================================"
echo " Credit Card Fraud Detection Pipeline"
echo "============================================"

# --- Step 1: Preprocessing ---
# Cleans the raw CSV: skips the header row and strips quote characters.
echo ""
echo ">>> Step 1/4: Preprocessing"
hadoop jar /mapreduce/preprocessing/preprocessing.jar PreprocessDriver \
    /user/hadoop/fraud/raw \
    /user/hadoop/fraud/processed
echo ">>> Step 1 complete."

# --- Step 2: Rule-Based Detection ---
# Flags transactions where Amount > $5,000 (HIGH_AMOUNT rule).
echo ""
echo ">>> Step 2/4: Rule-Based Detection"
hadoop jar /mapreduce/rule_detection/rule_detection.jar RuleDriver \
    /user/hadoop/fraud/processed \
    /user/hadoop/fraud/flagged/rules
echo ">>> Step 2 complete."

# --- Step 3: Compute Amount Statistics ---
# Calculates global mean and standard deviation of Amount across all records.
# Output is required by Step 4.
echo ""
echo ">>> Step 3/4: Computing Amount Statistics"
hadoop jar /mapreduce/anomaly_detection/anomaly.jar StatsDriver \
    /user/hadoop/fraud/processed \
    /user/hadoop/fraud/stats
echo ">>> Step 3 complete."

# --- Step 4: Z-Score Anomaly Detection ---
# Reads the stats from Step 3 and flags records where z-score > 3.0.
echo ""
echo ">>> Step 4/4: Z-Score Anomaly Detection"
hadoop jar /mapreduce/anomaly_detection/anomaly.jar AnomalyDriver \
    /user/hadoop/fraud/processed \
    /user/hadoop/fraud/flagged/anomaly \
    /user/hadoop/fraud/stats
echo ">>> Step 4 complete."

echo ""
echo "============================================"
echo " Pipeline complete."
echo " Results:"
echo "   Rule-flagged : /user/hadoop/fraud/flagged/rules/"
echo "   Anomaly-flagged : /user/hadoop/fraud/flagged/anomaly/"
echo "============================================"
