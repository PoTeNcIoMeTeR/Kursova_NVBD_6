# Kursova_NVBD_6
OLTP-база даних предметної області "Поліклініка" (MS SQL Server)
# Курсова робота з курсу «Надвеликі бази даних»

## Мета проекту

Розробити повнофункціональну систему керування надвеликою базою даних (VLDB) для предметної області «Поліклініка» з реалізацією:
- нормалізованої операційної OLTP-бази даних (`Polyclinic_OLTP`, 3НФ);
- генерації реалістичних великих обсягів даних (100 000+ записів у довідниках, 500 000+ історій хвороб за 10-річний період);
- автоматизованих ETL-конвеєрів та сховища даних Data Warehouse (`SSIS`);
- багатовимірного OLAP-куба з MDX-обчисленнями (`SSAS`);
- інтерактивних параметризованих аналітичних звітів (`SSRS`).

---

## Технологічний стек

- **СУБД:** Microsoft SQL Server (T-SQL), SQL Server Management Studio (SSMS)
- **ETL:** SQL Server Integration Services (SSIS) / SQL Server Data Tools (SSDT)
- **OLAP:** SQL Server Analysis Services (SSAS Multidimensional, MDX)
- **Звітність:** SQL Server Reporting Services (SSRS)

---

## Архітектура бази даних (`Polyclinic_OLTP`)

Операційна база даних спроектована у  **третій нормальній формі (3НФ)** та містить **8 таблиць**:

| Таблиця | Призначення |
| :--- | :--- |
| `dbo.Specializations` | Довідник медичних спеціальностей та структурних відділень поліклініки |
| `dbo.Patients` | Реєстр пацієнтів (унікальний номер медкартки, демографічні та контактні дані) |
| `dbo.Doctors` | Штатний реєстр лікарів (ліцензія, спеціальність, кваліфікація, статус активності) |
| `dbo.Diseases` | Довідник захворювань за класифікатором МКХ-10 |
| `dbo.Diagnoses` | Центральна подієва таблиця історій хвороб і встановлених діагнозів |
| `dbo.Medicines` | Довідник лікарських засобів (діюча речовина, фармакологічна група, форма, ціна) |
| `dbo.Prescriptions` | Асоціативна таблиця призначень ліків у межах діагнозу (дозування, тривалість, оцінка ефективності) |
| `dbo.Contraindications` | Довідник абсолютних і відносних медичних протипоказань («ліки — хвороба») |

### Ключові механізми цілісності та оптимізації
- **Обмеження `CHECK`, `UNIQUE`, `FOREIGN KEY` (`ON DELETE NO ACTION`):** гарантують унікальність медкарт, ліцензій і кодів МКХ-10, валідність дат (`RecoveryDate >= DiagnosisDate`), вік лікаря при працевлаштуванні $\ge 22$ роки та захист 10-річної історії від фізичного видалення.
- **Тригери (`CREATE_TRIGGERS.sql`):**
  - `TR_Diagnoses_ValidateDates` — контроль хронології дати діагнозу відносно реєстрації пацієнта та найму лікаря;
  - `TR_Prescriptions_CheckSafetyAndDates` — автоматичне блокування призначення препарату за наявності абсолютного протипоказання в поточній, активних або хронічних хворобах пацієнта;
  - `TR_Doctors_ProtectHistory` — заборона видалення лікарів із наявною історією діагнозів.
- **Функції та збережені процедури (`CREATE_PROCEDURES.sql`):** розрахунок віку пацієнта, помісячне навантаження лікаря, реєстрація діагнозу, безпечне виписування рецептів із попередженням про відносні протипоказання, транзакційне закриття клінічного випадку, формування історії хвороби.
- **Індексація:** кластеризовані ключі `INT IDENTITY(1,1)`, покривні індекси (`INCLUDE`) та фільтрований індекс (`IX_Diagnoses_ActiveStatus`) для швидкої вибірки на масивах від 500 000+ записів.

---

## Ключові результати та метрики

