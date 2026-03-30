# Credit Card Fraud Detection — Learning Progress

## Project Goal
Build a batch fraud detection pipeline on Apache Hadoop that ingests raw credit card transaction
data, applies rule-based and statistical detection via MapReduce, and exposes results through
Hive for ad-hoc querying.

**Dataset:** 284,807 transactions · 492 actual frauds (Class=1) · 31 columns (Time, V1–V28, Amount, Class)

---

## Phase Status

| Phase | Description | Status |
|-------|-------------|--------|
| 1 | Foundations — cluster, HDFS, WordCount | ✅ Complete |
| 2 | Data Ingestion — load CSV into HDFS | ✅ Complete |
| 3 | Preprocessing — clean and normalize records | ✅ Complete |
| 4 | Rule-Based Detection — flag by amount threshold | ✅ Complete |
| 5 | Statistical Detection — z-score anomaly detection | ✅ Complete |
| 6 | Hive Layer — external tables and analytical queries | ✅ Complete |
| 7 | Orchestration — shell scripts to run full pipeline | ✅ Complete |

---

## What Has Been Built

### MapReduce Jobs

#### Phase 3 — Preprocessing (`mapreduce/preprocessing/`)

| File | Role |
|------|------|
| `PreprocessMapper.java` | Skips the CSV header row, strips all `"` quote characters from every field |
| `PreprocessDriver.java` | Map-only job (0 reducers). Input: raw CSV · Output: cleaned records |

**Key design:** No reducer needed — each row is processed independently. Output files are
named `part-m-NNNNN` (one per Mapper task).

**Result:** 284,808 input → 284,807 output (1 header row skipped)
**HDFS output:** `/user/hadoop/fraud/processed/`

---

#### Phase 4 — Rule-Based Detection (`mapreduce/rule_detection/`)

| File | Role |
|------|------|
| `RuleMapper.java` | Flags any transaction where `Amount > $5,000` with label `HIGH_AMOUNT` |
| `RuleDriver.java` | Map-only job. Input: processed records · Output: flagged records |

**Result:** 284,807 input → 55 flagged → **0 actual fraud (0% recall)**

**Key lesson learned:** Naive threshold rules fail because real fraud uses small amounts to
avoid detection. Data-driven approaches are required.

**HDFS output:** `/user/hadoop/fraud/flagged/rules/`

---

#### Phase 5 — Statistical Anomaly Detection (`mapreduce/anomaly_detection/`)

This is a **two-job pipeline** — Job 1 must complete before Job 2 can run.

**Why two jobs?**
A z-score requires the global mean and standard deviation to already be known before
scoring any individual record: `z = (amount - mean) / stdDev`. A single MapReduce pass
cannot use a value that hasn't been computed yet. Job 1 computes the statistics; Job 2
reads them and scores every transaction.

| File | Role |
|------|------|
| `StatsMapper.java` | Emits every transaction's Amount with key `"amount"` |
| `StatsReducer.java` | Receives all amounts, computes mean, stdDev, count in one pass |
| `StatsDriver.java` | Job 1 — full MapReduce job. Input: processed · Output: stats file |
| `AnomalyMapper.java` | Reads stats file in `setup()`, then flags records where z-score > 3.0 |
| `AnomalyDriver.java` | Job 2 — map-only job. Input: processed · Output: anomaly-flagged records |

**Global stats computed:**
- Mean Amount: **$88.35**
- Std Dev: **$250.12**
- Count: **284,807**
- Z-score threshold (3.0) → flags Amount > **~$838.71**

**Result:** 4,076 flagged transactions (3,772 + 304 across two part files)
**Recall:** ~35 of 492 actual frauds caught (~7%) — amount-based z-score still misses most fraud

**HDFS paths:**
- Stats: `/user/hadoop/fraud/stats/`
- Anomaly output: `/user/hadoop/fraud/flagged/anomaly/`

---

#### Phase 6 — Hive Analytical Queries

