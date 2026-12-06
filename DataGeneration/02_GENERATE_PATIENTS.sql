USE Polyclinic_OLTP;
GO

SET NOCOUNT ON;

DECLARE @Today     DATE = CAST(GETDATE() AS DATE);
DECLARE @StartDate DATE = DATEADD(YEAR, -10, @Today);

DECLARE @MaleLast TABLE (ID INT PRIMARY KEY, Val NVARCHAR(50));
INSERT INTO @MaleLast VALUES
(1,N'Коваленко'),(2,N'Бондаренко'),(3,N'Ткаченко'),(4,N'Кравченко'),(5,N'Олійник'),
(6,N'Шевчук'),(7,N'Поліщук'),(8,N'Савченко'),(9,N'Мельник'),(10,N'Лисенко'),
(11,N'Романенко'),(12,N'Мороз'),(13,N'Петренко'),(14,N'Левченко'),(15,N'Павленко'),
(16,N'Гаврилюк'),(17,N'Дмитренко'),(18,N'Сидоренко'),(19,N'Гриценко'),(20,N'Руденко'),
(21,N'Мартинюк'),(22,N'Кузьменко'),(23,N'Пономаренко'),(24,N'Василенко'),(25,N'Семенов');

DECLARE @FemaleLast TABLE (ID INT PRIMARY KEY, Val NVARCHAR(50));
INSERT INTO @FemaleLast VALUES
(1,N'Коваленко'),(2,N'Бондаренко'),(3,N'Ткаченко'),(4,N'Кравченко'),(5,N'Олійник'),
(6,N'Шевчук'),(7,N'Поліщук'),(8,N'Савченко'),(9,N'Мельник'),(10,N'Лисенко'),
(11,N'Іванова'),(12,N'Петрова'),(13,N'Коваль'),(14,N'Мороз'),(15,N'Данилюк'),
(16,N'Гончарук'),(17,N'Марчук'),(18,N'Василенко'),(19,N'Семенюк'),(20,N'Козак'),
(21,N'Соколова'),(22,N'Кузьменко'),(23,N'Григоренко'),(24,N'Мазур'),(25,N'Литвин');

DECLARE @MaleFirst TABLE (ID INT PRIMARY KEY, Val NVARCHAR(50));
INSERT INTO @MaleFirst VALUES
(1,N'Олександр'),(2,N'Андрій'),(3,N'Дмитро'),(4,N'Максим'),(5,N'Іван'),
(6,N'Володимир'),(7,N'Сергій'),(8,N'Тарас'),(9,N'Віктор'),(10,N'Богдан'),
(11,N'Юрій'),(12,N'Олег'),(13,N'Михайло'),(14,N'Артем'),(15,N'Роман'),
(16,N'Назар'),(17,N'Владислав'),(18,N'Денис'),(19,N'Василь'),(20,N'Павло');

DECLARE @FemaleFirst TABLE (ID INT PRIMARY KEY, Val NVARCHAR(50));
INSERT INTO @FemaleFirst VALUES
(1,N'Олена'),(2,N'Ірина'),(3,N'Наталія'),(4,N'Тетяна'),(5,N'Марія'),
(6,N'Анна'),(7,N'Оксана'),(8,N'Катерина'),(9,N'Світлана'),(10,N'Юлія'),
(11,N'Вікторія'),(12,N'Людмила'),(13,N'Галина'),(14,N'Софія'),(15,N'Дарина'),
(16,N'Анастасія'),(17,N'Аліна'),(18,N'Христина'),(19,N'Марта'),(20,N'Діана');

DECLARE @MaleMid TABLE (ID INT PRIMARY KEY, Val NVARCHAR(50));
INSERT INTO @MaleMid VALUES
(1,N'Олександрович'),(2,N'Іванович'),(3,N'Петрович'),(4,N'Сергійович'),(5,N'Миколайович'),
(6,N'Васильович'),(7,N'Володимирович'),(8,N'Богданович'),(9,N'Андрійович'),(10,N'Вікторович');

DECLARE @FemaleMid TABLE (ID INT PRIMARY KEY, Val NVARCHAR(50));
INSERT INTO @FemaleMid VALUES
(1,N'Олександрівна'),(2,N'Іванівна'),(3,N'Петрівна'),(4,N'Сергіївна'),(5,N'Миколаївна'),
(6,N'Василівна'),(7,N'Володимирівна'),(8,N'Богданівна'),(9,N'Андріївна'),(10,N'Вікторівна');

DECLARE @Streets TABLE (ID INT PRIMARY KEY, Val NVARCHAR(100));
INSERT INTO @Streets VALUES
(1,N'вул. Городоцька'),(2,N'вул. Стрийська'),(3,N'вул. Личаківська'),(4,N'просп. Червоної Калини'),
(5,N'вул. Наукова'),(6,N'вул. Володимира Великого'),(7,N'вул. Зелена'),(8,N'вул. Пасічна'),
(9,N'вул. Сихівська'),(10,N'вул. Шевченка'),(11,N'вул. Кульпарківська'),(12,N'вул. Героїв УПА');

DROP TABLE IF EXISTS #PatSeed;
CREATE TABLE #PatSeed (
    n           INT NOT NULL PRIMARY KEY,
    IsMale      BIT NOT NULL,
    DateOfBirth DATE NOT NULL,
    RndLast     INT NOT NULL,
    RndFirst    INT NOT NULL,
    RndMid      INT NOT NULL,
    Rnd1        INT NOT NULL,
    Rnd2        INT NOT NULL,
    Rnd3        INT NOT NULL
);

