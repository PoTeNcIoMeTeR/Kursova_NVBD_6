USE master;
GO

IF DB_ID(N'Polyclinic_OLTP') IS NOT NULL
BEGIN
    ALTER DATABASE Polyclinic_OLTP SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE Polyclinic_OLTP;
END;
GO

CREATE DATABASE Polyclinic_OLTP;
GO

/* Налаштування початкових розмірів файлів для роботи з великими обсягами даних (VLDB) */
ALTER DATABASE Polyclinic_OLTP
MODIFY FILE (
    NAME = N'Polyclinic_OLTP',
    SIZE = 128MB,
    MAXSIZE = UNLIMITED,
    FILEGROWTH = 64MB
);
GO

ALTER DATABASE Polyclinic_OLTP
MODIFY FILE (
    NAME = N'Polyclinic_OLTP_log',
    SIZE = 64MB,
    MAXSIZE = UNLIMITED,
    FILEGROWTH = 32MB
);
GO

/* Модель відновлення SIMPLE запобігає переповненню журналу транзакцій при масовій генерації 1.5M+ рядків */
ALTER DATABASE Polyclinic_OLTP SET RECOVERY SIMPLE;
GO

/* Увімкнення RCSI для зменшення блокувань між читанням звітів та транзакціями */
ALTER DATABASE Polyclinic_OLTP SET READ_COMMITTED_SNAPSHOT ON;
GO
