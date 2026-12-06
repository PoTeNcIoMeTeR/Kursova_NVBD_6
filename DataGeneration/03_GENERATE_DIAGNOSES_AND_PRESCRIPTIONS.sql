USE Polyclinic_OLTP;
GO

SET NOCOUNT ON;

DECLARE @Today     DATE = CAST(GETDATE() AS DATE);
DECLARE @StartDate DATE = DATEADD(YEAR, -10, @Today);
DECLARE @StartYear INT  = YEAR(@StartDate);

/* Генерація діагнозів (6 пакетів по 100 000 рядків) */
DECLARE @SymptomsList TABLE (ID INT PRIMARY KEY, Txt NVARCHAR(500));
INSERT INTO @SymptomsList VALUES
(1, N'Підвищення температури тіла, загальна слабкість, головний біль'),
(2, N'Кашель, закладеність носа, біль у горлі'),
(3, N'Підвищений артеріальний тиск, запаморочення, шум у вухах'),
(4, N'Тяжкість у животі, печія, періодичний біль у надчеревній ділянці'),
(5, N'Ниючий біль у попереку, обмеження рухливості'),
(6, N'Задишка при фізичному навантаженні, прискорене серцебиття'),
(7, N'Шкірний висип, свербіж, почервоніння'),
(8, N'Зниження гостроти зору, швидка втомлюваність очей'),
(9, N'Тривалий головний біль, світлобоязнь, нудота'),
(10,N'Підвищена стомлюваність, сухість у роті, спрага');

DROP TABLE IF EXISTS #DiagSeed;
CREATE TABLE #DiagSeed (
    PatientID   INT NOT NULL,
    DoctorID    INT NOT NULL,
    DiseaseID   INT NOT NULL,
    TargetMonth INT NOT NULL,
    YearOffset  INT NOT NULL,
    TargetDay   INT NOT NULL,
    RndA        INT NOT NULL,
    RndB        INT NOT NULL,
    SympID      INT NOT NULL
);

