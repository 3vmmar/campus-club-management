/* =====================================================================
   Campus Club & Event Management System
   CSAI 202 - Introduction to Database Systems - Fall 2026
   Database creation script - MySQL 8.x dialect (used by the web app)

   Same design as the SQL Server script in ../sqlserver/01_create_database.sql.
   Refinements made during implementation (documented in the final report):
     * Users.MustChangePassword    - forces the bootstrap admin to change the
                                     temporary password at first login
     * Event.CreatedByStudentID    - which club leader proposed the event
     * VenueBooking.RequestedByStudentID - which club leader asked for the room
     * extra business-rule triggers (advisor of the club, leader of the club,
       first-admin rule, booking covers the event, capacity updates)
   Run with:  mysql -u <user> -p < 01_create_database.sql
   ===================================================================== */

DROP DATABASE IF EXISTS CampusClubDB;
CREATE DATABASE CampusClubDB CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE CampusClubDB;

/* =====================================================================
   1. TABLES
   ===================================================================== */

-- Users: USER superclass  [Step 1 + Step 8A]
CREATE TABLE Users (
    UserID              INT           NOT NULL AUTO_INCREMENT,
    Username            VARCHAR(50)   NOT NULL,
    PasswordHash        VARCHAR(255)  NOT NULL,
    FirstName           VARCHAR(50)   NOT NULL,
    LastName            VARCHAR(50)   NOT NULL,
    Email               VARCHAR(100)  NOT NULL,
    Phone               VARCHAR(20)   NULL,
    UserType            VARCHAR(10)   NOT NULL,
    AccountStatus       VARCHAR(10)   NOT NULL DEFAULT 'Active',
    MustChangePassword  TINYINT(1)    NOT NULL DEFAULT 0,
    CreatedAt           DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    LastLoginAt         DATETIME      NULL,
    CONSTRAINT PK_Users PRIMARY KEY (UserID),
    CONSTRAINT UQ_Users_Username UNIQUE (Username),
    CONSTRAINT UQ_Users_Email UNIQUE (Email),
    CONSTRAINT CK_Users_UserType CHECK (UserType IN ('Student','Admin','Advisor')),
    CONSTRAINT CK_Users_AccountStatus CHECK (AccountStatus IN ('Active','Inactive'))
) ENGINE=InnoDB;

-- Student: STUDENT subclass  [Step 8A]
CREATE TABLE Student (
    UserID          INT          NOT NULL,
    StudentNumber   CHAR(9)      NOT NULL,
    Major           VARCHAR(60)  NOT NULL,
    AcademicYear    TINYINT      NOT NULL,
    EnrollmentDate  DATE         NOT NULL,
    CONSTRAINT PK_Student PRIMARY KEY (UserID),
    CONSTRAINT UQ_Student_StudentNumber UNIQUE (StudentNumber),
    CONSTRAINT CK_Student_AcademicYear CHECK (AcademicYear BETWEEN 1 AND 6),
    CONSTRAINT FK_Student_UserID FOREIGN KEY (UserID) REFERENCES Users (UserID)
) ENGINE=InnoDB;

-- Admin: ADMIN subclass + R1 CREATES_ADMIN (recursive)  [Step 8A + Step 4]
CREATE TABLE Admin (
    UserID            INT          NOT NULL,
    Position          VARCHAR(60)  NOT NULL,
    Office            VARCHAR(60)  NULL,
    CreatedByAdminID  INT          NULL,
    CONSTRAINT PK_Admin PRIMARY KEY (UserID),
    CONSTRAINT CK_Admin_NotSelfCreated CHECK (CreatedByAdminID IS NULL OR CreatedByAdminID <> UserID),
    CONSTRAINT FK_Admin_UserID FOREIGN KEY (UserID) REFERENCES Users (UserID),
    CONSTRAINT FK_Admin_CreatedByAdminID FOREIGN KEY (CreatedByAdminID) REFERENCES Admin (UserID)
) ENGINE=InnoDB;

-- FacultyAdvisor: FACULTY_ADVISOR subclass  [Step 8A]
CREATE TABLE FacultyAdvisor (
    UserID          INT          NOT NULL,
    StaffNumber     VARCHAR(15)  NOT NULL,
    Title           VARCHAR(30)  NOT NULL,
    Department      VARCHAR(60)  NOT NULL,
    OfficeLocation  VARCHAR(60)  NULL,
    CONSTRAINT PK_FacultyAdvisor PRIMARY KEY (UserID),
    CONSTRAINT UQ_FacultyAdvisor_StaffNumber UNIQUE (StaffNumber),
    CONSTRAINT FK_FacultyAdvisor_UserID FOREIGN KEY (UserID) REFERENCES Users (UserID)
) ENGINE=InnoDB;