;WITH E1(N) AS (SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1
                UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1 UNION ALL SELECT 1),
E2(N) AS (SELECT 1 FROM E1 a CROSS JOIN E1 b),
E4(N) AS (SELECT 1 FROM E2 a CROSS JOIN E2 b),
E5(N) AS (SELECT 1 FROM E4 CROSS JOIN E1),
Nums AS (
    SELECT ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n FROM E5
)
INSERT INTO #PatSeed (n, IsMale, DateOfBirth, RndLast, RndFirst, RndMid, Rnd1, Rnd2, Rnd3)
SELECT
    n,
    CASE WHEN ABS(CHECKSUM(NEWID())) % 100 < 47 THEN 1 ELSE 0 END,
    CASE
        WHEN n <= 75000 THEN DATEADD(DAY, ABS(CHECKSUM(NEWID())) % DATEDIFF(DAY, '1935-01-01', DATEADD(YEAR, -11, @Today)), '1935-01-01')
        ELSE DATEADD(DAY, ABS(CHECKSUM(NEWID())) % DATEDIFF(DAY, '1945-01-01', DATEADD(YEAR, -1, @Today)), '1945-01-01')
    END,
    (ABS(CHECKSUM(NEWID())) % 25) + 1,
    (ABS(CHECKSUM(NEWID())) % 20) + 1,
    (ABS(CHECKSUM(NEWID())) % 10) + 1,
    ABS(CHECKSUM(NEWID())),
    ABS(CHECKSUM(NEWID())),
    ABS(CHECKSUM(NEWID()))
FROM Nums;

INSERT INTO dbo.Patients (
    MedicalCardNumber, LastName, FirstName, MiddleName,
    DateOfBirth, Gender, Phone, Address, BloodGroup, RegistrationDate
)
SELECT
    N'MC-' + RIGHT('0000000' + CAST(p.n AS NVARCHAR(10)), 7),
    CASE WHEN p.IsMale = 1 THEN ml.Val ELSE fl.Val END,
    CASE WHEN p.IsMale = 1 THEN mf.Val ELSE ff.Val END,
    CASE WHEN p.IsMale = 1 THEN mm.Val ELSE fm.Val END,
    p.DateOfBirth,
    CASE WHEN p.IsMale = 1 THEN N'Чоловіча' ELSE N'Жіноча' END,
    N'+380' + CASE (p.n % 5) WHEN 0 THEN N'50' WHEN 1 THEN N'67' WHEN 2 THEN N'63' WHEN 3 THEN N'97' ELSE N'95' END
            + RIGHT('0000000' + CAST((p.Rnd1 % 9000000) + 1000000 AS NVARCHAR(7)), 7),
    N'м. Львів, ' + st.Val
        + N', буд. ' + CAST((p.Rnd2 % 180) + 1 AS NVARCHAR(5))
        + N', кв. ' + CAST((p.Rnd3 % 140) + 1 AS NVARCHAR(5)),
    CASE (p.Rnd1 % 8)
        WHEN 0 THEN N'O(I) Rh+'
        WHEN 1 THEN N'A(II) Rh+'
        WHEN 2 THEN N'B(III) Rh+'
        WHEN 3 THEN N'AB(IV) Rh+'
        WHEN 4 THEN N'O(I) Rh-'
        WHEN 5 THEN N'A(II) Rh-'
        WHEN 6 THEN N'B(III) Rh-'
        ELSE N'AB(IV) Rh-'
    END,
    CASE
        WHEN p.n <= 75000 THEN
            DATEADD(DAY,
                p.Rnd2 % (DATEDIFF(DAY,
                    CASE WHEN p.DateOfBirth > DATEADD(YEAR, -15, @Today) THEN p.DateOfBirth ELSE DATEADD(YEAR, -15, @Today) END,
                    DATEADD(DAY, -1, @StartDate)) + 1),
                CASE WHEN p.DateOfBirth > DATEADD(YEAR, -15, @Today) THEN p.DateOfBirth ELSE DATEADD(YEAR, -15, @Today) END)
        ELSE
            DATEADD(DAY,
                p.Rnd2 % (DATEDIFF(DAY,
                    CASE WHEN p.DateOfBirth > @StartDate THEN p.DateOfBirth ELSE @StartDate END,
                    DATEADD(DAY, -7, @Today)) + 1),
                CASE WHEN p.DateOfBirth > @StartDate THEN p.DateOfBirth ELSE @StartDate END)
    END
FROM #PatSeed p
INNER JOIN @MaleLast    ml ON ml.ID = p.RndLast
INNER JOIN @FemaleLast  fl ON fl.ID = p.RndLast
INNER JOIN @MaleFirst   mf ON mf.ID = p.RndFirst
INNER JOIN @FemaleFirst ff ON ff.ID = p.RndFirst
INNER JOIN @MaleMid     mm ON mm.ID = p.RndMid
INNER JOIN @FemaleMid   fm ON fm.ID = p.RndMid
INNER JOIN @Streets     st ON st.ID = (p.n % 12) + 1;

DROP TABLE #PatSeed;

PRINT N'100 000 пацієнтів згенеровано.';
GO