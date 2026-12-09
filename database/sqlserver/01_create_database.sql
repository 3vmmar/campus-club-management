/* =====================================================================
   Campus Club & Event Management System
   CSAI 202 - Introduction to Database Systems - Fall 2026
   Database creation script - Microsoft SQL Server (T-SQL) dialect

   Same logical design as ../mysql/01_create_database.sql, which is the
   script the web application runs on. Differences are only in dialect:
     * IDENTITY instead of AUTO_INCREMENT, NVARCHAR text, BIT flags,
       DATETIME2 (language-independent ISO date parsing)
     * filtered unique index UX_Membership_OnePresident
       (MySQL uses a generated column + UNIQUE for the same rule)
     * AFTER triggers that THROW (MySQL uses BEFORE triggers that SIGNAL);
       an error inside a trigger rolls back the whole statement
   Run with:  sqlcmd -S <server> -E -i 01_create_database.sql
   ===================================================================== */

USE master;
GO
IF DB_ID(N'CampusClubDB') IS NOT NULL
BEGIN
    ALTER DATABASE CampusClubDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE CampusClubDB;
END
GO
CREATE DATABASE CampusClubDB;
GO
USE CampusClubDB;
GO

/* =====================================================================
   1. TABLES
   ===================================================================== */

-- Users: USER superclass  [Step 1 + Step 8A]
CREATE TABLE dbo.Users (
    UserID              INT IDENTITY(1,1) NOT NULL,
    Username            NVARCHAR(50)   NOT NULL,
    PasswordHash        NVARCHAR(255)  NOT NULL,
    FirstName           NVARCHAR(50)   NOT NULL,
    LastName            NVARCHAR(50)   NOT NULL,
    Email               NVARCHAR(100)  NOT NULL,
    Phone               NVARCHAR(20)   NULL,
    UserType            NVARCHAR(10)   NOT NULL,
    AccountStatus       NVARCHAR(10)   NOT NULL CONSTRAINT DF_Users_AccountStatus DEFAULT N'Active',
    MustChangePassword  BIT            NOT NULL CONSTRAINT DF_Users_MustChangePassword DEFAULT 0,
    CreatedAt           DATETIME2(0)   NOT NULL CONSTRAINT DF_Users_CreatedAt DEFAULT SYSDATETIME(),
    LastLoginAt         DATETIME2(0)   NULL,
    CONSTRAINT PK_Users PRIMARY KEY (UserID),
    CONSTRAINT UQ_Users_Username UNIQUE (Username),
    CONSTRAINT UQ_Users_Email UNIQUE (Email),
    CONSTRAINT CK_Users_UserType CHECK (UserType IN (N'Student', N'Admin', N'Advisor')),
    CONSTRAINT CK_Users_AccountStatus CHECK (AccountStatus IN (N'Active', N'Inactive'))
);

-- Student: STUDENT subclass  [Step 8A]
CREATE TABLE dbo.Student (
    UserID          INT           NOT NULL,
    StudentNumber   CHAR(9)       NOT NULL,
    Major           NVARCHAR(60)  NOT NULL,
    AcademicYear    TINYINT       NOT NULL,
    EnrollmentDate  DATE          NOT NULL,
    CONSTRAINT PK_Student PRIMARY KEY (UserID),
    CONSTRAINT UQ_Student_StudentNumber UNIQUE (StudentNumber),
    CONSTRAINT CK_Student_AcademicYear CHECK (AcademicYear BETWEEN 1 AND 6),
    CONSTRAINT FK_Student_UserID FOREIGN KEY (UserID) REFERENCES dbo.Users (UserID) ON DELETE CASCADE
);

-- Admin: ADMIN subclass + R1 CREATES_ADMIN (recursive)  [Step 8A + Step 4]
CREATE TABLE dbo.Admin (
    UserID            INT           NOT NULL,
    Position          NVARCHAR(60)  NOT NULL,
    Office            NVARCHAR(60)  NULL,
    CreatedByAdminID  INT           NULL,
    CONSTRAINT PK_Admin PRIMARY KEY (UserID),
    CONSTRAINT CK_Admin_NotSelfCreated CHECK (CreatedByAdminID IS NULL OR CreatedByAdminID <> UserID),
    CONSTRAINT FK_Admin_UserID FOREIGN KEY (UserID) REFERENCES dbo.Users (UserID) ON DELETE CASCADE,
    CONSTRAINT FK_Admin_CreatedByAdminID FOREIGN KEY (CreatedByAdminID) REFERENCES dbo.Admin (UserID)
);

-- FacultyAdvisor: FACULTY_ADVISOR subclass  [Step 8A]
CREATE TABLE dbo.FacultyAdvisor (
    UserID          INT           NOT NULL,
    StaffNumber     NVARCHAR(15)  NOT NULL,
    Title           NVARCHAR(30)  NOT NULL,
    Department      NVARCHAR(60)  NOT NULL,
    OfficeLocation  NVARCHAR(60)  NULL,
    CONSTRAINT PK_FacultyAdvisor PRIMARY KEY (UserID),
    CONSTRAINT UQ_FacultyAdvisor_StaffNumber UNIQUE (StaffNumber),
    CONSTRAINT FK_FacultyAdvisor_UserID FOREIGN KEY (UserID) REFERENCES dbo.Users (UserID) ON DELETE CASCADE
);

