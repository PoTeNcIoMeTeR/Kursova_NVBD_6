USE Polyclinic_OLTP;
GO

/*  Перевірка кількості згенерованих записів у всіх таблицях */
SELECT
    t.name AS TableName,
    SUM(p.rows) AS RowCountTotal
FROM sys.tables t
INNER JOIN sys.partitions p ON p.object_id = t.object_id
WHERE p.index_id IN (0, 1)
GROUP BY t.name
ORDER BY RowCountTotal DESC;
GO

/* Перевірка реалістичності, сезонності та відсутності порушень цілісності */
-- Розподіл діагнозів за місяцями (перевірка осінньо-зимової сезонності)
SELECT
    MONTH(DiagnosisDate) AS MonthNumber,
    COUNT(*) AS DiagnosesCount,
    CAST(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER() AS DECIMAL(5,2)) AS SharePercent
FROM dbo.Diagnoses
GROUP BY MONTH(DiagnosisDate)
ORDER BY MonthNumber;

-- Розподіл за роками (перевірка 10-річної історії)
SELECT
    YEAR(DiagnosisDate) AS DiagnosisYear,
    COUNT(*) AS DiagnosesCount
FROM dbo.Diagnoses
GROUP BY YEAR(DiagnosisDate)
ORDER BY DiagnosisYear;

-- Розподіл результатів лікування
SELECT
    Status,
    ISNULL(TreatmentResult, N'(Не закрито)') AS TreatmentResult,
    COUNT(*) AS CaseCount
FROM dbo.Diagnoses
GROUP BY Status, TreatmentResult
ORDER BY CaseCount DESC;

-- Контрольна перевірка відсутності абсолютних протипоказань у призначеннях (очікується 0)
SELECT COUNT(*) AS AbsoluteContraindicationViolations
FROM dbo.Prescriptions pr
INNER JOIN dbo.Diagnoses curDiag ON curDiag.DiagnosisID = pr.DiagnosisID
INNER JOIN dbo.Diagnoses patDiag ON patDiag.PatientID = curDiag.PatientID
INNER JOIN dbo.Diseases dis      ON dis.DiseaseID = patDiag.DiseaseID
INNER JOIN dbo.Contraindications c
    ON c.MedicineID = pr.MedicineID AND c.DiseaseID = patDiag.DiseaseID
WHERE c.SeverityType = N'Абсолютне'
  AND (
      patDiag.DiagnosisID = curDiag.DiagnosisID
      OR patDiag.Status IN (N'Активний', N'На контролі')
      OR dis.IsChronic = 1
  );

/* Тестування продуктивності запитів (з увімкненою статистикою IO та часу) */
CHECKPOINT;
DBCC DROPCLEANBUFFERS;
SET STATISTICS IO ON;
SET STATISTICS TIME ON;

-- Тест 1 (Звіт 2): Історія хвороби конкретного пацієнта
EXEC dbo.sp_GetPatientMedicalHistory @MedicalCardNumber = N'MC-0000125';

-- Тест 2 (Звіт 3): Завантаженість лікарів по місяцях за 2024 рік
SELECT
    doc.DoctorID,
    CONCAT(doc.LastName, N' ', doc.FirstName) AS DoctorName,
    MONTH(d.DiagnosisDate) AS MonthNum,
    COUNT(*) AS TotalCases,
    COUNT(DISTINCT d.PatientID) AS UniquePatients
FROM dbo.Diagnoses d
INNER JOIN dbo.Doctors doc ON doc.DoctorID = d.DoctorID
WHERE d.DiagnosisDate >= '2024-01-01' AND d.DiagnosisDate < '2025-01-01'
GROUP BY doc.DoctorID, doc.LastName, doc.FirstName, MONTH(d.DiagnosisDate)
ORDER BY doc.DoctorID, MonthNum;

-- Тест 3 (Звіт 4): Топ-10 препаратів за середньою оцінкою ефективності
SELECT TOP (10)
    m.MedicineName,
    m.PharmacologicalGroup,
    COUNT(*) AS PrescriptionCount,
    AVG(CAST(pr.EffectivenessScore AS DECIMAL(5,2))) AS AvgEffectiveness
FROM dbo.Prescriptions pr
INNER JOIN dbo.Medicines m ON m.MedicineID = pr.MedicineID
WHERE pr.EffectivenessScore IS NOT NULL
GROUP BY m.MedicineID, m.MedicineName, m.PharmacologicalGroup
HAVING COUNT(*) >= 100
ORDER BY AvgEffectiveness DESC;

-- Тест 4 (Звіт 5): Статистика захворювань за категоріями МКХ-10
SELECT
    dis.DiseaseCategory,
    COUNT(*) AS TotalCases,
    SUM(CASE WHEN d.TreatmentResult = N'Одужання' THEN 1 ELSE 0 END) AS RecoveredCount
FROM dbo.Diagnoses d
INNER JOIN dbo.Diseases dis ON dis.DiseaseID = d.DiseaseID
GROUP BY dis.DiseaseCategory
ORDER BY TotalCases DESC;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

/* Оновлення статистики оптимізатора та створення резервної копії БД */
EXEC sp_updatestats;
GO

DECLARE @BackupPath NVARCHAR(500) = CAST(SERVERPROPERTY('InstanceDefaultBackupPath') AS NVARCHAR(500));
IF RIGHT(@BackupPath, 1) <> N'\' SET @BackupPath += N'\';
DECLARE @BackupFile NVARCHAR(600) = @BackupPath + N'Polyclinic_OLTP_Full.bak';

BACKUP DATABASE Polyclinic_OLTP
TO DISK = @BackupFile
WITH FORMAT, COMPRESSION, STATS = 10,
     NAME = N'Polyclinic_OLTP Full Backup (Stage 2)';

PRINT N'Резервну копію успішно збережено: ' + @BackupFile;
GO
