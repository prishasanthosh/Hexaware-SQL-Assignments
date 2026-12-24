-- ============================================================================
-- Set 3 – Hospital Bed Capacity Control
-- File: dynamic_sql.sql
-- Author: Prisha Santhosh
-- Covers: Task 5 (sp_executesql with OUTPUT parameter for dynamic ward table)
-- ============================================================================

CREATE OR ALTER PROCEDURE dbo.usp_GetWardAdmissionCount
    @WardTableName SYSNAME,
    @AdmissionCount INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    -- Allow-list validation prevents SQL injection on dynamic object names
    IF @WardTableName NOT IN (N'ICU_Admissions', N'General_Admissions', N'Admissions')
    BEGIN
        THROW 51002, 'Invalid ward table name.', 1;
    END

    DECLARE @Sql NVARCHAR(MAX);
    DECLARE @Params NVARCHAR(200) = N'@OutCount INT OUTPUT';

    SET @Sql = N'SELECT @OutCount = COUNT(*) FROM dbo.' + QUOTENAME(@WardTableName) + N';';

    EXEC sp_executesql
        @stmt = @Sql,
        @params = @Params,
        @OutCount = @AdmissionCount OUTPUT;
END;
GO

-- Test dynamic calls
DECLARE @CountICU INT, @CountGeneral INT, @CountAll INT;

EXEC dbo.usp_GetWardAdmissionCount @WardTableName = N'ICU_Admissions',     @AdmissionCount = @CountICU OUTPUT;
EXEC dbo.usp_GetWardAdmissionCount @WardTableName = N'General_Admissions', @AdmissionCount = @CountGeneral OUTPUT;
EXEC dbo.usp_GetWardAdmissionCount @WardTableName = N'Admissions',         @AdmissionCount = @CountAll OUTPUT;

SELECT
    @CountICU     AS icu_table_count,
    @CountGeneral AS general_table_count,
    @CountAll     AS main_admissions_count;
