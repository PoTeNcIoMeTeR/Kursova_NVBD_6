USE Polyclinic_OLTP;
GO

/*  Зовнішні ключі (FOREIGN KEY) з забороню фізичного видалення */
ALTER TABLE dbo.Doctors
    ADD CONSTRAINT FK_Doctors_Specializations
    FOREIGN KEY (SpecializationID) REFERENCES dbo.Specializations(SpecializationID)
    ON DELETE NO ACTION;
GO

ALTER TABLE dbo.Diagnoses
    ADD CONSTRAINT FK_Diagnoses_Patients
    FOREIGN KEY (PatientID) REFERENCES dbo.Patients(PatientID)
    ON DELETE NO ACTION,
    CONSTRAINT FK_Diagnoses_Doctors
    FOREIGN KEY (DoctorID) REFERENCES dbo.Doctors(DoctorID)
    ON DELETE NO ACTION,
    CONSTRAINT FK_Diagnoses_Diseases
    FOREIGN KEY (DiseaseID) REFERENCES dbo.Diseases(DiseaseID)
    ON DELETE NO ACTION;
GO

ALTER TABLE dbo.Prescriptions
    ADD CONSTRAINT FK_Prescriptions_Diagnoses
    FOREIGN KEY (DiagnosisID) REFERENCES dbo.Diagnoses(DiagnosisID)
    ON DELETE NO ACTION,
    CONSTRAINT FK_Prescriptions_Medicines
    FOREIGN KEY (MedicineID) REFERENCES dbo.Medicines(MedicineID)
    ON DELETE NO ACTION;
GO

ALTER TABLE dbo.Contraindications
    ADD CONSTRAINT FK_Contraindications_Medicines
    FOREIGN KEY (MedicineID) REFERENCES dbo.Medicines(MedicineID)
    ON DELETE NO ACTION,
    CONSTRAINT FK_Contraindications_Diseases
    FOREIGN KEY (DiseaseID) REFERENCES dbo.Diseases(DiseaseID)
    ON DELETE NO ACTION;
GO

/*  Альтернативні унікальні ключі (UNIQUE) */
ALTER TABLE dbo.Specializations
    ADD CONSTRAINT UQ_Specializations_Name UNIQUE (SpecializationName);
GO

ALTER TABLE dbo.Doctors
    ADD CONSTRAINT UQ_Doctors_LicenseNumber UNIQUE (LicenseNumber);
GO

ALTER TABLE dbo.Diseases
    ADD CONSTRAINT UQ_Diseases_ICD10Code UNIQUE (ICD10Code);
GO

ALTER TABLE dbo.Medicines
    ADD CONSTRAINT UQ_Medicines_Name_Form_Manufacturer
    UNIQUE (MedicineName, Form, Manufacturer);
GO

/*  обмеження перевірки (CHECK CONSTRAINTS) */
ALTER TABLE dbo.Patients
    ADD CONSTRAINT CK_Patients_DateOfBirth
        CHECK (DateOfBirth >= '1900-01-01' AND DateOfBirth <= CAST(GETDATE() AS DATE)),
    CONSTRAINT CK_Patients_RegistrationDate
        CHECK (RegistrationDate >= DateOfBirth AND RegistrationDate <= CAST(GETDATE() AS DATE)),
    CONSTRAINT CK_Patients_Gender
        CHECK (Gender IN (N'Чоловіча', N'Жіноча')),
    CONSTRAINT CK_Patients_BloodGroup
        CHECK (BloodGroup IN (
            N'O(I) Rh+', N'O(I) Rh-',
            N'A(II) Rh+', N'A(II) Rh-',
            N'B(III) Rh+', N'B(III) Rh-',
            N'AB(IV) Rh+', N'AB(IV) Rh-'
        ));
GO

ALTER TABLE dbo.Doctors
    ADD CONSTRAINT CK_Doctors_HireAge
        CHECK (HireDate >= DATEADD(YEAR, 22, DateOfBirth) AND HireDate <= CAST(GETDATE() AS DATE)),
    CONSTRAINT CK_Doctors_Qualification
        CHECK (QualificationCategory IN (N'Вища', N'Перша', N'Друга', N'Спеціаліст'));
GO

ALTER TABLE dbo.Diseases
    ADD CONSTRAINT CK_Diseases_SeverityLevel
        CHECK (SeverityLevel IN (N'Легкий', N'Середній', N'Тяжкий'));
GO

