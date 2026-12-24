-- ============================================================================
-- Set 3 – Telecom Low-Balance Follow-up
-- File: cursor.sql
-- Author: Prisha Santhosh
-- Covers: Task 4 (CURSOR with @@FETCH_STATUS vs Set-Based INSERT ... SELECT)
-- ============================================================================

SET NOCOUNT ON;
SET STATISTICS TIME ON;

DECLARE @Threshold DECIMAL(10, 2) = 50.00;
DECLARE @t1 DATETIME2, @t2 DATETIME2, @t3 DATETIME2, @t4 DATETIME2;

-- Clean up previous test runs
DELETE FROM dbo.notifications;

-- ============================================================================
-- 4a. Row-by-Row Approach: CURSOR with @@FETCH_STATUS
-- ============================================================================
SET @t1 = SYSDATETIME();

DECLARE @SubId INT;
DECLARE @Msisdn VARCHAR(15);
DECLARE @Bal DECIMAL(10, 2);

DECLARE low_bal_cursor CURSOR LOCAL FAST_FORWARD FOR
    SELECT subscriber_id, msisdn, balance
    FROM dbo.subscribers
    WHERE plan_type = 'PREPAID'
      AND balance < @Threshold;

OPEN low_bal_cursor;
FETCH NEXT FROM low_bal_cursor INTO @SubId, @Msisdn, @Bal;

WHILE @@FETCH_STATUS = 0
BEGIN
    INSERT INTO dbo.notifications (subscriber_id, balance_at_alert, message, method_used)
    VALUES (
        @SubId,
        @Bal,
        CONCAT('Low balance alert for ', @Msisdn, ': current balance is ', @Bal, ' units. Please recharge soon.'),
        'CURSOR'
    );

    FETCH NEXT FROM low_bal_cursor INTO @SubId, @Msisdn, @Bal;
END

CLOSE low_bal_cursor;
DEALLOCATE low_bal_cursor;

SET @t2 = SYSDATETIME();

-- ============================================================================
-- 4b. Set-Based Approach: Single INSERT ... SELECT
-- ============================================================================
SET @t3 = SYSDATETIME();

INSERT INTO dbo.notifications (subscriber_id, balance_at_alert, message, method_used)
SELECT
    subscriber_id,
    balance,
    CONCAT('Low balance alert for ', msisdn, ': current balance is ', balance, ' units. Please recharge soon.'),
    'SET_BASED'
FROM dbo.subscribers
WHERE plan_type = 'PREPAID'
  AND balance < @Threshold;

SET @t4 = SYSDATETIME();

SET STATISTICS TIME OFF;

-- ============================================================================
-- 4c. Timing & Row-Count Comparison
-- ============================================================================
SELECT
    'CURSOR (row-by-row)' AS approach,
    DATEDIFF(MICROSECOND, @t1, @t2) AS elapsed_microseconds,
    (SELECT COUNT(*) FROM dbo.notifications WHERE method_used = 'CURSOR') AS rows_inserted
UNION ALL
SELECT
    'INSERT ... SELECT (set-based)',
    DATEDIFF(MICROSECOND, @t3, @t4),
    (SELECT COUNT(*) FROM dbo.notifications WHERE method_used = 'SET_BASED');

-- Inspect generated notifications
SELECT * FROM dbo.notifications ORDER BY method_used, subscriber_id;
