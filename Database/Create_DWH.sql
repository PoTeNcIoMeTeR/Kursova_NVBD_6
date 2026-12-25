USE master;
GO

IF DB_ID(N'Polyclinic_DWH') IS NOT NULL
BEGIN
    ALTER DATABASE Polyclinic_DWH SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE Polyclinic_DWH;
END;
GO

CREATE DATABASE Polyclinic_DWH;
GO

ALTER DATABASE Polyclinic_DWH
MODIFY FILE (
    NAME = N'Polyclinic_DWH',
    SIZE = 128MB,
    MAXSIZE = UNLIMITED,
    FILEGROWTH = 64MB
);
GO

ALTER DATABASE Polyclinic_DWH
MODIFY FILE (
    NAME = N'Polyclinic_DWH_log',
    SIZE = 64MB,
    MAXSIZE = UNLIMITED,
    FILEGROWTH = 32MB
);
GO

ALTER DATABASE Polyclinic_DWH SET RECOVERY SIMPLE;
GO

USE Polyclinic_DWH;
GO

/*  ТАБЛИЦІ ВИМІРІВ (DIMENSION TABLES — 6 вимірів)*/

--  Часовий вимір (Time Dimension)
CREATE TABLE dbo.Dim_Date (
    DateKey         INT             NOT NULL, -- формат YYYYMMDD (напр. 20250314)
    FullDate        DATE            NOT NULL,
    YearNumber      SMALLINT        NOT NULL,
    QuarterNumber   TINYINT         NOT NULL,
    MonthNumber     TINYINT         NOT NULL,
    MonthName       NVARCHAR(20)    NOT NULL,
    DayOfMonth      TINYINT         NOT NULL,
    DayOfWeekNumber TINYINT         NOT NULL, -- 1..7
    DayOfWeekName   NVARCHAR(20)    NOT NULL,
    WeekOfYear      TINYINT         NOT NULL,
    Season          NVARCHAR(20)    NOT NULL,
    IsWeekend       BIT             NOT NULL,
    IsHoliday       BIT             NOT NULL,
    CONSTRAINT PK_Dim_Date PRIMARY KEY CLUSTERED (DateKey),
    CONSTRAINT UQ_Dim_Date_FullDate UNIQUE (FullDate)
);
GO

-- Вимір пацієнтів 
CREATE TABLE dbo.Dim_Patient (
    PatientKey          INT IDENTITY(1,1)   NOT NULL,
    PatientID           INT                 NOT NULL, -- бізнес-ключ 
    MedicalCardNumber   NVARCHAR(20)        NOT NULL,
    FullName            NVARCHAR(160)       NOT NULL,
    DateOfBirth         DATE                NOT NULL,
    Gender              NVARCHAR(10)        NOT NULL,
    BloodGroup          NVARCHAR(15)        NOT NULL,
    AgeYears            SMALLINT            NOT NULL,
    AgeGroup            NVARCHAR(30)        NOT NULL,
    RegistrationDate    DATE                NOT NULL,
    CONSTRAINT PK_Dim_Patient PRIMARY KEY CLUSTERED (PatientKey)
);
GO

--  Вимір лікарів
CREATE TABLE dbo.Dim_Doctor (
    DoctorKey               INT IDENTITY(1,1)   NOT NULL,
    DoctorID                INT                 NOT NULL, -- бізнес-ключ
    LicenseNumber           NVARCHAR(25)        NOT NULL,
    FullName                NVARCHAR(160)       NOT NULL,
    SpecializationName      NVARCHAR(100)       NOT NULL,
    DepartmentName          NVARCHAR(100)       NOT NULL,
    QualificationCategory   NVARCHAR(30)        NOT NULL,
    OfficeNumber            NVARCHAR(15)        NOT NULL,
    HireDate                DATE                NOT NULL,
    IsActive                BIT                 NOT NULL,
    ValidFrom               DATETIME2(0)        NOT NULL,
    ValidTo                 DATETIME2(0)        NULL,
    IsCurrent               BIT                 NOT NULL,
    CONSTRAINT PK_Dim_Doctor PRIMARY KEY CLUSTERED (DoctorKey)
);
GO

