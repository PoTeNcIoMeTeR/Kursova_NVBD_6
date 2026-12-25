USE Polyclinic_OLTP;
GO

--  Перевірка часової узгодженості дати діагнозу з реєстрацією пацієнта та наймом лікаря
CREATE OR ALTER TRIGGER dbo.TR_Diagnoses_ValidateDates
ON dbo.Diagnoses
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.Patients p ON p.PatientID = i.PatientID
        INNER JOIN dbo.Doctors d  ON d.DoctorID  = i.DoctorID
        WHERE i.DiagnosisDate < p.RegistrationDate
           OR i.DiagnosisDate < d.HireDate
           OR i.DiagnosisDate > CAST(GETDATE() AS DATE)
    )
    BEGIN
        THROW 50001, N'Помилка валідації дат: дата діагнозу не може передувати даті реєстрації пацієнта, даті найму лікаря або бути в майбутньому.', 1;
    END;
END;
GO

-- Заборона призначення препаратів при наявності абсолютних протипоказань у пацієнта
--    та перевірка коректності дати призначення
CREATE OR ALTER TRIGGER dbo.TR_Prescriptions_CheckSafetyAndDates
ON dbo.Prescriptions
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
IF EXISTS (SELECT 1 FROM deleted)
   AND NOT (UPDATE(MedicineID) OR UPDATE(DiagnosisID) OR UPDATE(PrescribedDate))
BEGIN
    RETURN;
END;

    -- Перевірка, що дата призначення не передує даті встановлення діагнозу
    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.Diagnoses diag ON diag.DiagnosisID = i.DiagnosisID
        WHERE i.PrescribedDate < diag.DiagnosisDate
    )
    BEGIN
        THROW 50002, N'Дата призначення препарату не може передувати даті встановлення діагнозу.', 1;
    END;

    -- Перевірка абсолютних протипоказань за поточним діагнозом,
    -- іншими активними діагнозами або хронічними хворобами пацієнта
    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.Diagnoses curDiag
            ON curDiag.DiagnosisID = i.DiagnosisID
        INNER JOIN dbo.Diagnoses patDiag
            ON patDiag.PatientID = curDiag.PatientID
        INNER JOIN dbo.Diseases dis
            ON dis.DiseaseID = patDiag.DiseaseID
        INNER JOIN dbo.Contraindications c
            ON c.MedicineID = i.MedicineID
           AND c.DiseaseID  = patDiag.DiseaseID
        WHERE c.SeverityType = N'Абсолютне'
          AND (
              patDiag.DiagnosisID = curDiag.DiagnosisID
              OR patDiag.Status IN (N'Активний', N'На контролі')
              OR dis.IsChronic = 1
          )
    )
    BEGIN
        THROW 50003, N'Призначення заблоковано: виявлено абсолютне протипоказання до обраного лікарського засобу за наявною хворобою пацієнта.', 1;
    END;
END;
GO

-- Захист історичних даних лікаря (заміна фізичного видалення повідомленням про деактивацію)
CREATE OR ALTER TRIGGER dbo.TR_Doctors_ProtectHistory
ON dbo.Doctors
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM deleted del
        INNER JOIN dbo.Diagnoses d ON d.DoctorID = del.DoctorID
    )
    BEGIN
        THROW 50004, N'Заборонено фізичне видалення лікаря, який має записи в історіях хвороб. Використовуйте деактивацію (IsActive = 0).', 1;
    END;

    DELETE doc
    FROM dbo.Doctors doc
    INNER JOIN deleted del ON del.DoctorID = doc.DoctorID;
END;
GO
