-- ============================================================================
-- Set 3 – Hospital Bed Capacity Control
-- File: test_evidence.sql
-- Author: Prisha Santhosh
-- Covers: Task 3 (Single-row & Multi-row Insert Tests + Audit Verification)
-- ============================================================================

-- Initial occupancy snapshot (ICU = 1/2, General = 2/5, Maternity = 0/3)
SELECT
    w.ward_id,
    w.ward_name,
    w.capacity,
    COUNT(a.admission_id) AS occupied_beds
FROM dbo.Wards w
LEFT JOIN dbo.Admissions a
    ON a.ward_id = w.ward_id
   AND a.status = 'ACTIVE'
GROUP BY w.ward_id, w.ward_name, w.capacity;

-- TEST 1: Single-row valid insert into ICU (1/2 -> 2/2, should SUCCEED)
BEGIN TRY
    INSERT INTO dbo.Admissions (ward_id, patient_name, status)
    VALUES (1, 'Meera Iyer', 'ACTIVE');
    PRINT 'TEST 1 PASSED: Valid single-row insert succeeded.';
END TRY
BEGIN CATCH
    PRINT CONCAT('TEST 1 FAILED: ', ERROR_MESSAGE());
END CATCH;

-- TEST 2: Single-row insert into full ICU (2/2, should be BLOCKED)
BEGIN TRY
    INSERT INTO dbo.Admissions (ward_id, patient_name, status)
    VALUES (1, 'Overflow Patient', 'ACTIVE');
    PRINT 'TEST 2 UNEXPECTED: Should have been blocked!';
END TRY
BEGIN CATCH
    PRINT CONCAT('TEST 2 PASSED (blocked as expected): ', ERROR_MESSAGE());
END CATCH;

-- TEST 3: Multi-row insert where one row exceeds capacity!
-- Row A -> General (2/5 -> 3/5, valid on its own)
-- Row B -> ICU (2/2 -> 3/2, EXCEEDS capacity!)
-- Because the trigger validates the entire set atomically, NEITHER row is inserted.
SELECT COUNT(*) AS admissions_before_batch FROM dbo.Admissions;

BEGIN TRY
    INSERT INTO dbo.Admissions (ward_id, patient_name, status)
    VALUES
        (2, 'Batch General Patient', 'ACTIVE'),
        (1, 'Batch ICU Overflow',    'ACTIVE');
    PRINT 'TEST 3 UNEXPECTED: Multi-row insert should have been blocked!';
END TRY
BEGIN CATCH
    PRINT CONCAT('TEST 3 PASSED (entire batch blocked): ', ERROR_MESSAGE());
END CATCH;

SELECT COUNT(*) AS admissions_after_batch FROM dbo.Admissions;

-- TEST 4: Discharge a patient (UPDATE) and remove a test row (DELETE)
UPDATE dbo.Admissions
SET status = 'DISCHARGED'
WHERE patient_name = 'Meera Iyer';

DELETE FROM dbo.Admissions
WHERE patient_name = 'Meera Iyer';

-- Review complete audit trail
SELECT * FROM dbo.AdmissionAudit ORDER BY audit_id;
