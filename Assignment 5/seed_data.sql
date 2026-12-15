/*
Sample seed data for HospitalPatientRecordsDB.
*/

USE HospitalPatientRecordsDB;


INSERT INTO dbo.Department (DepartmentName)
SELECT v.DepartmentName
FROM (VALUES
    (N'Cardiology'), (N'Neurology'), (N'Orthopedics'), (N'General Medicine')
) AS v(DepartmentName)
WHERE NOT EXISTS
(
    SELECT 1 FROM dbo.Department d
    WHERE d.DepartmentName = v.DepartmentName
);
GO

INSERT INTO dbo.Patient
    (FirstName, LastName, Phone, Email, AddressLine, City, PostalCode)
SELECT v.FirstName, v.LastName, v.Phone, v.Email, v.AddressLine, v.City, v.PostalCode
FROM (VALUES
 (N'Aarav',N'Kumar','9876500001',N'aarav@example.com',N'12 Lake Road',N'Coimbatore','641001'),
 (N'Meera',N'Ravi','9876500002',N'meera@example.com',N'8 Park Street',N'Coimbatore','641002'),
 (N'Kavin',N'Raj','9876500003',N'kavin@example.com',N'44 Temple Road',N'Tiruppur','641601'),
 (N'Ananya',N'Sharma','9876500004',N'ananya@example.com',N'19 Green Avenue',N'Erode','638001'),
 (N'Rohan',N'Menon','9876500005',N'rohan@example.com',N'7 Hill View',N'Salem','636001')
) AS v(FirstName,LastName,Phone,Email,AddressLine,City,PostalCode)
WHERE NOT EXISTS (SELECT 1 FROM dbo.Patient p WHERE p.Email = v.Email);
GO

INSERT INTO dbo.Doctor
    (DepartmentID, FirstName, LastName, RegistrationNo, Phone)
SELECT d.DepartmentID, v.FirstName, v.LastName, v.RegistrationNo, v.Phone
FROM (VALUES
 (N'Cardiology',N'Priya',N'Subramanian','TN-MED-1001','9000000001'),
 (N'Neurology',N'Arun',N'Prakash','TN-MED-1002','9000000002'),
 (N'Orthopedics',N'Divya',N'Krishnan','TN-MED-1003','9000000003'),
 (N'General Medicine',N'Vikram',N'Rao','TN-MED-1004','9000000004')
) AS v(DepartmentName,FirstName,LastName,RegistrationNo,Phone)
JOIN dbo.Department d ON d.DepartmentName = v.DepartmentName
WHERE NOT EXISTS
(
    SELECT 1 FROM dbo.Doctor x WHERE x.RegistrationNo = v.RegistrationNo
);
GO

INSERT INTO dbo.Visit
    (FeedVisitKey, PatientID, DoctorID, DepartmentID, VisitDate, Diagnosis, Prescription, VisitStatus)
SELECT v.FeedVisitKey, p.PatientID, doc.DoctorID, doc.DepartmentID,
       v.VisitDate, v.Diagnosis, v.Prescription, v.VisitStatus
FROM (VALUES
 (N'SEED-0001',N'aarav@example.com','TN-MED-1001',CONVERT(date,'2026-12-10'),N'Hypertension',N'Monitor blood pressure; prescribed medication', 'CLOSED'),
 (N'SEED-0002',N'meera@example.com','TN-MED-1002',CONVERT(date,'2026-12-11'),N'Migraine',N'Rest and prescribed medication', 'OPEN'),
 (N'SEED-0003',N'kavin@example.com','TN-MED-1003',CONVERT(date,'2026-12-12'),N'Knee pain',N'Physiotherapy advised', 'IN_PROGRESS'),
 (N'SEED-0004',N'ananya@example.com','TN-MED-1004',CONVERT(date,'2026-12-13'),N'Viral fever',N'Fluids and rest', 'CLOSED'),
 (N'SEED-0005',N'rohan@example.com','TN-MED-1001',CONVERT(date,'2026-12-14'),N'Chest discomfort',N'ECG follow-up advised', 'OPEN')
) AS v(FeedVisitKey,Email,RegistrationNo,VisitDate,Diagnosis,Prescription,VisitStatus)
JOIN dbo.Patient p ON p.Email = v.Email
JOIN dbo.Doctor doc ON doc.RegistrationNo = v.RegistrationNo
WHERE NOT EXISTS (SELECT 1 FROM dbo.Visit x WHERE x.FeedVisitKey = v.FeedVisitKey);
GO

INSERT INTO dbo.Billing (VisitID, BillAmount, AmountPaid, PaymentStatus)
SELECT v.VisitID, x.BillAmount, x.AmountPaid, x.PaymentStatus
FROM (VALUES
 (N'SEED-0001',1500.00,1500.00,'PAID'),
 (N'SEED-0002',900.00,0.00,'PENDING'),
 (N'SEED-0003',1200.00,500.00,'PARTIAL'),
 (N'SEED-0004',700.00,700.00,'PAID'),
 (N'SEED-0005',1800.00,0.00,'PENDING')
) AS x(FeedVisitKey,BillAmount,AmountPaid,PaymentStatus)
JOIN dbo.Visit v ON v.FeedVisitKey = x.FeedVisitKey
WHERE NOT EXISTS (SELECT 1 FROM dbo.Billing b WHERE b.VisitID = v.VisitID);
GO

/* Verify */
SELECT * FROM dbo.Department;
SELECT * FROM dbo.Patient;
SELECT * FROM dbo.Doctor;
SELECT * FROM dbo.Visit;
SELECT * FROM dbo.Billing;
GO
