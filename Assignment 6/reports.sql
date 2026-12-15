/*
Set 3 - Telecom Usage and Billing

*/

USE TelecomDB;
GO

-- TASK 1: Eight reporting queries

-- 1. Total call minutes per plan
SELECT p.PlanName, SUM(cr.DurationMinutes) AS TotalCallMinutes
FROM dbo.Plans p
JOIN dbo.Subscribers s ON s.PlanID = p.PlanID
JOIN dbo.Call_Records cr ON cr.SubscriberID = s.SubscriberID
GROUP BY p.PlanName
ORDER BY TotalCallMinutes DESC;


-- 2. Subscribers exceeding their monthly data limit
SELECT s.SubscriberID, s.SubscriberName, p.PlanName, p.DataLimitGB,
       SUM(cr.DataUsedMB) / 1024.0 AS DataUsedGB
FROM dbo.Subscribers s
JOIN dbo.Plans p ON p.PlanID = s.PlanID
JOIN dbo.Call_Records cr ON cr.SubscriberID = s.SubscriberID
WHERE cr.CallDate >= DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1)
  AND cr.CallDate < DATEADD(MONTH, 1, DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1))
GROUP BY s.SubscriberID, s.SubscriberName, p.PlanName, p.DataLimitGB
HAVING SUM(cr.DataUsedMB) / 1024.0 > p.DataLimitGB
ORDER BY DataUsedGB DESC;


-- 3. Month-wise revenue
SELECT YEAR(InvoiceDate) AS RevenueYear,
       MONTH(InvoiceDate) AS RevenueMonth,
       SUM(Amount) AS TotalRevenue
FROM dbo.Invoices
GROUP BY YEAR(InvoiceDate), MONTH(InvoiceDate)
ORDER BY RevenueYear, RevenueMonth;


-- 4. Invoices overdue by more than 15 days
SELECT i.InvoiceID, s.SubscriberName, i.InvoiceDate, i.DueDate,
       i.Amount, DATEDIFF(DAY, i.DueDate, CONVERT(DATE, GETDATE())) AS DaysOverdue
FROM dbo.Invoices i
JOIN dbo.Subscribers s ON s.SubscriberID = i.SubscriberID
WHERE i.Status IN ('UNPAID', 'PARTIAL')
  AND i.DueDate < DATEADD(DAY, -15, CONVERT(DATE, GETDATE()))
ORDER BY DaysOverdue DESC;


-- 5. Subscribers with no usage
SELECT s.SubscriberID, s.SubscriberName, s.Circle
FROM dbo.Subscribers s
WHERE NOT EXISTS
(
    SELECT 1
    FROM dbo.Call_Records cr
    WHERE cr.SubscriberID = s.SubscriberID
);


-- 6. ARPU by circle (total invoiced amount / distinct subscribers)
SELECT s.Circle,
       SUM(ISNULL(i.Amount, 0)) AS TotalRevenue,
       COUNT(DISTINCT s.SubscriberID) AS SubscriberCount,
       SUM(ISNULL(i.Amount, 0)) / NULLIF(COUNT(DISTINCT s.SubscriberID), 0) AS ARPU
FROM dbo.Subscribers s
LEFT JOIN dbo.Invoices i ON i.SubscriberID = s.SubscriberID
GROUP BY s.Circle
ORDER BY ARPU DESC;


-- 7. Plan popularity
SELECT p.PlanName, COUNT(s.SubscriberID) AS SubscriberCount
FROM dbo.Plans p
LEFT JOIN dbo.Subscribers s ON s.PlanID = p.PlanID
GROUP BY p.PlanID, p.PlanName
ORDER BY SubscriberCount DESC;


-- 8. Top 10 data consumers (current calendar month)
SELECT TOP (10) s.SubscriberID, s.SubscriberName,
       SUM(cr.DataUsedMB) / 1024.0 AS DataUsedGB
FROM dbo.Subscribers s
JOIN dbo.Call_Records cr ON cr.SubscriberID = s.SubscriberID
WHERE cr.CallDate >= DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1)
  AND cr.CallDate < DATEADD(MONTH, 1, DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1))
GROUP BY s.SubscriberID, s.SubscriberName
ORDER BY DataUsedGB DESC;


-- TASK 2: REGEXP_SUBSTR and REGEXP_COUNT
-- Raw CDR format example: CALL; AREA_CODE=0422; DURATION=12

SELECT CallID, RawCDRText,
       REGEXP_SUBSTR(RawCDRText, 'AREA_CODE=([0-9]{2,5})', 1, 1, 'i', 1) AS ExtractedAreaCode,
       REGEXP_COUNT(RawCDRText, 'AREA_CODE=[0-9]{2,5}', 1, 'i') AS AreaCodeCount
FROM dbo.Call_Records
WHERE REGEXP_COUNT(RawCDRText, 'AREA_CODE=[0-9]{2,5}', 1, 'i') > 0;


-- TASK 3: Fuzzy matching for likely duplicate subscriber names
-- DIFFERENCE score ranges from 0 to 4. Threshold 3 is used for review.

SELECT s1.SubscriberID AS SubscriberID1,
       s1.SubscriberName AS SubscriberName1,
       s2.SubscriberID AS SubscriberID2,
       s2.SubscriberName AS SubscriberName2,
       DIFFERENCE(s1.SubscriberName, s2.SubscriberName) AS SimilarityScore
FROM dbo.Subscribers s1
JOIN dbo.Subscribers s2 ON s1.SubscriberID < s2.SubscriberID
WHERE DIFFERENCE(s1.SubscriberName, s2.SubscriberName) >= 3
ORDER BY SimilarityScore DESC;


-- TASK 4: Effect of NULL on SUM and AVG

DECLARE @UsageDemo TABLE
(
    SubscriberID INT,
    DataUsedGB DECIMAL(10,2) NULL
);

INSERT INTO @UsageDemo (SubscriberID, DataUsedGB)
VALUES (1, 2.00), (2, NULL), (3, 4.00);

-- Aggregate functions ignore NULL
SELECT SUM(DataUsedGB) AS SumWithoutNull,
       AVG(DataUsedGB) AS AverageWithoutNull,
       COUNT(*) AS TotalRows,
       COUNT(DataUsedGB) AS NonNullRows
FROM @UsageDemo;

-- Replace NULL with zero using ISNULL and COALESCE
SELECT SUM(ISNULL(DataUsedGB, 0)) AS SumUsingISNULL,
       AVG(COALESCE(DataUsedGB, 0)) AS AverageUsingCOALESCE
FROM @UsageDemo;


-- TASK 5: Revenue per plan and circle using JOIN, GROUP BY and SUM

SELECT p.PlanName, s.Circle, SUM(i.Amount) AS TotalRevenue
FROM dbo.Subscribers s
JOIN dbo.Plans p ON p.PlanID = s.PlanID
JOIN dbo.Invoices i ON i.SubscriberID = s.SubscriberID
GROUP BY p.PlanName, s.Circle
ORDER BY p.PlanName, s.Circle;
GO
