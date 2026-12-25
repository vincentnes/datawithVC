# Databricks notebook source
# DP-700 Episode 9 | Spark & Lakehouse Performance Demos (PySpark + Spark SQL)
# Companion code for: https://youtu.be/_ax9vjjzqpM
#
# How to use:
# 1. Attach this notebook to a Microsoft Fabric Lakehouse.
# 2. Run cells one at a time, top to bottom.
# 3. All data is synthetic and generated inside Fabric.

# COMMAND ----------
# MAGIC %md
# MAGIC ## Setup: Check Spark Runtime, V-Order Default, and Clean Slate

# COMMAND ----------
# Check Spark runtime version (new Fabric workspaces default to Runtime 2.0 / Spark 4.1)
print(spark.version)

# COMMAND ----------
# Check workspace V-Order default (false by default in new Fabric workspaces)
spark.sql("SET spark.sql.parquet.vorder.default").show(truncate=False)

# COMMAND ----------
# MAGIC %sql
# MAGIC DROP TABLE IF EXISTS sales;
# MAGIC DROP TABLE IF EXISTS small_files;

# COMMAND ----------
# MAGIC %md
# MAGIC ## Part 1: Liquid Clustering (Lakehouse Delta Table)

# COMMAND ----------
# MAGIC %sql
# MAGIC -- Create a Delta table with liquid clustering columns
# MAGIC CREATE TABLE sales (
# MAGIC   order_id    BIGINT,
# MAGIC   order_date  DATE,
# MAGIC   customer_id INT,
# MAGIC   region      STRING,
# MAGIC   amount      DECIMAL(10,2)
# MAGIC )
# MAGIC USING DELTA
# MAGIC CLUSTER BY (order_date, customer_id);

# COMMAND ----------
# Append 300,000 synthetic rows in 3 batches (writes alone do not cluster data)
from pyspark.sql import functions as F

regions = F.array(F.lit("East"), F.lit("West"), F.lit("North"), F.lit("South"))
for batch in range(3):
    df = (spark.range(batch * 100000, (batch + 1) * 100000)
          .withColumn("order_date", F.date_add(F.lit("2026-01-01"), (F.col("id") % 365).cast("int")))
          .withColumn("customer_id", (F.col("id") % 5000).cast("int"))
          .withColumn("region", F.element_at(regions, ((F.col("id") % 4) + 1).cast("int")))
          .withColumn("amount", ((F.col("id") % 500) + 1).cast("decimal(10,2)"))
          .withColumnRenamed("id", "order_id")
          .repartition(20))
    df.write.format("delta").mode("append").saveAsTable("sales")

# COMMAND ----------
# MAGIC %sql
# MAGIC -- Inspect clusteringColumns (["order_date","customer_id"]) and numFiles (60)
# MAGIC DESCRIBE DETAIL sales;

# COMMAND ----------
# MAGIC %sql
# MAGIC -- Optional row count check
# MAGIC SELECT COUNT(*) AS rows_in_sales FROM sales;

# COMMAND ----------
# MAGIC %sql
# MAGIC -- OPTIMIZE performs the actual clustering
# MAGIC OPTIMIZE sales;

# COMMAND ----------
# MAGIC %sql
# MAGIC -- Check file count after OPTIMIZE
# MAGIC DESCRIBE DETAIL sales;

# COMMAND ----------
# MAGIC %sql
# MAGIC -- Change clustering columns without rewriting existing data immediately
# MAGIC ALTER TABLE sales CLUSTER BY (region);

# COMMAND ----------
# MAGIC %sql
# MAGIC -- Apply new clustering columns on subsequent OPTIMIZE
# MAGIC OPTIMIZE sales;

# COMMAND ----------
# MAGIC %sql
# MAGIC -- Confirm updated clusteringColumns (["region"])
# MAGIC DESCRIBE DETAIL sales;

# COMMAND ----------
# MAGIC %sql
# MAGIC -- Force a full recluster of all existing data (Fabric Runtime 2.0+)
# MAGIC OPTIMIZE sales FULL;

# COMMAND ----------
# MAGIC %sql
# MAGIC -- Reference only: Z-Order and liquid clustering are incompatible on the same table.
# MAGIC -- OPTIMIZE sales ZORDER BY (order_date, customer_id);

# COMMAND ----------
# MAGIC %md
# MAGIC ## Part 2: Small Files, OPTIMIZE, and VACUUM

# COMMAND ----------
# Generate a table with many small Parquet files (40 appends x 25 partitions = 1,000 files)
spark.sql("DROP TABLE IF EXISTS small_files")
for i in range(40):
    (spark.range(i * 1000, (i + 1) * 1000)
        .withColumn("batch", F.lit(i))
        .repartition(25)
        .write.format("delta").mode("append").saveAsTable("small_files"))

# COMMAND ----------
# MAGIC %sql
# MAGIC -- Inspect numFiles before compaction (1,000 files)
# MAGIC DESCRIBE DETAIL small_files;

# COMMAND ----------
# MAGIC %sql
# MAGIC -- Compact small files into larger Parquet files
# MAGIC OPTIMIZE small_files;

# COMMAND ----------
# MAGIC %sql
# MAGIC -- Inspect numFiles after compaction (1 file)
# MAGIC DESCRIBE DETAIL small_files;

# COMMAND ----------
# MAGIC %sql
# MAGIC -- Delete a subset of rows (old files remain on disk for Delta time travel)
# MAGIC DELETE FROM small_files WHERE batch < 5;

# COMMAND ----------
# MAGIC %sql
# MAGIC -- Preview what VACUUM would remove without deleting anything
# MAGIC VACUUM small_files DRY RUN;

# COMMAND ----------
# MAGIC %sql
# MAGIC -- Attempting retention below 7 days (168 hours) fails with DELTA_VACUUM_RETENTION_PERIOD_TOO_SHORT
# MAGIC -- unless delta.retentionDurationCheck.enabled is explicitly set to false
# MAGIC VACUUM small_files RETAIN 0 HOURS;

# COMMAND ----------
# MAGIC %md
# MAGIC ## Cleanup

# COMMAND ----------
# MAGIC %sql
# MAGIC -- DROP TABLE IF EXISTS sales;
# MAGIC -- DROP TABLE IF EXISTS small_files;
