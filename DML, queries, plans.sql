
 --TASK 1: THE FINANCE MEETING
-- 1.1, 1.2 & 1.3

SELECT 
    Id AS InvoiceId,
    InvoiceNumber,
    StudentId,
    TotalAmount,
    PaidAmount,
    (TotalAmount - PaidAmount) AS RemainingAmount,
    DATEDIFF(DAY, DueAtUtc, SYSUTCDATETIME()) AS DaysLate,
    CASE 
        WHEN DATEDIFF(DAY, DueAtUtc, SYSUTCDATETIME()) > 60 
             OR (TotalAmount - PaidAmount) > 10000 THEN 'Urgent'
        WHEN DATEDIFF(DAY, DueAtUtc, SYSUTCDATETIME()) > 30 THEN 'Medium'
        ELSE 'Low'
    END AS PriorityLevel
INTO #FinanceMeetingList
FROM finance.Invoices
WHERE DueAtUtc < SYSUTCDATETIME()
  AND PaidAmount < TotalAmount;

SELECT 
    InvoiceNumber,
    StudentId,
    TotalAmount,
    PaidAmount,
    RemainingAmount,
    DaysLate,
    PriorityLevel
FROM #FinanceMeetingList
ORDER BY 
    CASE PriorityLevel
        WHEN 'Urgent' THEN 1
        WHEN 'Medium' THEN 2
        ELSE 3
    END ASC,
    RemainingAmount DESC;
GO






--TASK 2: A NEW DEPARTMENT

-- 2.1
INSERT INTO academic.Departments (Code, Name, IsActive, CreatedAtUtc)
VALUES ('DSAI', N'Data Science & Artificial Intelligence', 1, SYSUTCDATETIME());


-- 2.2
DECLARE @DeptId INT = (SELECT Id FROM academic.Departments WHERE Code = N'DSAI');

INSERT INTO academic.Courses (DepartmentId, Code, Title, CreditHours, PassingScore, IsActive, CreatedAtUtc)
VALUES (@DeptId, N'DSAI-101', N'Introduction to Data Analysis', 3, 60.00, 1, SYSUTCDATETIME());


-- 2.3
INSERT INTO [delivery].[AcademicTerms](AcademicYear,TermCode,Name, StartDate, EndDate,[RegistrationStartDate],[RegistrationEndDate],[Status])
VALUES (
    2027,
    N'2027-SU',
    N'Summer 2027',
    '2027-06-15',
    '2027-08-31',
    '2027-05-01 00:00:00',
    '2027-06-10 23:59:59',
    1
);


INSERT INTO [communication].[Announcements]
VALUES (
    NULL,
    N'Summer 2027 Registration Opening',
    N'Registration for the Summer 2027 term opens on 1 May 2027.',
    '2027-05-01 00:00:00',
    '2027-06-10 23:59:59',
    1,
    SYSUTCDATETIME(),
    SYSUTCDATETIME(),
    1
);

-- 2.5
INSERT INTO[identity].[Roles](Code, Name, Description, IsSystem, IsDeleted)
VALUES (
    N'TA',
    N'Teaching Assistant',
    N'Assists instructors with labs, grading, and student support.',
    0,
    0
);



-- Task 3 — Invoice Numbers

-- 3.1 Build what is needed for that numbering.
CREATE SEQUENCE finance.Seq_InvoiceNumber
    AS BIGINT
    START WITH 1
    INCREMENT BY 1;
GO

-- 3.2 Create one new invoice for an existing student: 4,500 EGP, due in 30 days, nothing paid yet.
DECLARE @StudentId INT = (SELECT TOP (1) Id FROM [identity].[StudentProfiles] ORDER BY Id ASC);
DECLARE @TermId INT = (SELECT TOP (1) Id FROM [delivery].[AcademicTerms] ORDER BY Id DESC);
DECLARE @InvNumber VARCHAR(30) = CONCAT('LAB-INV-', YEAR(SYSUTCDATETIME()), '-', RIGHT(CONCAT('000000', @NextSeq), 6));
DECLARE @NextSeq BIGINT = NEXT VALUE FOR finance.Seq_InvoiceNumber;