-- Club: CLUB + R2 FOUNDS, R3 APPROVES_CLUB, R4 ADVISES  [Step 1 + Step 4]
CREATE TABLE dbo.Club (
    ClubID                INT IDENTITY(1,1) NOT NULL,
    Name                  NVARCHAR(100)   NOT NULL,
    Category              NVARCHAR(30)    NOT NULL,
    Description           NVARCHAR(1000)  NULL,
    MeetingSchedule       NVARCHAR(100)   NULL,
    ContactEmail          NVARCHAR(100)   NULL,
    Status                NVARCHAR(10)    NOT NULL CONSTRAINT DF_Club_Status DEFAULT N'Pending',
    RequestDate           DATE            NOT NULL CONSTRAINT DF_Club_RequestDate DEFAULT CAST(SYSDATETIME() AS DATE),
    FounderStudentID      INT             NOT NULL,
    ApprovedByAdminID     INT             NULL,
    ApprovalDecisionDate  DATE            NULL,
    AdvisorID             INT             NULL,
    AdvisorAssignedDate   DATE            NULL,
    CONSTRAINT PK_Club PRIMARY KEY (ClubID),
    CONSTRAINT UQ_Club_Name UNIQUE (Name),
    CONSTRAINT CK_Club_Category CHECK (Category IN (N'Academic', N'Technical', N'Cultural', N'Sports', N'Arts', N'Social', N'Volunteering', N'Other')),
    CONSTRAINT CK_Club_Status CHECK (Status IN (N'Pending', N'Active', N'Rejected', N'Suspended', N'Closed')),
    CONSTRAINT FK_Club_FounderStudentID FOREIGN KEY (FounderStudentID) REFERENCES dbo.Student (UserID),
    CONSTRAINT FK_Club_ApprovedByAdminID FOREIGN KEY (ApprovedByAdminID) REFERENCES dbo.Admin (UserID),
    CONSTRAINT FK_Club_AdvisorID FOREIGN KEY (AdvisorID) REFERENCES dbo.FacultyAdvisor (UserID)
);

-- Membership: R5 MEMBER_OF (M:N)  [Step 5]
CREATE TABLE dbo.Membership (
    StudentID        INT           NOT NULL,
    ClubID           INT           NOT NULL,
    Role             NVARCHAR(15)  NOT NULL CONSTRAINT DF_Membership_Role DEFAULT N'Member',
    Status           NVARCHAR(10)  NOT NULL CONSTRAINT DF_Membership_Status DEFAULT N'Pending',
    ApplicationDate  DATE          NOT NULL CONSTRAINT DF_Membership_ApplicationDate DEFAULT CAST(SYSDATETIME() AS DATE),
    JoinDate         DATE          NULL,
    CONSTRAINT PK_Membership PRIMARY KEY (StudentID, ClubID),
    CONSTRAINT CK_Membership_Role CHECK (Role IN (N'Member', N'President', N'VicePresident', N'Treasurer', N'Secretary')),
    CONSTRAINT CK_Membership_Status CHECK (Status IN (N'Pending', N'Active', N'Rejected', N'Withdrawn', N'Removed')),
    CONSTRAINT CK_Membership_JoinDate CHECK (JoinDate IS NULL OR JoinDate >= ApplicationDate),
    CONSTRAINT FK_Membership_StudentID FOREIGN KEY (StudentID) REFERENCES dbo.Student (UserID),
    CONSTRAINT FK_Membership_ClubID FOREIGN KEY (ClubID) REFERENCES dbo.Club (ClubID)
);
-- at most one ACTIVE President per club
CREATE UNIQUE INDEX UX_Membership_OnePresident ON dbo.Membership (ClubID)
    WHERE Role = N'President' AND Status = N'Active';

-- Venue: VENUE  [Step 1]
CREATE TABLE dbo.Venue (
    VenueID     INT IDENTITY(1,1) NOT NULL,
    Name        NVARCHAR(80)  NOT NULL,
    VenueType   NVARCHAR(15)  NOT NULL,
    Building    NVARCHAR(50)  NOT NULL,
    RoomNumber  NVARCHAR(15)  NULL,
    Capacity    INT           NOT NULL,
    Status      NVARCHAR(10)  NOT NULL CONSTRAINT DF_Venue_Status DEFAULT N'Active',
    CONSTRAINT PK_Venue PRIMARY KEY (VenueID),
    CONSTRAINT UQ_Venue_Name UNIQUE (Name),
    CONSTRAINT CK_Venue_VenueType CHECK (VenueType IN (N'Hall', N'Lab', N'Auditorium', N'Classroom', N'Outdoor', N'Other')),
    CONSTRAINT CK_Venue_Capacity CHECK (Capacity > 0),
    CONSTRAINT CK_Venue_Status CHECK (Status IN (N'Active', N'Retired'))
);

-- VenueFacility: multivalued attribute VENUE.Facilities  [Step 6]
CREATE TABLE dbo.VenueFacility (
    VenueID   INT           NOT NULL,
    Facility  NVARCHAR(40)  NOT NULL,
    CONSTRAINT PK_VenueFacility PRIMARY KEY (VenueID, Facility),
    CONSTRAINT FK_VenueFacility_VenueID FOREIGN KEY (VenueID) REFERENCES dbo.Venue (VenueID) ON DELETE CASCADE
);

