-- ============================================================================
-- Schema & Sample Data for Set 3: Telecom Low-Balance Follow-up
-- Dialect: SQL Server (T-SQL)
-- ============================================================================

IF OBJECT_ID('dbo.notifications', 'U') IS NOT NULL DROP TABLE dbo.notifications;
IF OBJECT_ID('dbo.recharges', 'U') IS NOT NULL DROP TABLE dbo.recharges;
IF OBJECT_ID('dbo.subscribers', 'U') IS NOT NULL DROP TABLE dbo.subscribers;
IF OBJECT_ID('dbo.plans', 'U') IS NOT NULL DROP TABLE dbo.plans;

CREATE TABLE plans (
    plan_id INT PRIMARY KEY,
    plan_name VARCHAR(80) NOT NULL,
    plan_type VARCHAR(20) NOT NULL CHECK (plan_type IN ('PREPAID', 'POSTPAID')),
    recharge_amount DECIMAL(10, 2) NOT NULL,
    validity_days INT NOT NULL CHECK (validity_days > 0),
    is_active BIT NOT NULL DEFAULT 1
);

CREATE TABLE subscribers (
    subscriber_id INT IDENTITY(1,1) PRIMARY KEY,
    msisdn VARCHAR(15) NOT NULL UNIQUE,           -- Mobile number
    full_name VARCHAR(120) NOT NULL,
    plan_type VARCHAR(20) NOT NULL CHECK (plan_type IN ('PREPAID', 'POSTPAID')),
    balance DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
    validity_end_date DATE NULL,
    -- Sensitive columns (must NOT be exposed in public/ops views)
    email VARCHAR(150) NULL,
    aadhaar_last4 CHAR(4) NULL,
    kyc_address VARCHAR(250) NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'
);

CREATE TABLE recharges (
    recharge_id INT IDENTITY(1,1) PRIMARY KEY,
    subscriber_id INT NOT NULL REFERENCES subscribers(subscriber_id),
    plan_id INT NOT NULL REFERENCES plans(plan_id),
    amount DECIMAL(10, 2) NOT NULL CHECK (amount > 0),
    recharge_date DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    channel VARCHAR(30) NOT NULL DEFAULT 'APP'
);

CREATE TABLE notifications (
    notification_id INT IDENTITY(1,1) PRIMARY KEY,
    subscriber_id INT NOT NULL REFERENCES subscribers(subscriber_id),
    balance_at_alert DECIMAL(10, 2) NOT NULL,
    message VARCHAR(250) NOT NULL,
    method_used VARCHAR(20) NOT NULL,             -- 'CURSOR' or 'SET_BASED'
    created_at DATETIME2 NOT NULL DEFAULT SYSDATETIME()
);

-- Seed Plans
INSERT INTO plans (plan_id, plan_name, plan_type, recharge_amount, validity_days, is_active) VALUES
(1, 'Prepaid Mini 99',      'PREPAID',  99.00,  14, 1),
(2, 'Prepaid Classic 199',  'PREPAID', 199.00,  28, 1),
(3, 'Prepaid Super 399',    'PREPAID', 399.00,  56, 1),
(4, 'Legacy Prepaid 49',    'PREPAID',  49.00,   7, 0), -- Inactive plan
(5, 'Postpaid Family 699',  'POSTPAID',699.00,  30, 1);

-- Seed Subscribers (mix of PREPAID and POSTPAID)
INSERT INTO subscribers (msisdn, full_name, plan_type, balance, validity_end_date, email, aadhaar_last4, kyc_address) VALUES
('9876543210', 'Aarav Sharma',  'PREPAID',   25.50, DATEADD(DAY,  5, CAST(GETDATE() AS DATE)), 'aarav@example.com',  '4123', 'Mumbai'),
('9876543211', 'Priya Nair',    'PREPAID',   12.00, DATEADD(DAY,  2, CAST(GETDATE() AS DATE)), 'priya@example.com',  '8831', 'Kochi'),
('9876543212', 'Rohan Verma',   'PREPAID',  180.00, DATEADD(DAY, 20, CAST(GETDATE() AS DATE)), 'rohan@example.com',  '5509', 'Delhi'),
('9876543213', 'Meera Iyer',    'PREPAID',   48.75, DATEADD(DAY, -1, CAST(GETDATE() AS DATE)), 'meera@example.com',  '9021', 'Chennai'),
('9876543214', 'Kabir Patel',   'POSTPAID',   0.00, NULL,                                      'kabir@example.com',  '3344', 'Ahmedabad'),
('9876543215', 'Sneha Gupta',   'PREPAID',   49.99, DATEADD(DAY,  1, CAST(GETDATE() AS DATE)), 'sneha@example.com',  '7712', 'Pune'),
('9876543216', 'Vikram Desai',  'POSTPAID',   0.00, NULL,                                      'vikram@example.com', '6190', 'Bengaluru');

-- Seed Recharges (subscriber 1 has 6 recharges so "last five" is visibly tested)
INSERT INTO recharges (subscriber_id, plan_id, amount, recharge_date, channel) VALUES
(1, 1,  99.00, DATEADD(DAY, -90, SYSDATETIME()), 'APP'),
(1, 2, 199.00, DATEADD(DAY, -70, SYSDATETIME()), 'UPI'),
(1, 1,  99.00, DATEADD(DAY, -50, SYSDATETIME()), 'APP'),
(1, 3, 399.00, DATEADD(DAY, -30, SYSDATETIME()), 'CARD'),
(1, 2, 199.00, DATEADD(DAY, -15, SYSDATETIME()), 'UPI'),
(1, 1,  99.00, DATEADD(DAY,  -2, SYSDATETIME()), 'APP'),
(2, 1,  99.00, DATEADD(DAY, -10, SYSDATETIME()), 'RETAILER'),
(3, 3, 399.00, DATEADD(DAY,  -8, SYSDATETIME()), 'CARD'),
(4, 2, 199.00, DATEADD(DAY, -29, SYSDATETIME()), 'UPI'),
(6, 1,  99.00, DATEADD(DAY, -13, SYSDATETIME()), 'APP');