DECLARE @DiagBatch INT = 1;
WHILE @DiagBatch <= 6
BEGIN
    TRUNCATE TABLE #DiagSeed;

    ;WITH E1(N) AS (SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1
                    UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1),
    E2(N) AS (SELECT 1 FROM E1 a CROSS JOIN E1 b),
    E4(N) AS (SELECT 1 FROM E2 a CROSS JOIN E2 b),
    E5(N) AS (SELECT 1 FROM E4 CROSS JOIN E1)
    INSERT INTO #DiagSeed (PatientID, DoctorID, DiseaseID, TargetMonth, YearOffset, TargetDay, RndA, RndB, SympID)
    SELECT
        (ABS(CHECKSUM(NEWID())) % 100000) + 1,
        (ABS(CHECKSUM(NEWID())) % 500) + 1,
        CASE
            WHEN ABS(CHECKSUM(NEWID())) % 100 < 70 THEN
                CASE WHEN ABS(CHECKSUM(NEWID())) % 100 < 50
                     THEN (ABS(CHECKSUM(NEWID())) % 25) + 1
                     ELSE (ABS(CHECKSUM(NEWID())) % 200) + 1
                END
            ELSE 201 + (ABS(CHECKSUM(NEWID())) % 800)
        END,
        CASE (ABS(CHECKSUM(NEWID())) % 17) + 1
            WHEN 1  THEN 11 WHEN 2  THEN 11
            WHEN 3  THEN 12 WHEN 4  THEN 12
            WHEN 5  THEN 1  WHEN 6  THEN 1
            WHEN 7  THEN 2  WHEN 8  THEN 2
            WHEN 9  THEN 3  WHEN 10 THEN 3
            WHEN 11 THEN 4  WHEN 12 THEN 5
            WHEN 13 THEN 6  WHEN 14 THEN 7
            WHEN 15 THEN 8  WHEN 16 THEN 9
            ELSE 10
        END,
        ABS(CHECKSUM(NEWID())) % 11,
        (ABS(CHECKSUM(NEWID())) % 28) + 1,
        ABS(CHECKSUM(NEWID())),
        ABS(CHECKSUM(NEWID())),
        (ABS(CHECKSUM(NEWID())) % 10) + 1
    FROM E5;

    ;WITH WithCandidateDate AS (
        SELECT
            r.PatientID,
            r.DoctorID,
            r.DiseaseID,
            r.RndA,
            r.RndB,
            r.SympID,
            CASE
                WHEN p.RegistrationDate >= doc.HireDate AND p.RegistrationDate >= @StartDate THEN p.RegistrationDate
                WHEN doc.HireDate >= @StartDate THEN doc.HireDate
                ELSE @StartDate
            END AS MinValidDate,
            DATEFROMPARTS(@StartYear + r.YearOffset, r.TargetMonth, r.TargetDay) AS SeasonDate
        FROM #DiagSeed r
        INNER JOIN dbo.Patients p   ON p.PatientID = r.PatientID
        INNER JOIN dbo.Doctors  doc ON doc.DoctorID = r.DoctorID
    ),
    FinalDates AS (
        SELECT
            PatientID,
            DoctorID,
            DiseaseID,
            RndA,
            RndB,
            SympID,
            CASE
                WHEN SeasonDate >= MinValidDate AND SeasonDate <= @Today THEN SeasonDate
                ELSE DATEADD(DAY,
                        RndA % (DATEDIFF(DAY, MinValidDate, @Today) + 1),
                        MinValidDate)
            END AS DiagnosisDate
        FROM WithCandidateDate
    ),
    WithStatus AS (
        SELECT
            PatientID,
            DoctorID,
            DiseaseID,
            DiagnosisDate,
            RndA,
            RndB,
            SympID,
            CASE
                WHEN DiagnosisDate >= DATEADD(DAY, -14, @Today) AND (RndA % 10 < 6) THEN N'Активний'
                WHEN RndA % 10 = 9 THEN N'На контролі'
                ELSE N'Завершено'
            END AS StatusVal
        FROM FinalDates
    )
    INSERT INTO dbo.Diagnoses (
        PatientID, DoctorID, DiseaseID, DiagnosisDate,
        RecoveryDate, DiagnosisType, Symptoms, TreatmentResult, Status
    )
    SELECT
        ws.PatientID,
        ws.DoctorID,
        ws.DiseaseID,
        ws.DiagnosisDate,
        CASE
            WHEN ws.StatusVal <> N'Завершено' THEN NULL
            WHEN DATEADD(DAY, (ws.RndB % 25) + 3, ws.DiagnosisDate) > @Today THEN @Today
            ELSE DATEADD(DAY, (ws.RndB % 25) + 3, ws.DiagnosisDate)
        END,
        CASE (ws.RndA % 10)
            WHEN 0 THEN N'Повторний'
            WHEN 1 THEN N'Уточнений'
            ELSE N'Первинний'
        END,
        sl.Txt,
        CASE
            WHEN ws.StatusVal <> N'Завершено' THEN NULL
            WHEN ws.RndB % 100 < 65 THEN N'Одужання'
            WHEN ws.RndB % 100 < 87 THEN N'Покращення'
            WHEN ws.RndB % 100 < 94 THEN N'Без змін'
            WHEN ws.RndB % 100 < 98 THEN N'Госпіталізація'
            ELSE N'Погіршення'
        END,
        ws.StatusVal
    FROM WithStatus ws
    INNER JOIN @SymptomsList sl ON sl.ID = ws.SympID;

    PRINT N'Згенеровано пакет діагнозів ' + CAST(@DiagBatch AS NVARCHAR(2)) + N'/6 (по 100 000 рядків).';
    SET @DiagBatch += 1;
END;

DROP TABLE #DiagSeed;

/*  Підготовка кешу абсолютних протипоказань  */
DROP TABLE IF EXISTS #PatientBlockedMedicines;
CREATE TABLE #PatientBlockedMedicines (
    PatientID  INT NOT NULL,
    MedicineID INT NOT NULL,
    PRIMARY KEY CLUSTERED (PatientID, MedicineID)
);

INSERT INTO #PatientBlockedMedicines (PatientID, MedicineID)
SELECT DISTINCT
    d.PatientID,
    c.MedicineID
FROM dbo.Diagnoses d
INNER JOIN dbo.Diseases dis ON dis.DiseaseID = d.DiseaseID
INNER JOIN dbo.Contraindications c ON c.DiseaseID = d.DiseaseID
WHERE c.SeverityType = N'Абсолютне'
  AND (d.Status IN (N'Активний', N'На контролі') OR dis.IsChronic = 1);

/*  Генерація призначень ліків (12 пакетів по 100 000 рядків) */
DECLARE @Dosages TABLE (ID INT PRIMARY KEY, Val NVARCHAR(50));
INSERT INTO @Dosages VALUES (1,N'500 мг'),(2,N'250 мг'),(3,N'100 мг'),(4,N'50 мг'),(5,N'10 мл'),(6,N'20 мг'),(7,N'1000 мг'),(8,N'400 мг');

DECLARE @Freqs TABLE (ID INT PRIMARY KEY, Val NVARCHAR(50));
INSERT INTO @Freqs VALUES (1,N'1 раз на добу'),(2,N'2 рази на добу'),(3,N'3 рази на добу'),(4,N'Кожні 8 годин'),(5,N'Перед сном');

