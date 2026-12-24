-- ============================================================================
-- Set 3 – Hospital Bed Capacity Control
-- File: triggers.sql
-- Author: Prisha Santhosh
-- Covers: Task 1 (INSTEAD OF INSERT capacity guard)
--         Task 2 (AFTER INSERT, UPDATE, DELETE audit trigger)
-- ============================================================================

-- ============================================================================
-- TASK 1: INSTEAD OF INSERT Trigger on dbo.Admissions
-- Blocks the insert if ANY affected ward would exceed its capacity after
-- adding the incoming ACTIVE rows (handles multi-row inserts properly).
-- ============================================================================
CREATE OR ALTER TRIGGER dbo.trg_Admissions_InsteadOfInsert
ON dbo.Admissions
INSTEAD OF INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- Identify wards where (current ACTIVE beds + incoming ACTIVE beds) > capacity
    IF EXISTS (
        SELECT 1
        FROM (
            SELECT
                w.ward_id,
                w.ward_name,
                w.capacity,
                COUNT(a.admission_id) AS current_occupied
            FROM dbo.Wards w
            LEFT JOIN dbo.Admissions a
                ON a.ward_id = w.ward_id
               AND a.status = 'ACTIVE'
            GROUP BY w.ward_id, w.ward_name, w.capacity
        ) cur
        JOIN (
            SELECT
                ward_id,
                COUNT(*) AS incoming_active
            FROM inserted
            WHERE status = 'ACTIVE'
            GROUP BY ward_id
        ) inc ON inc.ward_id = cur.ward_id
        WHERE (cur.current_occupied + inc.incoming_active) > cur.capacity
    )
    BEGIN
        THROW 51001, 'Admission blocked: one or more wards do not have enough available beds for this insert.', 1;
        RETURN;
    END

    -- All wards have capacity -> perform the actual insert
    INSERT INTO dbo.Admissions (ward_id, patient_name, admit_date, status)
    SELECT
        ward_id,
        patient_name,
        COALESCE(admit_date, SYSDATETIME()),
        COALESCE(status, 'ACTIVE')
    FROM inserted;
END;
GO

-- ============================================================================
-- TASK 2: AFTER INSERT, UPDATE, DELETE Trigger -> dbo.AdmissionAudit
-- Records every change to Admissions using inserted and deleted pseudo-tables.
-- ============================================================================
CREATE OR ALTER TRIGGER dbo.trg_Admissions_Audit
ON dbo.Admissions
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- INSERT rows (present in inserted, not in deleted)
    INSERT INTO dbo.AdmissionAudit (
        admission_id, action_type, old_ward_id, new_ward_id, old_status, new_status
    )
    SELECT
        i.admission_id, 'INSERT', NULL, i.ward_id, NULL, i.status
    FROM inserted i
    LEFT JOIN deleted d ON d.admission_id = i.admission_id
    WHERE d.admission_id IS NULL;

    -- DELETE rows (present in deleted, not in inserted)
    INSERT INTO dbo.AdmissionAudit (
        admission_id, action_type, old_ward_id, new_ward_id, old_status, new_status
    )
    SELECT
        d.admission_id, 'DELETE', d.ward_id, NULL, d.status, NULL
    FROM deleted d
    LEFT JOIN inserted i ON i.admission_id = d.admission_id
    WHERE i.admission_id IS NULL;

    -- UPDATE rows (present in both inserted and deleted)
    INSERT INTO dbo.AdmissionAudit (
        admission_id, action_type, old_ward_id, new_ward_id, old_status, new_status
    )
    SELECT
        i.admission_id, 'UPDATE', d.ward_id, i.ward_id, d.status, i.status
    FROM inserted i
    JOIN deleted d ON d.admission_id = i.admission_id;
END;
GO