-- Club: CLUB + R2 FOUNDS, R3 APPROVES_CLUB, R4 ADVISES  [Step 1 + Step 4]
CREATE TABLE Club (
    ClubID                INT            NOT NULL AUTO_INCREMENT,
    Name                  VARCHAR(100)   NOT NULL,
    Category              VARCHAR(30)    NOT NULL,
    Description           VARCHAR(1000)  NULL,
    MeetingSchedule       VARCHAR(100)   NULL,
    ContactEmail          VARCHAR(100)   NULL,
    Status                VARCHAR(10)    NOT NULL DEFAULT 'Pending',
    RequestDate           DATE           NOT NULL DEFAULT (CURRENT_DATE),
    FounderStudentID      INT            NOT NULL,
    ApprovedByAdminID     INT            NULL,
    ApprovalDecisionDate  DATE           NULL,
    AdvisorID             INT            NULL,
    AdvisorAssignedDate   DATE           NULL,
    CONSTRAINT PK_Club PRIMARY KEY (ClubID),
    CONSTRAINT UQ_Club_Name UNIQUE (Name),
    CONSTRAINT CK_Club_Category CHECK (Category IN ('Academic','Technical','Cultural','Sports','Arts','Social','Volunteering','Other')),
    CONSTRAINT CK_Club_Status CHECK (Status IN ('Pending','Active','Rejected','Suspended','Closed')),
    CONSTRAINT FK_Club_FounderStudentID FOREIGN KEY (FounderStudentID) REFERENCES Student (UserID),
    CONSTRAINT FK_Club_ApprovedByAdminID FOREIGN KEY (ApprovedByAdminID) REFERENCES Admin (UserID),
    CONSTRAINT FK_Club_AdvisorID FOREIGN KEY (AdvisorID) REFERENCES FacultyAdvisor (UserID)
) ENGINE=InnoDB;

-- Membership: R5 MEMBER_OF (M:N)  [Step 5]
CREATE TABLE Membership (
    StudentID        INT          NOT NULL,
    ClubID           INT          NOT NULL,
    Role             VARCHAR(15)  NOT NULL DEFAULT 'Member',
    Status           VARCHAR(10)  NOT NULL DEFAULT 'Pending',
    ApplicationDate  DATE         NOT NULL DEFAULT (CURRENT_DATE),
    JoinDate         DATE         NULL,
    -- helper column: equals ClubID only for the ACTIVE President, NULL otherwise.
    -- A UNIQUE index on it gives "at most one active President per club"
    -- (MySQL has no filtered indexes; SQL Server uses UX_Membership_OnePresident).
    PresidentOfClubID INT GENERATED ALWAYS AS
        (CASE WHEN Role = 'President' AND Status = 'Active' THEN ClubID END) STORED,
    CONSTRAINT PK_Membership PRIMARY KEY (StudentID, ClubID),
    CONSTRAINT UX_Membership_OnePresident UNIQUE (PresidentOfClubID),
    CONSTRAINT CK_Membership_Role CHECK (Role IN ('Member','President','VicePresident','Treasurer','Secretary')),
    CONSTRAINT CK_Membership_Status CHECK (Status IN ('Pending','Active','Rejected','Withdrawn','Removed')),
    CONSTRAINT CK_Membership_JoinDate CHECK (JoinDate IS NULL OR JoinDate >= ApplicationDate),
    CONSTRAINT FK_Membership_StudentID FOREIGN KEY (StudentID) REFERENCES Student (UserID),
    CONSTRAINT FK_Membership_ClubID FOREIGN KEY (ClubID) REFERENCES Club (ClubID)
) ENGINE=InnoDB;

-- Venue: VENUE  [Step 1]
CREATE TABLE Venue (
    VenueID     INT          NOT NULL AUTO_INCREMENT,
    Name        VARCHAR(80)  NOT NULL,
    VenueType   VARCHAR(15)  NOT NULL,
    Building    VARCHAR(50)  NOT NULL,
    RoomNumber  VARCHAR(15)  NULL,
    Capacity    INT          NOT NULL,
    Status      VARCHAR(10)  NOT NULL DEFAULT 'Active',
    CONSTRAINT PK_Venue PRIMARY KEY (VenueID),
    CONSTRAINT UQ_Venue_Name UNIQUE (Name),
    CONSTRAINT CK_Venue_VenueType CHECK (VenueType IN ('Hall','Lab','Auditorium','Classroom','Outdoor','Other')),
    CONSTRAINT CK_Venue_Capacity CHECK (Capacity > 0),
    CONSTRAINT CK_Venue_Status CHECK (Status IN ('Active','Retired'))
) ENGINE=InnoDB;

