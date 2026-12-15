/*
Sample data for TelecomDB.
*/

USE TelecomDB;
GO

-- Plans
IF NOT EXISTS (SELECT 1 FROM dbo.Plans)
BEGIN
    INSERT INTO dbo.Plans (PlanName, DataLimitGB, MonthlyFee)
    VALUES
        (N'Basic 2GB', 2.00, 199.00),
        (N'Smart 5GB', 5.00, 399.00),
        (N'Unlimited 10GB', 10.00, 599.00),
        (N'Premium 20GB', 20.00, 899.00);
END;
GO

-- Subscribers
IF NOT EXISTS (SELECT 1 FROM dbo.Subscribers)
BEGIN
    INSERT INTO dbo.Subscribers
        (SubscriberName, PhoneNumber, Email, Circle, PlanID, JoinDate)
    VALUES
        (N'Arun Kumar',   '9000000001', N'arun@example.com',   N'Tamil Nadu', 1, '2025-01-10'),
        (N'Varun Kumar',  '9000000002', N'varun@example.com',  N'Tamil Nadu', 2, '2025-02-12'),
        (N'Priya Sharma', '9000000003', N'priya@example.com',  N'Karnataka', 3, '2025-03-15'),
        (N'Priya Sharmma','9000000004', N'priyash@example.com',N'Karnataka', 2, '2025-04-20'),
        (N'Meera Iyer',   '9000000005', N'meera@example.com',  N'Kerala', 4, '2025-05-05'),
        (N'Kavin Raj',    '9000000006', N'kavin@example.com',  N'Tamil Nadu', 3, '2025-06-18'),
        (N'Divya Rao',    '9000000007', N'divya@example.com',  N'Andhra Pradesh', 1, '2025-07-22'),
        (N'Rohan Das',    '9000000008', N'rohan@example.com',  N'Kerala', 2, '2025-08-09'),
        (N'Ananya Sen',   '9000000009', N'ananya@example.com', N'West Bengal', 4, '2025-09-11'),
        (N'Sanjay Patel', '9000000010', N'sanjay@example.com', N'Gujarat', 1, '2025-10-01'),
        (N'Nila Joseph',  '9000000011', N'nila@example.com',   N'Kerala', 1, '2025-11-14');
END;
GO

-- Call records. Dates are relative to today so monthly reports return data.
IF NOT EXISTS (SELECT 1 FROM dbo.Call_Records)
BEGIN
    INSERT INTO dbo.Call_Records
        (SubscriberID, CallDate, DurationMinutes, DataUsedMB, RawCDRText)
    VALUES
        (1, DATEADD(DAY,-1,GETDATE()), 12, 900, N'CALL; AREA_CODE=0422; DURATION=12'),
        (1, DATEADD(DAY,-2,GETDATE()),  8, 850, N'CALL; AREA_CODE=0422; DURATION=8'),
        (2, DATEADD(DAY,-1,GETDATE()), 25, 1800, N'CALL; AREA_CODE=080; DURATION=25'),
        (2, DATEADD(DAY,-3,GETDATE()), 10, 1700, N'CALL; AREA_CODE=080; DURATION=10'),
        (3, DATEADD(DAY,-1,GETDATE()), 18, 5200, N'CALL; AREA_CODE=080; DURATION=18'),
        (3, DATEADD(DAY,-4,GETDATE()),  5, 5100, N'CALL; AREA_CODE=080; DURATION=5'),
        (4, DATEADD(DAY,-2,GETDATE()),  7, 1200, N'CALL; AREA_CODE=080; DURATION=7'),
        (5, DATEADD(DAY,-1,GETDATE()), 30, 12000, N'CALL; AREA_CODE=0484; DURATION=30'),
        (6, DATEADD(DAY,-1,GETDATE()), 22, 6500, N'CALL; AREA_CODE=0422; DURATION=22'),
        (6, DATEADD(DAY,-5,GETDATE()), 11, 4700, N'CALL; AREA_CODE=0422; DURATION=11'),
        (7, DATEADD(DAY,-2,GETDATE()),  4, 500, N'CALL; AREA_CODE=040; DURATION=4'),
        (8, DATEADD(DAY,-1,GETDATE()), 14, 2100, N'CALL; AREA_CODE=0484; DURATION=14'),
        (9, DATEADD(DAY,-3,GETDATE()), 35, 15000, N'CALL; AREA_CODE=033; DURATION=35'),
        (10,DATEADD(DAY,-2,GETDATE()), 6, 750, N'CALL; AREA_CODE=079; DURATION=6');
    -- Subscriber 11 intentionally has no call records.
END;
GO

-- Invoices: includes paid, unpaid, partial and overdue examples.
IF NOT EXISTS (SELECT 1 FROM dbo.Invoices)
BEGIN
    INSERT INTO dbo.Invoices
        (SubscriberID, InvoiceDate, DueDate, Amount, PaymentDate, Status)
    VALUES
        (1, DATEADD(MONTH,-1,CONVERT(DATE,GETDATE())), DATEADD(DAY,-25,CONVERT(DATE,GETDATE())), 199.00, NULL, 'UNPAID'),
        (2, DATEADD(MONTH,-1,CONVERT(DATE,GETDATE())), DATEADD(DAY,-20,CONVERT(DATE,GETDATE())), 399.00, NULL, 'UNPAID'),
        (3, DATEADD(MONTH,-1,CONVERT(DATE,GETDATE())), DATEADD(DAY,-10,CONVERT(DATE,GETDATE())), 599.00, CONVERT(DATE,GETDATE()), 'PAID'),
        (4, DATEADD(MONTH,-1,CONVERT(DATE,GETDATE())), DATEADD(DAY,  5,CONVERT(DATE,GETDATE())), 399.00, NULL, 'UNPAID'),
        (5, DATEADD(MONTH,-1,CONVERT(DATE,GETDATE())), DATEADD(DAY,-18,CONVERT(DATE,GETDATE())), 899.00, NULL, 'PARTIAL'),
        (6, CONVERT(DATE,GETDATE()), DATEADD(DAY,15,CONVERT(DATE,GETDATE())), 599.00, NULL, 'UNPAID'),
        (7, CONVERT(DATE,GETDATE()), DATEADD(DAY,15,CONVERT(DATE,GETDATE())), 199.00, CONVERT(DATE,GETDATE()), 'PAID'),
        (8, CONVERT(DATE,GETDATE()), DATEADD(DAY,15,CONVERT(DATE,GETDATE())), 399.00, NULL, 'UNPAID'),
        (9, CONVERT(DATE,GETDATE()), DATEADD(DAY,15,CONVERT(DATE,GETDATE())), 899.00, NULL, 'UNPAID'),
        (10,CONVERT(DATE,GETDATE()), DATEADD(DAY,15,CONVERT(DATE,GETDATE())), 199.00, NULL, 'UNPAID');
END;
GO

-- Check inserted data
SELECT * FROM dbo.Plans;
SELECT * FROM dbo.Subscribers;
SELECT * FROM dbo.Call_Records;
SELECT * FROM dbo.Invoices;
GO
