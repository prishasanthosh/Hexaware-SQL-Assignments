-- ============================================================================
-- Schema & Sample Data for Set 3: Retail Returns and Refunds
-- Compatible with PostgreSQL (minor syntax tweaks noted for SQL Server/MySQL)
-- ============================================================================

DROP TABLE IF EXISTS refunds;
DROP TABLE IF EXISTS returns;
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS employees;
DROP TABLE IF EXISTS stores;
DROP TABLE IF EXISTS customers;

CREATE TABLE categories (
    category_id INT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL,
    parent_category_id INT REFERENCES categories(category_id)
);

CREATE TABLE products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(150) NOT NULL,
    category_id INT REFERENCES categories(category_id),
    unit_price DECIMAL(10, 2) NOT NULL
);

CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(120) NOT NULL,
    email VARCHAR(150),
    city VARCHAR(80)
);

CREATE TABLE stores (
    store_id INT PRIMARY KEY,
    store_name VARCHAR(100) NOT NULL,
    region VARCHAR(50) NOT NULL,
    city VARCHAR(80) NOT NULL
);

CREATE TABLE employees (
    employee_id INT PRIMARY KEY,
    employee_name VARCHAR(120) NOT NULL,
    role VARCHAR(60),
    store_id INT REFERENCES stores(store_id),
    manager_id INT REFERENCES employees(employee_id)
);

CREATE TABLE orders (
    order_id INT PRIMARY KEY,
    customer_id INT REFERENCES customers(customer_id),
    store_id INT REFERENCES stores(store_id),
    order_date DATE NOT NULL
);

CREATE TABLE order_items (
    order_item_id INT PRIMARY KEY,
    order_id INT REFERENCES orders(order_id),
    product_id INT REFERENCES products(product_id),
    quantity INT NOT NULL,
    unit_price DECIMAL(10, 2) NOT NULL
);

CREATE TABLE returns (
    return_id INT PRIMARY KEY,
    order_item_id INT REFERENCES order_items(order_item_id),
    return_date DATE NOT NULL,
    return_qty INT NOT NULL,
    reason VARCHAR(100)
);

CREATE TABLE refunds (
    refund_id INT PRIMARY KEY,
    return_id INT REFERENCES returns(return_id), -- Intentionally nullable to demo NOT IN pitfall
    refund_date DATE NOT NULL,
    refund_amount DECIMAL(10, 2) NOT NULL,
    refund_method VARCHAR(40)
);

-- Categories (3-level hierarchy)
INSERT INTO categories VALUES
(1, 'Electronics', NULL),
(2, 'Mobile & Accessories', 1),
(3, 'Smartphones', 2),
(4, 'Headphones', 2),
(5, 'Apparel', NULL),
(6, 'Men', 5),
(7, 'Footwear', 6),
(8, 'Home & Kitchen', NULL),
(9, 'Small Appliances', 8);

-- Products
INSERT INTO products VALUES
(101, 'NovaPhone X1', 3, 699.00),
(102, 'NovaPhone Lite', 3, 399.00),
(103, 'SoundPulse Pro', 4, 149.00),
(104, 'SoundPulse Buds', 4, 79.00),
(105, 'TrailRun Sneakers', 7, 120.00),
(106, 'UrbanLoafers', 7, 95.00),
(107, 'BrewMaster Coffee Maker', 9, 85.00),
(108, 'AirCrisp Fryer', 9, 130.00);

-- Customers
INSERT INTO customers VALUES
(1, 'Aarav Sharma', 'aarav@example.com', 'Mumbai'),
(2, 'Priya Nair', 'priya@example.com', 'Kochi'),
(3, 'Rohan Verma', 'rohan@example.com', 'Delhi'),
(4, 'Meera Iyer', 'meera@example.com', 'Chennai'),
(5, 'Kabir Patel', 'kabir@example.com', 'Ahmedabad');

-- Stores
INSERT INTO stores VALUES
(10, 'Metro Mall', 'West', 'Mumbai'),
(20, 'Central Plaza', 'South', 'Chennai'),
(30, 'Northgate Hub', 'North', 'Delhi');

-- Employees (Self-referencing hierarchy)
INSERT INTO employees VALUES
(1, 'Vikram Desai', 'Regional Director', 10, NULL),
(2, 'Ananya Rao', 'Store Manager', 10, 1),
(3, 'Karthik Menon', 'Store Manager', 20, 1),
(4, 'Sneha Gupta', 'Sales Associate', 10, 2),
(5, 'Dev Joshi', 'Returns Specialist', 20, 3);

-- Orders
INSERT INTO orders VALUES
(1001, 1, 10, '2026-01-05'),
(1002, 2, 20, '2026-01-12'),
(1003, 3, 30, '2026-02-03'),
(1004, 4, 10, '2026-02-18'),
(1005, 5, 20, '2026-03-02'),
(1006, 1, 30, '2026-03-15');

-- Order Items
INSERT INTO order_items VALUES
(1, 1001, 101, 5, 699.00),
(2, 1001, 103, 10, 149.00),
(3, 1002, 102, 4, 399.00),
(4, 1002, 105, 6, 120.00),
(5, 1003, 104, 8, 79.00),
(6, 1003, 107, 5, 85.00),
(7, 1004, 101, 5, 699.00),
(8, 1004, 108, 4, 130.00),
(9, 1005, 106, 10, 95.00),
(10, 1006, 103, 6, 149.00);

-- Returns
INSERT INTO returns VALUES
(501, 1, '2026-01-15', 2, 'Defective screen'),
(502, 2, '2026-01-20', 1, 'Sound issue'),
(503, 3, '2026-02-01', 1, 'Changed mind'),
(504, 4, '2026-02-10', 2, 'Wrong size'),
(505, 5, '2026-02-22', 3, 'Battery drain'),
(506, 7, '2026-03-05', 1, 'Damaged box'),
(507, 8, '2026-03-12', 1, 'Missing part'),
(508, 10, '2026-03-22', 2, 'Uncomfortable fit');

-- Refunds (Note: return_id 507 and 508 have NO refund; row 907 has NULL return_id)
INSERT INTO refunds VALUES
(901, 501, '2026-01-18', 1398.00, 'Card'),
(902, 502, '2026-01-22', 149.00, 'Store Credit'),
(903, 503, '2026-02-05', 399.00, 'Card'),
(904, 504, '2026-02-14', 240.00, 'UPI'),
(905, 505, '2026-02-26', 237.00, 'Card'),
(906, 506, '2026-03-08', 699.00, 'UPI'),
(907, NULL, '2026-03-10', 50.00, 'Goodwill Credit'); -- Triggers NOT IN NULL pitfall!
