# Justification Note – Set 3: Hospital Bed Capacity Control

## 1. Multi-Row Insert Behavior (Task 3)
When a multi-row `INSERT` attempts to admit one patient into **General** (has free beds) and one patient into **ICU** (already at `2/2` capacity):
- SQL Server fires `trg_Admissions_InsteadOfInsert` **once for the entire statement**, not once per row.
- Both incoming rows appear together in the `inserted` pseudo-table.
- The trigger groups `inserted` by `ward_id`, adds each ward's current `ACTIVE` count to its incoming `ACTIVE` count, and compares the total to `Wards.capacity`.
- Because ICU fails the check, the trigger executes `THROW 51001` and returns **without** inserting any rows. As a result, **neither** the General row nor the ICU row is inserted—preserving atomic all-or-nothing statement behavior.

## 2. When to Prefer a Constraint or Stored Procedure Over a Trigger (Task 4)

| Mechanism | Best Used For | Why It Beats a Trigger |
|---|---|---|
| **CHECK / UNIQUE / FK Constraint** | Single-row rules (e.g., `capacity > 0`, valid `status` values, foreign keys) | Declarative, faster, harder to bypass, and automatically visible in table metadata. |
| **Stored Procedure** | Multi-table workflows like bed capacity checks (`COUNT` in `Admissions` vs. `Wards.capacity`) | Explicit and easy to debug/test; pairs cleanly with `UPDLOCK` / transactions to avoid race conditions; avoids "hidden" side effects during bulk loads. |
| **Trigger** | Mandatory cross-application guardrails or audit trails (`AdmissionAudit`) | Fires regardless of which app or ad-hoc SQL touches the table, ensuring no writes skip auditing. |

**Bottom Line:** For simple value rules, use **constraints**. For capacity reservation logic in a real hospital system, a **stored procedure** with explicit locking (`UPDLOCK, ROWLOCK`) is generally easier to maintain and safer under high concurrency than a trigger. Keep **triggers** for audit logging where you must capture every DML change unconditionally.

## 3. Dynamic SQL Safety (Task 5)
`sp_executesql` cannot parameterize table names directly, so `usp_GetWardAdmissionCount` combines:
1. An **allow-list check** (`IF @WardTableName NOT IN (...)`) to reject unexpected table names.
2. `QUOTENAME(@WardTableName)` to safely delimit the identifier.
3. A typed `@OutCount INT OUTPUT` parameter in `sp_executesql` to return the row count cleanly.
