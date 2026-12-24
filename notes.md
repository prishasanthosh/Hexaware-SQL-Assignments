# Notes – Set 3: Retail Returns and Refunds

## 1. Comparison: `NOT IN` vs `NOT EXISTS` vs `EXCEPT`

When finding `return_id` values present in `returns` but missing from `refunds`, row `907` in `refunds` has `return_id = NULL` (e.g., a goodwill credit not linked to a specific return).

| Approach | Result with NULL in `refunds.return_id` | Why |
|---|---|---|
| **`NOT IN`** | Returns **0 rows** (wrong) | `x NOT IN (501, 502, NULL)` evaluates to `x <> 501 AND x <> 502 AND x <> NULL`. Because `x <> NULL` is `UNKNOWN`, the whole `WHERE` clause becomes `UNKNOWN`, filtering out every row. |
| **`NOT EXISTS`** | Returns `507, 508` (correct) | Evaluates a correlated existence check row by row. A `NULL` in `refunds.return_id` simply fails the equality `rf.return_id = r.return_id`, so unmatched rows in `returns` still pass. |
| **`EXCEPT`** | Returns `507, 508` (correct) | Performs a set difference. SQL treats `NULL`s consistently for set equality and automatically deduplicates the output. |

**Takeaway:** Prefer `NOT EXISTS` (or `LEFT JOIN ... WHERE key IS NULL`) for anti-joins in production queries. Use `EXCEPT` when you specifically want a deduplicated set difference across matching column lists.

## 2. Other Design Decisions & Edge Cases
- **Division by zero:** Used `NULLIF(..., 0)` in return rate and MoM percentage calculations so products with 0 sales or a first month with no prior refund don't throw errors.
- **Unrefunded returns in store totals:** Used `LEFT JOIN` from `stores` through `refunds` so stores with zero refunds still show up with `0`.
- **Tie-breaking in `ROW_NUMBER()`:** Ordered by `return_count DESC, total_units_returned DESC, product_id ASC` so the top-3 ranking per category is deterministic.
- **SQL Dialect Note:** Date subtraction (`refund_date - return_date`) and `DATE_TRUNC('month', ...)` follow PostgreSQL syntax. In SQL Server, replace them with `DATEDIFF(day, r.return_date, rf.refund_date)` and `DATEFROMPARTS(YEAR(refund_date), MONTH(refund_date), 1)`.
