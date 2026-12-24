# Set 3 – Retail Inventory Reservation

## Business Scenario
An online retailer must reserve stock when an order is placed and automatically release it if payment fails or stock is insufficient. This assignment covers transactional integrity, concurrency control, indexing strategy, and isolation-level behavior in SQL Server (T-SQL).

## Files Included
- `schema_and_seed.sql` – DDL and sample data (`categories`, `products`, `customers`, `orders`, `order_items`, `inventory_log`) plus `SNAPSHOT` isolation setup.
- `reservation.sql` – Tasks 1, 2, and 5: atomic stock-reservation transaction with rollback proof, two-session lost update demo & fix, and `SNAPSHOT` vs `READ COMMITTED` comparison.
- `indexes.sql` – Tasks 3 and 4: reporting indexes with execution-plan verification, `PRIMARY KEY` vs `UNIQUE` index behavior, and the "too many indexes" write-overhead experiment.
- `performance_comparison.md` – Summary of execution plans, write-latency experiment structure, concurrency behaviors, and practical takeaways.

## How to Run
1. Run `schema_and_seed.sql` on SQL Server (SSMS or Azure Data Studio).
2. Run `reservation.sql` section by section. For Tasks 2 and 5, open two separate query tabs (**Session A** and **Session B**) and follow the step comments.
3. Run `indexes.sql` with **Include Actual Execution Plan (`Ctrl + M`)** enabled to inspect Index Seek vs Scan operators and I/O statistics.