INSERT INTO finance.Invoices (
    InvoiceNumber,
    StudentId,
    TermId,
    CurrencyCode,
    IssuedAtUtc,
    DueAtUtc,
    TotalAmount,
    PaidAmount,
    CreatedAtUtc,
    Status
)
VALUES (
    @InvNumber,
    @StudentId,
    @TermId,
    'EGP',
    SYSUTCDATETIME(),
    DATEADD(DAY, 30, SYSUTCDATETIME()),
    4500.00,
    0.00,
    SYSUTCDATETIME(),
    1
);

SELECT * FROM finance.Invoices WHERE [InvoiceNumber] = @InvNumber;
GO

-- 3.3 A developer took a number inside a transaction and then cancelled the transaction. Show what happens to that number.
BEGIN TRANSACTION;
    SELECT NEXT VALUE FOR finance.Seq_InvoiceNumber AS RolledBackNumber; -- هيسحب مثلاً رقم 2
ROLLBACK TRANSACTION;

-- سحب الرقم اللي بعده لإثبات إن الرقم المسحوب جوه الترانزاكشن ضاع ومش بيرجع (هيديك رقم 3)
SELECT NEXT VALUE FOR finance.Seq_InvoiceNumber AS NextNumberAfterRollback;
GO





-- Task 4 — Next Summer's Timetable

DECLARE @TargetTermId INT = (
    SELECT TOP (1) Id
    FROM [delivery].[AcademicTerms]
    WHERE Name = N'Summer 2027' OR [TermCode] = N'2027-SU'
    ORDER BY Id DESC
);

DECLARE @SourceTermId INT = (
    SELECT TOP (1) Id
    FROM [delivery].[AcademicTerms]
    WHERE Id <> @TargetTermId
    ORDER BY StartDate DESC, Id DESC
);

INSERT INTO [delivery].[Sections](
    CourseId,
    TermId,
    SectionCode,
    Capacity,
    Location,
    CreatedAtUtc,
    RowVersion,
    CreatedAtUtc,
    Status
)
SELECT
    s.CourseId,
    @TargetTermId,
    s.SectionCode,
    s.Capacity,
    s.Location,
    s.CreatedAtUtc,
    s.CreatedAtUtc,
    s.Status
FROM delivery.Sections AS s
WHERE s.TermId = @SourceTermId;

SELECT *
FROM delivery.Sections
WHERE TermId = @TargetTermId
ORDER BY Id;







-- Task 5 — Management Reports (One table per query, NO JOINs, NO Subqueries)

-- 5.1
SELECT
    Code AS [Course Code],
    Title AS [Course Title],
    CreditHours AS [Credit Hours]
FROM academic.Courses
ORDER BY CreditHours DESC, Title ASC;


-- 5.2 
SELECT TOP (5)
    Id,
    StudentNumber,
    UserId
FROM [identity].[StudentProfiles]
ORDER BY NEWID();


-- 5.3 
SELECT
    Id,
    Email
FROM [identity].[Users]
WHERE DATALENGTH(Email) <> DATALENGTH(TRIM(Email))


-- 5.4 The rule is that emails are stored in lowercase. Find every email that breaks the rule.
SELECT
    Id,
    Email
FROM [identity].[Users]
WHERE Email <> LOWER(Email);


-- 5.5 Find the emails that are clearly invalid: no @, nothing before the @, or no dot in the part after it.
SELECT
    Id,
    Email
FROM [identity].[Users]
WHERE
    Email NOT LIKE '%@%'
    OR Email LIKE '@%'
    OR Email NOT LIKE '%@%.%';

-- 5.6 IT wants the list of email providers our users use, each one once, alphabetically.
SELECT DISTINCT
    SUBSTRING(
        Email,
        CHARINDEX('@', Email) + 1,
        LEN(Email)
    ) AS EmailProvider
FROM [identity].[Users]
WHERE Email LIKE '%@%'
ORDER BY EmailProvider;


-- 5.7
SELECT
    Id,
    FirstName,
    LastName,
    Email,
    LastLoginAtUtc
FROM [identity].[Users]
ORDER BY
    CASE
    WHEN LastLoginAtUtc IS NULL THEN 1
    ELSE 0
    END ASC,
    LastLoginAtUtc DESC;


