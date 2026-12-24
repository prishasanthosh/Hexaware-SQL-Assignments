-- ============================================================================
-- Schema & Sample Data for Set 3: Hospital Bed Capacity Control
-- Dialect: SQL Server (T-SQL)
-- ============================================================================

IF OBJECT_ID('dbo.AdmissionAudit', 'U') IS NOT NULL DROP TABLE dbo.AdmissionAudit;
IF OBJECT_ID('dbo.Admissions', 'U') IS NOT NULL DROP TABLE dbo.Admissions;
IF OBJECT_ID('dbo.Wards', 'U') IS NOT NULL DROP TABLE dbo.Wards;
IF OBJECT_ID('dbo.ICU_Admissions', 'U') IS NOT NULL DROP TABLE dbo.ICU_Admissions;
IF OBJECT_ID('dbo.General_Admissions', 'U') IS NOT NULL DROP TABLE dbo.General_Admissions;

CREATE TABLE Wards (
    ward_id INT PRIMARY KEY,
    ward_name VARCHAR(80) NOT NULL UNIQUE,
    capacity INT NOT NULL CHECK (capacity > 0)
);

CREATE TABLE Admissions (
    admission_id INT IDENTITY(1,1) PRIMARY KEY,
    ward_id INT NOT NULL REFERENCES Wards(ward_id),
    patient_name VARCHAR(120) NOT NULL,
    admit_date DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'DISCHARGED', 'TRANSFERRED'))
);

CREATE TABLE AdmissionAudit (
    audit_id INT IDENTITY(1,1) PRIMARY KEY,
    admission_id INT NOT NULL,
    action_type VARCHAR(10) NOT NULL CHECK (action_type IN ('INSERT', 'UPDATE', 'DELETE')),
    old_ward_id INT NULL,
    new_ward_id INT NULL,
    old_status VARCHAR(20) NULL,
    new_status VARCHAR(20) NULL,
    changed_by SYSNAME NOT NULL DEFAULT SUSER_SNAME(),
    changed_at DATETIME2 NOT NULL DEFAULT SYSDATETIME()
);

-- Seed Wards
INSERT INTO Wards (ward_id, ward_name, capacity) VALUES
(1, 'ICU', 2),
(2, 'General', 5),
(3, 'Maternity', 3);

-- Seed existing ACTIVE admissions (ICU has 1/2 occupied, General has 2/5 occupied)
INSERT INTO Admissions (ward_id, patient_name, status) VALUES
(1, 'Ramesh Kumar', 'ACTIVE'),
(2, 'Anita Rao',    'ACTIVE'),
(2, 'Suresh Nair',  'ACTIVE');

-- Ward-specific tables for Task 5 (dynamic_sql.sql demo)
CREATE TABLE ICU_Admissions (
    id INT IDENTITY(1,1) PRIMARY KEY,
    patient_name VARCHAR(120) NOT NULL
);

CREATE TABLE General_Admissions (
    id INT IDENTITY(1,1) PRIMARY KEY,
    patient_name VARCHAR(120) NOT NULL
);

INSERT INTO ICU_Admissions (patient_name) VALUES ('Ramesh Kumar'), ('Priya Menon');
INSERT INTO General_Admissions (patient_name) VALUES ('Anita Rao'), ('Suresh Nair'), ('Kiran Das');