**top_fraud_patterns results:**
| class | count | avg_amount | min | max | stddev |
|-------|-------|-----------|-----|-----|--------|
| 0 (legit) | 284,315 | $88.29 | $0 | $25,691 | 250.1 |
| 1 (fraud) | 492 | $122.21 | $0 | $2,125 | 256.42 |

Key finding: Fraud max is only $2,125 — confirming why the $5,000 rule caught nothing.

**hourly_fraud_rate results (top spikes):**
| hour | total | fraud | rate |
|------|-------|-------|------|
| 26 (2am day 2) | 1,752 | 36 | 2.05% |
| 28 (4am day 2) | 1,127 | 17 | 1.51% |
| 2 (2am day 1) | 1,576 | 21 | 1.33% |

Key finding: Fraud concentrates at off-hours (2am–4am). Business hours sit at 0.08–0.18%.

**amount_distribution results:**
| bucket | total | fraud | rate |
|--------|-------|-------|------|
| under $10 | 97,314 | 249 | 0.2559% |
| $10–$50 | 92,390 | 56 | 0.0606% |
| $50–$100 | 37,718 | 57 | 0.1511% |
| $100–$500 | 47,893 | 95 | 0.1984% |
| $500–$1000 | 6,423 | 26 | 0.4048% |
| over $1000 | 3,069 | 9 | 0.2933% |

Key finding: **50.6% of all fraud (249/492) is under $10** — tiny amounts to avoid detection.
The $500–$1000 range has the highest fraud rate (0.40%) but low absolute count.

---

## HDFS Directory Layout

```
/user/hadoop/fraud/
├── raw/                    ← Original creditcard.csv (2 blocks: 128 MB + ~16 MB)
├── processed/              ← Cleaned records, no header, no quotes (part-m-00000, part-m-00001)
├── stats/                  ← Mean, stdDev, count output from StatsDriver (part-r-00000)
└── flagged/
    ├── rules/              ← 55 records flagged by HIGH_AMOUNT rule
    └── anomaly/            ← 4,076 records flagged by z-score > 3.0
```

---

## Key Concepts Learned

### HDFS
- HDFS is a separate distributed filesystem — all operations go through `hdfs dfs` commands
- Files are split into 128 MB blocks and distributed across DataNodes for horizontal scaling
- Each block is replicated across multiple DataNodes for fault tolerance (`dfs.replication=1` in this single-node setup)
- Use `hdfs fsck <path> -files -blocks` to inspect how a file is split
- `hdfs dfs -cat <file> | head` is the pattern for previewing large files
- Output directories are auto-created by Hadoop jobs — jobs **fail** if the directory already exists (prevents accidental overwrites)

### MapReduce
- **Model:** Map (parallel, per-record) → Shuffle & Sort (automatic, groups by key) → Reduce (parallel, aggregates)
- **Map-only jobs:** Set `job.setNumReduceTasks(0)` when no aggregation is needed
- **Driver pattern:** Configuration → Job.getInstance → set classes → set types → set paths → waitForCompletion
- **`setup()` method:** Runs once per Mapper before any records arrive — used in AnomalyMapper to load global stats from HDFS into memory
- **Two-pass algorithm:** When a computation requires global statistics, split into Job 1 (compute stats) → Job 2 (use stats)
- **Compile & run pattern:** `javac -classpath $(hadoop classpath) -d build/ src/*.java` → `jar -cvf job.jar -C build/ .` → `hadoop jar job.jar DriverClass <input> <output>`
- **Job counters:** Output at the end of each job — track input/output records, bytes read/written
- **`_SUCCESS` file:** Empty marker written to output directory on successful job completion

### YARN
- ResourceManager schedules jobs; NodeManager executes tasks
- YARN UI at `localhost:8088`, History Server at `localhost:19888`
- Tracking URLs in logs use Docker-internal hostnames — replace with `localhost` in browser