-- 5.8
SELECT
    Id,
    InvoiceId,
    Amount,
    PaidAtUtc
FROM finance.Payments
WHERE PaidAtUtc >= '2026-10-01 00:00:00'
  AND PaidAtUtc <  '2026-11-01 00:00:00'
ORDER BY PaidAtUtc ASC;


-- 5.9 
SELECT
    Id,
    InvoiceId,
    Amount,
    PaidAtUtc AT TIME ZONE 'UTC' AT TIME ZONE 'Egypt Standard Time' AS PaidAtCairo
FROM finance.Payments
WHERE DATEPART(HOUR, PaidAtUtc AT TIME ZONE 'UTC' AT TIME ZONE 'Egypt Standard Time') >= 0
  AND DATEPART(HOUR, PaidAtUtc AT TIME ZONE 'UTC' AT TIME ZONE 'Egypt Standard Time') < 5
ORDER BY PaidAtCairo ASC;


-- 5.0
SELECT
    Id,
    SectionId,
    SessionDate,
    StartsAtUtc,
    EndsAtUtc
FROM [attendance].[AttendanceSessions]
WHERE DATENAME(WEEKDAY, [SessionDate]) = N'Friday';


-- 5.11
SELECT
    Id,
    FirstName,
    LastName,
    PhoneNumber
FROM [identity].[Users]
WHERE PhoneNumber LIKE N'01[0125]________'
   OR PhoneNumber LIKE N'+201[0125]________'
   OR PhoneNumber LIKE N'201[0125]________'
   OR PhoneNumber LIKE N'00201[0125]________';


-- 5.12
SELECT
    Id,
    FirstName,
    LastName,
    CASE
        WHEN PhoneNumber IS NULL OR LEN(PhoneNumber) <= 5 THEN PhoneNumber
        ELSE CONCAT(
            LEFT(PhoneNumber, 3),
            REPLICATE(N'*', LEN(PhoneNumber) - 5),
            RIGHT(PhoneNumber, 2)
        )
    END AS MaskedPhoneNumber
FROM [identity].[Users]

-- 5.13
SELECT
    Id,
    InvoiceNumber,
    TRY_CAST(
        RIGHT(InvoiceNumber, CHARINDEX('-', REVERSE(InvoiceNumber)) - 1)
        AS BIGINT
    ) AS RunningNumber
FROM finance.Invoices
WHERE CHARINDEX('-', InvoiceNumber) > 0
ORDER BY RunningNumber ASC;


-- 5.14 The content team wants each lesson's length shown like 1 h 25 min. Lessons without an estimate should show Not set.
SELECT
    Id,
    Title,
    CASE
        WHEN EstimatedMinutes IS NULL THEN N'Not set'
        ELSE CONCAT(EstimatedMinutes / 60, N' h ', EstimatedMinutes % 60, N' min')
    END AS FormattedDuration
FROM [content].[Lessons];


-- 5.15
SELECT
    Id,
    Title,
    Body
FROM [communication].[Announcements]
WHERE Title LIKE N'%[%]%'
   OR Body  LIKE N'%[%]%';


-- 5.16 
SELECT TOP (5) WITH TIES
    Id,
    InvoiceNumber,
    StudentId,
    TotalAmount,
    PaidAmount
FROM finance.Invoices
ORDER BY TotalAmount DESC;


-- 5.17 
SELECT TOP (10) PERCENT
    Id,
    InvoiceId,
    Amount,
    PaidAtUtc
FROM finance.Payments
ORDER BY Amount DESC;


-- 5.18 Facilities is moving everything out of Hall A. List all the other sections, including those that have no location yet.
SELECT
    Id,
    CourseId,
    TermId,
    SectionCode,
    [Location]
FROM [delivery].[Sections]
WHERE [Location] <> N'Hall A'
   OR [Location] IS NULL;


