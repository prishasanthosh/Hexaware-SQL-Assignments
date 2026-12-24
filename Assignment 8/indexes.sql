-- ============================================================================
-- Set 3 – Retail Inventory Reservation
-- File: indexes.sql
-- Author: Prisha Santhosh
-- Covers: Task 3 (Reporting Indexes + Execution Plan),
--         Task 4 (PK vs UNIQUE & Too-Many-Indexes Write Experiment)
-- ============================================================================

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

-- ============================================================================
-- TASK 3: Reporting Indexes & Execution Plan Verification
-- Enable "Include Actual Execution Plan" (Ctrl + M) in SSMS before running.
-- ============================================================================

-- 3a. BEFORE creating index: Order-by-Customer report
-- Expected plan: Clustered Index Scan on dbo.orders
SELECT order_id, customer_id, order_date, order_status, total_amount
FROM dbo.orders
WHERE customer_id = 1
ORDER BY order_date DESC;

-- 3b. BEFORE creating index: Stock-by-Category report
-- Expected plan: Clustered Index Scan on dbo.products
SELECT category_id, product_id, product_name, stock_qty, unit_price
FROM dbo.products
WHERE category_id = 1;

-- Create covering nonclustered indexes tailored to both reports
CREATE NONCLUSTERED INDEX IX_orders_customer_date
    ON dbo.orders (customer_id, order_date DESC)
    INCLUDE (order_status, total_amount);

CREATE NONCLUSTERED INDEX IX_products_category_stock
    ON dbo.products (category_id)
    INCLUDE (product_name, stock_qty, unit_price);

-- 3c. AFTER creating indexes: Re-run both reports
-- Expected plan: Index Seek (IX_orders_customer_date) — no Key Lookup needed!
SELECT order_id, customer_id, order_date, order_status, total_amount
FROM dbo.orders
WHERE customer_id = 1
ORDER BY order_date DESC;

-- Expected plan: Index Seek (IX_products_category_stock) — no Key Lookup needed!
SELECT category_id, product_id, product_name, stock_qty, unit_price
FROM dbo.products
WHERE category_id = 1;


-- ============================================================================
-- TASK 4A: PRIMARY KEY vs UNIQUE Index Behavior
-- ============================================================================
-- 1. PRIMARY KEY:
--    - Enforces entity integrity (unique + NOT NULL).
--    - Only ONE PK allowed per table.
--    - Defaults to CLUSTERED index in SQL Server (physically orders table rows).
-- 2. UNIQUE constraint / UNIQUE index:
--    - Enforces uniqueness, allows multiple UNIQUE indexes per table.
--    - Allows NULL (in SQL Server, at most ONE NULL per unique index column).
--    - Defaults to NONCLUSTERED index.

-- Uncomment to verify:
-- INSERT INTO dbo.customers (customer_id, customer_name, email) VALUES (5, 'Test Dup PK', 'x@example.com'); -- Fails: PK violation (id=5 ok, id=1 fails)
-- INSERT INTO dbo.customers (customer_id, customer_name, email) VALUES (10, 'Null 1', NULL); -- Fails in SQL Server because id=4 already has email=NULL!
-- INSERT INTO dbo.products (product_id, sku, product_name, category_id, unit_price, stock_qty)
--     VALUES (999, 'ELEC-101', 'Duplicate SKU', 1, 10.00, 1); -- Fails: UNIQUE violation on sku


-- ============================================================================
-- TASK 4B: "Too Many Indexes" Experiment (Write Overhead on INSERTs)
-- Compares bulk-inserting 10,000 rows into:
--   (1) A table with only a PRIMARY KEY (0 extra indexes)
--   (2) An identical table with 8 extra nonclustered indexes
-- ============================================================================

IF OBJECT_ID('dbo.write_test_minimal', 'U') IS NOT NULL DROP TABLE dbo.write_test_minimal;
IF OBJECT_ID('dbo.write_test_overindexed', 'U') IS NOT NULL DROP TABLE dbo.write_test_overindexed;

CREATE TABLE dbo.write_test_minimal (
    id INT PRIMARY KEY,
    col_a INT,
    col_b VARCHAR(40),
    col_c DECIMAL(10, 2),
    col_d DATE,
    col_e VARCHAR(40),
    col_f INT,
    col_g INT,
    col_h VARCHAR(40)
);

CREATE TABLE dbo.write_test_overindexed (
    id INT PRIMARY KEY,
    col_a INT,
    col_b VARCHAR(40),
    col_c DECIMAL(10, 2),
    col_d DATE,
    col_e VARCHAR(40),
    col_f INT,
    col_g INT,
    col_h VARCHAR(40)
);

-- Add 8 nonclustered indexes to simulate over-indexing
CREATE INDEX IX_oi_a ON dbo.write_test_overindexed (col_a);
CREATE INDEX IX_oi_b ON dbo.write_test_overindexed (col_b);
CREATE INDEX IX_oi_c ON dbo.write_test_overindexed (col_c);
CREATE INDEX IX_oi_d ON dbo.write_test_overindexed (col_d);
CREATE INDEX IX_oi_e ON dbo.write_test_overindexed (col_e);
CREATE INDEX IX_oi_f ON dbo.write_test_overindexed (col_f);
CREATE INDEX IX_oi_g ON dbo.write_test_overindexed (col_g);
CREATE INDEX IX_oi_h ON dbo.write_test_overindexed (col_h);

DECLARE @t1 DATETIME2, @t2 DATETIME2, @t3 DATETIME2, @t4 DATETIME2;

-- Measure INSERT of 10,000 rows into minimal table
SET @t1 = SYSDATETIME();
;WITH nums AS (
    SELECT TOP (10000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
)
INSERT INTO dbo.write_test_minimal
SELECT n, n % 100, CONCAT('VAL_', n), (n % 500) * 1.25,
       DATEADD(DAY, -(n % 365), CAST('2026-12-24' AS DATE)),
       CONCAT('TAG_', n % 50), n % 20, n % 10, CONCAT('CAT_', n % 5)
FROM nums;
SET @t2 = SYSDATETIME();

-- Measure INSERT of 10,000 rows into over-indexed table
SET @t3 = SYSDATETIME();
;WITH nums AS (
    SELECT TOP (10000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
)
INSERT INTO dbo.write_test_overindexed
SELECT n, n % 100, CONCAT('VAL_', n), (n % 500) * 1.25,
       DATEADD(DAY, -(n % 365), CAST('2026-12-24' AS DATE)),
       CONCAT('TAG_', n % 50), n % 20, n % 10, CONCAT('CAT_', n % 5)
FROM nums;
SET @t4 = SYSDATETIME();

SELECT
    'Minimal (PK only)' AS table_variant,
    DATEDIFF(MILLISECOND, @t1, @t2) AS insert_duration_ms
UNION ALL
SELECT
    'Over-indexed (PK + 8 NCI)',
    DATEDIFF(MILLISECOND, @t3, @t4);

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
