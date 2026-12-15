/*
Set 3 - Telecom Usage and Billing
*/

IF DB_ID(N'TelecomDB') IS NULL
    CREATE DATABASE TelecomDB;
GO

USE TelecomDB;
GO

CREATE TABLE dbo.Plans
(
    PlanID INT IDENTITY(1,1) PRIMARY KEY,
    PlanName NVARCHAR(80) NOT NULL UNIQUE,
    DataLimitGB DECIMAL(8,2) NOT NULL CHECK (DataLimitGB > 0),
    MonthlyFee DECIMAL(10,2) NOT NULL CHECK (MonthlyFee >= 0)
);
GO

CREATE TABLE dbo.Subscribers
(
    SubscriberID INT IDENTITY(1,1) PRIMARY KEY,
    SubscriberName NVARCHAR(120) NOT NULL,
    PhoneNumber VARCHAR(15) NOT NULL UNIQUE,
    Email NVARCHAR(254) NULL,
    Circle NVARCHAR(60) NOT NULL,
    PlanID INT NOT NULL,
    JoinDate DATE NOT NULL DEFAULT (CONVERT(DATE, GETDATE())),
    CONSTRAINT FK_Subscribers_Plans
        FOREIGN KEY (PlanID) REFERENCES dbo.Plans(PlanID)
);
GO

CREATE TABLE dbo.Call_Records
(
    CallID BIGINT IDENTITY(1,1) PRIMARY KEY,
    SubscriberID INT NOT NULL,
    CallDate DATETIME2(0) NOT NULL,
    DurationMinutes DECIMAL(8,2) NOT NULL DEFAULT (0)
        CHECK (DurationMinutes >= 0),
    DataUsedMB DECIMAL(12,2) NOT NULL DEFAULT (0)
        CHECK (DataUsedMB >= 0),
    RawCDRText NVARCHAR(1000) NULL,
    CONSTRAINT FK_CallRecords_Subscribers
        FOREIGN KEY (SubscriberID) REFERENCES dbo.Subscribers(SubscriberID)
);
GO

CREATE TABLE dbo.Invoices
(
    InvoiceID BIGINT IDENTITY(1,1) PRIMARY KEY,
    SubscriberID INT NOT NULL,
    InvoiceDate DATE NOT NULL,
    DueDate DATE NOT NULL,
    Amount DECIMAL(12,2) NOT NULL CHECK (Amount >= 0),
    PaymentDate DATE NULL,
    Status VARCHAR(15) NOT NULL DEFAULT ('UNPAID')
        CHECK (Status IN ('UNPAID', 'PARTIAL', 'PAID')),
    CONSTRAINT FK_Invoices_Subscribers
        FOREIGN KEY (SubscriberID) REFERENCES dbo.Subscribers(SubscriberID),
    CONSTRAINT CK_Invoices_DueDate CHECK (DueDate >= InvoiceDate)
);
GO

CREATE INDEX IX_CallRecords_Subscriber_CallDate
ON dbo.Call_Records(SubscriberID, CallDate);

CREATE INDEX IX_Invoices_Subscriber_InvoiceDate
ON dbo.Invoices(SubscriberID, InvoiceDate);
GO