| Етап | Компонент | Основні показники |
| :--- | :--- | :--- |
| **OLTP** | `Polyclinic_OLTP` | 8 таблиць у 3НФ, `CHECK`/`UNIQUE`/`FK`, 3 тригери (вкл. контроль абсолютних протипоказань), 6 функцій/процедур, покривні та фільтровані індекси. |
| **Дані (10 років)** | `DataGeneration/` | **100 000** пацієнтів, **599 995** діагнозів, **1 199 988** призначень ліків, **0** порушень абсолютних протипоказань, сезонність (71,79 % у жовтні–березні), холодний пошук історії пацієнта — **6 мс** (30 мс з компіляцією). |
| **DWH + ETL** | `Polyclinic_DWH` / `Polyclinic_ETL` | 6 вимірів (вкл. `Dim_Doctor` з **SCD Type 1 + Type 2**), 2 факти + агрегована вітрина (`48 484`), 7 типів трансформацій SSIS, усі 5 обов’язкових компонентів, `ETL_Watermark` (*append-only*), аудит. Повний прогін **1 799 983** рядків фактів — **75 с** (0 дублікатів при повторному запуску). |
| **OLAP** | `Polyclinic_OLAP` | Режим `MOLAP`, 6 вимірів та ієрархій, 7+ типів мір (`Sum`, `Count`, `Min`/`Max`, `Average over time`, `Distinct Count`, Calculated), MDX (`YTD`, `PY`, `YoY %`, `RANK`, `TOPCOUNT`, 3M Moving Avg), 2 KPI, 3 партиції за роками, 27 агрегацій (**34 %** / **40 %**), 2 перспективи. `Process Full` — **11 с**, MDX-запити — **~1 с**. |
| **Звіти** | `Polyclinic_Reports` | 5 основних звітів + 1 підзвіт (`Drill-down`, `Table`, `Matrix`, `Dashboard`, `Chart` — 4 типи діаграм), усі 5 типів параметрів, `Conditional Formatting`, `Interactive Sorting`, `Toggle`, `Document Map`, `Drillthrough`, `Page Breaks`, експорт PDF/Excel/Word, кешування на Report Server. |

---

## Структура репозиторію

```text
Kursova_NVBD_Variant_06/
├── README.md
├── Documentation/                        # Пояснювальна записка PDF
├── Database/
│   ├── CREATE_DATABASE.sql               # Створення OLTP-бази Polyclinic_OLTP
│   ├── CREATE_TABLES.sql                 # Створення 8 таблиць у 3НФ
│   ├── CREATE_CONSTRAINTS.sql            # FK, UNIQUE, CHECK та індекси
│   ├── CREATE_TRIGGERS.sql               # Тригери міжтабличних бізнес-правил
│   ├── CREATE_PROCEDURES.sql             # Функції та збережені процедури
│   └── CREATE_DWH.sql                    # Схема сховища Polyclinic_DWH та таблиці аудиту ETL
├── DataGeneration/
│   ├── 01_GENERATE_DICTIONARIES.sql      # Довідники (лікарі, хвороби МКХ-10, ліки, протипоказання)
│   ├── 02_GENERATE_PATIENTS.sql          # Генерація 100 000 пацієнтів
│   ├── 03_GENERATE_DIAGNOSES_AND_PRESCRIPTIONS.sql # 599 995 діагнозів і 1 199 988 призначень
│   └── 04_VERIFY_AND_BACKUP.sql          # Верифікація, тести продуктивності та бекап
├── SSIS_Projects/
│   ├── InputCSV/                         # Зовнішні тестові CSV для ForEach Loop
│   └── Polyclinic_ETL/                   # Master_ETL.dtsx, 01_Load_Dimensions.dtsx, 01_Load_Facts.dtsx
├── SSAS_Projects/
│   └── Polyclinic_OLAP/                  # DSV, 6 вимірів, куб Polyclinic Cube, MDX, KPI, перспективи
└── SSRS_Projects/
    └── Polyclinic_Reports/               # 5 звітів .rdl + Sub_PatientPrescriptions.rdl + Shared Data Source
   ``` 
### Розроблені звіти

| № | Файл звіту | Назва | Основні можливості та елементи |
|---|---|---|---|
| 1 | `Report1_DoctorsAndPatients.rdl` | Список лікарів та їх пацієнтів | Drill-down, Cascading, Boolean, Page Breaks, Drillthrough |
| 2 | `Report2_PatientHistory.rdl` | Історія хвороби пацієнта | Table, Dropdown, Date Range, Interactive Sorting, Conditional Formatting, Totals, підзвіт `Sub_PatientPrescriptions.rdl` |
| 3 | `Report3_DoctorWorkload.rdl` | Завантаженість лікарів по місяцях | Matrix, Dropdown, Multi-select, Document Map, теплова підсвітка |
| 4 | `Report4_TreatmentEffectiveness.rdl` | Аналіз ефективності лікування | Dashboard, Gauge (`77,5 %` / `3,5 %`), Sparklines, Bar Chart (Топ-10 ліків) |
| 5 | `Report5_DiseaseStatistics.rdl` | Статистика захворювань | Chart Report: Line, Column, Pie, Bar Chart, Multi-select, Boolean |
