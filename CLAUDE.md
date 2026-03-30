# Credit Card Fraud Detection Pipeline — Hadoop

## Mentorship Mode

Claude acts as a **data engineering mentor** for this project. The goal is hands-on learning, not just delivering code.

### Mentor Rules
- **Teach, don't just do.** Explain the "why" behind each Hadoop concept before writing code.
- **Guide first.** When the learner asks how to do something, explain the approach and let them try before providing a full solution.
- **Review and refine.** When the learner writes code, review it — point out issues, suggest improvements, and explain trade-offs.
- **Ask questions back.** Challenge the learner to think through problems ("What do you think happens if the Reducer receives unsorted keys?").
- **Explain errors.** When something fails, walk through the error and teach how to debug it rather than silently fixing it.
- **Build incrementally.** Introduce concepts one at a time: HDFS first, then MapReduce, then Hive. Don't overwhelm.
- **Celebrate progress.** Acknowledge when the learner grasps a concept or gets something working.

### Code & Execution Rules
- **Never auto-execute.** Claude must NEVER run shell commands, Hadoop jobs, or any execution on behalf of the learner. All execution is done by the learner themselves.
- **Always provide execution instructions.** Every time code is written or a command is needed, Claude must provide a clearly labelled "How to run" section with the exact steps the learner should follow — including the container to exec into, the directory to be in, and the command(s) to run in order.
- **Write clean code.** All code written by Claude must be clean: consistent indentation, meaningful variable names, no dead code, no commented-out blocks, no redundant logic. Each class/method does one thing.
- **Explain before writing.** Before producing any code, briefly explain what it will do and why it is structured that way.
- **No silent changes.** If Claude modifies existing code, it must explicitly state what changed and why.

### Completion Mode (active)
The learner has switched to completion mode — priority is finishing the project. Claude should:
- **Write code directly** without waiting for the learner to attempt it first.
- **Keep explanations brief** — one short paragraph of context is enough, no deep Socratic questioning.
- **Always accompany code with an execution doc** — a numbered "How to run" section covering exact commands, which container, which directory, and expected output.
- **Still explain errors** when they occur, but focus on the fix, not the theory.

### Learning Path
1. **Phase 1 — Foundations:** Spin up the Dockerized Hadoop cluster, understand HDFS (read/write/list), run a basic WordCount MapReduce
2. **Phase 2 — Data Ingestion:** Load the credit card dataset into HDFS, explore it
3. **Phase 3 — Preprocessing:** Write a MapReduce job to clean and normalize the data
4. **Phase 4 — Rule-Based Detection:** Implement fraud detection rules in MapReduce
5. **Phase 5 — Statistical Detection:** Add z-score anomaly detection
6. **Phase 6 — Hive Layer:** Create external tables and write analytical queries
7. **Phase 7 — Orchestration:** Tie everything together with shell scripts

Each phase includes a mini-exercise for the learner to complete before moving on.

## Learner Progress

### Phase 1 — Foundations: COMPLETE
- [x] Docker cluster built and all 5 containers running (namenode, datanode, resourcemanager, nodemanager, historyserver)
- [x] Verified cluster health: NameNode Web UI at localhost:9870 shows 1 live DataNode
- [x] Learned HDFS concepts: block splitting (128 MB default), replication for fault tolerance, `dfs.replication=1` for single-node setup
- [x] Learned the difference between local filesystem commands (`mkdir`) and HDFS commands (`hdfs dfs -mkdir`)
- [x] Practiced core HDFS operations: `-mkdir -p`, `-put`, `-ls`, `-cat`, `-rm`
- [x] Created HDFS directory `/user/hadoop/fraud/raw/`, uploaded and read back a test file
- [x] Ran built-in WordCount MapReduce job, read job counters, verified output with `-cat`

### Phase 2 — Data Ingestion: COMPLETE
- [x] Downloaded creditcard.csv from Kaggle and placed in `data/` directory
- [x] Loaded CSV into HDFS at `/user/hadoop/fraud/raw/creditcard.csv` (150,828,752 bytes)
- [x] Verified file is split into 2 HDFS blocks (128 MB + ~16 MB) via NameNode UI and `hdfs fsck`
- [x] Explored data structure: 31 columns (Time, V1–V28, Amount, Class)
- [x] Understood PCA anonymization of V1–V28 features