-- Event: EVENT + R6 ORGANIZES, R7 APPROVES_EVENT  [Step 1 + Step 4]
CREATE TABLE dbo.Event (
    EventID               INT IDENTITY(1,1) NOT NULL,
    ClubID                INT             NOT NULL,
    CreatedByStudentID    INT             NULL,
    Title                 NVARCHAR(150)   NOT NULL,
    Description           NVARCHAR(2000)  NULL,
    Category              NVARCHAR(20)    NOT NULL,
    StartDateTime         DATETIME2(0)    NOT NULL,
    EndDateTime           DATETIME2(0)    NOT NULL,
    ExpectedAttendance    INT             NULL,
    Capacity              INT             NOT NULL,
    Status                NVARCHAR(10)    NOT NULL CONSTRAINT DF_Event_Status DEFAULT N'Proposed',
    CreatedAt             DATETIME2(0)    NOT NULL CONSTRAINT DF_Event_CreatedAt DEFAULT SYSDATETIME(),
    ApprovedByAdvisorID   INT             NULL,
    ApprovalDecisionDate  DATETIME2(0)    NULL,
    ApprovalComment       NVARCHAR(500)   NULL,
    CONSTRAINT PK_Event PRIMARY KEY (EventID),
    CONSTRAINT CK_Event_Category CHECK (Category IN (N'Workshop', N'Talk', N'Competition', N'Social', N'Trip', N'Meeting', N'Other')),
    CONSTRAINT CK_Event_ExpectedAttendance CHECK (ExpectedAttendance IS NULL OR ExpectedAttendance >= 0),
    CONSTRAINT CK_Event_Capacity CHECK (Capacity > 0),
    CONSTRAINT CK_Event_Status CHECK (Status IN (N'Proposed', N'Approved', N'Rejected', N'Cancelled', N'Completed')),
    CONSTRAINT CK_Event_Time CHECK (EndDateTime > StartDateTime),
    CONSTRAINT FK_Event_ClubID FOREIGN KEY (ClubID) REFERENCES dbo.Club (ClubID),
    CONSTRAINT FK_Event_CreatedByStudentID FOREIGN KEY (CreatedByStudentID) REFERENCES dbo.Student (UserID),
    CONSTRAINT FK_Event_ApprovedByAdvisorID FOREIGN KEY (ApprovedByAdvisorID) REFERENCES dbo.FacultyAdvisor (UserID)
);

-- VenueBooking: VENUE_BOOKING + R10 HAS_BOOKING, R11 RESERVES, R12 HANDLES_BOOKING
CREATE TABLE dbo.VenueBooking (
    BookingID             INT IDENTITY(1,1) NOT NULL,
    EventID               INT            NOT NULL,
    VenueID               INT            NOT NULL,
    RequestedByStudentID  INT            NULL,
    StartTime             DATETIME2(0)   NOT NULL,
    EndTime               DATETIME2(0)   NOT NULL,
    Status                NVARCHAR(12)   NOT NULL CONSTRAINT DF_VenueBooking_Status DEFAULT N'Requested',
    RequestedAt           DATETIME2(0)   NOT NULL CONSTRAINT DF_VenueBooking_RequestedAt DEFAULT SYSDATETIME(),
    HandledByAdminID      INT            NULL,
    HandledAt             DATETIME2(0)   NULL,
    AdminNote             NVARCHAR(500)  NULL,
    CONSTRAINT PK_VenueBooking PRIMARY KEY (BookingID),
    CONSTRAINT CK_VenueBooking_Status CHECK (Status IN (N'Requested', N'Confirmed', N'Rejected', N'Cancelled', N'Overridden')),
    CONSTRAINT CK_Booking_Time CHECK (EndTime > StartTime),
    CONSTRAINT FK_VenueBooking_EventID FOREIGN KEY (EventID) REFERENCES dbo.Event (EventID),
    CONSTRAINT FK_VenueBooking_VenueID FOREIGN KEY (VenueID) REFERENCES dbo.Venue (VenueID),
    CONSTRAINT FK_VenueBooking_RequestedBy FOREIGN KEY (RequestedByStudentID) REFERENCES dbo.Student (UserID),
    CONSTRAINT FK_VenueBooking_HandledByAdminID FOREIGN KEY (HandledByAdminID) REFERENCES dbo.Admin (UserID)
);

-- Registration: R8 REGISTERS_FOR (M:N)  [Step 5]
CREATE TABLE dbo.Registration (
    StudentID         INT           NOT NULL,
    EventID           INT           NOT NULL,
    RegisteredAt      DATETIME2(0)  NOT NULL CONSTRAINT DF_Registration_RegisteredAt DEFAULT SYSDATETIME(),
    Status            NVARCHAR(10)  NOT NULL CONSTRAINT DF_Registration_Status DEFAULT N'Registered',
    AttendanceStatus  NVARCHAR(10)  NOT NULL CONSTRAINT DF_Registration_Attendance DEFAULT N'Pending',
    CONSTRAINT PK_Registration PRIMARY KEY (StudentID, EventID),
    CONSTRAINT CK_Registration_Status CHECK (Status IN (N'Registered', N'Cancelled')),
    CONSTRAINT CK_Registration_AttendanceStatus CHECK (AttendanceStatus IN (N'Pending', N'Attended', N'Absent')),
    CONSTRAINT FK_Registration_StudentID FOREIGN KEY (StudentID) REFERENCES dbo.Student (UserID),
    CONSTRAINT FK_Registration_EventID FOREIGN KEY (EventID) REFERENCES dbo.Event (EventID)
);

