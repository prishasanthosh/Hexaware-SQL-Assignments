# Timing Comparison & Implementation Notes – Set 3: Telecom Low-Balance Follow-up

## 1. Cursor vs. Set-Based `INSERT ... SELECT` (Task 4)

| Aspect | `CURSOR` (`@@FETCH_STATUS`) | Single `INSERT ... SELECT` |
|---|---|---|
| **Execution model** | Row-by-row (RBAR) loop in T-SQL | Single set-based operation |
| **Transaction log & I/O** | One `INSERT` statement per subscriber (more overhead and round-trips inside the engine) | One batched `INSERT` optimized by the query engine |
| **Small dataset (<10 rows)** | Difference is tiny (often a fraction of a millisecond) | Slightly faster or near-equal in microseconds |
| **Large dataset (50k–1M rows)** | Noticeably slower, holds resources longer, scales poorly | Orders of magnitude faster and far easier to maintain |

**Recommendation:** Use `INSERT ... SELECT` for low-balance notifications in production. Reserve cursors strictly for rare cases where each row must invoke an operation that cannot be expressed as a set (for example, calling a legacy stored procedure per row).

---

## 2. Views & Security Design (Task 1)
- `vw_PrepaidSubscribers` filters `WHERE plan_type = 'PREPAID'` and omits sensitive columns (`email`, `aadhaar_last4`, `kyc_address`).
- `WITH CHECK OPTION` prevents inserting or updating a row through the view that would violate the `PREPAID` filter.
- `vw_RechargeSummary` aggregates recharge counts, total spend, and latest recharge date while keeping the same prepaid-only boundary.

---

## 3. Stored Procedure Contract & C# Integration (Tasks 2 & 5)
- `usp_Recharge` returns explicit status codes via `RETURN`:
  - `0` = Success
  - `-1` = Subscriber missing or not `PREPAID`
  - `-2` = Plan missing, not `PREPAID`, or inactive
  - `-3` = Amount invalid or does not match plan amount
  - `-99` = Unexpected error (rolled back)
- The updated balance is returned via the `@NewBalance OUTPUT` parameter.
- In C# (`Microsoft.Data.SqlClient`), setting `cmd.CommandType = CommandType.StoredProcedure` with typed `SqlParameter`s binds inputs, `ParameterDirection.Output` for `@NewBalance`, and `ParameterDirection.ReturnValue` for the status code cleanly and safely (no SQL injection risk).
