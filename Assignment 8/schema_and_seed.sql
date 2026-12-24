-- ============================================================================
-- Schema & Sample Data for Set 3: Retail Inventory Reservation
-- Dialect: SQL Server (T-SQL) — ideal for SNAPSHOT, UPDLOCK & Execution Plans
-- ============================================================================

-- Optional: Create and switch to a dedicated database
-- CREATE DATABASE RetailInventoryDB;
-- GO
-- USE RetailInventoryDB;
-- GO

-- Enable SNAPSHOT isolation (required for Task 5)
-- ALTER DATABASE CURRENT SET ALLOW_SNAPSHOT_ISOLATION ON;
-- GO

IF OBJECT_ID('dbo.inventory_log', 'U') IS NOT NULL DROP TABLE dbo.inventory_log;
IF OBJECT_ID('dbo.order_items', 'U') IS NOT NULL DROP TABLE dbo.order_items;
IF OBJECT_ID('dbo.orders', 'U') IS NOT NULL DROP TABLE dbo.orders;
IF OBJECT_ID('dbo.products', 'U') IS NOT NULL DROP TABLE dbo.products;
IF OBJECT_ID('dbo.categories', 'U') IS NOT NULL DROP TABLE dbo.categories;
IF OBJECT_ID('dbo.customers', 'U') IS NOT NULL DROP TABLE dbo.customers;

CREATE TABLE categories (
    category_id INT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE products (
    product_id INT PRIMARY KEY,
    sku VARCHAR(50) NOT NULL UNIQUE,           -- Demonstrates UNIQUE index
    product_name VARCHAR(150) NOT NULL,
    category_id INT NOT NULL REFERENCES categories(category_id),
    unit_price DECIMAL(10, 2) NOT NULL CHECK (unit_price >= 0),
    stock_qty INT NOT NULL CHECK (stock_qty >= 0)
);

CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(120) NOT NULL,
    email VARCHAR(150) NULL UNIQUE,            -- Demonstrates UNIQUE allowing 1 NULL in SQL Server
    city VARCHAR(80)
);

CREATE TABLE orders (
    order_id INT IDENTITY(1,1) PRIMARY KEY,
    customer_id INT NOT NULL REFERENCES customers(customer_id),
    order_date DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    order_status VARCHAR(30) NOT NULL DEFAULT 'PENDING', -- PENDING, PAID, FAILED, CANCELLED
    total_amount DECIMAL(12, 2) NOT NULL DEFAULT 0.00
);

CREATE TABLE order_items (
    order_item_id INT IDENTITY(1,1) PRIMARY KEY,
    order_id INT NOT NULL REFERENCES orders(order_id),
    product_id INT NOT NULL REFERENCES products(product_id),
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10, 2) NOT NULL
);

CREATE TABLE inventory_log (
    log_id INT IDENTITY(1,1) PRIMARY KEY,
    product_id INT NOT NULL REFERENCES products(product_id),
    change_qty INT NOT NULL,
    reason VARCHAR(60) NOT NULL,
    created_at DATETIME2 NOT NULL DEFAULT SYSDATETIME()
);

-- Seed Categories
INSERT INTO categories (category_id, category_name) VALUES
(1, 'Electronics'),
(2, 'Footwear'),
(3, 'Home & Kitchen'),
(4, 'Accessories');

-- Seed Products
INSERT INTO products (product_id, sku, product_name, category_id, unit_price, stock_qty) VALUES
(101, 'ELEC-101', 'NovaPhone X1', 1, 699.00, 10),
(102, 'ELEC-102', 'SoundPulse Pro', 1, 149.00, 5),
(103, 'FOOT-103', 'TrailRun Sneakers', 2, 120.00, 20),
(104, 'HOME-104', 'BrewMaster Coffee Maker', 3, 85.00, 8),
(105, 'ACC-105',  'Urban Leather Wallet', 4, 45.00, 15);

-- Seed Customers
INSERT INTO customers (customer_id, customer_name, email, city) VALUES
(1, 'Aarav Sharma', 'aarav@example.com', 'Mumbai'),
(2, 'Priya Nair', 'priya@example.com', 'Kochi'),
(3, 'Rohan Verma', 'rohan@example.com', 'Delhi'),
(4, 'Meera Iyer', NULL, 'Chennai');

-- Seed a few historical orders
INSERT INTO orders (customer_id, order_date, order_status, total_amount) VALUES
(1, '2026-10-01 10:15:00', 'PAID', 699.00),
(2, '2026-10-05 14:30:00', 'PAID', 240.00),
(1, '2026-10-12 09:45:00', 'FAILED', 149.00);

INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
(1, 101, 1, 699.00),
(2, 103, 2, 120.00),
(3, 102, 1, 149.00);
