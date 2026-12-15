/*
Set 3 - Hospital Patient Records
*/

CREATE DATABASE HospitalPatientRecordsDB;
USE HospitalPatientRecordsDB;
CREATE TABLE dbo.Department (
    DepartmentID   INT            IDENTITY (1, 1) CONSTRAINT PK_Department PRIMARY KEY,
    DepartmentName NVARCHAR (100) NOT NULL,
    CONSTRAINT UQ_Department_DepartmentName UNIQUE (DepartmentName)
);

CREATE TABLE dbo.Patient (
    PatientID   INT            IDENTITY (1, 1) CONSTRAINT PK_Patient PRIMARY KEY,
    FirstName   NVARCHAR (60)  NOT NULL,
    LastName    NVARCHAR (60)  NOT NULL,
    Phone       VARCHAR (20)   NULL,
    Email       NVARCHAR (254) NULL,
    AddressLine NVARCHAR (200) NOT NULL,
    City        NVARCHAR (80)  NOT NULL,
    PostalCode  VARCHAR (12)   NULL,
    CONSTRAINT UQ_Patient_Email UNIQUE (Email)
);

CREATE TABLE dbo.Doctor (
    DoctorID       INT           IDENTITY (1, 1) CONSTRAINT PK_Doctor PRIMARY KEY,
    DepartmentID   INT           NOT NULL,
    FirstName      NVARCHAR (60) NOT NULL,
    LastName       NVARCHAR (60) NOT NULL,
    RegistrationNo VARCHAR (30)  NOT NULL,
    Phone          VARCHAR (20)  NULL,
    CONSTRAINT UQ_Doctor_RegistrationNo UNIQUE (RegistrationNo),
    CONSTRAINT UQ_Doctor_Doctor_Department UNIQUE (DoctorID, DepartmentID),
    CONSTRAINT FK_Doctor_Department FOREIGN KEY (DepartmentID) REFERENCES dbo.Department (DepartmentID)
);

CREATE TABLE dbo.Visit (
    VisitID      BIGINT          IDENTITY (1, 1) CONSTRAINT PK_Visit PRIMARY KEY,
    FeedVisitKey NVARCHAR (80)   NULL,
    PatientID    INT             NOT NULL,
    DoctorID     INT             NOT NULL,
    DepartmentID INT             NOT NULL,
    VisitDate    DATE            NOT NULL,
    Diagnosis    NVARCHAR (500)  NOT NULL,
    Prescription NVARCHAR (1000) NULL,
    VisitStatus  VARCHAR (12)    CONSTRAINT DF_Visit_VisitStatus DEFAULT ('OPEN') NOT NULL,
    CreatedAt    DATETIME2 (0)   CONSTRAINT DF_Visit_CreatedAt DEFAULT (SYSUTCDATETIME()) NOT NULL,
    CONSTRAINT FK_Visit_Patient FOREIGN KEY (PatientID) REFERENCES dbo.Patient (PatientID),
    CONSTRAINT FK_Visit_DoctorDepartment FOREIGN KEY (DoctorID, DepartmentID) REFERENCES dbo.Doctor (DoctorID, DepartmentID),
    CONSTRAINT CK_Visit_VisitDate CHECK (VisitDate <= CONVERT (DATE, GETDATE())),
    CONSTRAINT CK_Visit_Status CHECK (VisitStatus IN (
        'OPEN',
        'IN_PROGRESS',
        'CLOSED',
        'CANCELLED'
    )),
    CONSTRAINT UQ_Visit_FeedVisitKey UNIQUE (FeedVisitKey)
);

CREATE TABLE dbo.Billing (
    BillingID     BIGINT          IDENTITY (1, 1) CONSTRAINT PK_Billing PRIMARY KEY,
    VisitID       BIGINT          NOT NULL,
    BillAmount    DECIMAL (12, 2) NOT NULL,
    AmountPaid    DECIMAL (12, 2) CONSTRAINT DF_Billing_AmountPaid DEFAULT (0) NOT NULL,
    BillingDate   DATE            CONSTRAINT DF_Billing_BillingDate DEFAULT (CONVERT (DATE, GETDATE())) NOT NULL,
    PaymentStatus VARCHAR (12)    CONSTRAINT DF_Billing_PaymentStatus DEFAULT ('PENDING') NOT NULL,
    CONSTRAINT UQ_Billing_Visit UNIQUE (VisitID),
    CONSTRAINT FK_Billing_Visit FOREIGN KEY (VisitID) REFERENCES dbo.Visit (VisitID),
    CONSTRAINT CK_Billing_Amounts CHECK (BillAmount >= 0
                                         AND AmountPaid >= 0
                                         AND AmountPaid <= BillAmount),
    CONSTRAINT CK_Billing_PaymentStatus CHECK (PaymentStatus IN (
        'PENDING',
        'PARTIAL',
        'PAID'
    ))
);

CREATE INDEX IX_Visit_Patient_VisitDate
    ON dbo.Visit(PatientID, VisitDate DESC);

CREATE INDEX IX_Visit_Doctor_VisitDate
    ON dbo.Visit(DoctorID, VisitDate DESC);

