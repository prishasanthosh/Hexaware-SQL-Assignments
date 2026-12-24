# Set 3 – Telecom Low-Balance Follow-up

## Business Scenario
A telecom operator needs to identify and notify prepaid subscribers whose balance drops below a threshold (50 units), provide secure views that hide postpaid accounts and sensitive customer fields, support safe transactional recharges, and compare cursor-based vs. set-based notification inserts.

## Files Included
- `schema_and_seed.sql` – DDL and sample data (`plans`, `subscribers`, `recharges`, `notifications`).
- `views.sql` – Task 1: `vw_PrepaidSubscribers` (hiding postpaid users and sensitive columns) and `vw_RechargeSummary`.
- `procedures.sql` – Tasks 2, 3, and 5: `usp_Recharge` (validation, transaction, `OUTPUT` parameter, return status code), `fn_ValidityDaysLeft` (scalar UDF), `fn_LastFiveRecharges` (inline TVF), SSMS call examples, and C# `CommandType.StoredProcedure` example.
- `cursor.sql` – Task 4: low-balance notification loop using a `CURSOR` with `@@FETCH_STATUS` vs. a single set-based `INSERT ... SELECT`, complete with timing comparison.
- `timing_comparison.md` – Explanation of the cursor vs. set-based timing comparison, SSMS/C# invocation notes, and design choices.

## How to Run
1. Run `schema_and_seed.sql` in SQL Server (SSMS or Azure Data Studio).
2. Run `views.sql` to create and test both views.
3. Run `procedures.sql` to create the stored procedure, functions, and run the SSMS tests.
4. Run `cursor.sql` to compare the cursor and set-based `INSERT ... SELECT` execution times.
