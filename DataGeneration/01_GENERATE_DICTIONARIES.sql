USE Polyclinic_OLTP;
GO

SET NOCOUNT ON;

/* Повне очищення в зворотному порядку зовнішніх ключів та скидання IDENTITY */
DELETE FROM dbo.Contraindications;
DELETE FROM dbo.Prescriptions;
DELETE FROM dbo.Diagnoses;
DELETE FROM dbo.Medicines;
DELETE FROM dbo.Diseases;
DELETE FROM dbo.Doctors;
DELETE FROM dbo.Patients;
DELETE FROM dbo.Specializations;

DBCC CHECKIDENT ('dbo.Contraindications', RESEED, 0);
DBCC CHECKIDENT ('dbo.Prescriptions', RESEED, 0);
DBCC CHECKIDENT ('dbo.Diagnoses', RESEED, 0);
DBCC CHECKIDENT ('dbo.Medicines', RESEED, 0);
DBCC CHECKIDENT ('dbo.Diseases', RESEED, 0);
DBCC CHECKIDENT ('dbo.Doctors', RESEED, 0);
DBCC CHECKIDENT ('dbo.Patients', RESEED, 0);
DBCC CHECKIDENT ('dbo.Specializations', RESEED, 0);
GO

DECLARE @Today     DATE = CAST(GETDATE() AS DATE);
DECLARE @StartDate DATE = DATEADD(YEAR, -10, @Today);

/* Довідник спеціальностей та відділень (20 записів) */
INSERT INTO dbo.Specializations (SpecializationName, DepartmentName, Description)
VALUES
(N'Терапевт',                N'Терапевтичне відділення',         N'Первинна діагностика та лікування загальних захворювань внутрішніх органів'),
(N'Сімейний лікар',          N'Відділення сімейної медицини',    N'Комплексне амбулаторне спостереження та профілактика'),
(N'Кардіолог',               N'Кардіологічне відділення',        N'Діагностика та лікування захворювань серцево-судинної системи'),
(N'Невролог',                N'Неврологічне відділення',         N'Лікування патологій центральної та периферичної нервової системи'),
(N'Гастроентеролог',         N'Гастроентерологічне відділення',  N'Захворювання шлунково-кишкового тракту'),
(N'Пульмонолог',             N'Пульмонологічне відділення',      N'Захворювання органів дихання та легень'),
(N'Ендокринолог',            N'Ендокринологічне відділення',     N'Порушення обміну речовин та ендокринної системи'),
(N'Офтальмолог',             N'Офтальмологічне відділення',      N'Діагностика та корекція захворювань органів зору'),
(N'Отоларинголог (ЛОР)',     N'Отоларингологічне відділення',    N'Лікування захворювань вуха, горла та носа'),
(N'Дерматолог',              N'Дерматологічне відділення',       N'Захворювання шкіри та підшкірної клітковини'),
(N'Хірург',                  N'Хірургічне відділення',           N'Амбулаторна хірургічна допомога'),
(N'Травматолог-ортопед',     N'Травматологічне відділення',      N'Лікування травм та патологій опорно-рухового апарату'),
(N'Уролог',                  N'Урологічне відділення',           N'Захворювання сечовидільної системи'),
(N'Алерголог',               N'Алергологічне відділення',        N'Діагностика та терапія алергічних реакцій'),
(N'Імунолог',                N'Імунологічне відділення',         N'Корекція імунодефіцитних станів'),
(N'Ревматолог',              N'Ревматологічне відділення',       N'Запальні та системні захворювання суглобів і сполучної тканини'),
(N'Нефролог',                N'Нефрологічне відділення',         N'Хронічні та гострі захворювання нирок'),
(N'Гематолог',               N'Гематологічне відділення',        N'Діагностика та лікування захворювань системи крові'),
(N'Інфекціоніст',            N'Інфекційне відділення',           N'Лікування вірусних, бактеріальних та паразитарних інфекцій'),
(N'Фізіотерапевт',           N'Відділення реабілітації',         N'Відновне лікування та медична реабілітація');

/* Довідник лікарів (500 записів) */
DECLARE @MaleLast TABLE (ID INT PRIMARY KEY, Val NVARCHAR(50));
INSERT INTO @MaleLast VALUES
(1,N'Коваленко'),(2,N'Бондаренко'),(3,N'Ткаченко'),(4,N'Кравченко'),(5,N'Олійник'),
(6,N'Шевчук'),(7,N'Поліщук'),(8,N'Савченко'),(9,N'Мельник'),(10,N'Лисенко'),
(11,N'Романенко'),(12,N'Мороз'),(13,N'Петренко'),(14,N'Левченко'),(15,N'Павленко'),
(16,N'Гаврилюк'),(17,N'Дмитренко'),(18,N'Сидоренко'),(19,N'Гриценко'),(20,N'Руденко');

