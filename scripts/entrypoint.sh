#!/bin/bash
# ==============================================================================
# Entrypoint script for Hadoop containers.
#
# Each container passes a HADOOP_ROLE environment variable (e.g., "namenode",
# "datanode"). This script starts the appropriate daemon in the foreground
# so Docker can manage the process lifecycle (restart on crash, view logs, etc.).
# ==============================================================================

set -e

# The role is passed via environment variable from docker-compose.yml
ROLE=${HADOOP_ROLE:-"namenode"}

case "$ROLE" in
  namenode)
    # Format the NameNode filesystem on first run only.
    # The marker file prevents re-formatting on restarts (which would wipe metadata).
    if [ ! -f /hadoop/dfs/name/formatted ]; then
      echo ">>> Formatting NameNode (first run)..."
      hdfs namenode -format -force -nonInteractive
      touch /hadoop/dfs/name/formatted
    fi

    # Initialise the Hive Derby metastore schema on first run only.
    # schematool creates the Derby DB tables that Hive uses to track table definitions.
    if [ ! -f /opt/hive_metastore/schema_initialized ]; then
      echo ">>> Initialising Hive metastore schema (first run)..."
      schematool -dbType derby -initSchema
      touch /opt/hive_metastore/schema_initialized
    fi

    echo ">>> Starting NameNode..."
    hdfs namenode
    ;;

  datanode)
    # Wait for NameNode to be ready before starting.
    # DataNode needs to register with NameNode on startup.
    echo ">>> Waiting for NameNode to be ready..."
    while ! nc -z namenode 9000 2>/dev/null; do
      sleep 1
    done
    echo ">>> NameNode is ready. Starting DataNode..."
    hdfs datanode
    ;;

  resourcemanager)
    # YARN ResourceManager — the cluster's resource scheduler.
    # Wait for NameNode since YARN needs HDFS for job staging.
    echo ">>> Waiting for NameNode..."
    while ! nc -z namenode 9000 2>/dev/null; do
      sleep 1
    done
    echo ">>> Starting ResourceManager..."
    yarn resourcemanager
    ;;

  nodemanager)
    # YARN NodeManager — runs on each worker node, executes containers (map/reduce tasks).
    # Must wait for ResourceManager to be available.
    echo ">>> Waiting for ResourceManager..."
    while ! nc -z resourcemanager 8088 2>/dev/null; do
      sleep 1
    done
    echo ">>> Starting NodeManager..."
    yarn nodemanager
    ;;

  historyserver)
    # MapReduce History Server — serves logs of completed jobs.
    # Needs both HDFS and YARN to be up.
    echo ">>> Waiting for NameNode and ResourceManager..."
    while ! nc -z namenode 9000 2>/dev/null; do
      sleep 1
    done
    while ! nc -z resourcemanager 8088 2>/dev/null; do
      sleep 1
    done
    # Create the history directory in HDFS if it doesn't exist
    hdfs dfs -mkdir -p /tmp/hadoop-yarn/staging/history/done_intermediate
    hdfs dfs -chmod -R 1777 /tmp
    echo ">>> Starting HistoryServer..."
    mapred historyserver
    ;;

  *)
    echo "ERROR: Unknown role '$ROLE'. Expected: namenode|datanode|resourcemanager|nodemanager|historyserver"
    exit 1
    ;;
esac