-- 5.19
SELECT
    Id,
    InvoiceNumber,
    TotalAmount,
    PaidAmount,
    (TotalAmount - PaidAmount) AS AmountOwed,
    CASE
        WHEN PaidAmount > 0 THEN N'Partially Paid'
        ELSE N'Not Paid'
    END AS PaymentState,
    CASE
        WHEN DueAtUtc < SYSUTCDATETIME() THEN N'Overdue'
        ELSE N'Not Overdue'
    END AS OverdueStatus,
    CAST(
        ISNULL((PaidAmount * 100.0) / NULLIF(TotalAmount, 0), 0.0)
        AS DECIMAL(5, 1)
    ) AS PercentagePaid
FROM finance.Invoices
WHERE PaidAmount < TotalAmount
ORDER BY AmountOwed DESC;


-- 5.20 
  SELECT
    Id,
    FirstName,
    LastName,
    Email,
    CreatedAtUtc
FROM [identity].[Users]
ORDER BY CreatedAtUtc DESC, Id DESC
OFFSET 40 ROWS
FETCH NEXT 20 ROWS ONLY;


-- 5.21
DECLARE @LastSeenId BIGINT = 500000;

SELECT TOP (50)
    Id,
    Acti
    [EntityName],
    EntityId,
    CreatedAtUtc
FROM [operations].[AuditLogs]
WHERE Id > @LastSeenId
ORDER BY Id ASC;


-- 5.22
SELECT TOP (10)
    Id,
    InvoiceId,
    Amount,
    PaidAtUtc
FROM finance.Payments
ORDER BY PaidAtUtc DESC, Id DESC;


-- 5.23 Challenge. The mobile app cuts lesson titles longer than 40 characters. The content team wants the 10 longest
-- published lesson titles that will be cut. Each title should appear once, ignoring extra spaces at the ends, and written
-- in capitals. Show each title's length, and say whether the lesson is quick (15 minutes or less), standard (up to 45
-- minutes), long, or not set. Longest titles first.
SELECT TOP (10)
    UPPER(TRIM(Title)) AS CleanTitle,
    LEN(TRIM(Title)) AS TitleLength,
    CASE
        WHEN MIN(EstimatedMinutes) IS NULL THEN N'Not set'
        WHEN MIN(EstimatedMinutes) <= 15 THEN N'Quick'
        WHEN MIN(EstimatedMinutes) <= 45 THEN N'Standard'
        ELSE N'Long'
    END AS DurationCategory
FROM [content].[Lessons]
WHERE IsPublished = 1
  AND LEN(TRIM(Title)) > 40
GROUP BY UPPER(TRIM(Title)), LEN(TRIM(Title))
ORDER BY TitleLength DESC, CleanTitle ASC;


-- 5.24
SELECT TOP (12)
    FORMAT(DueAtUtc, 'yyyy-MM') AS DueMonth,
    [CurrencyCode],
    CASE
        WHEN PaidAmount > 0 THEN N'Partially Paid'
        ELSE N'Not Paid'
    END AS PaymentState,
    COUNT(*) AS InvoiceCount,
    SUM(TotalAmount) AS TotalBilled,
    SUM(PaidAmount) AS TotalPaid,
    SUM(TotalAmount - PaidAmount) AS TotalOwed
FROM [finance].[Invoices]
WHERE DueAtUtc < SYSUTCDATETIME()
  AND PaidAmount < TotalAmount
GROUP BY
    FORMAT(DueAtUtc, 'yyyy-MM'),
    [CurrencyCode],
    CASE
        WHEN PaidAmount > 0 THEN N'Partially Paid'
        ELSE N'Not Paid'
    END
ORDER BY DueMonth DESC, [CurrencyCode] ASC, PaymentState ASC;




--Task 6 Reading the Plan
SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT TOP (15)
    i.InvoiceNumber,
    sp.StudentNumber,
    (i.TotalAmount - i.PaidAmount) AS Remaining,
    CASE
        WHEN i.DueAtUtc < DATEADD(DAY, -60, SYSUTCDATETIME())
        THEN 'Urgent'
        ELSE 'Normal'
    END AS Urgency
FROM [finance].[Invoices] AS i
INNER JOIN [identity].[StudentProfiles] AS sp
    ON sp.Id = i.StudentId
WHERE
    i.PaidAmount < i.TotalAmount
    AND i.DueAtUtc < SYSUTCDATETIME()
ORDER BY Remaining DESC;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;





-- Task 7: Check existing indexes

