-- ============================================================================
-- Set 3 – Telecom Low-Balance Follow-up
-- File: procedures.sql
-- Author: Prisha Santhosh
-- Covers: Task 2 (usp_Recharge), Task 3 (Scalar & TVF Functions),
--         Task 5 (SSMS Call & C# CommandType.StoredProcedure Example)
-- ============================================================================

-- ============================================================================
-- TASK 2: usp_Recharge Stored Procedure
-- Return Status Codes:
--    0 = Success
--   -1 = Subscriber not found or not PREPAID
--   -2 = Invalid or inactive PREPAID plan
--   -3 = Recharge amount invalid or does not match plan amount
--   -99 = Unexpected SQL error (rolled back)
-- ============================================================================
CREATE OR ALTER PROCEDURE dbo.usp_Recharge
    @SubscriberId INT,
    @PlanId       INT,
    @Amount       DECIMAL(10, 2),
    @Channel      VARCHAR(30) = 'APP',
    @NewBalance   DECIMAL(10, 2) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @PlanType VARCHAR(20);
    DECLARE @PlanAmount DECIMAL(10, 2);
    DECLARE @ValidityDays INT;
    DECLARE @IsActive BIT;
    DECLARE @SubPlanType VARCHAR(20);
    DECLARE @CurrentValidity DATE;

    SET @NewBalance = NULL;

    -- Basic amount check
    IF @Amount IS NULL OR @Amount <= 0
        RETURN -3;

    -- Validate subscriber
    SELECT
        @SubPlanType = plan_type,
        @CurrentValidity = validity_end_date
    FROM dbo.subscribers
    WHERE subscriber_id = @SubscriberId;

    IF @SubPlanType IS NULL OR @SubPlanType <> 'PREPAID'
        RETURN -1;

    -- Validate plan
    SELECT
        @PlanType = plan_type,
        @PlanAmount = recharge_amount,
        @ValidityDays = validity_days,
        @IsActive = is_active
    FROM dbo.plans
    WHERE plan_id = @PlanId;

    IF @PlanType IS NULL OR @PlanType <> 'PREPAID' OR @IsActive = 0
        RETURN -2;

    IF @Amount <> @PlanAmount
        RETURN -3;

    BEGIN TRY
        BEGIN TRAN;

        -- Update balance and extend validity from today or existing future expiry
        UPDATE dbo.subscribers WITH (UPDLOCK, ROWLOCK)
        SET
            balance = balance + @Amount,
            validity_end_date = DATEADD(
                DAY,
                @ValidityDays,
                CASE
                    WHEN @CurrentValidity IS NULL OR @CurrentValidity < CAST(GETDATE() AS DATE)
                        THEN CAST(GETDATE() AS DATE)
                    ELSE @CurrentValidity
                END
            ),
            @NewBalance = balance + @Amount
        WHERE subscriber_id = @SubscriberId;

        -- Insert recharge history
        INSERT INTO dbo.recharges (subscriber_id, plan_id, amount, channel)
        VALUES (@SubscriberId, @PlanId, @Amount, @Channel);

        COMMIT TRAN;
        RETURN 0;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRAN;
        SET @NewBalance = NULL;
        RETURN -99;
    END CATCH
END;
GO


-- ============================================================================
-- TASK 3: Scalar UDF & Table-Valued Function (TVF)
-- ============================================================================

-- 3a. Scalar Function: fn_ValidityDaysLeft
-- Returns 0 if expired or NULL.
CREATE OR ALTER FUNCTION dbo.fn_ValidityDaysLeft (
    @SubscriberId INT
)
RETURNS INT
AS
BEGIN
    DECLARE @EndDate DATE;
    DECLARE @DaysLeft INT;

    SELECT @EndDate = validity_end_date
    FROM dbo.subscribers
    WHERE subscriber_id = @SubscriberId
      AND plan_type = 'PREPAID';

    IF @EndDate IS NULL
        RETURN 0;

    SET @DaysLeft = DATEDIFF(DAY, CAST(GETDATE() AS DATE), @EndDate);
    RETURN CASE WHEN @DaysLeft < 0 THEN 0 ELSE @DaysLeft END;
END;
GO

-- 3b. Inline Table-Valued Function: fn_LastFiveRecharges
CREATE OR ALTER FUNCTION dbo.fn_LastFiveRecharges (
    @SubscriberId INT
)
RETURNS TABLE
AS
RETURN (
    SELECT TOP (5)
        r.recharge_id,
        r.plan_id,
        p.plan_name,
        r.amount,
        r.recharge_date,
        r.channel
    FROM dbo.recharges r
    JOIN dbo.plans p ON p.plan_id = r.plan_id
    WHERE r.subscriber_id = @SubscriberId
    ORDER BY r.recharge_date DESC, r.recharge_id DESC
);
GO

-- Test both functions
SELECT
    subscriber_id,
    full_name,
    validity_end_date,
    dbo.fn_ValidityDaysLeft(subscriber_id) AS validity_days_left
FROM dbo.vw_PrepaidSubscribers;

SELECT * FROM dbo.fn_LastFiveRecharges(1);


-- ============================================================================
-- TASK 5: Calling usp_Recharge from SSMS (and C# snippet in comments)
-- ============================================================================

-- 5a. SSMS Call — Successful recharge
DECLARE @Status INT;
DECLARE @UpdatedBal DECIMAL(10, 2);

EXEC @Status = dbo.usp_Recharge
    @SubscriberId = 1,
    @PlanId       = 2,
    @Amount       = 199.00,
    @Channel      = 'UPI',
    @NewBalance   = @UpdatedBal OUTPUT;

SELECT @Status AS return_status, @UpdatedBal AS new_balance;

-- 5b. SSMS Call — Invalid amount test (expects return_status = -3)
DECLARE @FailStatus INT;
DECLARE @FailBal DECIMAL(10, 2);

EXEC @FailStatus = dbo.usp_Recharge
    @SubscriberId = 1,
    @PlanId       = 2,
    @Amount       = 150.00,
    @Channel      = 'APP',
    @NewBalance   = @FailBal OUTPUT;

SELECT @FailStatus AS return_status, @FailBal AS new_balance;

/*
5c. Equivalent C# Call using Microsoft.Data.SqlClient (CommandType.StoredProcedure)
-----------------------------------------------------------------------------------
using System;
using System.Data;
using Microsoft.Data.SqlClient;

string connStr = "Server=localhost;Database=TelecomDB;Trusted_Connection=True;TrustServerCertificate=True;";

using var conn = new SqlConnection(connStr);
using var cmd = new SqlCommand("dbo.usp_Recharge", conn)
{
    CommandType = CommandType.StoredProcedure
};

cmd.Parameters.Add("@SubscriberId", SqlDbType.Int).Value = 1;
cmd.Parameters.Add("@PlanId", SqlDbType.Int).Value = 2;
cmd.Parameters.Add("@Amount", SqlDbType.Decimal).Value = 199.00m;
cmd.Parameters.Add("@Channel", SqlDbType.VarChar, 30).Value = "UPI";

var newBalanceParam = cmd.Parameters.Add("@NewBalance", SqlDbType.Decimal);
newBalanceParam.Precision = 10;
newBalanceParam.Scale = 2;
newBalanceParam.Direction = ParameterDirection.Output;

var returnParam = cmd.Parameters.Add("@ReturnValue", SqlDbType.Int);
returnParam.Direction = ParameterDirection.ReturnValue;

conn.Open();
cmd.ExecuteNonQuery();

int status = (int)returnParam.Value;
decimal? newBalance = newBalanceParam.Value == DBNull.Value ? null : (decimal)newBalanceParam.Value;

Console.WriteLine($"Status: {status}, New Balance: {newBalance}");
*/