-- Feedback: R9 RATES (M:N)  [Step 5]
CREATE TABLE dbo.Feedback (
    StudentID    INT             NOT NULL,
    EventID      INT             NOT NULL,
    Rating       TINYINT         NOT NULL,
    Comment      NVARCHAR(1000)  NULL,
    SubmittedAt  DATETIME2(0)    NOT NULL CONSTRAINT DF_Feedback_SubmittedAt DEFAULT SYSDATETIME(),
    CONSTRAINT PK_Feedback PRIMARY KEY (StudentID, EventID),
    CONSTRAINT CK_Feedback_Rating CHECK (Rating BETWEEN 1 AND 5),
    CONSTRAINT FK_Feedback_StudentID FOREIGN KEY (StudentID) REFERENCES dbo.Student (UserID),
    CONSTRAINT FK_Feedback_EventID FOREIGN KEY (EventID) REFERENCES dbo.Event (EventID)
);

-- Budget: weak entity BUDGET + R13 HAS_BUDGET (identifying), R14 ALLOCATES  [Step 2 + Step 4]
CREATE TABLE dbo.Budget (
    ClubID              INT             NOT NULL,
    FiscalYear          SMALLINT        NOT NULL,
    AllocatedAmount     DECIMAL(12,2)   NOT NULL,
    AllocatedByAdminID  INT             NOT NULL,
    AllocationDate      DATE            NOT NULL CONSTRAINT DF_Budget_AllocationDate DEFAULT CAST(SYSDATETIME() AS DATE),
    LastAdjustedAt      DATETIME2(0)    NULL,
    Notes               NVARCHAR(500)   NULL,
    CONSTRAINT PK_Budget PRIMARY KEY (ClubID, FiscalYear),
    CONSTRAINT CK_Budget_FiscalYear CHECK (FiscalYear BETWEEN 2000 AND 2100),
    CONSTRAINT CK_Budget_AllocatedAmount CHECK (AllocatedAmount >= 0),
    CONSTRAINT FK_Budget_ClubID FOREIGN KEY (ClubID) REFERENCES dbo.Club (ClubID),
    CONSTRAINT FK_Budget_AllocatedByAdminID FOREIGN KEY (AllocatedByAdminID) REFERENCES dbo.Admin (UserID)
);

-- ExpenseRequest: EXPENSE_REQUEST + R15 INCURS, R16 CHARGED_TO, R17 SUBMITS, R18 REVIEWS_EXPENSE
CREATE TABLE dbo.ExpenseRequest (
    ExpenseID             INT IDENTITY(1,1) NOT NULL,
    EventID               INT             NOT NULL,
    ClubID                INT             NOT NULL,
    FiscalYear            SMALLINT        NOT NULL,
    SubmittedByStudentID  INT             NOT NULL,
    Amount                DECIMAL(12,2)   NOT NULL,
    Category              NVARCHAR(15)    NOT NULL,
    Description           NVARCHAR(500)   NULL,
    SubmittedAt           DATETIME2(0)    NOT NULL CONSTRAINT DF_ExpenseRequest_SubmittedAt DEFAULT SYSDATETIME(),
    Status                NVARCHAR(10)    NOT NULL CONSTRAINT DF_ExpenseRequest_Status DEFAULT N'Pending',
    ReviewedByAdvisorID   INT             NULL,
    DecisionDate          DATETIME2(0)    NULL,
    Justification         NVARCHAR(500)   NULL,
    CONSTRAINT PK_ExpenseRequest PRIMARY KEY (ExpenseID),
    CONSTRAINT CK_ExpenseRequest_Amount CHECK (Amount > 0),
    CONSTRAINT CK_ExpenseRequest_Category CHECK (Category IN (N'Catering', N'Printing', N'Equipment', N'Transport', N'Prizes', N'Marketing', N'Other')),
    CONSTRAINT CK_ExpenseRequest_Status CHECK (Status IN (N'Pending', N'Approved', N'Rejected')),
    CONSTRAINT FK_ExpenseRequest_EventID FOREIGN KEY (EventID) REFERENCES dbo.Event (EventID),
    CONSTRAINT FK_Expense_Budget FOREIGN KEY (ClubID, FiscalYear) REFERENCES dbo.Budget (ClubID, FiscalYear),
    CONSTRAINT FK_ExpenseRequest_SubmittedBy FOREIGN KEY (SubmittedByStudentID) REFERENCES dbo.Student (UserID),
    CONSTRAINT FK_ExpenseRequest_ReviewedBy FOREIGN KEY (ReviewedByAdvisorID) REFERENCES dbo.FacultyAdvisor (UserID)
);

