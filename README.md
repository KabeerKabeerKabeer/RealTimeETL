# Near-Real-Time Data Warehouse & HYBRIDJOIN ETL Pipeline

A multi-threaded streaming ETL pipeline and analytical Data Warehouse built in **Python** and **MySQL**, implementing the **HYBRIDJOIN** stream-reconciliation algorithm to join a **550,000-row** transactional stream against disk-backed master tables in near-real-time—eliminating a **152-hour** naive batch-processing bottleneck.

---

## Key Highlights
- **HYBRIDJOIN Implementation (`hybridjoin.py`):** Streams incoming transactional records into an in-memory hash table paired with a FIFO queue and disk-partition probe loop (`w`-partition loading), balancing memory footprint and disk I/O throughput.
- **Multi-Threaded Producer–Consumer Architecture:** Decouples stream ingestion from disk probing and warehouse loading to keep throughput steady under continuous transaction bursts.
- **MD5 Partitioning & Star Schema (`CreateSchema.sql`, `partioncreation.py`):** Organizes analytical facts and dimensions into a clean MySQL Star Schema optimized for OLAP aggregations and business intelligence queries.
- **Performance Impact:** Reduced end-to-end stream reconciliation time from a projected **152-hour bottleneck** to near-real-time execution across **550,000 transactional records**.

---

## Repository Structure
- `hybridjoin.py` — Multi-threaded HYBRIDJOIN stream-join & warehouse loader
- `partioncreation.py` — MD5-based master-table disk partitioning script
- `CreateSchema.sql` — MySQL Star Schema DDL (fact & dimension tables)
- `DWH_Report.pdf` — Full architecture, benchmark analysis, and OLAP query report

---

## Tech Stack
`Python` · `MySQL` · `SQL` · `Multi-threading` · `Star Schema Modeling` · `ETL Pipelines`
