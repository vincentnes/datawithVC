-- DP-700 Episode 9 | Fabric Warehouse Result-Set Caching & Statistics (T-SQL)
-- Companion code for: https://youtu.be/_ax9vjjzqpM
--
-- How to use:
-- 1. Open a SQL query editor in a Microsoft Fabric Warehouse.
-- 2. Run the Setup block once to create dbo.SalesFact (1,000,000 synthetic rows).
-- 3. Highlight and run each query section separately, checking both Results and Messages tabs.
--
-- SAFETY WARNING:
-- Do NOT run "ALTER DATABASE CURRENT SET VORDER = OFF;" on a Warehouse you want to keep.
-- Disabling V-Order is irreversible. It is shown commented out at the bottom for reference only.

-------------------------------------------------------------------------------
-- 1. Setup: Create a 1,000,000-row table (exceeds the 100,000-row cache threshold)
-------------------------------------------------------------------------------
IF OBJECT_ID('dbo.gen_n100', 'U') IS NOT NULL DROP TABLE dbo.gen_n100;
CREATE TABLE dbo.gen_n100 (n INT NOT NULL);
INSERT INTO dbo.gen_n100 (n) VALUES
       (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13),(14),(15),(16),(17),(18),(19),(20),
       (21),(22),(23),(24),(25),(26),(27),(28),(29),(30),(31),(32),(33),(34),(35),(36),(37),(38),(39),(40),
       (41),(42),(43),(44),(45),(46),(47),(48),(49),(50),(51),(52),(53),(54),(55),(56),(57),(58),(59),(60),
       (61),(62),(63),(64),(65),(66),(67),(68),(69),(70),(71),(72),(73),(74),(75),(76),(77),(78),(79),(80),
       (81),(82),(83),(84),(85),(86),(87),(88),(89),(90),(91),(92),(93),(94),(95),(96),(97),(98),(99),(100);

IF OBJECT_ID('dbo.SalesFact', 'U') IS NOT NULL DROP TABLE dbo.SalesFact;

CREATE TABLE dbo.SalesFact (
    SaleID     INT           NOT NULL,
    CustomerID INT           NOT NULL,
    Region     VARCHAR(10)   NOT NULL,
    Amount     DECIMAL(10,2) NOT NULL
);

INSERT INTO dbo.SalesFact (SaleID, CustomerID, Region, Amount)
SELECT TOP (1000000)
       ROW_NUMBER() OVER (ORDER BY (SELECT NULL))                       AS SaleID,
       ABS(CHECKSUM(NEWID())) % 20000                                   AS CustomerID,
       CASE ABS(CHECKSUM(NEWID())) % 4 WHEN 0 THEN 'East' WHEN 1 THEN 'West'
            WHEN 2 THEN 'North' ELSE 'South' END                        AS Region,
       CAST((ABS(CHECKSUM(NEWID())) % 50000) / 100.0 AS DECIMAL(10,2))  AS Amount
FROM dbo.gen_n100 a
CROSS JOIN dbo.gen_n100 b
CROSS JOIN dbo.gen_n100 c;   -- 100 x 100 x 100 = 1,000,000 rows

SELECT COUNT(*) AS rows_in_salesfact FROM dbo.SalesFact;

-------------------------------------------------------------------------------
-- 2. Check Warehouse Defaults (Result-Set Caching & V-Order)
-------------------------------------------------------------------------------
SELECT name, is_result_set_caching_on
FROM sys.databases
WHERE database_id = DB_ID();

SELECT [name], [is_vorder_enabled]
FROM sys.databases
WHERE database_id = DB_ID();

-------------------------------------------------------------------------------
-- 3. Result-Set Caching: First Run vs. Second Run
-------------------------------------------------------------------------------
-- Run 1: Populates the result-set cache (assuming the query qualifies)
SELECT Region, COUNT(*) AS Sales, SUM(Amount) AS TotalAmount
FROM dbo.SalesFact
GROUP BY Region;

-- Run 2: Run the exact same query again and check the Messages tab for:
-- "Result set cache was used."
SELECT Region, COUNT(*) AS Sales, SUM(Amount) AS TotalAmount
FROM dbo.SalesFact
GROUP BY Region;

-------------------------------------------------------------------------------
-- 4. Runtime Constant Contrast: GETDATE() Prevents Result-Set Caching
-------------------------------------------------------------------------------
-- Run this statement twice and check the Messages tab: no cache-used line appears
SELECT Region, COUNT(*) AS Sales, SUM(Amount) AS TotalAmount, GETDATE() AS RunAt
FROM dbo.SalesFact
GROUP BY Region;

-------------------------------------------------------------------------------
-- 5. Optional: Query Insights Verification (can lag ~15 minutes)
-------------------------------------------------------------------------------
-- result_cache_hit values: 2 = cache hit, 1 = cache created, 0 = not applicable
SELECT TOP (20) start_time, result_cache_hit, LEFT(command, 120) AS command_start
FROM queryinsights.exec_requests_history
WHERE command LIKE '%TotalAmount%'
ORDER BY start_time DESC;

-------------------------------------------------------------------------------
-- 6. Auto-Created Statistics (_WA_Sys_*)
-------------------------------------------------------------------------------
SELECT s.name AS stats_name, s.auto_created, s.user_created, c.name AS column_name
FROM sys.stats AS s
JOIN sys.stats_columns AS sc ON s.object_id = sc.object_id AND s.stats_id = sc.stats_id
JOIN sys.columns AS c ON sc.object_id = c.object_id AND sc.column_id = c.column_id
WHERE s.object_id = OBJECT_ID('dbo.SalesFact')
ORDER BY s.name;

-- Optional: create manual single-column statistics with FULLSCAN
-- CREATE STATISTICS SalesFact_CustomerID_FullScan ON dbo.SalesFact (CustomerID) WITH FULLSCAN;

-------------------------------------------------------------------------------
-- Reference Only (DO NOT RUN — irreversible!)
-------------------------------------------------------------------------------
-- ALTER DATABASE CURRENT SET VORDER = OFF;

-------------------------------------------------------------------------------
-- Cleanup
-------------------------------------------------------------------------------
-- DROP TABLE dbo.SalesFact;
-- DROP TABLE dbo.gen_n100;