CREATE INDEX IX_Users_Email
ON [identity].[Users] (Email)
INCLUDE (FirstName, LastName);

CREATE INDEX IX_Users_LastName
ON [identity].[Users] (LastName)
INCLUDE (FirstName, Email);

CREATE INDEX IX_Users_CreatedAtUtc
ON [identity].[Users] (CreatedAtUtc)
INCLUDE (Email);

CREATE INDEX IX_Payments_PaidAtUtc
ON finance.Payments (PaidAtUtc)
INCLUDE (InvoiceId, Amount);

CREATE INDEX IX_Invoices_Number
ON finance.Invoices (InvoiceNumber);




-- Task 7.1: Before Optimization

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT
    Id,
    Email
FROM [identity].[Users]
WHERE YEAR(CreatedAtUtc) = 2026
  AND MONTH(CreatedAtUtc) = 3;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;


-- Task 7.1: After Optimization

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT
    Id,
    Email
FROM [identity].[Users]
WHERE CreatedAtUtc >= '2026-03-01'
  AND CreatedAtUtc <  '2026-04-01';

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;



-- Task 7.2: Before Optimization

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT
    Id,
    InvoiceId,
    Amount
FROM finance.Payments
WHERE DATEDIFF(DAY,PaidAtUtc,SYSUTCDATETIME()) <= 30;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;


-- Task 7.2: After Optimization

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT
    Id,
    InvoiceId,
    Amount
FROM finance.Payments
WHERE PaidAtUtc >=DATEADD(DAY,-30,CONVERT(date, SYSUTCDATETIME()));

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;



-- Task 7.3: Before Optimization

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT
    Id,
    FirstName,
    LastName
FROM [identity].[Users]
WHERE LEFT(LastName, 3) = N'Abd';

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;



-- Task 7.3: After Optimization

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT
    Id,
    FirstName,
    LastName
FROM [identity].[Users]
WHERE LastName LIKE N'Abd%';

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;






-- Task 7.4: Before Optimization

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT *
FROM operations.AuditLogs
WHERE Id + 1 = 50001;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;


-- Task 7.4: After Optimization

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT *
FROM operations.AuditLogs
WHERE Id = 50000;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;


-- Task 7.5: Before Optimization

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT
    Id,
    TotalAmount,
    PaidAmount
FROM finance.Invoices
WHERE InvoiceNumber = N'LAB-INV-2026-000001';

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;




-- Task 7.5: After Optimization

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT
    Id,
    TotalAmount,
    PaidAmount
FROM finance.Invoices
WHERE InvoiceNumber = 'LAB-INV-2026-000001';

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;


-- Task 7.6: Before Optimization

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

DECLARE @Email NVARCHAR(320) = N'it.admin@northbridge.edu';

SELECT
    Id,
    FirstName,
    LastName
FROM [identity].[Users]
WHERE UPPER(Email) = UPPER(@Email);

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;


-- Task 7.6: After Optimization

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

DECLARE @Emaill NVARCHAR(320) = N'it.admin@northbridge.edu';

SELECT
    Id,
    FirstName,
    LastName
FROM [identity].[Users]
WHERE Email = @Emaill;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;





-- Task 7.7: Before Optimization

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

DECLARE @LastName NVARCHAR(100) = N'Hassan';

SELECT
    Id,
    FirstName,
    Email
FROM [identity].[Users]
WHERE
    (@LastName IS NULL
     OR LastName = @LastName);

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;


-- Task 7.7: After Optimization

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

DECLARE @LastNamee NVARCHAR(100) = N'Hassan';

SELECT
    Id,
    FirstName,
    Email
FROM [identity].[Users]
WHERE
    (@LastNamee IS NULL
     OR LastName = @LastNamee)
OPTION (RECOMPILE);

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;








-- Task 7.8: Before Optimization

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT *
FROM operations.AuditLogs
WHERE CONVERT(VARCHAR(20), Id) = '50000';

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;



-- Task 7.8: After Optimization

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT *
FROM operations.AuditLogs
WHERE Id = 50000;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;


--Task-11 End of Semester Changes

-- 11.1

DECLARE @DepartmentId INT;

SELECT @DepartmentId = Id
FROM academic.Departments
WHERE Code = 'DSAI';

