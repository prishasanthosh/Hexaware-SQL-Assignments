USE master;
GO

-- 1. Identify System Databases & Physical Files (.mdf, .ldf)

SELECT name AS SystemDB
FROM sys.databases
WHERE database_id <= 4;

SELECT
    DB_NAME(database_id) AS DBName,
    name AS LogicalName,
    type_desc,
    physical_name
FROM sys.master_files
WHERE DB_NAME(database_id) = 'HospitalPatientRecordsDB';


-- 2. Create, Rename, and Drop a User-Defined Database

CREATE DATABASE DemoHospitalDB;
GO

ALTER DATABASE DemoHospitalDB
MODIFY NAME = NewHospitalDB;
GO

DROP DATABASE NewHospitalDB;
GO


-- 3. Take a Full Backup of HospitalPatientRecordsDB

BACKUP DATABASE HospitalPatientRecordsDB
TO DISK = 'C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER\MSSQL\Backup\HospitalPatientRecordsDB.bak'
WITH FORMAT, INIT;
GO


-- 4. Inspect Backup Logical File Names

RESTORE FILELISTONLY
FROM DISK = 'C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER\MSSQL\Backup\HospitalPatientRecordsDB.bak';
GO


-- 5. Restore Backup Under Another Name

RESTORE DATABASE HospitalPatientRecords_Archive
FROM DISK = 'C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER\MSSQL\Backup\HospitalPatientRecordsDB.bak'
WITH
    MOVE 'HospitalPatientRecordsDB'
    TO 'C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER\MSSQL\DATA\HospitalPatientRecords_Archive.mdf',

    MOVE 'HospitalPatientRecordsDB_log'
    TO 'C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER\MSSQL\DATA\HospitalPatientRecords_Archive_log.ldf',

    REPLACE,
    RECOVERY;
GO


-- 6. Verify Restored Database

SELECT name, state_desc
FROM sys.databases
WHERE name IN (
    'HospitalPatientRecordsDB',
    'HospitalPatientRecords_Archive'
);
GO