--  Вимір хвороб за МКХ-10
CREATE TABLE dbo.Dim_Disease (
    DiseaseKey      INT IDENTITY(1,1)   NOT NULL,
    DiseaseID       INT                 NOT NULL, -- бізнес-ключ
    ICD10Code       NVARCHAR(10)        NOT NULL,
    DiseaseName     NVARCHAR(200)       NOT NULL,
    DiseaseCategory NVARCHAR(150)       NOT NULL,
    SeverityLevel   NVARCHAR(20)        NOT NULL,
    IsChronic       BIT                 NOT NULL,
    CONSTRAINT PK_Dim_Disease PRIMARY KEY CLUSTERED (DiseaseKey)
);
GO

--  Вимір ліків
CREATE TABLE dbo.Dim_Medicine (
    MedicineKey             INT IDENTITY(1,1)   NOT NULL,
    MedicineID              INT                 NOT NULL, -- бізнес-ключ з OLTP
    MedicineName            NVARCHAR(150)       NOT NULL,
    ActiveSubstance         NVARCHAR(150)       NOT NULL,
    PharmacologicalGroup    NVARCHAR(100)       NOT NULL,
    Form                    NVARCHAR(50)        NOT NULL,
    Manufacturer            NVARCHAR(120)       NOT NULL,
    UnitPrice               DECIMAL(10, 2)      NOT NULL,
    PriceCategory           NVARCHAR(20)        NOT NULL,
    RequiresPrescription    BIT                 NOT NULL,
    CONSTRAINT PK_Dim_Medicine PRIMARY KEY CLUSTERED (MedicineKey)
);
GO

--  Вимір клінічних статусів та результатів лікування
CREATE TABLE dbo.Dim_ClinicalStatus (
    StatusKey       INT IDENTITY(1,1)   NOT NULL,
    DiagnosisType   NVARCHAR(20)        NOT NULL,
    Status          NVARCHAR(20)        NOT NULL,
    TreatmentResult NVARCHAR(30)        NOT NULL,
    IsClosedCase    BIT                 NOT NULL,
    CONSTRAINT PK_Dim_ClinicalStatus PRIMARY KEY CLUSTERED (StatusKey),
    CONSTRAINT UQ_Dim_ClinicalStatus_Combo UNIQUE (DiagnosisType, Status, TreatmentResult)
);
GO

/* Таблиці фактів  */

--  Таблиця фактів діагнозів (історій хвороб)
CREATE TABLE dbo.Fact_Diagnoses (
    FactDiagnosisID         BIGINT IDENTITY(1,1) NOT NULL,
    DiagnosisID             INT                  NOT NULL, -- вироджений ключ 
    DiagnosisDateKey        INT                  NOT NULL,
    RecoveryDateKey         INT                  NULL,
    PatientKey              INT                  NOT NULL,
    DoctorKey               INT                  NOT NULL,
    DiseaseKey              INT                  NOT NULL,
    StatusKey               INT                  NOT NULL,
    PatientAgeAtDiagnosis   SMALLINT             NOT NULL,
    TreatmentDays           INT                  NULL,
    IsRecovered             TINYINT              NOT NULL,
    IsImproved              TINYINT              NOT NULL,
    IsHospitalized          TINYINT              NOT NULL,
    DiagnosisCount          INT                  NOT NULL CONSTRAINT DF_FactDiagnoses_Count DEFAULT (1),
    CONSTRAINT PK_Fact_Diagnoses PRIMARY KEY CLUSTERED (FactDiagnosisID),
    CONSTRAINT FK_FactDiagnoses_DiagDate   FOREIGN KEY (DiagnosisDateKey) REFERENCES dbo.Dim_Date(DateKey),
    CONSTRAINT FK_FactDiagnoses_RecDate    FOREIGN KEY (RecoveryDateKey)  REFERENCES dbo.Dim_Date(DateKey),
    CONSTRAINT FK_FactDiagnoses_Patient    FOREIGN KEY (PatientKey)       REFERENCES dbo.Dim_Patient(PatientKey),
    CONSTRAINT FK_FactDiagnoses_Doctor     FOREIGN KEY (DoctorKey)        REFERENCES dbo.Dim_Doctor(DoctorKey),
    CONSTRAINT FK_FactDiagnoses_Disease    FOREIGN KEY (DiseaseKey)       REFERENCES dbo.Dim_Disease(DiseaseKey),
    CONSTRAINT FK_FactDiagnoses_Status     FOREIGN KEY (StatusKey)        REFERENCES dbo.Dim_ClinicalStatus(StatusKey)
);
GO