-- Announcement: ANNOUNCEMENT + R19 POSTS, R20 PUBLISHED_FOR, R21 CONCERNS
CREATE TABLE dbo.Announcement (
    AnnouncementID  INT IDENTITY(1,1) NOT NULL,
    AuthorUserID    INT            NOT NULL,
    ClubID          INT            NULL,
    EventID         INT            NULL,
    Title           NVARCHAR(150)  NOT NULL,
    Body            NVARCHAR(MAX)  NOT NULL,
    Audience        NVARCHAR(20)   NOT NULL,
    PublishedAt     DATETIME2(0)   NOT NULL CONSTRAINT DF_Announcement_PublishedAt DEFAULT SYSDATETIME(),
    CONSTRAINT PK_Announcement PRIMARY KEY (AnnouncementID),
    CONSTRAINT CK_Announcement_Audience CHECK (Audience IN (N'Everyone', N'AllStudents', N'AllClubLeaders', N'ClubMembers', N'EventRegistrants')),
    CONSTRAINT CK_Announcement_Target CHECK (
        (Audience = N'ClubMembers'      AND ClubID IS NOT NULL AND EventID IS NULL) OR
        (Audience = N'EventRegistrants' AND EventID IS NOT NULL AND ClubID IS NULL) OR
        (Audience IN (N'Everyone', N'AllStudents', N'AllClubLeaders') AND ClubID IS NULL AND EventID IS NULL)),
    CONSTRAINT FK_Announcement_AuthorUserID FOREIGN KEY (AuthorUserID) REFERENCES dbo.Users (UserID),
    CONSTRAINT FK_Announcement_ClubID FOREIGN KEY (ClubID) REFERENCES dbo.Club (ClubID),
    CONSTRAINT FK_Announcement_EventID FOREIGN KEY (EventID) REFERENCES dbo.Event (EventID)
);

-- AnnouncementRead: R22 READS (M:N)  [Step 5]
CREATE TABLE dbo.AnnouncementRead (
    StudentID       INT           NOT NULL,
    AnnouncementID  INT           NOT NULL,
    ReadAt          DATETIME2(0)  NOT NULL CONSTRAINT DF_AnnouncementRead_ReadAt DEFAULT SYSDATETIME(),
    CONSTRAINT PK_AnnouncementRead PRIMARY KEY (StudentID, AnnouncementID),
    CONSTRAINT FK_AnnouncementRead_StudentID FOREIGN KEY (StudentID) REFERENCES dbo.Student (UserID),
    CONSTRAINT FK_AnnouncementRead_AnnouncementID FOREIGN KEY (AnnouncementID) REFERENCES dbo.Announcement (AnnouncementID) ON DELETE CASCADE
);

-- AdvisorNote: ADVISOR_NOTE + R23 WRITES_NOTE, R24 ABOUT
CREATE TABLE dbo.AdvisorNote (
    NoteID     INT IDENTITY(1,1) NOT NULL,
    AdvisorID  INT             NOT NULL,
    ClubID     INT             NOT NULL,
    NoteType   NVARCHAR(10)    NOT NULL,
    Content    NVARCHAR(1000)  NOT NULL,
    CreatedAt  DATETIME2(0)    NOT NULL CONSTRAINT DF_AdvisorNote_CreatedAt DEFAULT SYSDATETIME(),
    CONSTRAINT PK_AdvisorNote PRIMARY KEY (NoteID),
    CONSTRAINT CK_AdvisorNote_NoteType CHECK (NoteType IN (N'Note', N'Remark', N'Warning')),
    CONSTRAINT FK_AdvisorNote_AdvisorID FOREIGN KEY (AdvisorID) REFERENCES dbo.FacultyAdvisor (UserID),
    CONSTRAINT FK_AdvisorNote_ClubID FOREIGN KEY (ClubID) REFERENCES dbo.Club (ClubID)
);
GO

/* =====================================================================
   2. INDEXES (look-ups and reports)
   ===================================================================== */
CREATE INDEX IX_Membership_ClubID       ON dbo.Membership (ClubID, Status);
CREATE INDEX IX_Event_ClubID_Start      ON dbo.Event (ClubID, StartDateTime);
CREATE INDEX IX_Event_Start             ON dbo.Event (StartDateTime, Status, Category);
CREATE INDEX IX_VenueBooking_Venue_Time ON dbo.VenueBooking (VenueID, StartTime, EndTime, Status);
CREATE INDEX IX_Registration_EventID    ON dbo.Registration (EventID, Status);
CREATE INDEX IX_Expense_Budget          ON dbo.ExpenseRequest (ClubID, FiscalYear, Status);
CREATE INDEX IX_Announcement_Published  ON dbo.Announcement (PublishedAt);
CREATE INDEX IX_AdvisorNote_ClubID      ON dbo.AdvisorNote (ClubID, CreatedAt);
GO

/* =====================================================================
   3. TRIGGERS - business rules that CHECK / FOREIGN KEY cannot express.
   AFTER triggers see the final state of the statement (all rows in
   "inserted"), so every rule is checked set-based. THROW inside a trigger
   aborts and rolls back the statement; the message is shown to the user.
   ===================================================================== */

-- 3.1 Disjoint specialization + first-admin rule + fixed user type
CREATE TRIGGER dbo.trg_Student_Subtype ON dbo.Student AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Users u ON u.UserID = i.UserID WHERE u.UserType <> N'Student')
        THROW 50001, N'Only users of type Student can be stored in Student.', 1;
END;
GO