DECLARE @FemaleLast TABLE (ID INT PRIMARY KEY, Val NVARCHAR(50));
INSERT INTO @FemaleLast VALUES
(1,N'Коваленко'),(2,N'Бондаренко'),(3,N'Ткаченко'),(4,N'Кравченко'),(5,N'Олійник'),
(6,N'Шевчук'),(7,N'Поліщук'),(8,N'Савченко'),(9,N'Мельник'),(10,N'Лисенко'),
(11,N'Іванова'),(12,N'Петрова'),(13,N'Коваль'),(14,N'Мороз'),(15,N'Данилюк'),
(16,N'Гончарук'),(17,N'Марчук'),(18,N'Василенко'),(19,N'Семенюк'),(20,N'Козак');

DECLARE @MaleFirst TABLE (ID INT PRIMARY KEY, Val NVARCHAR(50));
INSERT INTO @MaleFirst VALUES
(1,N'Олександр'),(2,N'Андрій'),(3,N'Дмитро'),(4,N'Максим'),(5,N'Іван'),
(6,N'Володимир'),(7,N'Сергій'),(8,N'Тарас'),(9,N'Віктор'),(10,N'Богдан'),
(11,N'Юрій'),(12,N'Олег'),(13,N'Михайло'),(14,N'Артем'),(15,N'Роман');

DECLARE @FemaleFirst TABLE (ID INT PRIMARY KEY, Val NVARCHAR(50));
INSERT INTO @FemaleFirst VALUES
(1,N'Олена'),(2,N'Ірина'),(3,N'Наталія'),(4,N'Тетяна'),(5,N'Марія'),
(6,N'Анна'),(7,N'Оксана'),(8,N'Катерина'),(9,N'Світлана'),(10,N'Юлія'),
(11,N'Вікторія'),(12,N'Людмила'),(13,N'Галина'),(14,N'Софія'),(15,N'Дарина');

DECLARE @MaleMid TABLE (ID INT PRIMARY KEY, Val NVARCHAR(50));
INSERT INTO @MaleMid VALUES
(1,N'Олександрович'),(2,N'Іванович'),(3,N'Петрович'),(4,N'Сергійович'),(5,N'Миколайович'),
(6,N'Васильович'),(7,N'Володимирович'),(8,N'Богданович'),(9,N'Андрійович'),(10,N'Вікторович');

DECLARE @FemaleMid TABLE (ID INT PRIMARY KEY, Val NVARCHAR(50));
INSERT INTO @FemaleMid VALUES
(1,N'Олександрівна'),(2,N'Іванівна'),(3,N'Петрівна'),(4,N'Сергіївна'),(5,N'Миколаївна'),
(6,N'Василівна'),(7,N'Володимирівна'),(8,N'Богданівна'),(9,N'Андріївна'),(10,N'Вікторівна');

DROP TABLE IF EXISTS #DocSeed;
CREATE TABLE #DocSeed (
    n                INT NOT NULL PRIMARY KEY,
    IsMale           BIT NOT NULL,
    SpecializationID INT NOT NULL,
    DateOfBirth      DATE NOT NULL,
    RndLast          INT NOT NULL,
    RndFirst         INT NOT NULL,
    RndMid           INT NOT NULL,
    RndQual          INT NOT NULL,
    RndHire          INT NOT NULL
);

;WITH Nums AS (
    SELECT TOP (500) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
)
INSERT INTO #DocSeed (n, IsMale, SpecializationID, DateOfBirth, RndLast, RndFirst, RndMid, RndQual, RndHire)
SELECT
    n,
    CASE WHEN n % 2 = 1 THEN 1 ELSE 0 END,
    ((n - 1) % 20) + 1,
    CASE
        WHEN n <= 325 THEN DATEADD(DAY, -(33 * 365 + (ABS(CHECKSUM(NEWID())) % (32 * 365))), @Today)
        ELSE DATEADD(DAY, -(24 * 365 + (ABS(CHECKSUM(NEWID())) % (20 * 365))), @Today)
    END,
    (ABS(CHECKSUM(NEWID())) % 20) + 1,
    (ABS(CHECKSUM(NEWID())) % 15) + 1,
    (ABS(CHECKSUM(NEWID())) % 10) + 1,
    ABS(CHECKSUM(NEWID())) % 4,
    ABS(CHECKSUM(NEWID()))
FROM Nums;