-- Таблиця фактів призначень ліків
CREATE TABLE dbo.Fact_Prescriptions (
    FactPrescriptionID  BIGINT IDENTITY(1,1) NOT NULL,
    PrescriptionID      INT                  NOT NULL, -- вироджений ключ
    DiagnosisID         INT                  NOT NULL,
    PrescribedDateKey   INT                  NOT NULL,
    PatientKey          INT                  NOT NULL,
    DoctorKey           INT                  NOT NULL,
    DiseaseKey          INT                  NOT NULL,
    MedicineKey         INT                  NOT NULL,
    DurationDays        INT                  NOT NULL,
    UnitPrice           DECIMAL(10, 2)       NOT NULL,
    EstimatedCost       DECIMAL(12, 2)       NOT NULL,
    EffectivenessScore  TINYINT              NULL,
    PrescriptionCount   INT                  NOT NULL CONSTRAINT DF_FactPrescriptions_Count DEFAULT (1),
    CONSTRAINT PK_Fact_Prescriptions PRIMARY KEY CLUSTERED (FactPrescriptionID),
    CONSTRAINT FK_FactPresc_Date     FOREIGN KEY (PrescribedDateKey) REFERENCES dbo.Dim_Date(DateKey),
    CONSTRAINT FK_FactPresc_Patient  FOREIGN KEY (PatientKey)        REFERENCES dbo.Dim_Patient(PatientKey),
    CONSTRAINT FK_FactPresc_Doctor   FOREIGN KEY (DoctorKey)         REFERENCES dbo.Dim_Doctor(DoctorKey),
    CONSTRAINT FK_FactPresc_Disease  FOREIGN KEY (DiseaseKey)        REFERENCES dbo.Dim_Disease(DiseaseKey),
    CONSTRAINT FK_FactPresc_Medicine FOREIGN KEY (MedicineKey)       REFERENCES dbo.Dim_Medicine(MedicineKey)
);
GO

-- Щомісячна завантаженість лікарів
CREATE TABLE dbo.Fact_DoctorMonthlySummary (
    SummaryID           INT IDENTITY(1,1) NOT NULL,
    DoctorKey           INT               NOT NULL,
    YearNumber          SMALLINT          NOT NULL,
    MonthNumber         TINYINT           NOT NULL,
    TotalDiagnoses      INT               NOT NULL,
    RecoveredCases      INT               NOT NULL,
    AvgTreatmentDays    DECIMAL(6, 2)     NULL,
    CONSTRAINT PK_Fact_DoctorMonthlySummary PRIMARY KEY CLUSTERED (SummaryID),
    CONSTRAINT FK_FactDocSummary_Doctor FOREIGN KEY (DoctorKey) REFERENCES dbo.Dim_Doctor(DoctorKey)
);
GO

/*  Службові таблиці аудиту, помилок та інкрементального завантаження */

