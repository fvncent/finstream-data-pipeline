# Finstream: End-to-End Modern Data Stack (Financial Services)

## 🚀 Executive Summary
Finstream is a full-scale Data Engineering pipeline simulating a commercial banking environment. It ingests real-time transaction data, captures changes (CDC), and builds a regulatory-grade Data Warehouse capable of "Time Travel" (SCD Type 2) analysis.

Unlike standard ETL projects that ingest static CSVs, this project simulates a **live application database (OLTP)** that overwrites data in real-time, forcing the Data Warehouse to engineer its own history tracking and auditing layers.

## 🏗️ Architecture
**Source (OLTP)** → **Ingestion (CDC)** → **Data Lake** → **Warehouse (OLAP)** → **Transformation**

1.  **Source:** AWS RDS (PostgreSQL) populated by a custom Python "Chaos Generator" script.
2.  **Ingestion:** AWS DMS (Database Migration Service) captures changes via WAL logs.
3.  **Data Lake:** AWS S3 (Raw CSV landing zone).
4.  **Warehouse:** Snowflake (Auto-ingestion via Snowpipe).
5.  **Transformation:** dbt Core (Medallion Architecture + SCD Type 2 Snapshots).

## 🛠️ Tech Stack
* **Infrastructure:** AWS (RDS, DMS, S3)
* **Warehouse:** Snowflake
* **Transformation:** dbt Core (SQL + Jinja)
* **Language:** Python 3.10 (Faker, Psycopg2)
* **Orchestration:** Event-Driven (S3 Events -> SQS -> Snowpipe)

## 🔑 Key Features
* **SCD Type 2 History:** Tracks customer credit score and address changes over time using dbt Snapshots, even when the source system overwrites them.
* **CDC (Change Data Capture):** Uses AWS DMS to replicate database events (Insert/Update/Delete) without performance impact on the source.
* **Medallion Architecture:**
    * **Bronze:** Raw, untyped data (String-only).
    * **Silver:** Cleaned, casted (Decimal/Date), and standardized.
    * **Gold:** Star Schema (Fact/Dim) optimized for BI tools.
* **Historical Backfill:** Python generator simulates 10 years of historical banking data (2015-present) to enable immediate trend analysis.

## 📊 Data Model
The project moves from a normalized 3NF schema (Source) to a Star Schema (Gold Layer):
* **Fact Table:** `fact_transactions` (Joins transactions, accounts, and branches).
* **Dimensions:** `dim_users_history` (Versioned user profiles).

