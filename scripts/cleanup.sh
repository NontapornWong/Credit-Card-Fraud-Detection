#!/bin/bash
# =============================================================================
# cleanup.sh
# Removes all MapReduce output directories from HDFS so jobs can be re-run.
# Does NOT remove the raw input data.
# Safe to re-run — -rm -r -f is a no-op if the directory doesn't exist.
# =============================================================================

set -e

echo "=== Removing MapReduce output directories ==="

hdfs dfs -rm -r -f /user/hadoop/fraud/processed
hdfs dfs -rm -r -f /user/hadoop/fraud/stats
hdfs dfs -rm -r -f /user/hadoop/fraud/flagged/rules
hdfs dfs -rm -r -f /user/hadoop/fraud/flagged/anomaly
hdfs dfs -rm -r -f /user/hadoop/fraud/reports

echo "=== Cleanup complete. Raw data preserved at /user/hadoop/fraud/raw/ ==="