CREATE TRIGGER dbo.trg_Admin_Subtype ON dbo.Admin AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Users u ON u.UserID = i.UserID WHERE u.UserType <> N'Admin')
        THROW 50002, N'Only users of type Admin can be stored in Admin.', 1;
    IF (SELECT COUNT(*) FROM dbo.Admin WHERE CreatedByAdminID IS NULL) > 1
        THROW 50003, N'Only the first admin can be created without a creating admin.', 1;
END;
GO

CREATE TRIGGER dbo.trg_FacultyAdvisor_Subtype ON dbo.FacultyAdvisor AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Users u ON u.UserID = i.UserID WHERE u.UserType <> N'Advisor')
        THROW 50004, N'Only users of type Advisor can be stored in FacultyAdvisor.', 1;
END;
GO

CREATE TRIGGER dbo.trg_Users_TypeFixed ON dbo.Users AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF UPDATE(UserType) AND EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.UserID = i.UserID WHERE i.UserType <> d.UserType)
        THROW 50005, N'The type of an existing account cannot be changed.', 1;
END;
GO

-- 3.2 Events: only active clubs create events; only the club's current
--     advisor decides; capacity vs registrations and vs a live booking.
CREATE TRIGGER dbo.trg_Event_Insert ON dbo.Event AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Club c ON c.ClubID = i.ClubID WHERE c.Status <> N'Active')
        THROW 50010, N'Only active clubs can create events.', 1;
END;
GO

CREATE TRIGGER dbo.trg_Event_Update ON dbo.Event AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.EventID = i.EventID JOIN dbo.Club c ON c.ClubID = i.ClubID
               WHERE i.ApprovedByAdvisorID IS NOT NULL
                 AND (d.ApprovedByAdvisorID IS NULL OR d.ApprovedByAdvisorID <> i.ApprovedByAdvisorID)
                 AND (c.AdvisorID IS NULL OR c.AdvisorID <> i.ApprovedByAdvisorID))
        THROW 50011, N'Only the current advisor of the club can approve or reject its events.', 1;
    IF EXISTS (SELECT 1 FROM inserted i
               WHERE i.Capacity < (SELECT COUNT(*) FROM dbo.Registration r WHERE r.EventID = i.EventID AND r.Status = N'Registered'))
        THROW 50012, N'Capacity cannot be lower than the number of registered students.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.VenueBooking b ON b.EventID = i.EventID JOIN dbo.Venue v ON v.VenueID = b.VenueID
               WHERE b.Status IN (N'Requested', N'Confirmed') AND v.Capacity < i.Capacity)
        THROW 50013, N'Capacity cannot exceed the capacity of the booked venue.', 1;
END;
GO

-- 3.3 Venue bookings (one trigger for INSERT and UPDATE)
CREATE TRIGGER dbo.trg_VenueBooking_Check ON dbo.VenueBooking AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.VenueBooking b
                 ON b.VenueID = i.VenueID AND b.BookingID <> i.BookingID AND b.Status = N'Confirmed'
               WHERE i.Status = N'Confirmed' AND i.StartTime < b.EndTime AND b.StartTime < i.EndTime)
        THROW 50020, N'Venue time conflict: an overlapping confirmed booking already exists.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Venue v ON v.VenueID = i.VenueID
               WHERE i.Status IN (N'Requested', N'Confirmed') AND v.Status = N'Retired')
        THROW 50021, N'Retired venues cannot be booked.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Venue v ON v.VenueID = i.VenueID JOIN dbo.Event e ON e.EventID = i.EventID
               WHERE i.Status IN (N'Requested', N'Confirmed') AND e.Capacity > v.Capacity)
        THROW 50022, N'The event capacity exceeds the capacity of the requested venue.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Event e ON e.EventID = i.EventID
               WHERE i.Status IN (N'Requested', N'Confirmed') AND (i.StartTime > e.StartDateTime OR i.EndTime < e.EndDateTime))
        THROW 50023, N'The booking time slot must cover the whole event.', 1;
END;
GO

-- 3.4 Registrations: approved events only, never above capacity;
--     attendance cannot be removed once the student gave feedback.
CREATE TRIGGER dbo.trg_Registration_Check ON dbo.Registration AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    -- rows that became 'Registered' in this statement
    IF EXISTS (SELECT 1 FROM inserted i LEFT JOIN deleted d ON d.StudentID = i.StudentID AND d.EventID = i.EventID
                 JOIN dbo.Event e ON e.EventID = i.EventID
               WHERE i.Status = N'Registered' AND (d.Status IS NULL OR d.Status <> N'Registered') AND e.Status <> N'Approved')
        THROW 50030, N'Registration is only possible for approved events.', 1;
    IF EXISTS (SELECT 1 FROM dbo.Event e
               WHERE e.EventID IN (SELECT EventID FROM inserted WHERE Status = N'Registered')
                 AND (SELECT COUNT(*) FROM dbo.Registration r WHERE r.EventID = e.EventID AND r.Status = N'Registered') > e.Capacity)
        THROW 50031, N'The event is full: capacity has been reached.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.StudentID = i.StudentID AND d.EventID = i.EventID
                 JOIN dbo.Feedback f ON f.StudentID = i.StudentID AND f.EventID = i.EventID
               WHERE d.AttendanceStatus = N'Attended' AND i.AttendanceStatus <> N'Attended')
        THROW 50032, N'This student already rated the event; attendance cannot be removed.', 1;