INSERT INTO dbo.Doctors (
    SpecializationID, LicenseNumber, LastName, FirstName, MiddleName,
    DateOfBirth, QualificationCategory, HireDate, OfficeNumber, IsActive
)
SELECT
    d.SpecializationID,
    N'LIC-' + RIGHT('000000' + CAST(d.n AS NVARCHAR(10)), 6),
    CASE WHEN d.IsMale = 1 THEN ml.Val ELSE fl.Val END,
    CASE WHEN d.IsMale = 1 THEN mf.Val ELSE ff.Val END,
    CASE WHEN d.IsMale = 1 THEN mm.Val ELSE fm.Val END,
    d.DateOfBirth,
    CASE d.RndQual
        WHEN 0 THEN N'Вища'
        WHEN 1 THEN N'Перша'
        WHEN 2 THEN N'Друга'
        ELSE N'Спеціаліст'
    END,
    CASE
        WHEN d.n <= 325 THEN
            DATEADD(DAY,
                d.RndHire % (DATEDIFF(DAY, DATEADD(YEAR, 22, d.DateOfBirth), DATEADD(DAY, -1, @StartDate)) + 1),
                DATEADD(YEAR, 22, d.DateOfBirth))
        ELSE
            DATEADD(DAY,
                d.RndHire % (DATEDIFF(DAY,
                    CASE WHEN DATEADD(YEAR, 22, d.DateOfBirth) > @StartDate THEN DATEADD(YEAR, 22, d.DateOfBirth) ELSE @StartDate END,
                    DATEADD(DAY, -30, @Today)) + 1),
                CASE WHEN DATEADD(YEAR, 22, d.DateOfBirth) > @StartDate THEN DATEADD(YEAR, 22, d.DateOfBirth) ELSE @StartDate END)
    END,
    CAST((100 + (d.n % 4) * 100 + (d.n % 35) + 1) AS NVARCHAR(15)),
    CASE WHEN d.n % 10 = 0 THEN 0 ELSE 1 END
FROM #DocSeed d
INNER JOIN @MaleLast    ml ON ml.ID = d.RndLast
INNER JOIN @FemaleLast  fl ON fl.ID = d.RndLast
INNER JOIN @MaleFirst   mf ON mf.ID = d.RndFirst
INNER JOIN @FemaleFirst ff ON ff.ID = d.RndFirst
INNER JOIN @MaleMid     mm ON mm.ID = d.RndMid
INNER JOIN @FemaleMid   fm ON fm.ID = d.RndMid;

DROP TABLE #DocSeed;

/* Довідник хвороб за МКХ-10 (1 000 записів: 25 базових + 975 варіацій) */
INSERT INTO dbo.Diseases (ICD10Code, DiseaseName, DiseaseCategory, SeverityLevel, IsChronic)
VALUES
(N'J06.9', N'Гостра інфекція верхніх дихальних шляхів (ГРВІ)', N'Хвороби органів дихання', N'Легкий', 0),
(N'J10.1', N'Грип з іншими респіраторними проявами',           N'Хвороби органів дихання', N'Середній', 0),
(N'J20.9', N'Гострий бронхіт неуточнений',                     N'Хвороби органів дихання', N'Середній', 0),
(N'J03.9', N'Гострий тонзиліт (ангіна)',                       N'Хвороби органів дихання', N'Середній', 0),
(N'J18.9', N'Пневмонія неуточнена',                            N'Хвороби органів дихання', N'Тяжкий', 0),
(N'J45.9', N'Бронхіальна астма',                               N'Хвороби органів дихання', N'Середній', 1),
(N'I10',   N'Есенціальна (первинна) гіпертензія',              N'Хвороби системи кровообігу', N'Середній', 1),
(N'I25.9', N'Хронічна ішемічна хвороба серця',                 N'Хвороби системи кровообігу', N'Тяжкий', 1),
(N'I49.9', N'Порушення серцевого ритму (аритмія)',             N'Хвороби системи кровообігу', N'Середній', 1),
(N'K29.7', N'Гастрит неуточнений',                             N'Хвороби органів травлення', N'Легкий', 1),
(N'K25.9', N'Виразка шлунка',                                  N'Хвороби органів травлення', N'Тяжкий', 1),
(N'K80.2', N'Жовчнокам’яна хвороба',                           N'Хвороби органів травлення', N'Середній', 1),
(N'G43.9', N'Мігрень неуточнена',                              N'Хвороби нервової системи', N'Середній', 1),
(N'M54.5', N'Біль у нижній частині спини (люмбалгія)',         N'Хвороби кістково-м’язової системи', N'Легкий', 0),
(N'M17.9', N'Гонартроз (артроз колінного суглоба)',            N'Хвороби кістково-м’язової системи', N'Середній', 1),
(N'E11.9', N'Цукровий діабет 2-го типу без ускладнень',        N'Хвороби ендокринної системи', N'Середній', 1),
(N'E03.9', N'Гіпотиреоз неуточнений',                          N'Хвороби ендокринної системи', N'Легкий', 1),
(N'H10.9', N'Кон’юнктивіт неуточнений',                        N'Хвороби ока та придаткового апарату', N'Легкий', 0),
(N'H66.9', N'Середній отит неуточнений',                       N'Хвороби вуха та соскоподібного відростка', N'Середній', 0),
(N'L20.9', N'Атопічний дерматит',                              N'Хвороби шкіри та підшкірної клітковини', N'Легкий', 1),
(N'N30.0', N'Гострий цистит',                                  N'Хвороби сечостатевої системи', N'Середній', 0),
(N'N11.9', N'Хронічний тубулоінтерстиціальний нефрит',         N'Хвороби сечостатевої системи', N'Середній', 1),
(N'D50.9', N'Залізодефіцитна анемія',                          N'Хвороби крові та кровотворних органів', N'Легкий', 0),
(N'J30.4', N'Алергічний риніт неуточнений',                    N'Хвороби органів дихання', N'Легкий', 1),
(N'A09',   N'Гастроентерит та коліт інфекційного походження',  N'Інфекційні та паразитарні хвороби', N'Середній', 0);