CREATE TABLE dbo.ETL_Watermark (
    TableName       NVARCHAR(100) NOT NULL,
    LastLoadedID    INT           NOT NULL,
    UpdatedAt       DATETIME2(0)  NOT NULL CONSTRAINT DF_ETL_Watermark_UpdatedAt DEFAULT (SYSDATETIME()),
    CONSTRAINT PK_ETL_Watermark PRIMARY KEY CLUSTERED (TableName)
);
GO

INSERT INTO dbo.ETL_Watermark (TableName, LastLoadedID)
VALUES
    (N'Fact_Diagnoses', -1),
    (N'Fact_Prescriptions', -1);
GO

CREATE TABLE dbo.ETL_ExecutionLog (
    LogID           INT IDENTITY(1,1) NOT NULL,
    PackageName     NVARCHAR(100)     NOT NULL,
    TaskName        NVARCHAR(100)     NOT NULL,
    StartTime       DATETIME2(0)      NOT NULL CONSTRAINT DF_ETL_Log_Start DEFAULT (SYSDATETIME()),
    EndTime         DATETIME2(0)      NULL,
    Status          NVARCHAR(30)      NOT NULL CONSTRAINT DF_ETL_Log_Status DEFAULT (N'Running'),
    RowsExtracted   INT               NOT NULL CONSTRAINT DF_ETL_Log_Ext DEFAULT (0),
    RowsInserted    INT               NOT NULL CONSTRAINT DF_ETL_Log_Ins DEFAULT (0),
    RowsUpdated     INT               NOT NULL CONSTRAINT DF_ETL_Log_Upd DEFAULT (0),
    RowsRejected    INT               NOT NULL CONSTRAINT DF_ETL_Log_Rej DEFAULT (0),
    ErrorMessage    NVARCHAR(1000)    NULL,
    CONSTRAINT PK_ETL_ExecutionLog PRIMARY KEY CLUSTERED (LogID)
);
GO

CREATE TABLE dbo.ETL_ErrorLog (
    ErrorID          BIGINT IDENTITY(1,1) NOT NULL,
    PackageName      NVARCHAR(100)        NOT NULL,
    TaskName         NVARCHAR(100)        NOT NULL,
    SourceTable      NVARCHAR(100)        NULL,
    BusinessKey      NVARCHAR(100)        NULL,
    ErrorDescription NVARCHAR(1000)       NOT NULL,
    ErrorTime        DATETIME2(0)         NOT NULL CONSTRAINT DF_ETL_ErrorLog_Time DEFAULT (SYSDATETIME()),
    CONSTRAINT PK_ETL_ErrorLog PRIMARY KEY CLUSTERED (ErrorID)
);
GO

/* Індекси для псискорення пошуку в SSIS та звітності */
CREATE NONCLUSTERED INDEX IX_DimPatient_PatientID
    ON dbo.Dim_Patient (PatientID) INCLUDE (PatientKey);
GO

CREATE NONCLUSTERED INDEX IX_DimDoctor_DoctorID_IsCurrent
    ON dbo.Dim_Doctor (DoctorID, IsCurrent) INCLUDE (DoctorKey);
GO

CREATE NONCLUSTERED INDEX IX_DimDisease_DiseaseID
    ON dbo.Dim_Disease (DiseaseID) INCLUDE (DiseaseKey);
GO

CREATE NONCLUSTERED INDEX IX_DimMedicine_MedicineID
    ON dbo.Dim_Medicine (MedicineID) INCLUDE (MedicineKey, UnitPrice);
GO

CREATE NONCLUSTERED INDEX IX_FactDiagnoses_DiagnosisID
    ON dbo.Fact_Diagnoses (DiagnosisID);
GO

CREATE NONCLUSTERED INDEX IX_FactPrescriptions_PrescriptionID
    ON dbo.Fact_Prescriptions (PrescriptionID);
GO

PRINT N'Polyclinic_DWH успішно створено.';
GO
