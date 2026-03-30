# Credit Card Fraud Detection Pipeline — Hadoop

A batch processing pipeline built on Apache Hadoop that detects fraudulent credit card transactions.
The pipeline ingests raw transaction data into HDFS, applies rule-based and statistical anomaly
detection via MapReduce, and exposes results through Hive external tables for ad-hoc SQL querying.

---

## Table of Contents

1. [Dataset](#dataset)
2. [Architecture](#architecture)
3. [Tech Stack](#tech-stack)
4. [Prerequisites](#prerequisites)
5. [Project Structure](#project-structure)
6. [Quick Start](#quick-start)
7. [Pipeline Detail](#pipeline-detail)
   - [Phase 1 — HDFS Setup](#phase-1--hdfs-setup)
   - [Phase 2 — Preprocessing](#phase-2--preprocessing)
   - [Phase 3 — Rule-Based Detection](#phase-3--rule-based-detection)
   - [Phase 4 — Statistical Anomaly Detection](#phase-4--statistical-anomaly-detection)
   - [Phase 5 — Hive Analytical Layer](#phase-5--hive-analytical-layer)
8. [HDFS Directory Layout](#hdfs-directory-layout)
9. [Cluster Web UIs](#cluster-web-uis)
10. [Detection Results](#detection-results)
11. [Key Findings](#key-findings)

---

## Dataset

[Kaggle — Credit Card Fraud Detection](https://www.kaggle.com/datasets/mlg-ulb/creditcardfraud)

| Property | Value |
|----------|-------|
| Total transactions | 284,807 |
| Actual frauds (Class=1) | 492 (0.17%) |
| Columns | 31 — Time, V1–V28 (PCA features), Amount, Class |
| File size | ~144 MB |

> V1–V28 are PCA-transformed features (anonymised). Time is seconds elapsed from the first
> transaction. Amount is the transaction value in USD. Class is the label: 0 = legitimate, 1 = fraud.

**Download:** Place `creditcard.csv` in the `data/` directory before running the pipeline.

---

## Architecture

```
creditcard.csv (local ./data/)
        │
        ▼
  HDFS /raw/                          ← setup_hdfs.sh
        │
        ▼
MapReduce: Preprocessing
        │  strips header & quotes
        ▼
  HDFS /processed/                    ← 284,807 clean records
        │
        ├──► MapReduce: Rule Detection
        │           Amount > $5,000
        │    HDFS /flagged/rules/      ← 55 flagged
        │
        ├──► MapReduce: Stats (Job 1)
        │           computes mean & stdDev
        │    HDFS /stats/              ← mean=$88.35, stdDev=$250.12
        │           │
        │           ▼
        │    MapReduce: Anomaly (Job 2)
        │           z-score > 3.0
        │    HDFS /flagged/anomaly/    ← 4,076 flagged
        │
        ▼
  Hive External Tables
        ├── transactions
        ├── rule_flagged
        └── anomaly_flagged
              │
              ▼
        Analytical SQL Queries
```

---

## Tech Stack

| Component | Version | Purpose |
|-----------|---------|---------|
| Docker & Docker Compose | Latest | Containerised Hadoop cluster |
| Hadoop | 3.3.6 | HDFS storage + MapReduce + YARN |
| Hive | 3.1.3 | SQL querying over HDFS |
| Java | 8 (Temurin) | MapReduce job implementation |
| Derby | Embedded | Hive metastore (dev/learning use) |
| Bash | — | Orchestration scripts |

---

## Prerequisites

1. [Docker Desktop](https://www.docker.com/products/docker-desktop/) with at least **4 GB RAM** allocated
2. `creditcard.csv` downloaded from Kaggle and placed in `data/`
3. Nothing else — Hadoop, Hive, and Java are all inside the Docker image

---

## Project Structure

```
hadoop/
├── README.md
├── CLAUDE.md                        # Project notes and learning log
├── progress.md                      # Detailed progress, results, and concepts
├── docker-compose.yml               # 5-container Hadoop cluster definition
├── Dockerfile                       # Hadoop 3.3.6 + Hive 3.1.3 on Java 8
├── .env                             # Docker environment variables
├── .gitignore
│
├── data/                            # Local data (gitignored — download separately)
│   └── creditcard.csv
│
├── config/                          # Hadoop + Hive configuration
│   ├── core-site.xml                # HDFS default filesystem (namenode:9000)
│   ├── hdfs-site.xml                # Replication factor, storage paths
│   ├── mapred-site.xml              # MapReduce framework (YARN), history server
│   ├── yarn-site.xml                # YARN resource manager settings
│   └── hive-site.xml                # Derby metastore, HDFS warehouse path
│
├── mapreduce/
│   ├── preprocessing/
│   │   └── src/
│   │       ├── PreprocessMapper.java
│   │       └── PreprocessDriver.java
│   ├── rule_detection/
│   │   └── src/
│   │       ├── RuleMapper.java
│   │       └── RuleDriver.java
│   └── anomaly_detection/
│       └── src/
│           ├── StatsMapper.java
│           ├── StatsReducer.java
│           ├── StatsDriver.java
│           ├── AnomalyMapper.java
│           └── AnomalyDriver.java
│
├── hive/
│   ├── create_tables.hql            # Creates fraud DB + 3 external tables
│   └── queries/
│       ├── top_fraud_patterns.hql   # Fraud vs legit amount comparison
│       ├── hourly_fraud_rate.hql    # Fraud rate by hour of dataset
│       └── amount_distribution.hql # Fraud rate by amount bucket
│
└── scripts/
    ├── entrypoint.sh                # Container startup (starts correct Hadoop daemon)
    ├── setup_hdfs.sh                # Create HDFS dirs, upload CSV
    ├── run_pipeline.sh              # Run all 4 MapReduce jobs in order
    └── cleanup.sh                   # Remove output dirs for re-run
```

---

## Quick Start

All commands below run from your `hadoop/` directory on the **host machine**, unless noted.

### 1. Build and start the cluster

```bash
docker compose build    # first time only (~15 min, downloads Hadoop + Hive)
docker compose up -d
```

### 2. Verify all 5 containers are running

```bash
docker compose ps
```

Expected output: `namenode`, `datanode`, `resourcemanager`, `nodemanager`, `historyserver` all showing `Up`.

### 3. Shell into the namenode

```bash
docker compose exec namenode bash
```

All remaining commands run **inside this container**.

### 4. Set up HDFS and upload the dataset

```bash
bash /scripts/setup_hdfs.sh
```

### 5. Run the full MapReduce pipeline

```bash
bash /scripts/run_pipeline.sh
```

### 6. Create Hive tables and run queries

```bash
hive -f /hive/create_tables.hql

hive -f /hive/queries/top_fraud_patterns.hql
hive -f /hive/queries/hourly_fraud_rate.hql
hive -f /hive/queries/amount_distribution.hql
```

### Re-running from scratch

```bash
bash /scripts/cleanup.sh    # removes output dirs, preserves raw data
bash /scripts/run_pipeline.sh
```

---

## Pipeline Detail

### Phase 1 — HDFS Setup

**Script:** `scripts/setup_hdfs.sh`

Creates the HDFS directory tree and uploads `creditcard.csv` from the local `data/` mount.
The script is idempotent — re-running it skips the upload if the file is already present.

```
/user/hadoop/fraud/raw/          ← creditcard.csv lands here
/user/hadoop/fraud/processed/
/user/hadoop/fraud/stats/
/user/hadoop/fraud/flagged/rules/
/user/hadoop/fraud/flagged/anomaly/
/user/hadoop/fraud/reports/
/user/hive/warehouse/
```

The CSV is 144 MB and is split into 2 HDFS blocks (128 MB + ~16 MB) across the DataNode.

---

### Phase 2 — Preprocessing

**Job:** map-only (0 reducers)
**Input:** `/user/hadoop/fraud/raw/`
**Output:** `/user/hadoop/fraud/processed/`

| File | Responsibility |
|------|---------------|
| `PreprocessMapper.java` | Skips the header row; strips all `"` quote characters from every field |
| `PreprocessDriver.java` | Configures and submits the job with `setNumReduceTasks(0)` |

**Why map-only?** Each row is cleaned independently — there is no need to group or aggregate
across rows, so a Reducer would add overhead with no benefit.

**Result:** 284,808 input records → 284,807 output records (1 header row dropped)

**Compile and package (inside namenode):**
```bash
cd /mapreduce/preprocessing
javac -classpath $(hadoop classpath) -d build/ src/*.java
jar -cvf preprocessing.jar -C build/ .
```

**Run:**
```bash
hadoop jar /mapreduce/preprocessing/preprocessing.jar PreprocessDriver \
    /user/hadoop/fraud/raw \
    /user/hadoop/fraud/processed
```

---

### Phase 3 — Rule-Based Detection

**Job:** map-only (0 reducers)
**Input:** `/user/hadoop/fraud/processed/`
**Output:** `/user/hadoop/fraud/flagged/rules/`

| File | Responsibility |
|------|---------------|
| `RuleMapper.java` | Flags any transaction where `Amount > $5,000` with prefix `HIGH_AMOUNT` |
| `RuleDriver.java` | Configures and submits the job |

**Detection logic:**
```
if (amount > 5000.0) → emit "HIGH_AMOUNT,<original_line>"
```

**Result:** 55 transactions flagged · **0 actual frauds** (0% recall)

**Why it fails:** The maximum fraud transaction amount in this dataset is $2,125. No fraud
ever exceeds $5,000, so the rule misses all 492 frauds. Real fraudsters use small amounts
to stay below detection thresholds.

**Run:**
```bash
hadoop jar /mapreduce/rule_detection/rule_detection.jar RuleDriver \
    /user/hadoop/fraud/processed \
    /user/hadoop/fraud/flagged/rules
```

---

### Phase 4 — Statistical Anomaly Detection

This phase uses a **two-job pipeline**. The z-score formula requires the global mean and
standard deviation before any individual record can be scored:

```
z = (amount - mean) / stdDev
```

A single MapReduce pass cannot compute and use global statistics at the same time —
Job 1 must finish and write the stats to HDFS before Job 2 begins.

#### Job 1 — Amount Statistics

**Input:** `/user/hadoop/fraud/processed/`
**Output:** `/user/hadoop/fraud/stats/`

| File | Responsibility |
|------|---------------|
| `StatsMapper.java` | Emits each transaction's Amount under the key `"amount"` |
| `StatsReducer.java` | Aggregates all values: computes `sum`, `sumOfSquares`, `count` → outputs `mean,stdDev,count` |
| `StatsDriver.java` | Full MapReduce job (1 reducer) |

**Output file content:**
```
88.34961925089011,250.11967013526885,284807
```
→ mean = $88.35 · stdDev = $250.12 · count = 284,807

**Run:**
```bash
hadoop jar /mapreduce/anomaly_detection/anomaly.jar StatsDriver \
    /user/hadoop/fraud/processed \
    /user/hadoop/fraud/stats
```

#### Job 2 — Anomaly Flagging

**Input:** `/user/hadoop/fraud/processed/`
**Output:** `/user/hadoop/fraud/flagged/anomaly/`
**Stats path:** `/user/hadoop/fraud/stats/` (passed as third argument)

| File | Responsibility |
|------|---------------|
| `AnomalyMapper.java` | Reads the stats file once in `setup()`, then scores each transaction. Flags if `z > 3.0` |
| `AnomalyDriver.java` | Map-only job; passes the stats path via `conf.set("stats.path", args[2])` |

**Detection logic:**
```
z = |amount - 88.35| / 250.12
if (z > 3.0) → flag (implies amount > ~$838)
```

**Result:** 4,076 transactions flagged · ~35 actual frauds caught (~7% recall)

**Run:**
```bash
hadoop jar /mapreduce/anomaly_detection/anomaly.jar AnomalyDriver \
    /user/hadoop/fraud/processed \
    /user/hadoop/fraud/flagged/anomaly \
    /user/hadoop/fraud/stats
```

---

### Phase 5 — Hive Analytical Layer

Hive external tables point to existing HDFS paths. Dropping a table removes only the metadata
from the Derby metastore — the underlying HDFS files are never deleted.

#### Create tables

```bash
hive -f /hive/create_tables.hql
```

Creates database `fraud` with three external tables:

| Table | HDFS Location | Row count |
|-------|--------------|-----------|
| `transactions` | `/user/hadoop/fraud/processed/` | 284,807 |
| `rule_flagged` | `/user/hadoop/fraud/flagged/rules/` | 55 |
| `anomaly_flagged` | `/user/hadoop/fraud/flagged/anomaly/` | 4,076 |

#### Query 1 — top_fraud_patterns.hql

Compares amount statistics between legitimate and fraudulent transactions.

```bash
hive -f /hive/queries/top_fraud_patterns.hql
```

| class | count | avg_amount | max_amount |
|-------|-------|-----------|-----------|
| 0 (legit) | 284,315 | $88.29 | $25,691 |
| 1 (fraud) | 492 | $122.21 | $2,125 |

#### Query 2 — hourly_fraud_rate.hql

Buckets transactions by hour (`FLOOR(tx_time / 3600)`) and shows fraud rate per bucket.

```bash
hive -f /hive/queries/hourly_fraud_rate.hql
```

Top fraud rate hours: **2am–4am** (up to 2.05%) vs business hours at 0.08–0.18%.

#### Query 3 — amount_distribution.hql

Groups transactions into amount buckets and shows fraud count and rate per bucket.

```bash
hive -f /hive/queries/amount_distribution.hql
```

| bucket | total | fraud | fraud_rate |
|--------|-------|-------|-----------|
| under $10 | 97,314 | 249 | 0.26% |
| $10–$50 | 92,390 | 56 | 0.06% |
| $50–$100 | 37,718 | 57 | 0.15% |
| $100–$500 | 47,893 | 95 | 0.20% |
| $500–$1,000 | 6,423 | 26 | 0.40% |
| over $1,000 | 3,069 | 9 | 0.29% |

---

## HDFS Directory Layout

```
/user/hadoop/fraud/
├── raw/          ← creditcard.csv (2 blocks: 128 MB + ~16 MB)
├── processed/    ← 284,807 cleaned records (part-m-00000, part-m-00001)
├── stats/        ← mean,stdDev,count (part-r-00000)
├── reports/      ← reserved for future aggregation jobs
└── flagged/
    ├── rules/    ← 55 records with HIGH_AMOUNT prefix
    └── anomaly/  ← 4,076 records with ANOMALY,z=X.XX prefix
```

---

## Cluster Web UIs

| UI | URL | What to check |
|----|-----|--------------|
| HDFS NameNode | http://localhost:9870 | Live DataNodes, block distribution, file browser |
| YARN ResourceManager | http://localhost:8088 | Running and completed applications |
| MapReduce History | http://localhost:19888 | Completed job details, counters, logs |
| DataNode | http://localhost:9864 | Block storage on the DataNode |

> Tracking URLs printed in job logs use Docker-internal hostnames (e.g. `resourcemanager:8088`).
> Replace with `localhost` when opening in your host browser.

---

## Detection Results

| Method | Threshold | Flagged | Fraud Caught | Recall |
|--------|-----------|---------|-------------|--------|
| Rule-based | Amount > $5,000 | 55 | 0 | 0% |
| Z-score | z > 3.0 (~$838) | 4,076 | ~35 | ~7% |

---

## Key Findings

1. **Rule-based detection is ineffective for this dataset.** The maximum fraud amount is
   $2,125 — no fraud ever crosses the $5,000 threshold.

2. **Z-score on amount alone still misses 93% of fraud.** Fraud average ($122) is close
   to the dataset mean ($88), so most fraudulent transactions do not appear as statistical outliers.

3. **50.6% of all fraud happens under $10.** Fraudsters use tiny amounts to stay invisible
   to threshold-based and outlier-based amount rules.

4. **Fraud concentrates at off-hours.** The 2am–4am window shows fraud rates up to 2.05%,
   roughly 10–25× higher than business hours. Time-based signals are more discriminating
   than amount-based signals for this dataset.

5. **Effective detection requires multi-dimensional signals.** The V1–V28 PCA features,
   combined with time and amount, are what production ML models use to achieve high recall.
   Single-feature rules are a poor substitute.