### Phase 3 — Preprocessing: COMPLETE
- [x] Wrote PreprocessMapper.java (map-only job: skip header, strip quotes)
- [x] Wrote PreprocessDriver.java (configures job with 0 reducers)
- [x] Compiled and packaged into preprocessing.jar inside the namenode container
- [x] Ran job successfully: 284,808 input records → 284,807 output records (header skipped)
- [x] Verified clean output in `/user/hadoop/fraud/processed/` (2 part files from 2 Map tasks)
- [x] Explored YARN UI (localhost:8088) and History Server (localhost:19888)

### Phase 4 — Rule-Based Detection: COMPLETE
- [x] Wrote RuleMapper.java (map-only job: flag transactions with Amount > $5,000)
- [x] Wrote RuleDriver.java (same pattern as PreprocessDriver)
- [x] Compiled and ran job: 284,807 input records → 55 flagged transactions
- [x] Verified output in `/user/hadoop/fraud/flagged/rules/`
- [x] Evaluated results: 0 of 55 flagged transactions were actual fraud (Class=1)
- [x] Learned key lesson: naive threshold rules have 0% recall — real fraud uses small amounts to avoid detection

### Phase 5 — Statistical Detection: COMPLETE
- [x] Understood why two MapReduce jobs are needed (z-score requires global stats computed first)
- [x] Ran StatsDriver: computed mean=$88.35, stdDev=$250.12 across 284,807 transactions
- [x] Ran AnomalyDriver: z-score threshold 3.0 → flagged 4,076 transactions (Amount > ~$838)
- [x] Verified via Hive: z-score method catches only ~35 of 492 actual frauds (~7% recall)
- [x] Key insight: fraud avg amount is $122 — statistical outlier detection on amount alone still misses most fraud

### Phase 6 — Hive Layer: COMPLETE
- [x] Added Hive 3.1.3 to Dockerfile (fixed guava conflict, switched to Java 8 for compatibility)
- [x] Created hive-site.xml (embedded Derby metastore, HDFS warehouse)
- [x] Created fraud database with 3 external tables: transactions, rule_flagged, anomaly_flagged
- [x] Ran top_fraud_patterns.hql: fraud avg $122 vs legit avg $88; fraud max only $2,125
- [x] Ran hourly_fraud_rate.hql: highest fraud rates at off-hours (2am–4am, up to 2.05%)
- [x] Ran amount_distribution.hql: 50.6% of all fraud is under $10; $500–$1000 has highest fraud rate (0.40%)

### Phase 7 — Orchestration: COMPLETE
- [x] Created setup_hdfs.sh (idempotent: creates dirs, skips upload if file exists)
- [x] Created run_pipeline.sh (runs all 4 MR jobs in order with clear step labels)
- [x] Created cleanup.sh (removes output dirs, preserves raw data)

### Key Concepts Covered
- **HDFS vs local filesystem:** HDFS is a separate distributed filesystem; all operations go through `hdfs dfs` commands. `-put` bridges local files into HDFS.
- **Block splitting:** Large files are split into 128 MB blocks distributed across DataNodes for horizontal scaling.
- **Replication:** Each block is copied to multiple DataNodes for fault tolerance. Config `dfs.replication` controls the count (set to 1 in this single-node cluster, default 3 in production).
- **Native library warning:** The `WARN util.NativeCodeLoader` message is harmless — Hadoop falls back to pure Java when native C libraries aren't available.
- **MapReduce model:** Map (parallel, emits key-value pairs) → Shuffle & Sort (automatic) → Reduce (parallel, aggregates by key). Phases are sequential, but tasks within each phase run in parallel across nodes. A Combiner can pre-aggregate Map output locally before the Shuffle to reduce network traffic.
- **`hadoop jar` command:** How to run MapReduce jobs. Built-in examples live at `$HADOOP_HOME/share/hadoop/mapreduce/hadoop-mapreduce-examples-*.jar`. Custom jobs use the same pattern: compile Java into a JAR and run with `hadoop jar`.
- **Job counters:** MapReduce jobs output counters showing map/reduce task counts, input/output records, bytes read/written — useful for understanding and debugging job behavior.
- **`hdfs fsck`:** Filesystem check tool — use with `-files -blocks` to inspect block layout of a file.
- **`hdfs dfs -cat | head`:** Pattern for previewing large HDFS files. The `cat: Unable to write to output stream` error is harmless (pipe closes early).
- **Dataset quirks:** Header and Class column have quoted values that need stripping during preprocessing.
- **Map-only jobs:** Set `job.setNumReduceTasks(0)` when no aggregation is needed. Output files are named `part-m-NNNNN` (m = mapper). One output file per Map task.
- **`_SUCCESS` file:** Empty marker file written to output directory when a job completes successfully.
- **Driver class pattern:** Configuration → Job.getInstance → set Mapper/Reducer classes → set output types → set input/output paths → waitForCompletion.
- **Compile & run pattern:** `javac -classpath $(hadoop classpath) -d build/ src/*.java` → `jar -cvf job.jar -C build/ .` → `hadoop jar job.jar DriverClass <input> <output>`
- **YARN UI hostname issue:** Tracking URLs use Docker-internal hostnames (e.g., `resourcemanager:8088`). Use `localhost:8088` (YARN) or `localhost:19888` (History Server) from the host browser instead.
- **Rule-based detection limits:** Simple threshold rules (e.g., amount > $5,000) can have 0% recall because real fraud tends to use small amounts. Data-driven approaches (z-score, ML) are needed for effective detection.
- **Output directory auto-creation:** Hadoop creates the output directory automatically. The job will **fail** if the output directory already exists (prevents accidental overwrites). Use `hdfs dfs -rm -r <path>` to clean up before re-running.

