-- ============================================================================
-- Set 3 – Retail Returns and Refunds
-- File: advanced_reports.sql
-- Author: Prisha Santhosh
-- ============================================================================

-- ============================================================================
-- TASK 1: Ten Business Questions
-- ============================================================================

-- Q1: Products with a return rate above 10% (based on units returned vs sold)
SELECT
    p.product_id,
    p.product_name,
    SUM(oi.quantity) AS total_units_sold,
    COALESCE(SUM(r.return_qty), 0) AS total_units_returned,
    ROUND(
        100.0 * COALESCE(SUM(r.return_qty), 0) / NULLIF(SUM(oi.quantity), 0),
        2
    ) AS return_rate_pct
FROM products p
JOIN order_items oi ON oi.product_id = p.product_id
LEFT JOIN returns r ON r.order_item_id = oi.order_item_id
GROUP BY p.product_id, p.product_name
HAVING (100.0 * COALESCE(SUM(r.return_qty), 0) / NULLIF(SUM(oi.quantity), 0)) > 10
ORDER BY return_rate_pct DESC;

-- Q2: Customers who have returns but NO refund issued for at least one return
SELECT DISTINCT
    c.customer_id,
    c.customer_name,
    r.return_id,
    r.return_date,
    r.reason
FROM customers c
JOIN orders o ON o.customer_id = c.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
JOIN returns r ON r.order_item_id = oi.order_item_id
LEFT JOIN refunds rf ON rf.return_id = r.return_id
WHERE rf.refund_id IS NULL
ORDER BY r.return_date;

-- Q3: Stores ranked by highest total refund value
SELECT
    s.store_id,
    s.store_name,
    s.region,
    COUNT(rf.refund_id) AS refund_count,
    COALESCE(SUM(rf.refund_amount), 0) AS total_refund_value
FROM stores s
LEFT JOIN orders o ON o.store_id = s.store_id
LEFT JOIN order_items oi ON oi.order_id = o.order_id
LEFT JOIN returns r ON r.order_item_id = oi.order_item_id
LEFT JOIN refunds rf ON rf.return_id = r.return_id
GROUP BY s.store_id, s.store_name, s.region
ORDER BY total_refund_value DESC;

-- Q4: Employees and their managers (self-join)
SELECT
    e.employee_id,
    e.employee_name,
    e.role AS employee_role,
    COALESCE(m.employee_name, 'No Manager (Top Level)') AS manager_name,
    m.role AS manager_role
FROM employees e
LEFT JOIN employees m ON e.manager_id = m.employee_id
ORDER BY e.employee_id;

-- Q5: Most common return reasons and total units affected
SELECT
    reason,
    COUNT(*) AS return_events,
    SUM(return_qty) AS total_units_returned
FROM returns
GROUP BY reason
ORDER BY total_units_returned DESC, return_events DESC;

-- Q6: Average days taken to process a refund (return_date to refund_date)
SELECT
    COUNT(*) AS refunded_returns,
    ROUND(AVG(rf.refund_date - r.return_date), 2) AS avg_days_to_refund,
    MIN(rf.refund_date - r.return_date) AS min_days,
    MAX(rf.refund_date - r.return_date) AS max_days
FROM returns r
JOIN refunds rf ON rf.return_id = r.return_id;

-- Q7: Total refund amount grouped by refund method
SELECT
    refund_method,
    COUNT(*) AS refund_count,
    SUM(refund_amount) AS total_amount
FROM refunds
GROUP BY refund_method
ORDER BY total_amount DESC;

-- Q8: Customers who have placed orders but NEVER returned anything
SELECT
    c.customer_id,
    c.customer_name
FROM customers c
WHERE EXISTS (
    SELECT 1 FROM orders o WHERE o.customer_id = c.customer_id
)
AND NOT EXISTS (
    SELECT 1
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    JOIN returns r ON r.order_item_id = oi.order_item_id
    WHERE o.customer_id = c.customer_id
);

-- Q9: Category-level net revenue (gross sales minus refunds)
SELECT
    cat.category_name,
    SUM(oi.quantity * oi.unit_price) AS gross_sales,
    COALESCE(SUM(rf.refund_amount), 0) AS total_refunded,
    SUM(oi.quantity * oi.unit_price) - COALESCE(SUM(rf.refund_amount), 0) AS net_revenue
FROM categories cat
JOIN products p ON p.category_id = cat.category_id
JOIN order_items oi ON oi.product_id = p.product_id
LEFT JOIN returns r ON r.order_item_id = oi.order_item_id
LEFT JOIN refunds rf ON rf.return_id = r.return_id
GROUP BY cat.category_name
ORDER BY net_revenue DESC;

-- Q10: High-value returns where refund amount exceeds 500
SELECT
    r.return_id,
    p.product_name,
    c.customer_name,
    rf.refund_date,
    rf.refund_amount
FROM returns r
JOIN order_items oi ON oi.order_item_id = r.order_item_id
JOIN orders o ON o.order_id = oi.order_id
JOIN customers c ON c.customer_id = o.customer_id
JOIN products p ON p.product_id = oi.product_id
JOIN refunds rf ON rf.return_id = r.return_id
WHERE rf.refund_amount > 500
ORDER BY rf.refund_amount DESC;