END;
GO

-- 3.5 Feedback only from students recorded as Attended
CREATE TRIGGER dbo.trg_Feedback_Insert ON dbo.Feedback AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i
               WHERE NOT EXISTS (SELECT 1 FROM dbo.Registration r WHERE r.StudentID = i.StudentID
                                 AND r.EventID = i.EventID AND r.AttendanceStatus = N'Attended'))
        THROW 50040, N'Only students who attended the event can submit feedback.', 1;
END;
GO

-- 3.6 Expenses: board member submits, organizing club's budget, club's advisor
--     reviews, approved total never exceeds the allocation (budget ceiling)
CREATE TRIGGER dbo.trg_ExpenseRequest_Check ON dbo.ExpenseRequest AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM deleted)  -- INSERT only
       AND EXISTS (SELECT 1 FROM inserted i
                   WHERE NOT EXISTS (SELECT 1 FROM dbo.Membership m WHERE m.StudentID = i.SubmittedByStudentID
                                     AND m.ClubID = i.ClubID AND m.Status = N'Active' AND m.Role <> N'Member'))
        THROW 50050, N'Only a board member (club leader) of the club can submit expense requests.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Event e ON e.EventID = i.EventID WHERE e.ClubID <> i.ClubID)
        THROW 50051, N'An expense must be charged to the budget of the club that organizes the event.', 1;
    IF EXISTS (SELECT 1 FROM inserted i LEFT JOIN deleted d ON d.ExpenseID = i.ExpenseID JOIN dbo.Club c ON c.ClubID = i.ClubID
               WHERE i.ReviewedByAdvisorID IS NOT NULL
                 AND (d.ExpenseID IS NULL OR d.ReviewedByAdvisorID IS NULL OR d.ReviewedByAdvisorID <> i.ReviewedByAdvisorID)
                 AND (c.AdvisorID IS NULL OR c.AdvisorID <> i.ReviewedByAdvisorID))
        THROW 50052, N'Only the current advisor of the club can review its expenses.', 1;
    IF EXISTS (SELECT 1 FROM dbo.Budget b
               WHERE EXISTS (SELECT 1 FROM inserted i WHERE i.ClubID = b.ClubID AND i.FiscalYear = b.FiscalYear AND i.Status = N'Approved')
                 AND (SELECT COALESCE(SUM(x.Amount), 0) FROM dbo.ExpenseRequest x
                      WHERE x.ClubID = b.ClubID AND x.FiscalYear = b.FiscalYear AND x.Status = N'Approved') > b.AllocatedAmount)
        THROW 50053, N'Budget ceiling exceeded: approved expenses would exceed the allocated amount.', 1;
END;
GO

-- 3.7 A budget cannot be reduced below what has already been approved
CREATE TRIGGER dbo.trg_Budget_NotBelowSpent ON dbo.Budget AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i
               WHERE i.AllocatedAmount < (SELECT COALESCE(SUM(x.Amount), 0) FROM dbo.ExpenseRequest x
                                          WHERE x.ClubID = i.ClubID AND x.FiscalYear = i.FiscalYear AND x.Status = N'Approved'))
        THROW 50060, N'The allocated amount cannot be lower than the already approved expenses.', 1;
END;
GO

-- 3.8 Advisor notes only from the club's current advisor
CREATE TRIGGER dbo.trg_AdvisorNote_Insert ON dbo.AdvisorNote AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Club c ON c.ClubID = i.ClubID
               WHERE c.AdvisorID IS NULL OR c.AdvisorID <> i.AdvisorID)
        THROW 50070, N'Only the current advisor of the club can write notes about it.', 1;
END;
GO

/* =====================================================================
   4. VIEWS - derived attributes of the ER model and report data
   ===================================================================== */

-- STUDENT.ActivityPoints = 10 x attended events + 5 x feedback + 20 x active board roles
CREATE VIEW dbo.vw_StudentActivityPoints AS
SELECT s.UserID AS StudentID,
       CONCAT(u.FirstName, N' ', u.LastName) AS StudentName,
       s.Major,
       COALESCE(a.AttendedEvents, 0) AS AttendedEvents,
       COALESCE(f.FeedbackCount, 0)  AS FeedbackCount,
       COALESCE(m.BoardRoles, 0)     AS BoardRoles,
       10 * COALESCE(a.AttendedEvents, 0) + 5 * COALESCE(f.FeedbackCount, 0)
         + 20 * COALESCE(m.BoardRoles, 0) AS ActivityPoints
FROM dbo.Student s
JOIN dbo.Users u ON u.UserID = s.UserID
LEFT JOIN (SELECT StudentID, COUNT(*) AS AttendedEvents FROM dbo.Registration
           WHERE AttendanceStatus = N'Attended' GROUP BY StudentID) a ON a.StudentID = s.UserID
LEFT JOIN (SELECT StudentID, COUNT(*) AS FeedbackCount FROM dbo.Feedback
           GROUP BY StudentID) f ON f.StudentID = s.UserID
LEFT JOIN (SELECT StudentID, COUNT(*) AS BoardRoles FROM dbo.Membership
           WHERE Status = N'Active' AND Role <> N'Member' GROUP BY StudentID) m ON m.StudentID = s.UserID;
GO

