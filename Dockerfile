# ==============================================================================
# Hadoop 3.3.6 Base Image
# ==============================================================================
# All containers (namenode, datanode, resourcemanager, etc.) use this same image.
# Each container runs a different Hadoop daemon via the entrypoint script.
#
# Why build our own image instead of using a pre-built one?
# - Full control over versions and configuration
# - You can see exactly what's installed (important for learning)
# - Easy to add tools later (Hive, Python, etc.)
# ==============================================================================

FROM eclipse-temurin:8-jdk-jammy

# ---------- System dependencies ----------
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    ssh \
    pdsh \
    netcat-openbsd \
    procps \
    python3 \
    && rm -rf /var/lib/apt/lists/*

# ---------- Hadoop installation ----------
ENV HADOOP_VERSION=3.3.6
ENV HADOOP_HOME=/opt/hadoop
ENV HADOOP_CONF_DIR=/opt/hadoop/etc/hadoop
ENV PATH=$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$PATH

# Download and extract Hadoop
RUN curl -fsSL https://archive.apache.org/dist/hadoop/common/hadoop-${HADOOP_VERSION}/hadoop-${HADOOP_VERSION}.tar.gz \
    | tar -xz -C /opt/ \
    && mv /opt/hadoop-${HADOOP_VERSION} ${HADOOP_HOME}

# ---------- Java home (required by Hadoop) ----------
ENV JAVA_HOME=/opt/java/openjdk
RUN echo "export JAVA_HOME=${JAVA_HOME}" >> ${HADOOP_CONF_DIR}/hadoop-env.sh

# ---------- Hive installation ----------
ENV HIVE_VERSION=3.1.3
ENV HIVE_HOME=/opt/hive
ENV PATH=$HIVE_HOME/bin:$PATH

RUN curl -fsSL https://archive.apache.org/dist/hive/hive-${HIVE_VERSION}/apache-hive-${HIVE_VERSION}-bin.tar.gz \
    | tar -xz -C /opt/ \
    && mv /opt/apache-hive-${HIVE_VERSION}-bin ${HIVE_HOME}

# Hive ships with guava-19.0.jar but Hadoop 3.x requires guava-27.0-jre.jar.
# The version mismatch causes NoSuchMethodError at runtime — fix by swapping jars.
RUN rm ${HIVE_HOME}/lib/guava-19.0.jar \
    && cp ${HADOOP_HOME}/share/hadoop/common/lib/guava-27.0-jre.jar ${HIVE_HOME}/lib/

# Directory for the embedded Derby metastore database
RUN mkdir -p /opt/hive_metastore

# ---------- Copy Hadoop configuration ----------
COPY config/core-site.xml ${HADOOP_CONF_DIR}/core-site.xml
COPY config/hdfs-site.xml ${HADOOP_CONF_DIR}/hdfs-site.xml
COPY config/mapred-site.xml ${HADOOP_CONF_DIR}/mapred-site.xml
COPY config/yarn-site.xml ${HADOOP_CONF_DIR}/yarn-site.xml

# ---------- Copy Hive configuration ----------
COPY config/hive-site.xml ${HIVE_HOME}/conf/hive-site.xml

# ---------- Create data directories ----------
RUN mkdir -p /hadoop/dfs/name /hadoop/dfs/data /hadoop/logs

# ---------- Entrypoint ----------
COPY scripts/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