-- ============================================================================
-- TASK 2: NOT IN NULL Pitfall vs NOT EXISTS vs EXCEPT
-- Goal: Find return_ids that do NOT have a corresponding row in refunds.
-- ============================================================================

-- 2a. WRONG: NOT IN pitfall (returns 0 rows because refunds has a NULL return_id!)
SELECT r.return_id
FROM returns r
WHERE r.return_id NOT IN (
    SELECT rf.return_id FROM refunds rf
);

-- 2b. FIX 1: NOT EXISTS (safely handles NULLs)
SELECT r.return_id
FROM returns r
WHERE NOT EXISTS (
    SELECT 1
    FROM refunds rf
    WHERE rf.return_id = r.return_id
)
ORDER BY r.return_id;

-- 2c. FIX 2: EXCEPT (set difference, treats NULLs cleanly and deduplicates)
SELECT r.return_id FROM returns r
EXCEPT
SELECT rf.return_id FROM refunds rf
ORDER BY return_id;


-- ============================================================================
-- TASK 3: Top 3 Returned Products per Category using ROW_NUMBER
-- ============================================================================

WITH product_returns AS (
    SELECT
        c.category_name,
        p.product_id,
        p.product_name,
        COUNT(r.return_id) AS return_count,
        COALESCE(SUM(r.return_qty), 0) AS total_units_returned
    FROM products p
    JOIN categories c ON c.category_id = p.category_id
    LEFT JOIN order_items oi ON oi.product_id = p.product_id
    LEFT JOIN returns r ON r.order_item_id = oi.order_item_id
    GROUP BY c.category_name, p.product_id, p.product_name
),
ranked_products AS (
    SELECT
        category_name,
        product_id,
        product_name,
        return_count,
        total_units_returned,
        ROW_NUMBER() OVER (
            PARTITION BY category_name
            ORDER BY return_count DESC, total_units_returned DESC, product_id ASC
        ) AS rn
    FROM product_returns
)
SELECT
    category_name,
    product_id,
    product_name,
    return_count,
    total_units_returned,
    rn AS category_rank
FROM ranked_products
WHERE rn <= 3
ORDER BY category_name, rn;


-- ============================================================================
-- TASK 4: Month-on-Month Refund Change (LAG) & Group Totals (GROUPING SETS)
-- ============================================================================

-- 4a. Month-on-month change in refunds using LAG
WITH monthly_refunds AS (
    SELECT
        DATE_TRUNC('month', refund_date)::DATE AS refund_month,
        SUM(refund_amount) AS total_refund
    FROM refunds
    GROUP BY DATE_TRUNC('month', refund_date)::DATE
)
SELECT
    refund_month,
    total_refund,
    LAG(total_refund) OVER (ORDER BY refund_month) AS prev_month_refund,
    total_refund - LAG(total_refund) OVER (ORDER BY refund_month) AS mom_change,
    ROUND(
        100.0 * (total_refund - LAG(total_refund) OVER (ORDER BY refund_month))
        / NULLIF(LAG(total_refund) OVER (ORDER BY refund_month), 0),
        2
    ) AS mom_pct_change
FROM monthly_refunds
ORDER BY refund_month;

-- 4b. Multi-level totals using GROUPING SETS (region x refund_method)
SELECT
    COALESCE(s.region, 'ALL REGIONS') AS region,
    COALESCE(rf.refund_method, 'ALL METHODS') AS refund_method,
    COUNT(rf.refund_id) AS refund_count,
    SUM(rf.refund_amount) AS total_refund_amount
FROM refunds rf
LEFT JOIN returns r ON r.return_id = rf.return_id
LEFT JOIN order_items oi ON oi.order_item_id = r.order_item_id
LEFT JOIN orders o ON o.order_id = oi.order_id
LEFT JOIN stores s ON s.store_id = o.store_id
GROUP BY GROUPING SETS (
    (s.region, rf.refund_method), -- detail level
    (s.region),                   -- subtotal per region
    (rf.refund_method),           -- subtotal per refund method
    ()                            -- grand total
)
ORDER BY s.region NULLS LAST, rf.refund_method NULLS LAST;


-- ============================================================================
-- TASK 5: Recursive CTE for Product-Category Tree (Full Category Path)
-- ============================================================================

WITH RECURSIVE category_tree AS (
    -- Anchor member: top-level categories
    SELECT
        category_id,
        category_name,
        parent_category_id,
        category_name::TEXT AS full_category_path,
        0 AS depth
    FROM categories
    WHERE parent_category_id IS NULL

    UNION ALL

    -- Recursive member: child categories
    SELECT
        c.category_id,
        c.category_name,
        c.parent_category_id,
        (ct.full_category_path || ' > ' || c.category_name) AS full_category_path,
        ct.depth + 1 AS depth
    FROM categories c
    JOIN category_tree ct ON c.parent_category_id = ct.category_id
)
SELECT
    p.product_id,
    p.product_name,
    ct.depth,
    ct.full_category_path
FROM products p
JOIN category_tree ct ON ct.category_id = p.category_id
ORDER BY ct.full_category_path, p.product_name;