-- EVENT.RegisteredCount, EVENT.AverageRating, attendance rate
CREATE VIEW dbo.vw_EventStatistics AS
SELECT e.EventID, e.Title, e.ClubID, c.Name AS ClubName, e.Category, e.StartDateTime, e.Capacity, e.Status,
       COALESCE(r.RegisteredCount, 0) AS RegisteredCount,
       COALESCE(r.AttendedCount, 0)   AS AttendedCount,
       CASE WHEN COALESCE(r.RegisteredCount, 0) = 0 THEN NULL
            ELSE ROUND(100.0 * r.AttendedCount / r.RegisteredCount, 1) END AS AttendanceRatePct,
       f.AverageRating,
       COALESCE(f.FeedbackCount, 0) AS FeedbackCount
FROM dbo.Event e
JOIN dbo.Club c ON c.ClubID = e.ClubID
LEFT JOIN (SELECT EventID,
                  SUM(CASE WHEN Status = N'Registered' THEN 1 ELSE 0 END) AS RegisteredCount,
                  SUM(CASE WHEN AttendanceStatus = N'Attended' THEN 1 ELSE 0 END) AS AttendedCount
           FROM dbo.Registration GROUP BY EventID) r ON r.EventID = e.EventID
LEFT JOIN (SELECT EventID, ROUND(AVG(CAST(Rating AS DECIMAL(5,2))), 2) AS AverageRating, COUNT(*) AS FeedbackCount
           FROM dbo.Feedback GROUP BY EventID) f ON f.EventID = e.EventID;
GO

-- CLUB.MemberCount + activity summary
CREATE VIEW dbo.vw_ClubSummary AS
SELECT c.ClubID, c.Name, c.Category, c.Status, c.AdvisorID,
       (SELECT COUNT(*) FROM dbo.Membership m WHERE m.ClubID = c.ClubID AND m.Status = N'Active') AS MemberCount,
       (SELECT COUNT(*) FROM dbo.Event e WHERE e.ClubID = c.ClubID AND e.Status IN (N'Approved', N'Completed')) AS EventCount,
       (SELECT MAX(e.StartDateTime) FROM dbo.Event e WHERE e.ClubID = c.ClubID AND e.Status IN (N'Approved', N'Completed')) AS LastEventDate
FROM dbo.Club c;
GO

-- BUDGET.SpentAmount + utilization (allocated vs spent)
CREATE VIEW dbo.vw_BudgetUtilization AS
SELECT b.ClubID, c.Name AS ClubName, b.FiscalYear, b.AllocatedAmount,
       COALESCE(SUM(CASE WHEN x.Status = N'Approved' THEN x.Amount END), 0) AS SpentAmount,
       COALESCE(SUM(CASE WHEN x.Status = N'Pending'  THEN x.Amount END), 0) AS PendingAmount,
       b.AllocatedAmount - COALESCE(SUM(CASE WHEN x.Status = N'Approved' THEN x.Amount END), 0) AS RemainingAmount,
       CASE WHEN b.AllocatedAmount = 0 THEN 0
            ELSE ROUND(100.0 * COALESCE(SUM(CASE WHEN x.Status = N'Approved' THEN x.Amount END), 0)
                       / b.AllocatedAmount, 1) END AS UtilizationPct
FROM dbo.Budget b
JOIN dbo.Club c ON c.ClubID = b.ClubID
LEFT JOIN dbo.ExpenseRequest x ON x.ClubID = b.ClubID AND x.FiscalYear = b.FiscalYear
GROUP BY b.ClubID, c.Name, b.FiscalYear, b.AllocatedAmount;
GO

-- Venue usage (confirmed bookings and booked hours per venue)
CREATE VIEW dbo.vw_VenueUsage AS
SELECT v.VenueID, v.Name AS VenueName, v.VenueType, v.Building, v.Capacity, v.Status,
       COUNT(b.BookingID) AS ConfirmedBookings,
       COALESCE(ROUND(SUM(DATEDIFF(MINUTE, b.StartTime, b.EndTime)) / 60.0, 1), 0) AS BookedHours
FROM dbo.Venue v
LEFT JOIN dbo.VenueBooking b ON b.VenueID = v.VenueID AND b.Status = N'Confirmed'
GROUP BY v.VenueID, v.Name, v.VenueType, v.Building, v.Capacity, v.Status;
GO

/* =====================================================================
   5. BOOTSTRAP - the ONLY account created manually (the first admin).
   Every other account, including other admins, is created through the
   application. Username: admin   Temporary password: Admin@2026
   MustChangePassword = 1 forces a new password at the first login.
   ===================================================================== */
BEGIN TRANSACTION;
SET IDENTITY_INSERT dbo.Users ON;
INSERT INTO dbo.Users (UserID, Username, PasswordHash, FirstName, LastName, Email, UserType, MustChangePassword)
VALUES (1, N'admin', N'$2b$10$7ystkSNxtz6FSN.TlDjWsO4sPd072j7.LG16shapD4OGA4HhMCjFS', N'System', N'Administrator', N'admin@example.edu', N'Admin', 1);
SET IDENTITY_INSERT dbo.Users OFF;
INSERT INTO dbo.Admin (UserID, Position, Office, CreatedByAdminID)
VALUES (1, N'Student Affairs Director', N'Student Affairs, Room 101', NULL);
COMMIT TRANSACTION;
GO
