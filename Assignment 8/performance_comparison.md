# Performance & Concurrency Comparison – Set 3: Retail Inventory Reservation

## 1. Execution Plan Comparison (Task 3)
| Report Query | Before Index | After Covering Index | Key Improvement |
|---|---|---|---|
| **Order-by-Customer** (`WHERE customer_id = 1 ORDER BY order_date DESC`) | Clustered Index Scan on `orders` | Index Seek on `IX_orders_customer_date` (no Sort, no Key Lookup) | Reads only matching customer rows already ordered by `order_date DESC`. |
| **Stock-by-Category** (`WHERE category_id = 1`) | Clustered Index Scan on `products` | Index Seek on `IX_products_category_stock` (no Key Lookup) | `INCLUDE (product_name, stock_qty, unit_price)` satisfies the entire query from the index leaf level. |

---

## 2. `PRIMARY KEY` vs `UNIQUE` Index (Task 4A)
| Feature | `PRIMARY KEY` | `UNIQUE` Index / Constraint |
|---|---|---|
| Nullability | Never allows `NULL` | Allows `NULL` (SQL Server allows **one** `NULL` per unique index column) |
| Count per table | Exactly 1 | Multiple allowed (e.g., `sku` and `email`) |
| Default index type (SQL Server) | Clustered | Nonclustered |
| Primary purpose | Row identity / FK target | Alternate business-key uniqueness |

---

## 3. Cost of Over-Indexing Experiment (Task 4B)
Running `indexes.sql` inserts **10,000 identical rows** into two tables:
1. **`write_test_minimal`** (PK only — 1 B-tree maintained per row).
2. **`write_test_overindexed`** (PK + 8 nonclustered indexes — 9 B-trees maintained per row).

**What happens on writes:**
- Every `INSERT` must write the row to the clustered index **and** update all 8 nonclustered B-trees (plus generate extra transaction log records and potential page splits).
- In typical local SQL Server runs, the over-indexed table takes roughly **2× to 5× longer** to insert the same 10,000 rows and consumes significantly more logical I/O and disk space.
- **Takeaway:** Only create indexes that support real query predicates, joins, or sorting requirements—remove unused or redundant indexes to protect OLTP write throughput.

---

## 4. `SNAPSHOT` vs `READ COMMITTED` Comparison (Task 5)
When **Session A** holds an open `UPDATE` on `products.unit_price` (`699.00` → `999.00`) without committing:

| Isolation Level (Session B) | Blocks? | Value Returned | Mechanism |
|---|---|---|---|
| **`READ COMMITTED`** (default) | **Yes** (waits for Session A's lock) | `999.00` (after Session A commits) or `699.00` (if rolled back) | Uses shared locks (`S`) that conflict with Session A's exclusive lock (`X`). |
| **`SNAPSHOT`** | **No** (returns immediately) | `699.00` (last committed version) | Optimistic row versioning via `tempdb` version store; readers never block writers. |

**Takeaway:** `SNAPSHOT` eliminates reader–writer blocking for reporting queries during heavy OLTP updates, at the cost of extra `tempdb` space and version-chain overhead. For inventory *writes* (decrementing stock), always pair transactions with `UPDLOCK, ROWLOCK` (or an atomic `UPDATE ... WHERE stock_qty >= @Qty`) to prevent lost updates.