DECLARE @Categories TABLE (ID INT PRIMARY KEY, Prefix CHAR(1), CatName NVARCHAR(150));
INSERT INTO @Categories VALUES
(1,'J', N'Хвороби органів дихання'),
(2,'I', N'Хвороби системи кровообігу'),
(3,'K', N'Хвороби органів травлення'),
(4,'G', N'Хвороби нервової системи'),
(5,'M', N'Хвороби кістково-м’язової системи'),
(6,'E', N'Хвороби ендокринної системи'),
(7,'H', N'Хвороби ока та вуха'),
(8,'L', N'Хвороби шкіри та підшкірної клітковини'),
(9,'N', N'Хвороби сечостатевої системи'),
(10,'B', N'Інфекційні та паразитарні хвороби');

;WITH Nums AS (
    SELECT TOP (975) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
)
INSERT INTO dbo.Diseases (ICD10Code, DiseaseName, DiseaseCategory, SeverityLevel, IsChronic)
SELECT
    -- Двозначний суфікс .10/.11 гарантує 100% унікальність і відсутність перетинів із базовими кодами
    c.Prefix + CAST(10 + ((n - 1) / 10) % 89 AS VARCHAR(2)) + '.' + RIGHT('00' + CAST(10 + ((n - 1) / 890) AS VARCHAR(2)), 2),
    c.CatName + N' — уточнена форма № ' + CAST(n + 25 AS NVARCHAR(10)),
    c.CatName,
    CASE (n % 3) WHEN 0 THEN N'Легкий' WHEN 1 THEN N'Середній' ELSE N'Тяжкий' END,
    CASE WHEN n % 4 = 0 THEN 1 ELSE 0 END
FROM Nums
INNER JOIN @Categories c ON c.ID = ((n - 1) % 10) + 1;