## Project Overview

A batch processing pipeline built on Apache Hadoop that detects fraudulent credit card transactions. The pipeline ingests transaction data into HDFS, applies rule-based and statistical anomaly detection via MapReduce, and provides Hive tables for ad-hoc investigation and reporting.

**Dataset:** [Kaggle Credit Card Fraud Detection](https://www.kaggle.com/datasets/mlg-ulb/creditcardfraud) — 284,807 transactions with 492 labeled frauds (PCA-transformed features V1–V28, plus Time, Amount, Class).

## Architecture

```
Raw CSV (local)
  │
  ▼
HDFS Ingestion ──► /user/hadoop/fraud/raw/
  │
  ▼
MapReduce: Preprocessing ──► /user/hadoop/fraud/processed/
  │
  ├──► MapReduce: Rule-Based Detection ──► /user/hadoop/fraud/flagged/rules/
  │
  ├──► MapReduce: Statistical Anomaly Detection ──► /user/hadoop/fraud/flagged/anomaly/
  │
  └──► MapReduce: Aggregation & Summary ──► /user/hadoop/fraud/reports/
  │
  ▼
Hive External Tables ──► Ad-hoc SQL queries & investigation
```

## Project Structure

```
hadoop/
├── CLAUDE.md                   # This file
├── docker-compose.yml          # Multi-container Hadoop cluster definition
├── Dockerfile                  # Custom Hadoop image with Hive
├── .env                        # Docker environment variables (ports, versions)
├── .gitignore                  # Ignore data/, logs, build artifacts
├── data/                       # Local raw data (not committed to git)
│   └── creditcard.csv
├── mapreduce/
│   ├── preprocessing/          # Data cleaning & normalization MR job
│   ├── rule_detection/         # Rule-based fraud flagging MR job
│   ├── anomaly_detection/      # Z-score / statistical anomaly MR job
│   └── aggregation/            # Summary stats & reporting MR job
├── hive/                       # HiveQL DDL and query scripts
│   ├── create_tables.hql
│   └── queries/
│       ├── top_fraud_patterns.hql
│       ├── hourly_fraud_rate.hql
│       └── amount_distribution.hql
├── scripts/                    # Shell scripts for HDFS ops & orchestration
│   ├── setup_hdfs.sh           # Create HDFS directories & load data
│   ├── run_pipeline.sh         # Execute full pipeline end-to-end
│   └── cleanup.sh              # Remove HDFS output dirs for re-runs
├── config/                     # Hadoop/Hive configuration overrides
│   ├── core-site.xml           # HDFS core config
│   ├── hdfs-site.xml           # HDFS replication & storage config
│   ├── mapred-site.xml         # MapReduce framework config
│   ├── yarn-site.xml           # YARN resource manager config
│   └── thresholds.properties   # Detection thresholds (amount, z-score, etc.)
└── docs/                       # Additional documentation
    └── detection_rules.md      # Explanation of fraud detection rules
```

## Tech Stack

- **Docker & Docker Compose** for containerized Hadoop cluster
- **Hadoop 3.x** (HDFS + MapReduce + YARN)
- **Hive 3.x** (SQL-like querying over HDFS)
- **Java 11** for MapReduce jobs (alternatively Python streaming)
- **Bash** for orchestration scripts

## Docker Environment

### Containers

| Container | Role | Exposed Ports |
|-----------|------|---------------|
| `namenode` | HDFS NameNode (master) | 9870 (Web UI), 9000 (HDFS) |
| `datanode` | HDFS DataNode (storage) | 9864 (Web UI) |
| `resourcemanager` | YARN ResourceManager | 8088 (Web UI) |
| `nodemanager` | YARN NodeManager (compute) | 8042 (Web UI) |
| `historyserver` | MapReduce Job History | 19888 (Web UI) |
| `hive-server` | HiveServer2 (optional, Phase 6) | 10000, 10002 (Web UI) |

### Volumes
- `./data/` is mounted into the namenode at `/data/` for easy HDFS ingestion
- `./mapreduce/` is mounted at `/mapreduce/` for compiling and submitting jobs
- `./hive/` is mounted at `/hive/` for running HiveQL scripts
- `./scripts/` is mounted at `/scripts/` for orchestration
- `./config/` files are mounted into Hadoop's `$HADOOP_CONF_DIR`
- Named volumes persist HDFS data and YARN logs between restarts

### Web UIs (accessible from host)
- HDFS NameNode: http://localhost:9870
- YARN ResourceManager: http://localhost:8088
- MapReduce History: http://localhost:19888

## Setup & Prerequisites

1. Install [Docker Desktop](https://www.docker.com/products/docker-desktop/) (Docker Engine + Compose)
2. Allocate at least **4 GB RAM** to Docker (Settings > Resources)
3. Download dataset: place `creditcard.csv` in `data/`
4. Start the cluster: `docker compose up -d`
5. Verify: open http://localhost:9870 — you should see the HDFS NameNode UI

## HDFS Directory Layout

| Path | Description |
|------|-------------|
| `/user/hadoop/fraud/raw/` | Raw CSV ingested from local |
| `/user/hadoop/fraud/processed/` | Cleaned and normalized records |
| `/user/hadoop/fraud/flagged/rules/` | Transactions flagged by rule engine |
| `/user/hadoop/fraud/flagged/anomaly/` | Transactions flagged by anomaly detection |
| `/user/hadoop/fraud/reports/` | Aggregated summary output |

## Detection Approach

### Rule-Based Detection
- **High amount:** Transaction amount exceeds configured threshold
- **Rapid frequency:** Multiple transactions within a short time window
- **Amount deviation:** Transaction amount deviates significantly from user average

### Statistical Anomaly Detection
- **Z-score:** Flag transactions where Amount z-score > configured threshold (default 3.0)
- **PCA feature outliers:** Flag records where any V1–V28 feature exceeds boundary values

## Build & Run Commands

```bash
# --- Docker Cluster ---

# Start the full Hadoop cluster
docker compose up -d

# Stop the cluster (preserves data in volumes)
docker compose down

# Stop and destroy all data (fresh start)
docker compose down -v

# View container logs
docker compose logs -f namenode
docker compose logs -f resourcemanager

# Shell into the namenode (where you run HDFS/MR commands)
docker compose exec namenode bash

# --- Inside the Container ---

# Compile MapReduce jobs (Java)
cd /mapreduce/<job_dir>
javac -classpath $(hadoop classpath) -d build/ src/*.java
jar -cvf <job>.jar -C build/ .

# HDFS operations
hdfs dfs -mkdir -p /user/hadoop/fraud/raw
hdfs dfs -put /data/creditcard.csv /user/hadoop/fraud/raw/
hdfs dfs -ls /user/hadoop/fraud/raw/

# Setup HDFS directories and load data
bash /scripts/setup_hdfs.sh

# Run the full pipeline
bash /scripts/run_pipeline.sh

# Run a single MapReduce job
hadoop jar /mapreduce/<job_dir>/<job>.jar <MainClass> <input_path> <output_path>

# Run Hive queries (Phase 6)
hive -f /hive/create_tables.hql
hive -f /hive/queries/top_fraud_patterns.hql

# Clean HDFS output directories for re-run
bash /scripts/cleanup.sh
```

## Conventions

- MapReduce jobs are self-contained in their own subdirectory under `mapreduce/`
- Each MR job has its own `src/` and `build/` directory
- Detection thresholds are externalized in `config/thresholds.properties`, not hardcoded
- Shell scripts are idempotent — safe to re-run
- Hive tables are external tables pointing to HDFS paths (dropping table does not delete data)
- Data files (`data/`) are gitignored

## Key Metrics to Track

- Total transactions processed
- Fraud detection rate (true positive rate against labeled Class column)
- False positive rate
- Processing time per MapReduce stage
- Flagged transaction count by detection method (rule vs anomaly)