-- VenueFacility: multivalued attribute VENUE.Facilities  [Step 6]
CREATE TABLE VenueFacility (
    VenueID   INT          NOT NULL,
    Facility  VARCHAR(40)  NOT NULL,
    CONSTRAINT PK_VenueFacility PRIMARY KEY (VenueID, Facility),
    CONSTRAINT FK_VenueFacility_VenueID FOREIGN KEY (VenueID) REFERENCES Venue (VenueID) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Event: EVENT + R6 ORGANIZES, R7 APPROVES_EVENT  [Step 1 + Step 4]
CREATE TABLE Event (
    EventID               INT            NOT NULL AUTO_INCREMENT,
    ClubID                INT            NOT NULL,
    CreatedByStudentID    INT            NULL,
    Title                 VARCHAR(150)   NOT NULL,
    Description           VARCHAR(2000)  NULL,
    Category              VARCHAR(20)    NOT NULL,
    StartDateTime         DATETIME       NOT NULL,
    EndDateTime           DATETIME       NOT NULL,
    ExpectedAttendance    INT            NULL,
    Capacity              INT            NOT NULL,
    Status                VARCHAR(10)    NOT NULL DEFAULT 'Proposed',
    CreatedAt             DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ApprovedByAdvisorID   INT            NULL,
    ApprovalDecisionDate  DATETIME       NULL,
    ApprovalComment       VARCHAR(500)   NULL,
    CONSTRAINT PK_Event PRIMARY KEY (EventID),
    CONSTRAINT CK_Event_Category CHECK (Category IN ('Workshop','Talk','Competition','Social','Trip','Meeting','Other')),
    CONSTRAINT CK_Event_ExpectedAttendance CHECK (ExpectedAttendance IS NULL OR ExpectedAttendance >= 0),
    CONSTRAINT CK_Event_Capacity CHECK (Capacity > 0),
    CONSTRAINT CK_Event_Status CHECK (Status IN ('Proposed','Approved','Rejected','Cancelled','Completed')),
    CONSTRAINT CK_Event_Time CHECK (EndDateTime > StartDateTime),
    CONSTRAINT FK_Event_ClubID FOREIGN KEY (ClubID) REFERENCES Club (ClubID),
    CONSTRAINT FK_Event_CreatedByStudentID FOREIGN KEY (CreatedByStudentID) REFERENCES Student (UserID),
    CONSTRAINT FK_Event_ApprovedByAdvisorID FOREIGN KEY (ApprovedByAdvisorID) REFERENCES FacultyAdvisor (UserID)
) ENGINE=InnoDB;

-- VenueBooking: VENUE_BOOKING + R10 HAS_BOOKING, R11 RESERVES, R12 HANDLES_BOOKING
CREATE TABLE VenueBooking (
    BookingID             INT           NOT NULL AUTO_INCREMENT,
    EventID               INT           NOT NULL,
    VenueID               INT           NOT NULL,
    RequestedByStudentID  INT           NULL,
    StartTime             DATETIME      NOT NULL,
    EndTime               DATETIME      NOT NULL,
    Status                VARCHAR(12)   NOT NULL DEFAULT 'Requested',
    RequestedAt           DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    HandledByAdminID      INT           NULL,
    HandledAt             DATETIME      NULL,
    AdminNote             VARCHAR(500)  NULL,
    CONSTRAINT PK_VenueBooking PRIMARY KEY (BookingID),
    CONSTRAINT CK_VenueBooking_Status CHECK (Status IN ('Requested','Confirmed','Rejected','Cancelled','Overridden')),
    CONSTRAINT CK_Booking_Time CHECK (EndTime > StartTime),
    CONSTRAINT FK_VenueBooking_EventID FOREIGN KEY (EventID) REFERENCES Event (EventID),
    CONSTRAINT FK_VenueBooking_VenueID FOREIGN KEY (VenueID) REFERENCES Venue (VenueID),
    CONSTRAINT FK_VenueBooking_RequestedBy FOREIGN KEY (RequestedByStudentID) REFERENCES Student (UserID),
    CONSTRAINT FK_VenueBooking_HandledByAdminID FOREIGN KEY (HandledByAdminID) REFERENCES Admin (UserID)
) ENGINE=InnoDB;

-- Registration: R8 REGISTERS_FOR (M:N)  [Step 5]
CREATE TABLE Registration (
    StudentID         INT          NOT NULL,
    EventID           INT          NOT NULL,
    RegisteredAt      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Status            VARCHAR(10)  NOT NULL DEFAULT 'Registered',
    AttendanceStatus  VARCHAR(10)  NOT NULL DEFAULT 'Pending',
    CONSTRAINT PK_Registration PRIMARY KEY (StudentID, EventID),
    CONSTRAINT CK_Registration_Status CHECK (Status IN ('Registered','Cancelled')),
    CONSTRAINT CK_Registration_AttendanceStatus CHECK (AttendanceStatus IN ('Pending','Attended','Absent')),
    CONSTRAINT FK_Registration_StudentID FOREIGN KEY (StudentID) REFERENCES Student (UserID),
    CONSTRAINT FK_Registration_EventID FOREIGN KEY (EventID) REFERENCES Event (EventID)
) ENGINE=InnoDB;

-- Feedback: R9 RATES (M:N)  [Step 5]
CREATE TABLE Feedback (
    StudentID    INT            NOT NULL,
    EventID      INT            NOT NULL,
    Rating       TINYINT        NOT NULL,
    Comment      VARCHAR(1000)  NULL,
    SubmittedAt  DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_Feedback PRIMARY KEY (StudentID, EventID),
    CONSTRAINT CK_Feedback_Rating CHECK (Rating BETWEEN 1 AND 5),
    CONSTRAINT FK_Feedback_StudentID FOREIGN KEY (StudentID) REFERENCES Student (UserID),
    CONSTRAINT FK_Feedback_EventID FOREIGN KEY (EventID) REFERENCES Event (EventID)
) ENGINE=InnoDB;

-- Budget: weak entity BUDGET + R13 HAS_BUDGET (identifying), R14 ALLOCATES  [Step 2 + Step 4]
CREATE TABLE Budget (
    ClubID              INT            NOT NULL,
    FiscalYear          SMALLINT       NOT NULL,
    AllocatedAmount     DECIMAL(12,2)  NOT NULL,
    AllocatedByAdminID  INT            NOT NULL,
    AllocationDate      DATE           NOT NULL DEFAULT (CURRENT_DATE),
    LastAdjustedAt      DATETIME       NULL,
    Notes               VARCHAR(500)   NULL,
    CONSTRAINT PK_Budget PRIMARY KEY (ClubID, FiscalYear),
    CONSTRAINT CK_Budget_FiscalYear CHECK (FiscalYear BETWEEN 2000 AND 2100),
    CONSTRAINT CK_Budget_AllocatedAmount CHECK (AllocatedAmount >= 0),
    CONSTRAINT FK_Budget_ClubID FOREIGN KEY (ClubID) REFERENCES Club (ClubID),
    CONSTRAINT FK_Budget_AllocatedByAdminID FOREIGN KEY (AllocatedByAdminID) REFERENCES Admin (UserID)
) ENGINE=InnoDB;

-- ExpenseRequest: EXPENSE_REQUEST + R15 INCURS, R16 CHARGED_TO, R17 SUBMITS, R18 REVIEWS_EXPENSE
CREATE TABLE ExpenseRequest (
    ExpenseID             INT            NOT NULL AUTO_INCREMENT,
    EventID               INT            NOT NULL,
    ClubID                INT            NOT NULL,
    FiscalYear            SMALLINT       NOT NULL,
    SubmittedByStudentID  INT            NOT NULL,
    Amount                DECIMAL(12,2)  NOT NULL,
    Category              VARCHAR(15)    NOT NULL,
    Description           VARCHAR(500)   NULL,
    SubmittedAt           DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Status                VARCHAR(10)    NOT NULL DEFAULT 'Pending',
    ReviewedByAdvisorID   INT            NULL,
    DecisionDate          DATETIME       NULL,
    Justification         VARCHAR(500)   NULL,
    CONSTRAINT PK_ExpenseRequest PRIMARY KEY (ExpenseID),
    CONSTRAINT CK_ExpenseRequest_Amount CHECK (Amount > 0),
    CONSTRAINT CK_ExpenseRequest_Category CHECK (Category IN ('Catering','Printing','Equipment','Transport','Prizes','Marketing','Other')),
    CONSTRAINT CK_ExpenseRequest_Status CHECK (Status IN ('Pending','Approved','Rejected')),
    CONSTRAINT FK_ExpenseRequest_EventID FOREIGN KEY (EventID) REFERENCES Event (EventID),
    CONSTRAINT FK_Expense_Budget FOREIGN KEY (ClubID, FiscalYear) REFERENCES Budget (ClubID, FiscalYear),
    CONSTRAINT FK_ExpenseRequest_SubmittedBy FOREIGN KEY (SubmittedByStudentID) REFERENCES Student (UserID),
    CONSTRAINT FK_ExpenseRequest_ReviewedBy FOREIGN KEY (ReviewedByAdvisorID) REFERENCES FacultyAdvisor (UserID)
) ENGINE=InnoDB;

-- Announcement: ANNOUNCEMENT + R19 POSTS, R20 PUBLISHED_FOR, R21 CONCERNS
CREATE TABLE Announcement (
    AnnouncementID  INT           NOT NULL AUTO_INCREMENT,
    AuthorUserID    INT           NOT NULL,
    ClubID          INT           NULL,
    EventID         INT           NULL,
    Title           VARCHAR(150)  NOT NULL,
    Body            TEXT          NOT NULL,
    Audience        VARCHAR(20)   NOT NULL,
    PublishedAt     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_Announcement PRIMARY KEY (AnnouncementID),
    CONSTRAINT CK_Announcement_Audience CHECK (Audience IN ('Everyone','AllStudents','AllClubLeaders','ClubMembers','EventRegistrants')),
    CONSTRAINT CK_Announcement_Target CHECK (
        (Audience = 'ClubMembers'      AND ClubID IS NOT NULL AND EventID IS NULL) OR
        (Audience = 'EventRegistrants' AND EventID IS NOT NULL AND ClubID IS NULL) OR
        (Audience IN ('Everyone','AllStudents','AllClubLeaders') AND ClubID IS NULL AND EventID IS NULL)),
    CONSTRAINT FK_Announcement_AuthorUserID FOREIGN KEY (AuthorUserID) REFERENCES Users (UserID),
    CONSTRAINT FK_Announcement_ClubID FOREIGN KEY (ClubID) REFERENCES Club (ClubID),
    CONSTRAINT FK_Announcement_EventID FOREIGN KEY (EventID) REFERENCES Event (EventID)
) ENGINE=InnoDB;

-- AnnouncementRead: R22 READS (M:N)  [Step 5]
CREATE TABLE AnnouncementRead (
    StudentID       INT       NOT NULL,
    AnnouncementID  INT       NOT NULL,
    ReadAt          DATETIME  NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_AnnouncementRead PRIMARY KEY (StudentID, AnnouncementID),
    CONSTRAINT FK_AnnouncementRead_StudentID FOREIGN KEY (StudentID) REFERENCES Student (UserID),
    CONSTRAINT FK_AnnouncementRead_AnnouncementID FOREIGN KEY (AnnouncementID) REFERENCES Announcement (AnnouncementID) ON DELETE CASCADE
) ENGINE=InnoDB;

-- AdvisorNote: ADVISOR_NOTE + R23 WRITES_NOTE, R24 ABOUT
CREATE TABLE AdvisorNote (
    NoteID     INT            NOT NULL AUTO_INCREMENT,
    AdvisorID  INT            NOT NULL,
    ClubID     INT            NOT NULL,
    NoteType   VARCHAR(10)    NOT NULL,
    Content    VARCHAR(1000)  NOT NULL,
    CreatedAt  DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_AdvisorNote PRIMARY KEY (NoteID),
    CONSTRAINT CK_AdvisorNote_NoteType CHECK (NoteType IN ('Note','Remark','Warning')),
    CONSTRAINT FK_AdvisorNote_AdvisorID FOREIGN KEY (AdvisorID) REFERENCES FacultyAdvisor (UserID),
    CONSTRAINT FK_AdvisorNote_ClubID FOREIGN KEY (ClubID) REFERENCES Club (ClubID)
) ENGINE=InnoDB;

/* =====================================================================
   2. INDEXES (look-ups and reports)
   ===================================================================== */
CREATE INDEX IX_Membership_ClubID       ON Membership (ClubID, Status);
CREATE INDEX IX_Event_ClubID_Start      ON Event (ClubID, StartDateTime);
CREATE INDEX IX_Event_Start             ON Event (StartDateTime, Status, Category);
CREATE INDEX IX_VenueBooking_Venue_Time ON VenueBooking (VenueID, StartTime, EndTime, Status);
CREATE INDEX IX_Registration_EventID    ON Registration (EventID, Status);
CREATE INDEX IX_Expense_Budget          ON ExpenseRequest (ClubID, FiscalYear, Status);
CREATE INDEX IX_Announcement_Published  ON Announcement (PublishedAt);
CREATE INDEX IX_AdvisorNote_ClubID      ON AdvisorNote (ClubID, CreatedAt);

-- =====================================================================
--  3. TRIGGERS - business rules that CHECK / FOREIGN KEY cannot express.
--  Every violation raises SQLSTATE 45000 and the web application shows the
--  message text to the user.
-- =====================================================================
DELIMITER $$

-- 3.1 Disjoint specialization: a subclass row must match Users.UserType,
--     and the type of an existing account cannot change.
CREATE TRIGGER trg_Student_Subtype BEFORE INSERT ON Student FOR EACH ROW
BEGIN
    IF (SELECT UserType FROM Users WHERE UserID = NEW.UserID) <> 'Student' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only users of type Student can be stored in Student.';
    END IF;
END$$

CREATE TRIGGER trg_Admin_Subtype BEFORE INSERT ON Admin FOR EACH ROW
BEGIN
    IF (SELECT UserType FROM Users WHERE UserID = NEW.UserID) <> 'Admin' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only users of type Admin can be stored in Admin.';
    END IF;
    -- only the very first admin may have no creator
    IF NEW.CreatedByAdminID IS NULL AND EXISTS (SELECT 1 FROM Admin) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only the first admin can be created without a creating admin.';
    END IF;
END$$

CREATE TRIGGER trg_FacultyAdvisor_Subtype BEFORE INSERT ON FacultyAdvisor FOR EACH ROW
BEGIN
    IF (SELECT UserType FROM Users WHERE UserID = NEW.UserID) <> 'Advisor' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only users of type Advisor can be stored in FacultyAdvisor.';
    END IF;
END$$

CREATE TRIGGER trg_Users_TypeFixed BEFORE UPDATE ON Users FOR EACH ROW
BEGIN
    IF NEW.UserType <> OLD.UserType THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The type of an existing account cannot be changed.';
    END IF;
END$$

-- 3.2 Events: only active clubs can propose events; only the club's current
--     advisor can decide on them; capacity cannot drop below the active
--     registrations or exceed the venue of a live booking.
CREATE TRIGGER trg_Event_Insert BEFORE INSERT ON Event FOR EACH ROW
BEGIN
    IF (SELECT Status FROM Club WHERE ClubID = NEW.ClubID) <> 'Active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only active clubs can create events.';
    END IF;
END$$

CREATE TRIGGER trg_Event_Update BEFORE UPDATE ON Event FOR EACH ROW
BEGIN
    IF NEW.ApprovedByAdvisorID IS NOT NULL
       AND NOT (NEW.ApprovedByAdvisorID <=> OLD.ApprovedByAdvisorID)
       AND NOT (NEW.ApprovedByAdvisorID <=> (SELECT AdvisorID FROM Club WHERE ClubID = NEW.ClubID)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only the current advisor of the club can approve or reject its events.';
    END IF;
    IF NEW.Capacity < (SELECT COUNT(*) FROM Registration r
                       WHERE r.EventID = NEW.EventID AND r.Status = 'Registered') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Capacity cannot be lower than the number of registered students.';
    END IF;
    IF EXISTS (SELECT 1 FROM VenueBooking b JOIN Venue v ON v.VenueID = b.VenueID
               WHERE b.EventID = NEW.EventID AND b.Status IN ('Requested','Confirmed')
                 AND v.Capacity < NEW.Capacity) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Capacity cannot exceed the capacity of the booked venue.';
    END IF;
END$$

-- 3.3 Venue bookings (stored procedure shared by the INSERT and UPDATE triggers)
CREATE PROCEDURE sp_CheckBooking(IN pBookingID INT, IN pEventID INT, IN pVenueID INT,
                                 IN pStart DATETIME, IN pEnd DATETIME, IN pStatus VARCHAR(12))
BEGIN
    IF pStatus = 'Confirmed' AND EXISTS (
          SELECT 1 FROM VenueBooking b
          WHERE b.VenueID = pVenueID AND b.Status = 'Confirmed'
            AND (pBookingID IS NULL OR b.BookingID <> pBookingID)
            AND pStart < b.EndTime AND b.StartTime < pEnd) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Venue time conflict: an overlapping confirmed booking already exists.';
    END IF;
    IF pStatus IN ('Requested','Confirmed') THEN
        IF (SELECT Status FROM Venue WHERE VenueID = pVenueID) = 'Retired' THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Retired venues cannot be booked.';
        END IF;
        IF (SELECT Capacity FROM Event WHERE EventID = pEventID) >
           (SELECT Capacity FROM Venue WHERE VenueID = pVenueID) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The event capacity exceeds the capacity of the requested venue.';
        END IF;
        IF EXISTS (SELECT 1 FROM Event e WHERE e.EventID = pEventID
                   AND (pStart > e.StartDateTime OR pEnd < e.EndDateTime)) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The booking time slot must cover the whole event.';
        END IF;
    END IF;
END$$

CREATE TRIGGER trg_VenueBooking_Insert BEFORE INSERT ON VenueBooking FOR EACH ROW
BEGIN
    CALL sp_CheckBooking(NULL, NEW.EventID, NEW.VenueID, NEW.StartTime, NEW.EndTime, NEW.Status);
END$$

CREATE TRIGGER trg_VenueBooking_Update BEFORE UPDATE ON VenueBooking FOR EACH ROW
BEGIN
    CALL sp_CheckBooking(NEW.BookingID, NEW.EventID, NEW.VenueID, NEW.StartTime, NEW.EndTime, NEW.Status);
END$$

-- 3.4 Registrations: only approved events, never above capacity; attendance
--     cannot be taken back from a student who already gave feedback.
CREATE TRIGGER trg_Registration_Insert BEFORE INSERT ON Registration FOR EACH ROW
BEGIN
    IF NEW.Status = 'Registered' THEN
        IF (SELECT Status FROM Event WHERE EventID = NEW.EventID) <> 'Approved' THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Registration is only possible for approved events.';
        END IF;
        IF (SELECT COUNT(*) FROM Registration r WHERE r.EventID = NEW.EventID AND r.Status = 'Registered')
           >= (SELECT Capacity FROM Event WHERE EventID = NEW.EventID) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The event is full: capacity has been reached.';
        END IF;
    END IF;
END$$

CREATE TRIGGER trg_Registration_Update BEFORE UPDATE ON Registration FOR EACH ROW
BEGIN
    IF NEW.Status = 'Registered' AND OLD.Status <> 'Registered' THEN
        IF (SELECT Status FROM Event WHERE EventID = NEW.EventID) <> 'Approved' THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Registration is only possible for approved events.';
        END IF;
        IF (SELECT COUNT(*) FROM Registration r WHERE r.EventID = NEW.EventID AND r.Status = 'Registered')
           >= (SELECT Capacity FROM Event WHERE EventID = NEW.EventID) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The event is full: capacity has been reached.';
        END IF;
    END IF;
    IF OLD.AttendanceStatus = 'Attended' AND NEW.AttendanceStatus <> 'Attended'
       AND EXISTS (SELECT 1 FROM Feedback f WHERE f.StudentID = NEW.StudentID AND f.EventID = NEW.EventID) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This student already rated the event; attendance cannot be removed.';
    END IF;
END$$

-- 3.5 Feedback only from students recorded as Attended.
CREATE TRIGGER trg_Feedback_Insert BEFORE INSERT ON Feedback FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Registration r WHERE r.StudentID = NEW.StudentID
                   AND r.EventID = NEW.EventID AND r.AttendanceStatus = 'Attended') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only students who attended the event can submit feedback.';
    END IF;
END$$

-- 3.6 Expenses: charged to the organizing club's budget, submitted by a board
--     member of that club, reviewed by the club's advisor, and the approved
--     total never exceeds the allocation (budget ceiling).
CREATE PROCEDURE sp_CheckExpense(IN pExpenseID INT, IN pEventID INT, IN pClubID INT, IN pYear SMALLINT,
                                 IN pAmount DECIMAL(12,2), IN pStatus VARCHAR(10), IN pReviewer INT,
                                 IN pReviewerChanged TINYINT)
BEGIN
    IF (SELECT ClubID FROM Event WHERE EventID = pEventID) <> pClubID THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'An expense must be charged to the budget of the club that organizes the event.';
    END IF;
    IF pReviewer IS NOT NULL AND pReviewerChanged = 1
       AND NOT (pReviewer <=> (SELECT AdvisorID FROM Club WHERE ClubID = pClubID)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only the current advisor of the club can review its expenses.';
    END IF;
    IF pStatus = 'Approved' AND
       (SELECT COALESCE(SUM(x.Amount), 0) FROM ExpenseRequest x
        WHERE x.ClubID = pClubID AND x.FiscalYear = pYear AND x.Status = 'Approved'
          AND (pExpenseID IS NULL OR x.ExpenseID <> pExpenseID)) + pAmount
       > (SELECT AllocatedAmount FROM Budget WHERE ClubID = pClubID AND FiscalYear = pYear) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Budget ceiling exceeded: approved expenses would exceed the allocated amount.';
    END IF;
END$$

CREATE TRIGGER trg_ExpenseRequest_Insert BEFORE INSERT ON ExpenseRequest FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Membership m WHERE m.StudentID = NEW.SubmittedByStudentID
                   AND m.ClubID = NEW.ClubID AND m.Status = 'Active' AND m.Role <> 'Member') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only a board member (club leader) of the club can submit expense requests.';
    END IF;
    CALL sp_CheckExpense(NULL, NEW.EventID, NEW.ClubID, NEW.FiscalYear, NEW.Amount, NEW.Status,
                         NEW.ReviewedByAdvisorID, 1);
END$$

CREATE TRIGGER trg_ExpenseRequest_Update BEFORE UPDATE ON ExpenseRequest FOR EACH ROW
BEGIN
    CALL sp_CheckExpense(NEW.ExpenseID, NEW.EventID, NEW.ClubID, NEW.FiscalYear, NEW.Amount, NEW.Status,
                         NEW.ReviewedByAdvisorID,
                         IF(NEW.ReviewedByAdvisorID <=> OLD.ReviewedByAdvisorID, 0, 1));
END$$

-- 3.7 A budget cannot be reduced below what has already been approved.
CREATE TRIGGER trg_Budget_NotBelowSpent BEFORE UPDATE ON Budget FOR EACH ROW
BEGIN
    IF NEW.AllocatedAmount < (SELECT COALESCE(SUM(x.Amount), 0) FROM ExpenseRequest x
                              WHERE x.ClubID = NEW.ClubID AND x.FiscalYear = NEW.FiscalYear
                                AND x.Status = 'Approved') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The allocated amount cannot be lower than the already approved expenses.';
    END IF;
END$$

-- 3.8 Advisor notes only from the club's current advisor.
CREATE TRIGGER trg_AdvisorNote_Insert BEFORE INSERT ON AdvisorNote FOR EACH ROW
BEGIN
    IF NOT (NEW.AdvisorID <=> (SELECT AdvisorID FROM Club WHERE ClubID = NEW.ClubID)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only the current advisor of the club can write notes about it.';
    END IF;
END$$

DELIMITER ;

/* =====================================================================
   4. VIEWS - derived attributes of the ER model and report data
   ===================================================================== */

-- STUDENT.ActivityPoints = 10 x attended events + 5 x feedback + 20 x active board roles
CREATE VIEW vw_StudentActivityPoints AS
SELECT s.UserID AS StudentID,
       CONCAT(u.FirstName, ' ', u.LastName) AS StudentName,
       s.Major,
       COALESCE(a.AttendedEvents, 0) AS AttendedEvents,
       COALESCE(f.FeedbackCount, 0)  AS FeedbackCount,
       COALESCE(m.BoardRoles, 0)     AS BoardRoles,
       10 * COALESCE(a.AttendedEvents, 0) + 5 * COALESCE(f.FeedbackCount, 0)
         + 20 * COALESCE(m.BoardRoles, 0) AS ActivityPoints
FROM Student s
JOIN Users u ON u.UserID = s.UserID
LEFT JOIN (SELECT StudentID, COUNT(*) AS AttendedEvents FROM Registration
           WHERE AttendanceStatus = 'Attended' GROUP BY StudentID) a ON a.StudentID = s.UserID
LEFT JOIN (SELECT StudentID, COUNT(*) AS FeedbackCount FROM Feedback
           GROUP BY StudentID) f ON f.StudentID = s.UserID
LEFT JOIN (SELECT StudentID, COUNT(*) AS BoardRoles FROM Membership
           WHERE Status = 'Active' AND Role <> 'Member' GROUP BY StudentID) m ON m.StudentID = s.UserID;

-- EVENT.RegisteredCount, EVENT.AverageRating, attendance rate
CREATE VIEW vw_EventStatistics AS
SELECT e.EventID, e.Title, e.ClubID, c.Name AS ClubName, e.Category, e.StartDateTime, e.Capacity, e.Status,
       COALESCE(r.RegisteredCount, 0) AS RegisteredCount,
       COALESCE(r.AttendedCount, 0)   AS AttendedCount,
       CASE WHEN COALESCE(r.RegisteredCount, 0) = 0 THEN NULL
            ELSE ROUND(100.0 * r.AttendedCount / r.RegisteredCount, 1) END AS AttendanceRatePct,
       f.AverageRating,
       COALESCE(f.FeedbackCount, 0) AS FeedbackCount
FROM Event e
JOIN Club c ON c.ClubID = e.ClubID
LEFT JOIN (SELECT EventID,
                  SUM(Status = 'Registered') AS RegisteredCount,
                  SUM(AttendanceStatus = 'Attended') AS AttendedCount
           FROM Registration GROUP BY EventID) r ON r.EventID = e.EventID
LEFT JOIN (SELECT EventID, ROUND(AVG(Rating), 2) AS AverageRating, COUNT(*) AS FeedbackCount
           FROM Feedback GROUP BY EventID) f ON f.EventID = e.EventID;

-- CLUB.MemberCount + activity summary
CREATE VIEW vw_ClubSummary AS
SELECT c.ClubID, c.Name, c.Category, c.Status, c.AdvisorID,
       (SELECT COUNT(*) FROM Membership m WHERE m.ClubID = c.ClubID AND m.Status = 'Active') AS MemberCount,
       (SELECT COUNT(*) FROM Event e WHERE e.ClubID = c.ClubID AND e.Status IN ('Approved','Completed')) AS EventCount,
       (SELECT MAX(e.StartDateTime) FROM Event e WHERE e.ClubID = c.ClubID AND e.Status IN ('Approved','Completed')) AS LastEventDate
FROM Club c;

-- BUDGET.SpentAmount + utilization (allocated vs spent)
CREATE VIEW vw_BudgetUtilization AS
SELECT b.ClubID, c.Name AS ClubName, b.FiscalYear, b.AllocatedAmount,
       COALESCE(SUM(CASE WHEN x.Status = 'Approved' THEN x.Amount END), 0) AS SpentAmount,
       COALESCE(SUM(CASE WHEN x.Status = 'Pending'  THEN x.Amount END), 0) AS PendingAmount,
       b.AllocatedAmount - COALESCE(SUM(CASE WHEN x.Status = 'Approved' THEN x.Amount END), 0) AS RemainingAmount,
       CASE WHEN b.AllocatedAmount = 0 THEN 0
            ELSE ROUND(100.0 * COALESCE(SUM(CASE WHEN x.Status = 'Approved' THEN x.Amount END), 0)
                       / b.AllocatedAmount, 1) END AS UtilizationPct
FROM Budget b
JOIN Club c ON c.ClubID = b.ClubID
LEFT JOIN ExpenseRequest x ON x.ClubID = b.ClubID AND x.FiscalYear = b.FiscalYear
GROUP BY b.ClubID, c.Name, b.FiscalYear, b.AllocatedAmount;

-- Venue usage (confirmed bookings and booked hours per venue)
CREATE VIEW vw_VenueUsage AS
SELECT v.VenueID, v.Name AS VenueName, v.VenueType, v.Building, v.Capacity, v.Status,
       COUNT(b.BookingID) AS ConfirmedBookings,
       COALESCE(ROUND(SUM(TIMESTAMPDIFF(MINUTE, b.StartTime, b.EndTime)) / 60.0, 1), 0) AS BookedHours
FROM Venue v
LEFT JOIN VenueBooking b ON b.VenueID = v.VenueID AND b.Status = 'Confirmed'
GROUP BY v.VenueID, v.Name, v.VenueType, v.Building, v.Capacity, v.Status;

/* =====================================================================
   5. BOOTSTRAP - the ONLY account created manually (the first admin).
   Every other account, including other admins, is created through the
   application. Username: admin   Temporary password: Admin@2026
   MustChangePassword = 1 forces a new password at the first login.
   ===================================================================== */
START TRANSACTION;
INSERT INTO Users (UserID, Username, PasswordHash, FirstName, LastName, Email, UserType, MustChangePassword)
VALUES (1, 'admin', '$2b$10$7ystkSNxtz6FSN.TlDjWsO4sPd072j7.LG16shapD4OGA4HhMCjFS', 'System', 'Administrator', 'admin@example.edu', 'Admin', 1);
INSERT INTO Admin (UserID, Position, Office, CreatedByAdminID)
VALUES (1, 'Student Affairs Director', 'Student Affairs, Room 101', NULL);
COMMIT;