/*  Довідник ліків (1 500 записів) */
DECLARE @BaseDrugs TABLE (ID INT PRIMARY KEY, DrugName NVARCHAR(150), Substance NVARCHAR(150), PharmGroup NVARCHAR(100), ReqRx BIT);
INSERT INTO @BaseDrugs VALUES
(1, N'Парацетамол',         N'Paracetamol',      N'Анальгетики та антипіретики', 0),
(2, N'Ібупрофен',           N'Ibuprofen',        N'Нестероїдні протизапальні засоби', 0),
(3, N'Амоксицилін',         N'Amoxicillin',      N'Антибіотики пеніцилінового ряду', 1),
(4, N'Азитроміцин',         N'Azithromycin',     N'Макроліди', 1),
(5, N'Лоратадин',           N'Loratadine',       N'Антигістамінні засоби', 0),
(6, N'Омепразол',           N'Omeprazole',       N'Інгібітори протонної помпи', 0),
(7, N'Амлодипін',           N'Amlodipine',       N'Блокатори кальцієвих каналів', 1),
(8, N'Еналаприл',           N'Enalapril',        N'Інгібітори АПФ', 1),
(9, N'Метформін',           N'Metformin',        N'Гіпоглікемічні засоби', 1),
(10,N'Цефтріаксон',         N'Ceftriaxone',      N'Цефалоспорини III покоління', 1),
(11,N'Дротаверин',          N'Drotaverine',      N'Спазмолітики', 0),
(12,N'Панкреатин',          N'Pancreatin',       N'Ферментні препарати', 0),
(13,N'Сальбутамол',         N'Salbutamol',       N'Бронходилататори', 1),
(14,N'Аторвастатин',        N'Atorvastatin',     N'Гіполіпідемічні засоби', 1),
(15,N'Ципрофлоксацин',      N'Ciprofloxacin',    N'Фторхінолони', 1),
(16,N'Ацетилцистеїн',       N'Acetylcysteine',   N'Муколітичні засоби', 0),
(17,N'Левотироксин',        N'Levothyroxine',    N'Препарати гормонів щитоподібної залози', 1),
(18,N'Диклофенак',          N'Diclofenac',       N'Нестероїдні протизапальні засоби', 1),
(19,N'Цетиризин',           N'Cetirizine',       N'Антигістамінні засоби', 0),
(20,N'Сорбіфер',            N'Ferrous sulfate',  N'Препарати заліза', 0),
(21,N'Бісопролол',          N'Bisoprolol',       N'Бета-адреноблокатори', 1),
(22,N'Фуросемід',           N'Furosemide',       N'Діуретики', 1),
(23,N'Амброксол',           N'Ambroxol',         N'Муколітичні засоби', 0),
(24,N'Флуконазол',          N'Fluconazole',      N'Протигрибкові засоби', 1),
(25,N'Аскорбінова кислота', N'Ascorbic acid',    N'Вітаміни та загальнозміцнювальні', 0);

DECLARE @Forms TABLE (ID INT PRIMARY KEY, FormName NVARCHAR(50));
INSERT INTO @Forms VALUES (1,N'Таблетки'),(2,N'Капсули'),(3,N'Розчин для ін’єкцій'),(4,N'Сироп'),(5,N'Спрей'),(6,N'Мазь');

DECLARE @Makers TABLE (ID INT PRIMARY KEY, MakerName NVARCHAR(120));
INSERT INTO @Makers VALUES
(1,N'Фармак'),(2,N'Дарниця'),(3,N'Артеріум'),(4,N'Юрія-Фарм'),(5,N'Борщагівський ХФЗ'),
(6,N'KRKA'),(7,N'Sandoz'),(8,N'Teva'),(9,N'Sanofi'),(10,N'Bayer');

;WITH Nums AS (
    SELECT TOP (1500) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
)
INSERT INTO dbo.Medicines (
    MedicineName, ActiveSubstance, PharmacologicalGroup,
    Form, Manufacturer, UnitPrice, RequiresPrescription
)
SELECT
    bd.DrugName + CASE WHEN n <= 25 THEN N'' ELSE N' Форте ' + CAST((n - 1) / 150 + 1 AS NVARCHAR(5)) END,
    bd.Substance,
    bd.PharmGroup,
    f.FormName,
    m.MakerName,
    CAST(45.00 + (ABS(CHECKSUM(NEWID())) % 2450) + ((ABS(CHECKSUM(NEWID())) % 100) / 100.0) AS DECIMAL(10,2)),
    CASE WHEN n >= 1496 THEN 0 ELSE bd.ReqRx END
FROM Nums
INNER JOIN @BaseDrugs bd ON bd.ID = ((n - 1) % 25) + 1
INNER JOIN @Forms     f  ON f.ID  = (((n - 1) / 25) % 6) + 1
INNER JOIN @Makers    m  ON m.ID  = (((n - 1) / 150) % 10) + 1;

/*Довідник протипоказань (4 500 унікальних пар ліки–хвороба) */
;WITH Nums AS (
    SELECT TOP (4500) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
),
Pairs AS (
    SELECT
        n,
        ((n - 1) % 1495) + 1 AS MedicineID,
        (((n - 1) * 7 + (n - 1) / 1495) % 1000) + 1 AS DiseaseID
    FROM Nums
)
INSERT INTO dbo.Contraindications (MedicineID, DiseaseID, SeverityType, Description)
SELECT
    p.MedicineID,
    p.DiseaseID,
    CASE WHEN p.n % 10 < 3 THEN N'Абсолютне' ELSE N'Відносне' END,
    CASE WHEN p.n % 10 < 3
         THEN N'Категорично заборонено застосування при даній патології через ризик тяжких ускладнень.'
         ELSE N'Застосовувати з обережністю під контролем лікаря та корекцією дозування.'
    END
FROM Pairs p;

PRINT N'Довідники успішно згенеровано.';
GO