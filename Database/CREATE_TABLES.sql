USE Polyclinic_OLTP;
GO

-- Довідник спеціальностей та відділень
CREATE TABLE dbo.Specializations (
    SpecializationID    INT IDENTITY(1,1)   NOT NULL,
    SpecializationName  NVARCHAR(100)       NOT NULL,
    DepartmentName      NVARCHAR(100)       NOT NULL,
    Description         NVARCHAR(500)       NULL,
    CONSTRAINT PK_Specializations PRIMARY KEY CLUSTERED (SpecializationID)
);
GO

--  Таблиця пацієнтів
CREATE TABLE dbo.Patients (
    PatientID           INT IDENTITY(1,1)   NOT NULL,
    MedicalCardNumber   NVARCHAR(20)        NOT NULL,
    LastName            NVARCHAR(50)        NOT NULL,
    FirstName           NVARCHAR(50)        NOT NULL,
    MiddleName          NVARCHAR(50)        NULL,
    DateOfBirth         DATE                NOT NULL,
    Gender              NVARCHAR(10)        NOT NULL,
    Phone               NVARCHAR(20)        NOT NULL,
    Address             NVARCHAR(250)       NOT NULL,
    BloodGroup          NVARCHAR(15)        NOT NULL,
    RegistrationDate    DATE                NOT NULL
        CONSTRAINT DF_Patients_RegistrationDate DEFAULT (CAST(GETDATE() AS DATE)),
    CONSTRAINT PK_Patients PRIMARY KEY CLUSTERED (PatientID)
);
GO

--  Таблиця лікарів
CREATE TABLE dbo.Doctors (
    DoctorID                INT IDENTITY(1,1)   NOT NULL,
    SpecializationID        INT                 NOT NULL,
    LicenseNumber           NVARCHAR(25)        NOT NULL,
    LastName                NVARCHAR(50)        NOT NULL,
    FirstName               NVARCHAR(50)        NOT NULL,
    MiddleName              NVARCHAR(50)        NULL,
    DateOfBirth             DATE                NOT NULL,
    QualificationCategory   NVARCHAR(30)        NOT NULL,
    HireDate                DATE                NOT NULL,
    OfficeNumber            NVARCHAR(15)        NOT NULL,
    IsActive                BIT                 NOT NULL
        CONSTRAINT DF_Doctors_IsActive DEFAULT (1),
    CONSTRAINT PK_Doctors PRIMARY KEY CLUSTERED (DoctorID)
);
GO

--  Довідник хвороб за МКХ-10
CREATE TABLE dbo.Diseases (
    DiseaseID           INT IDENTITY(1,1)   NOT NULL,
    ICD10Code           NVARCHAR(10)        NOT NULL,
    DiseaseName         NVARCHAR(200)       NOT NULL,
    DiseaseCategory     NVARCHAR(150)       NOT NULL,
    SeverityLevel       NVARCHAR(20)        NOT NULL,
    IsChronic           BIT                 NOT NULL
        CONSTRAINT DF_Diseases_IsChronic DEFAULT (0),
    CONSTRAINT PK_Diseases PRIMARY KEY CLUSTERED (DiseaseID)
);
GO

--  Таблиця діагнозів (основна таблиця фактів історій хвороб)
CREATE TABLE dbo.Diagnoses (
    DiagnosisID         INT IDENTITY(1,1)   NOT NULL,
    PatientID           INT                 NOT NULL,
    DoctorID            INT                 NOT NULL,
    DiseaseID           INT                 NOT NULL,
    DiagnosisDate       DATE                NOT NULL
        CONSTRAINT DF_Diagnoses_DiagnosisDate DEFAULT (CAST(GETDATE() AS DATE)),
    RecoveryDate        DATE                NULL,
    DiagnosisType       NVARCHAR(20)        NOT NULL,
    Symptoms            NVARCHAR(500)       NOT NULL,
    TreatmentResult     NVARCHAR(30)        NULL,
    Status              NVARCHAR(20)        NOT NULL
        CONSTRAINT DF_Diagnoses_Status DEFAULT (N'Активний'),
    CONSTRAINT PK_Diagnoses PRIMARY KEY CLUSTERED (DiagnosisID)
);
GO

--  Довідник ліків
CREATE TABLE dbo.Medicines (
    MedicineID              INT IDENTITY(1,1)   NOT NULL,
    MedicineName            NVARCHAR(150)       NOT NULL,
    ActiveSubstance         NVARCHAR(150)       NOT NULL,
    PharmacologicalGroup    NVARCHAR(100)       NOT NULL,
    Form                    NVARCHAR(50)        NOT NULL,
    Manufacturer            NVARCHAR(120)       NOT NULL,
    UnitPrice               DECIMAL(10, 2)      NOT NULL,
    RequiresPrescription    BIT                 NOT NULL
        CONSTRAINT DF_Medicines_RequiresPrescription DEFAULT (1),
    CONSTRAINT PK_Medicines PRIMARY KEY CLUSTERED (MedicineID)
);
GO

--  Асоціативна таблиця призначень ліків (декомпозиція M:N)
CREATE TABLE dbo.Prescriptions (
    PrescriptionID      INT IDENTITY(1,1)   NOT NULL,
    DiagnosisID         INT                 NOT NULL,
    MedicineID          INT                 NOT NULL,
    Dosage              NVARCHAR(50)        NOT NULL,
    Frequency           NVARCHAR(50)        NOT NULL,
    DurationDays        INT                 NOT NULL,
    PrescribedDate      DATE                NOT NULL
        CONSTRAINT DF_Prescriptions_PrescribedDate DEFAULT (CAST(GETDATE() AS DATE)),
    EffectivenessScore  TINYINT             NULL,
    CONSTRAINT PK_Prescriptions PRIMARY KEY CLUSTERED (PrescriptionID)
);
GO

--  Таблиця протипоказань
CREATE TABLE dbo.Contraindications (
    ContraindicationID  INT IDENTITY(1,1)   NOT NULL,
    MedicineID          INT                 NOT NULL,
    DiseaseID           INT                 NOT NULL,
    SeverityType        NVARCHAR(20)        NOT NULL,
    Description         NVARCHAR(500)       NOT NULL,
    CONSTRAINT PK_Contraindications PRIMARY KEY CLUSTERED (ContraindicationID)
);
GO