ALTER TABLE dbo.Diagnoses
    ADD CONSTRAINT CK_Diagnoses_Dates
        CHECK (RecoveryDate IS NULL OR RecoveryDate >= DiagnosisDate),
    CONSTRAINT CK_Diagnoses_Type
        CHECK (DiagnosisType IN (N'Первинний', N'Повторний', N'Уточнений')),
    CONSTRAINT CK_Diagnoses_Status
        CHECK (Status IN (N'Активний', N'Завершено', N'На контролі')),
    CONSTRAINT CK_Diagnoses_Result
        CHECK (TreatmentResult IS NULL OR TreatmentResult IN (
            N'Одужання', N'Покращення', N'Без змін', N'Погіршення', N'Госпіталізація'
        )),
    CONSTRAINT CK_Diagnoses_ClosedCase
        CHECK (Status <> N'Завершено' OR (RecoveryDate IS NOT NULL AND TreatmentResult IS NOT NULL));
GO

ALTER TABLE dbo.Medicines
    ADD CONSTRAINT CK_Medicines_UnitPrice
        CHECK (UnitPrice > 0);
GO

ALTER TABLE dbo.Prescriptions
    ADD CONSTRAINT CK_Prescriptions_DurationDays
        CHECK (DurationDays > 0),
    CONSTRAINT CK_Prescriptions_EffectivenessScore
        CHECK (EffectivenessScore IS NULL OR (EffectivenessScore BETWEEN 1 AND 10));
GO

ALTER TABLE dbo.Contraindications
    ADD CONSTRAINT CK_Contraindications_SeverityType
        CHECK (SeverityType IN (N'Абсолютне', N'Відносне'));
GO

/*  Некластеризовані, покривін та фільтровані індекси*/
CREATE UNIQUE NONCLUSTERED INDEX IX_Patients_MedicalCardNumber
    ON dbo.Patients (MedicalCardNumber)
    INCLUDE (LastName, FirstName, MiddleName, DateOfBirth);
GO

CREATE NONCLUSTERED INDEX IX_Patients_FullName
    ON dbo.Patients (LastName, FirstName, MiddleName)
    INCLUDE (MedicalCardNumber, DateOfBirth, Gender, Phone);
GO

CREATE NONCLUSTERED INDEX IX_Doctors_SpecializationID_IsActive
    ON dbo.Doctors (SpecializationID, IsActive)
    INCLUDE (LastName, FirstName, MiddleName, QualificationCategory, OfficeNumber);
GO

CREATE NONCLUSTERED INDEX IX_Diseases_Category
    ON dbo.Diseases (DiseaseCategory, IsChronic)
    INCLUDE (ICD10Code, DiseaseName, SeverityLevel);
GO

CREATE NONCLUSTERED INDEX IX_Diagnoses_PatientID_Date
    ON dbo.Diagnoses (PatientID, DiagnosisDate DESC)
    INCLUDE (DoctorID, DiseaseID, DiagnosisType, TreatmentResult, Status, RecoveryDate);
GO

CREATE NONCLUSTERED INDEX IX_Diagnoses_DoctorID_Date
    ON dbo.Diagnoses (DoctorID, DiagnosisDate)
    INCLUDE (PatientID, DiseaseID, TreatmentResult, Status);
GO

CREATE NONCLUSTERED INDEX IX_Diagnoses_DiseaseID_Date
    ON dbo.Diagnoses (DiseaseID, DiagnosisDate)
    INCLUDE (PatientID, DoctorID, TreatmentResult, Status);
GO

CREATE NONCLUSTERED INDEX IX_Diagnoses_ActiveStatus
    ON dbo.Diagnoses (PatientID, DiseaseID)
    INCLUDE (DiagnosisDate)
    WHERE Status IN (N'Активний', N'На контролі');
GO

CREATE NONCLUSTERED INDEX IX_Prescriptions_DiagnosisID
    ON dbo.Prescriptions (DiagnosisID, MedicineID)
    INCLUDE (Dosage, Frequency, DurationDays, PrescribedDate, EffectivenessScore);
GO

CREATE NONCLUSTERED INDEX IX_Prescriptions_MedicineID
    ON dbo.Prescriptions (MedicineID)
    INCLUDE (DiagnosisID, EffectivenessScore, DurationDays);
GO

CREATE UNIQUE NONCLUSTERED INDEX UQ_Contraindications_Med_Dis
    ON dbo.Contraindications (MedicineID, DiseaseID)
    INCLUDE (SeverityType);
GO