DROP TABLE IF EXISTS #PrescSeed;
CREATE TABLE #PrescSeed (
    DiagnosisID     INT NOT NULL,
    PatientID       INT NOT NULL,
    DiseaseID       INT NOT NULL,
    DiagnosisDate   DATE NOT NULL,
    Status          NVARCHAR(20) NOT NULL,
    TreatmentResult NVARCHAR(30) NULL,
    SlotNo          INT NOT NULL,
    CandMed1        INT NOT NULL,
    CandMed2        INT NOT NULL,
    RndP            INT NOT NULL,
    DosageID        INT NOT NULL,
    FreqID          INT NOT NULL
);

DECLARE @BatchSize INT = 50000;
DECLARE @CurStart  INT = 1;
DECLARE @MaxDiagID INT = 600000;
DECLARE @PrescStep INT = 1;

WHILE @CurStart <= @MaxDiagID
BEGIN
    TRUNCATE TABLE #PrescSeed;

    ;WITH Slots AS (
        SELECT 0 AS SlotNo UNION ALL SELECT 1
    )
    INSERT INTO #PrescSeed (
        DiagnosisID, PatientID, DiseaseID, DiagnosisDate,
        Status, TreatmentResult, SlotNo, CandMed1, CandMed2, RndP, DosageID, FreqID
    )
    SELECT
        d.DiagnosisID,
        d.PatientID,
        d.DiseaseID,
        d.DiagnosisDate,
        d.Status,
        d.TreatmentResult,
        s.SlotNo,
        (ABS(CHECKSUM(NEWID())) % 1495) + 1,
        (ABS(CHECKSUM(NEWID())) % 1495) + 1,
        ABS(CHECKSUM(NEWID())),
        (ABS(CHECKSUM(NEWID())) % 8) + 1,
        (ABS(CHECKSUM(NEWID())) % 5) + 1
    FROM dbo.Diagnoses d
    CROSS JOIN Slots s
    WHERE d.DiagnosisID BETWEEN @CurStart AND @CurStart + @BatchSize - 1;

    ;WITH SafeMed AS (
        SELECT
            ps.*,
            CASE
                WHEN NOT EXISTS (
                    SELECT 1 FROM #PatientBlockedMedicines b
                    WHERE b.PatientID = ps.PatientID AND b.MedicineID = ps.CandMed1
                ) AND NOT EXISTS (
                    SELECT 1 FROM dbo.Contraindications c
                    WHERE c.DiseaseID = ps.DiseaseID AND c.MedicineID = ps.CandMed1 AND c.SeverityType = N'Абсолютне'
                ) THEN ps.CandMed1
                WHEN NOT EXISTS (
                    SELECT 1 FROM #PatientBlockedMedicines b
                    WHERE b.PatientID = ps.PatientID AND b.MedicineID = ps.CandMed2
                ) AND NOT EXISTS (
                    SELECT 1 FROM dbo.Contraindications c
                    WHERE c.DiseaseID = ps.DiseaseID AND c.MedicineID = ps.CandMed2 AND c.SeverityType = N'Абсолютне'
                ) THEN ps.CandMed2
                ELSE 1496 + (ps.DiagnosisID % 5)
            END AS SafeMedicineID
        FROM #PrescSeed ps
    )
    INSERT INTO dbo.Prescriptions (
        DiagnosisID, MedicineID, Dosage, Frequency,
        DurationDays, PrescribedDate, EffectivenessScore
    )
    SELECT
        sm.DiagnosisID,
        sm.SafeMedicineID,
        dos.Val,
        frq.Val,
        ((sm.RndP % 26) + 5),
        CASE
            WHEN DATEADD(DAY, sm.SlotNo, sm.DiagnosisDate) <= @Today
            THEN DATEADD(DAY, sm.SlotNo, sm.DiagnosisDate)
            ELSE sm.DiagnosisDate
        END,
        CASE
            WHEN sm.Status = N'Активний' THEN NULL
            WHEN sm.TreatmentResult = N'Одужання'   THEN 8 + (sm.RndP % 3)
            WHEN sm.TreatmentResult = N'Покращення' THEN 6 + (sm.RndP % 3)
            WHEN sm.TreatmentResult = N'Без змін'   THEN 4 + (sm.RndP % 2)
            WHEN sm.TreatmentResult IN (N'Погіршення', N'Госпіталізація') THEN 1 + (sm.RndP % 3)
            ELSE 5 + (sm.RndP % 4)
        END
    FROM SafeMed sm
    INNER JOIN @Dosages dos ON dos.ID = sm.DosageID
    INNER JOIN @Freqs   frq ON frq.ID = sm.FreqID;

    PRINT N'Згенеровано пакет призначень ' + CAST(@PrescStep AS NVARCHAR(2)) + N'/12 (по 100 000 рядків).';
    SET @CurStart += @BatchSize;
    SET @PrescStep += 1;
END;

DROP TABLE #PrescSeed;
DROP TABLE #PatientBlockedMedicines;

PRINT N' 600 000 діагнозів та 1 200 000 призначень згенеровано';
GO