UPDATE academic.Courses
SET PassingScore = 65
WHERE DepartmentId = @DepartmentId;



-- 11.2

UPDATE delivery.Enrollments
SET FinalGrade =
    CASE
        WHEN FinalScore >= 90 THEN 'A'
        WHEN FinalScore >= 80 THEN 'B'
        WHEN FinalScore >= 70 THEN 'C'
        WHEN FinalScore >= 60 THEN 'D'
        ELSE 'F'
    END
WHERE EnrollmentStatusId = 4
  AND FinalScore IS NOT NULL;

-- 11.3
DELETE FROM [identity].[Roles]
WHERE Id = 6
  AND Code = 'TA'
  AND Name = 'Teaching Assistant';

SELECT @@ROWCOUNT AS DeletedRows;


-- 11.4
CREATE TABLE finance.PaymentStaging
(
    StagingId BIGINT IDENTITY(1,1) PRIMARY KEY,
    InvoiceId BIGINT NOT NULL,
    PaymentMethodId TINYINT NOT NULL,
    Amount DECIMAL(12,2) NOT NULL,
    CurrencyCode CHAR(3) NOT NULL
        CONSTRAINT DF_PaymentStaging_CurrencyCode DEFAULT ('EGP'),
    ExternalReference NVARCHAR(200) NULL,
    PaidAtUtc DATETIME2 NULL,
    CreatedByUserId BIGINT NOT NULL,
    CreatedAtUtc DATETIME2 NOT NULL
        CONSTRAINT DF_PaymentStaging_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    Kind TINYINT NOT NULL
        CONSTRAINT DF_PaymentStaging_Kind DEFAULT (1),
    Status TINYINT NOT NULL
        CONSTRAINT DF_PaymentStaging_Status DEFAULT (1)
);

-- 11.4
INSERT INTO finance.PaymentStaging
(
    InvoiceId,
    PaymentMethodId,
    Amount,
    CurrencyCode,
    ExternalReference,
    PaidAtUtc,
    CreatedByUserId,
    CreatedAtUtc,
    Kind,
    Status
)
VALUES
(
    146797, 1, 140.00, 'EGP',
    'STAGING-DSAI-AM-001',
    '2026-11-01 13:09:44', 4,
    '2026-11-01 13:09:44', 2, 2
),
(
    146748, 1, 157.00, 'EGP',
    'STAGING-DSAI-AM-002',
    '2026-11-01 13:09:44', 4,
    '2026-11-01 13:09:44', 2, 2
),
(
    146741, 1, 172.00, 'EGP',
    'STAGING-DSAI-AM-003',
    '2026-11-01 13:09:44', 4,
    '2026-11-01 13:09:44', 2, 2
);

SELECT COUNT(*) AS LoadedRows
FROM finance.PaymentStaging;


-- 11.4
TRUNCATE TABLE finance.PaymentStaging;

SELECT COUNT(*) AS RemainingRows
FROM finance.PaymentStaging;


-- 11.5
DROP TABLE
    dbo.KERO,
    dbo.KO,
    dbo.KOK,
    dbo.KOKO,
    dbo.SortSpillDemo,
    finance.PaymentStaging;




  --Task-12

 -- 12.1
CREATE TABLE academic.CoursePassMarkHistory
(
    Id BIGINT IDENTITY(1,1) PRIMARY KEY,
    CourseId INT NOT NULL,
    CourseCode VARCHAR(30) NOT NULL,
    OldPassingScore DECIMAL(5,2) NOT NULL,
    NewPassingScore DECIMAL(5,2) NOT NULL,
    ChangedAtUtc DATETIME2 NOT NULL,
    ChangedBy NVARCHAR(128) NOT NULL
);




-- 12.1
UPDATE academic.Courses
SET PassingScore = 66
OUTPUT
    INSERTED.Id,
    INSERTED.Code,
    DELETED.PassingScore,
    INSERTED.PassingScore,
    SYSUTCDATETIME(),
    SUSER_SNAME()
INTO academic.CoursePassMarkHistory
(
    CourseId,
    CourseCode,
    OldPassingScore,
    NewPassingScore,
    ChangedAtUtc,
    ChangedBy
)
WHERE DepartmentId = 1
  AND PassingScore = 60;



  -- 12.1
