-- ============================================================================
-- Set 3 – Retail Inventory Reservation
-- File: reservation.sql
-- Author: Prisha Santhosh
-- Covers: Task 1 (Reservation Tx & Rollback), Task 2 (Lost Update),
--         Task 5 (SNAPSHOT vs READ COMMITTED)
-- ============================================================================

-- ============================================================================
-- TASK 1: Atomic Reservation Transaction + Rollback on Insufficient Stock
-- ============================================================================
-- Helper stored procedure: reserves stock, creates order & order line,
-- and rolls back everything if stock is insufficient or payment fails.

CREATE OR ALTER PROCEDURE dbo.usp_PlaceOrderAndReserveStock
    @CustomerId INT,
    @ProductId  INT,
    @Qty        INT,
    @SimulatePaymentFailure BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @UnitPrice DECIMAL(10, 2);
    DECLARE @CurrentStock INT;
    DECLARE @NewOrderId INT;

    BEGIN TRY
        BEGIN TRAN;

        -- Lock the product row exclusively for update until commit/rollback
        SELECT
            @UnitPrice = unit_price,
            @CurrentStock = stock_qty
        FROM dbo.products WITH (UPDLOCK, ROWLOCK)
        WHERE product_id = @ProductId;

        IF @UnitPrice IS NULL
            THROW 50001, 'Product does not exist.', 1;

        IF @CurrentStock < @Qty
            THROW 50002, 'Insufficient stock. Order reservation rolled back.', 1;

        -- 1) Decrement stock
        UPDATE dbo.products
        SET stock_qty = stock_qty - @Qty
        WHERE product_id = @ProductId;

        -- 2) Insert order header
        INSERT INTO dbo.orders (customer_id, order_status, total_amount)
        VALUES (@CustomerId, 'PENDING', @UnitPrice * @Qty);

        SET @NewOrderId = SCOPE_IDENTITY();

        -- 3) Insert order line
        INSERT INTO dbo.order_items (order_id, product_id, quantity, unit_price)
        VALUES (@NewOrderId, @ProductId, @Qty, @UnitPrice);

        -- 4) Log reservation
        INSERT INTO dbo.inventory_log (product_id, change_qty, reason)
        VALUES (@ProductId, -@Qty, CONCAT('RESERVED_ORDER_', @NewOrderId));

        -- Simulate payment gateway failure -> release stock via ROLLBACK
        IF @SimulatePaymentFailure = 1
            THROW 50003, 'Payment failed. Releasing reserved stock.', 1;

        UPDATE dbo.orders
        SET order_status = 'PAID'
        WHERE order_id = @NewOrderId;

        COMMIT TRAN;
        PRINT CONCAT('SUCCESS: Order ', @NewOrderId, ' placed and stock reserved.');
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRAN;

        PRINT CONCAT('ROLLBACK: ', ERROR_MESSAGE());
    END CATCH
END;
GO

-- --- PROOF 1A: Successful reservation (product 101 has stock_qty = 10) ---
SELECT product_id, stock_qty AS stock_before FROM dbo.products WHERE product_id = 101;
EXEC dbo.usp_PlaceOrderAndReserveStock @CustomerId = 1, @ProductId = 101, @Qty = 2;
SELECT product_id, stock_qty AS stock_after_success FROM dbo.products WHERE product_id = 101;

-- --- PROOF 1B: Rollback when stock is insufficient (request 50 units of product 102) ---
SELECT product_id, stock_qty AS stock_before FROM dbo.products WHERE product_id = 102;
SELECT COUNT(*) AS orders_before FROM dbo.orders;

EXEC dbo.usp_PlaceOrderAndReserveStock @CustomerId = 2, @ProductId = 102, @Qty = 50;

-- Verify stock and order count are completely unchanged
SELECT product_id, stock_qty AS stock_after_rollback FROM dbo.products WHERE product_id = 102;
SELECT COUNT(*) AS orders_after FROM dbo.orders;

-- --- PROOF 1C: Rollback on simulated payment failure (stock released) ---
SELECT product_id, stock_qty AS stock_before FROM dbo.products WHERE product_id = 103;
EXEC dbo.usp_PlaceOrderAndReserveStock @CustomerId = 3, @ProductId = 103, @Qty = 3, @SimulatePaymentFailure = 1;
SELECT product_id, stock_qty AS stock_after_payment_fail FROM dbo.products WHERE product_id = 103;


-- ============================================================================
-- TASK 2: Lost Update Demonstration (Two Sessions) & Fix
-- Run each block in TWO separate SSMS/ADS query windows (Session A & Session B)
-- ============================================================================

