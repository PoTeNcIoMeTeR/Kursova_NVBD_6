USE Polyclinic_OLTP;
GO

--  Скалярна функція розрахунку повного віку пацієнта на вказану дату
CREATE OR ALTER FUNCTION dbo.fn_GetPatientAge (
    @DateOfBirth DATE,
    @AsOfDate    DATE = NULL
)
RETURNS INT
AS
BEGIN
    DECLARE @RefDate DATE = ISNULL(@AsOfDate, CAST(GETDATE() AS DATE));
    DECLARE @Age INT = DATEDIFF(YEAR, @DateOfBirth, @RefDate)
        - CASE
            WHEN DATEADD(YEAR, DATEDIFF(YEAR, @DateOfBirth, @RefDate), @DateOfBirth) > @RefDate
            THEN 1
            ELSE 0
          END;
    RETURN @Age;
END;
GO

--  Таблична функція аналізу помісячної завантаженості лікаря за рік (для звіту 3)
CREATE OR ALTER FUNCTION dbo.fn_GetDoctorMonthlyWorkload (
    @DoctorID INT,
    @Year     INT
)
RETURNS TABLE
AS
RETURN (
    SELECT
        MONTH(d.DiagnosisDate)      AS MonthNumber,
        COUNT(*)                    AS TotalDiagnoses,
        COUNT(DISTINCT d.PatientID) AS UniquePatients,
        SUM(CASE WHEN d.TreatmentResult IN (N'Одужання', N'Покращення') THEN 1 ELSE 0 END) AS PositiveOutcomes
    FROM dbo.Diagnoses d
    WHERE d.DoctorID = @DoctorID
      AND YEAR(d.DiagnosisDate) = @Year
    GROUP BY MONTH(d.DiagnosisDate)
);
GO

-- Збережена процедура реєстрації нового діагнозу
CREATE OR ALTER PROCEDURE dbo.sp_RegisterDiagnosis
    @PatientID      INT,
    @DoctorID       INT,
    @DiseaseID      INT,
    @DiagnosisDate  DATE,
    @DiagnosisType  NVARCHAR(20),
    @Symptoms       NVARCHAR(500),
    @NewDiagnosisID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Doctors WHERE DoctorID = @DoctorID AND IsActive = 1)
    BEGIN
        THROW 50010, N'Обраний лікар не знайдений або є неактивним.', 1;
    END;

    INSERT INTO dbo.Diagnoses (
        PatientID, DoctorID, DiseaseID, DiagnosisDate,
        DiagnosisType, Symptoms, Status
    )
    VALUES (
        @PatientID, @DoctorID, @DiseaseID, ISNULL(@DiagnosisDate, CAST(GETDATE() AS DATE)),
        @DiagnosisType, @Symptoms, N'Активний'
    );

    SET @NewDiagnosisID = SCOPE_IDENTITY();
END;
GO

--  Збережена процедура призначення препарату з попередженням про відносні протипоказання
CREATE OR ALTER PROCEDURE dbo.sp_AddPrescription
    @DiagnosisID    INT,
    @MedicineID     INT,
    @Dosage         NVARCHAR(50),
    @Frequency      NVARCHAR(50),
    @DurationDays   INT,
    @PrescribedDate DATE = NULL,
    @WarningMessage NVARCHAR(500) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @WarningMessage = NULL;

    -- Перевірка наявності відносних протипоказань (не блокують, але інформують лікаря)
    SELECT TOP (1)
        @WarningMessage = N'Увага! Відносне протипоказання: ' + c.Description
    FROM dbo.Diagnoses curDiag
    INNER JOIN dbo.Diagnoses patDiag ON patDiag.PatientID = curDiag.PatientID
    INNER JOIN dbo.Diseases dis      ON dis.DiseaseID = patDiag.DiseaseID
    INNER JOIN dbo.Contraindications c
        ON c.MedicineID = @MedicineID AND c.DiseaseID = patDiag.DiseaseID
    WHERE curDiag.DiagnosisID = @DiagnosisID
      AND c.SeverityType = N'Відносне'
      AND (
          patDiag.DiagnosisID = curDiag.DiagnosisID
          OR patDiag.Status IN (N'Активний', N'На контролі')
          OR dis.IsChronic = 1
      );

    -- Вставка (абсолютні протипоказання автоматично заблокує тригер TR_Prescriptions_CheckSafetyAndDates)
    INSERT INTO dbo.Prescriptions (
        DiagnosisID, MedicineID, Dosage, Frequency, DurationDays, PrescribedDate
    )
    VALUES (
        @DiagnosisID, @MedicineID, @Dosage, @Frequency, @DurationDays,
        ISNULL(@PrescribedDate, CAST(GETDATE() AS DATE))
    );
END;
GO

-- Збережена процедура закриття клінічного випадку та фіксації результату
CREATE OR ALTER PROCEDURE dbo.sp_CloseDiagnosis
    @DiagnosisID        INT,
    @RecoveryDate       DATE,
    @TreatmentResult    NVARCHAR(30),
    @EffectivenessScore TINYINT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE dbo.Diagnoses
        SET Status          = N'Завершено',
            RecoveryDate    = @RecoveryDate,
            TreatmentResult = @TreatmentResult
        WHERE DiagnosisID = @DiagnosisID;

        IF @@ROWCOUNT = 0
            THROW 50011, N'Запис діагнозу з вказаним ідентифікатором не знайдено.', 1;

        IF @EffectivenessScore IS NOT NULL
        BEGIN
            UPDATE dbo.Prescriptions
            SET EffectivenessScore = @EffectivenessScore
            WHERE DiagnosisID = @DiagnosisID
              AND EffectivenessScore IS NULL;
        END;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

--Збережена процедура отримання повної історії хвороби пацієнта (для звіту 2)
CREATE OR ALTER PROCEDURE dbo.sp_GetPatientMedicalHistory
    @MedicalCardNumber NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        p.MedicalCardNumber,
        CONCAT(p.LastName, N' ', p.FirstName, N' ', ISNULL(p.MiddleName, N'')) AS PatientFullName,
        dbo.fn_GetPatientAge(p.DateOfBirth, d.DiagnosisDate) AS AgeAtDiagnosis,
        d.DiagnosisID,
        d.DiagnosisDate,
        d.RecoveryDate,
        dis.ICD10Code,
        dis.DiseaseName,
        d.DiagnosisType,
        d.Status,
        d.TreatmentResult,
        CONCAT(doc.LastName, N' ', doc.FirstName) AS DoctorName,
        sp.SpecializationName,
        m.MedicineName,
        pr.Dosage,
        pr.Frequency,
        pr.DurationDays,
        pr.EffectivenessScore
    FROM dbo.Patients p
    INNER JOIN dbo.Diagnoses d       ON d.PatientID = p.PatientID
    INNER JOIN dbo.Diseases dis      ON dis.DiseaseID = d.DiseaseID
    INNER JOIN dbo.Doctors doc       ON doc.DoctorID = d.DoctorID
    INNER JOIN dbo.Specializations sp ON sp.SpecializationID = doc.SpecializationID
    LEFT JOIN dbo.Prescriptions pr   ON pr.DiagnosisID = d.DiagnosisID
    LEFT JOIN dbo.Medicines m        ON m.MedicineID = pr.MedicineID
    WHERE p.MedicalCardNumber = @MedicalCardNumber
    ORDER BY d.DiagnosisDate DESC, pr.PrescribedDate ASC;
END;
GO