SELECT
    CourseCode,
    OldPassingScore,
    NewPassingScore,
    ChangedAtUtc,
    ChangedBy
FROM academic.CoursePassMarkHistory
ORDER BY Id;



-- 12.2
CREATE TABLE communication.AnnouncementsArchive
(
    Id BIGINT NOT NULL PRIMARY KEY,
    SectionId BIGINT NULL,
    Title NVARCHAR(200) NOT NULL,
    Body NVARCHAR(MAX) NOT NULL,
    PublishedAtUtc DATETIME2 NULL,
    ExpiresAtUtc DATETIME2 NULL,
    CreatedByUserId BIGINT NOT NULL,
    CreatedAtUtc DATETIME2 NOT NULL,
    UpdatedAtUtc DATETIME2 NOT NULL,
    Status TINYINT NOT NULL,
    ArchivedAtUtc DATETIME2 NOT NULL
);


-- 12.2
DELETE FROM communication.Announcements
OUTPUT
    DELETED.Id,
    DELETED.SectionId,
    DELETED.Title,
    DELETED.Body,
    DELETED.PublishedAtUtc,
    DELETED.ExpiresAtUtc,
    DELETED.CreatedByUserId,
    DELETED.CreatedAtUtc,
    DELETED.UpdatedAtUtc,
    DELETED.Status,
    SYSUTCDATETIME()
INTO communication.AnnouncementsArchive
(
    Id,
    SectionId,
    Title,
    Body,
    PublishedAtUtc,
    ExpiresAtUtc,
    CreatedByUserId,
    CreatedAtUtc,
    UpdatedAtUtc,
    Status,
    ArchivedAtUtc
)
WHERE ExpiresAtUtc < DATEADD(MONTH, -6, SYSUTCDATETIME());

-- 12.2
SELECT COUNT(*) AS ArchivedAnnouncements
FROM communication.AnnouncementsArchive;

SELECT COUNT(*) AS RemainingExpiredAnnouncements
FROM communication.Announcements
WHERE ExpiresAtUtc < DATEADD(MONTH, -6, SYSUTCDATETIME());







--Task- 13


CREATE TABLE content.WebsiteCourseCatalog
(
    CourseId INT NOT NULL PRIMARY KEY,
    Code VARCHAR(30) NOT NULL,
    Title NVARCHAR(400) NOT NULL,
    CreditHours DECIMAL(5,2) NOT NULL,
    IsVisible BIT NOT NULL
        CONSTRAINT DF_WebsiteCourseCatalog_IsVisible DEFAULT (1)
);


MERGE content.WebsiteCourseCatalog AS Target
USING
(
    SELECT
        Id,
        Code,
        Title,
        CreditHours,
        IsActive
    FROM academic.Courses
) AS Source
ON Target.CourseId = Source.Id

WHEN MATCHED AND
(
    Target.Code <> Source.Code
    OR Target.Title <> Source.Title
    OR Target.CreditHours <> Source.CreditHours
    OR Target.IsVisible <> Source.IsActive
)
THEN
    UPDATE SET
        Code = Source.Code,
        Title = Source.Title,
        CreditHours = Source.CreditHours,
        IsVisible = Source.IsActive

WHEN NOT MATCHED BY TARGET AND Source.IsActive = 1
THEN
    INSERT
    (
        CourseId,
        Code,
        Title,
        CreditHours,
        IsVisible
    )
    VALUES
    (
        Source.Id,
        Source.Code,
        Source.Title,
        Source.CreditHours,
        1
    )

OUTPUT
    $action AS ActionType,
    INSERTED.CourseId,
    INSERTED.Code,
    DELETED.Code AS OldCode,
    INSERTED.Title,
    DELETED.Title AS OldTitle,
    INSERTED.CreditHours,
    DELETED.CreditHours AS OldCreditHours,
    INSERTED.IsVisible,
    DELETED.IsVisible AS OldVisibility;



    -- 13
SELECT TOP (10)
    Id,
    Code,
    Title,
    IsActive
FROM academic.Courses
WHERE IsActive = 1
ORDER BY Id;


