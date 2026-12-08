/* =====================================================================
   Snowflake: CACHING
   - Caching is the mechanism by which Snowflake temporarily stores
     previously computed results, data or metadata, so that repeated
     or similar queries run faster and cost fewer credits.
   - Three types of cache:
       1. Query Result Cache
       2. Virtual Warehouse Cache (Local Disk Cache)
       3. Metadata Cache
   ===================================================================== */

USE DATABASE learning;
USE SCHEMA learning_schema;

-- Table used in this script (created in an earlier script)
SELECT * FROM EMPLOYEES;



/* =====================================================================
   1. QUERY RESULT CACHE
   - Stores the complete result set of a previously executed query.
   - Stored in the Cloud Services layer (shared across warehouses).
   - Reused only when ALL of these are true:
       * The query text is the same as the earlier query.
       * The underlying table data has not changed.
       * The query has no non-deterministic functions
         (such as CURRENT_TIMESTAMP(), RANDOM(), UUID_STRING()).
       * The user has the privileges needed to run the query.
   - A result stays reusable for 24 hours. Each reuse resets the
     24 hours, up to a maximum of 31 days from the first run.
   - A cache hit uses NO virtual warehouse, so it costs no credits.
   - If the table data changes, the next run executes as a new query
     on the warehouse.
   ===================================================================== */

-- First run: executed on the warehouse
SELECT * FROM EMPLOYEES;    -- 387 ms

-- Second run (same query): served from the result cache
SELECT * FROM EMPLOYEES;    -- 97 ms, no warehouse used

-- Same test with a filter: run the IDENTICAL query twice
SELECT EMPID, EMPNAME FROM EMPLOYEES WHERE EMPID = 102;    -- first run
SELECT EMPID, EMPNAME FROM EMPLOYEES WHERE EMPID = 102;    -- second run, result cache hit

-- Turn the result cache off for testing (applies to the current session)
ALTER SESSION SET USE_CACHED_RESULT = FALSE;
-- Turn it back on
ALTER SESSION SET USE_CACHED_RESULT = TRUE;


/* =====================================================================
   2. VIRTUAL WAREHOUSE CACHE (Local Disk Cache)
   - Stores the raw data (micro-partitions) that a warehouse reads
     from the storage layer while running queries.
   - Stored on the local disk/memory of the virtual warehouse.
   - Works only for the warehouse that ran the query.
   - Different queries can benefit, as long as they read the same
     micro-partitions.
   - Cleared when the warehouse is suspended, so the next query has to
     read from the storage layer again.
   - Trade-off: a very short AUTO_SUSPEND saves credits but loses the
     cache.
   ===================================================================== */

-- Disable the result cache so the warehouse cache effect is visible
ALTER SESSION SET USE_CACHED_RESULT = FALSE;

-- First run: reads micro-partitions from the storage layer
SELECT * FROM EMPLOYEES WHERE EMPID IN (101, 102, 103, 104, 105);   -- 467 ms

-- Different query on the same data: reads from the warehouse cache
SELECT * FROM EMPLOYEES WHERE EMPID = 101;                          -- 99 ms

-- Check in Query Profile: "Percentage scanned from cache"

-- Suspending the warehouse clears its cache
-- ALTER WAREHOUSE <your_warehouse> SUSPEND;
-- ALTER WAREHOUSE <your_warehouse> RESUME;

ALTER SESSION SET USE_CACHED_RESULT = TRUE;


/* =====================================================================
   3. METADATA CACHE
   - Stores statistical information about tables and micro-partitions,
     such as row counts, MIN and MAX values, and distinct counts.
   - Stored in the Cloud Services layer.
   - Some queries are answered from metadata alone, with no warehouse.
   - Works only for simple queries with no filter (no WHERE clause).
   ===================================================================== */

SELECT COUNT(*) FROM EMPLOYEES;            -- answered from metadata
SELECT MIN(EMPID), MAX(EMPID) FROM EMPLOYEES;   -- answered from metadata
SHOW TABLES;                               -- metadata operation, no warehouse needed


/* =====================================================================
   CACHE SUMMARY

   | Cache               | Stores                     | Layer            | Cleared when                |
   |---------------------|----------------------------|------------------|-----------------------------|
   | Query Result Cache  | Final query results        | Cloud Services   | 24 hours (max 31 days),     |
   |                     |                            |                  | or data changes             |
   | Warehouse Cache     | Raw micro-partition data   | Virtual Warehouse| Warehouse suspended         |
   | Metadata Cache      | Table/partition statistics | Cloud Services   | Table data changes          |
   ===================================================================== */