-- ---- PART A: Reproducing the Lost Update (under default READ COMMITTED) ----
/*
-- Reset product 104 stock to 8 before starting:
UPDATE dbo.products SET stock_qty = 8 WHERE product_id = 104;

-- [SESSION A] Step 1: Read stock (gets 8)
BEGIN TRAN;
DECLARE @StockA INT;
SELECT @StockA = stock_qty FROM dbo.products WHERE product_id = 104;
PRINT CONCAT('Session A read: ', @StockA);

-- [SESSION B] Step 2: Read stock (also gets 8, because shared lock was released after SELECT)
BEGIN TRAN;
DECLARE @StockB INT;
SELECT @StockB = stock_qty FROM dbo.products WHERE product_id = 104;
PRINT CONCAT('Session B read: ', @StockB);

-- [SESSION A] Step 3: Subtract 3 and commit (stock becomes 5)
UPDATE dbo.products SET stock_qty = @StockA - 3 WHERE product_id = 104;
COMMIT TRAN;

-- [SESSION B] Step 4: Subtract 2 based on stale read (8 - 2 = 6!) and commit
UPDATE dbo.products SET stock_qty = @StockB - 2 WHERE product_id = 104;
COMMIT TRAN;

-- RESULT: Stock is 6 instead of 3! Session A's update (-3) was silently LOST.
SELECT product_id, stock_qty FROM dbo.products WHERE product_id = 104;
*/

-- ---- PART B: Fixing the Lost Update with UPDLOCK (or SERIALIZABLE) ----
/*
-- Reset product 104 stock to 8:
UPDATE dbo.products SET stock_qty = 8 WHERE product_id = 104;

-- [SESSION A] Step 1: Read WITH (UPDLOCK, ROWLOCK)
BEGIN TRAN;
DECLARE @StockA INT;
SELECT @StockA = stock_qty
FROM dbo.products WITH (UPDLOCK, ROWLOCK)
WHERE product_id = 104;

-- [SESSION B] Step 2: Same query now BLOCKS until Session A commits/rolls back
BEGIN TRAN;
DECLARE @StockB INT;
SELECT @StockB = stock_qty
FROM dbo.products WITH (UPDLOCK, ROWLOCK)
WHERE product_id = 104;

-- [SESSION A] Step 3: Update to 5 and commit (releases UPDLOCK)
UPDATE dbo.products SET stock_qty = @StockA - 3 WHERE product_id = 104;
COMMIT TRAN;

-- [SESSION B] Step 4: Unblocks, reads the fresh value (5), subtracts 2 -> 3!
UPDATE dbo.products SET stock_qty = @StockB - 2 WHERE product_id = 104;
COMMIT TRAN;

-- RESULT: Stock is 3 (8 - 3 - 2). Zero lost updates.
SELECT product_id, stock_qty FROM dbo.products WHERE product_id = 104;
*/

-- Alternative one-liner atomic update (no stale read possible):
-- UPDATE dbo.products SET stock_qty = stock_qty - 2 WHERE product_id = 104 AND stock_qty >= 2;


-- ============================================================================
-- TASK 5: SNAPSHOT vs READ COMMITTED During a Long-Running Update
-- Requires: ALTER DATABASE CURRENT SET ALLOW_SNAPSHOT_ISOLATION ON;
-- ============================================================================
/*
-- [SESSION A] Step 1: Open a long-running update and do NOT commit yet
BEGIN TRAN;
UPDATE dbo.products
SET unit_price = 999.00
WHERE product_id = 101;
-- Leave this transaction open for 30+ seconds (or run WAITFOR DELAY '00:00:30';)

-- [SESSION B] Step 2a: Query under READ COMMITTED (default)
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT product_id, product_name, unit_price
FROM dbo.products
WHERE product_id = 101;
-- BEHAVIOR: BLOCKS waiting for Session A's exclusive lock (X) to be released.
-- Once Session A commits, Session B returns unit_price = 999.00.

-- [SESSION B] Step 2b: Query under SNAPSHOT (while Session A is still open!)
SET TRANSACTION ISOLATION LEVEL SNAPSHOT;
BEGIN TRAN;
SELECT product_id, product_name, unit_price
FROM dbo.products
WHERE product_id = 101;
COMMIT TRAN;
-- BEHAVIOR: Does NOT block! Reads the last committed version from tempdb
-- version store and immediately returns unit_price = 699.00.

-- [SESSION A] Step 3: Commit or rollback the open transaction
ROLLBACK TRAN; -- (Restore original price 699.00)
*/
