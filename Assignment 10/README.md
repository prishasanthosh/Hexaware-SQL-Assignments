# Set 3 – Hospital Bed Capacity Control

## Business Scenario
A hospital must stop new admissions whenever a ward reaches full bed capacity and maintain a complete audit history of all admission inserts, updates, and deletes.

## Files Included
- `schema_and_seed.sql` – DDL and sample data (`Wards`, `Admissions`, `AdmissionAudit`, plus ward-specific tables for the dynamic SQL demo).
- `triggers.sql` – Tasks 1 & 2: `INSTEAD OF INSERT` capacity-guard trigger and `AFTER INSERT, UPDATE, DELETE` audit trigger.
- `test_evidence.sql` – Task 3: Single-row and multi-row insert tests (including when one row in a batch exceeds capacity), plus update/delete audit verification.
- `dynamic_sql.sql` – Task 5: Safe `sp_executesql` with `OUTPUT` parameter and allow-list validation to count admissions for a dynamically chosen ward table.
- `justification_note.md` – Task 3 discussion of multi-row trigger behavior and Task 4 comparison of triggers vs. constraints vs. stored procedures.

## How to Run
1. Run `schema_and_seed.sql` in SQL Server (SSMS or Azure Data Studio).
2. Run `triggers.sql` to create both triggers.
3. Run `test_evidence.sql` to verify capacity enforcement, multi-row rollback behavior, and `AdmissionAudit` logging.
4. Run `dynamic_sql.sql` to test the parameterized dynamic SQL count query.