### Fraud Detection
- Rule-based (threshold > $5,000): 55 flagged, **0 fraud caught** — 0% recall
- Z-score statistical (z > 3.0, threshold ~$838): 4,076 flagged — recall pending verification
- Real fraud uses small amounts — threshold rules are ineffective

---

## Cluster Architecture

```
docker-compose.yml defines 5 containers:

  namenode        (port 9870 Web UI, 9000 HDFS RPC)  — knows where every block lives
  datanode        (port 9864)                         — actually stores the blocks
  resourcemanager (port 8088)                         — schedules MapReduce jobs
  nodemanager     (port 8042)                         — executes map/reduce tasks
  historyserver   (port 19888)                        — stores completed job history
```

Volumes: `namenode_data` and `datanode_data` are named Docker volumes — HDFS data persists
across `docker compose down` / `docker compose up` restarts (lost only on `docker compose down -v`).

---

## How to Run the Full Pipeline

### Step 1 — Rebuild the Docker image (required after Hive was added to Dockerfile)

Run from your `hadoop/` directory on the **host machine**:
```bash
docker compose down
docker compose build
docker compose up -d
```
Wait ~30 seconds, then verify all 5 containers are running:
```bash
docker compose ps
```

### Step 2 — Shell into the namenode
```bash
docker compose exec namenode bash
```

### Step 3 — Set up HDFS (create directories, upload raw data)
```bash
bash /scripts/setup_hdfs.sh
```

### Step 4 — Run the full MapReduce pipeline
```bash
bash /scripts/run_pipeline.sh
```
This runs all 4 jobs in order: Preprocessing → Rule Detection → Stats → Anomaly Detection.

### Step 5 — Create Hive tables
```bash
hive -f /hive/create_tables.hql
```

### Step 6 — Run analytical queries
```bash
hive -f /hive/queries/top_fraud_patterns.hql
hive -f /hive/queries/hourly_fraud_rate.hql
hive -f /hive/queries/amount_distribution.hql
```

### Re-running the pipeline from scratch
```bash
bash /scripts/cleanup.sh
bash /scripts/run_pipeline.sh
```

---

## Files Created

### MapReduce Jobs
| File | Phase | Description |
|------|-------|-------------|
| `mapreduce/preprocessing/src/PreprocessMapper.java` | 3 | Skips header, strips quotes |
| `mapreduce/preprocessing/src/PreprocessDriver.java` | 3 | Map-only job driver |
| `mapreduce/rule_detection/src/RuleMapper.java` | 4 | Flags Amount > $5,000 |
| `mapreduce/rule_detection/src/RuleDriver.java` | 4 | Map-only job driver |
| `mapreduce/anomaly_detection/src/StatsMapper.java` | 5 | Emits Amount values for aggregation |
| `mapreduce/anomaly_detection/src/StatsReducer.java` | 5 | Computes global mean, stdDev, count |
| `mapreduce/anomaly_detection/src/StatsDriver.java` | 5 | Full MR job for statistics |
| `mapreduce/anomaly_detection/src/AnomalyMapper.java` | 5 | Loads stats, flags z-score > 3.0 |
| `mapreduce/anomaly_detection/src/AnomalyDriver.java` | 5 | Map-only job driver, passes stats path |

### Hive
| File | Description |
|------|-------------|
| `hive/create_tables.hql` | Creates `fraud` database and 3 external tables |
| `hive/queries/top_fraud_patterns.hql` | Amount stats grouped by fraud vs legit |
| `hive/queries/hourly_fraud_rate.hql` | Fraud rate per hour bucket |
| `hive/queries/amount_distribution.hql` | Fraud rate per amount range |

### Scripts
| File | Description |
|------|-------------|
| `scripts/setup_hdfs.sh` | Create HDFS dirs, upload creditcard.csv (idempotent) |
| `scripts/run_pipeline.sh` | Run all 4 MR jobs in order |
| `scripts/cleanup.sh` | Delete output dirs for re-run (preserves raw data) |

### Config
| File | Description |
|------|-------------|
| `config/hive-site.xml` | Derby metastore, HDFS warehouse path |
