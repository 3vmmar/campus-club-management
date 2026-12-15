/* =====================================================================
   Campus Club & Event Management System - application queries (MySQL)
   CSAI 202 - Introduction to Database Systems - Fall 2026

   All 115 SQL statements used by the web application, generated from
   app/Data/Queries.cs (dotnet run -- export-queries). Do not edit by hand.
   Each "?" is a parameter bound by the application (prepared statement),
   so user input is never concatenated into SQL.
   Business rules enforced by triggers are in 01_create_database.sql.
   ===================================================================== */
USE CampusClubDB;

-- =====================================================================
-- ACCOUNTS (14 statements)
-- =====================================================================

-- Q001  Find an account by username (login)  [userByUsername]
SELECT UserID, Username, PasswordHash, FirstName, LastName, Email, UserType, AccountStatus, MustChangePassword
       FROM Users WHERE Username = ?;

-- Q002  Load an account by id  [userById]
SELECT UserID, Username, PasswordHash, FirstName, LastName, Email, Phone, UserType, AccountStatus,
              MustChangePassword, CreatedAt, LastLoginAt
       FROM Users WHERE UserID = ?;

-- Q003  Record the time of the last login  [userTouchLogin]
UPDATE Users SET LastLoginAt = NOW() WHERE UserID = ?;

-- Q004  Create an account (superclass row)  [userInsert]
INSERT INTO Users (Username, PasswordHash, FirstName, LastName, Email, Phone, UserType, MustChangePassword)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?);

-- Q005  Create the Student subclass row (sign-up)  [studentInsert]
INSERT INTO Student (UserID, StudentNumber, Major, AcademicYear, EnrollmentDate) VALUES (?, ?, ?, ?, ?);

-- Q006  Create the Admin subclass row (admin creates admin)  [adminInsert]
INSERT INTO Admin (UserID, Position, Office, CreatedByAdminID) VALUES (?, ?, ?, ?);

-- Q007  Create the FacultyAdvisor subclass row  [advisorInsert]
INSERT INTO FacultyAdvisor (UserID, StaffNumber, Title, Department, OfficeLocation) VALUES (?, ?, ?, ?, ?);

-- Q008  Change password  [userUpdatePassword]
UPDATE Users SET PasswordHash = ?, MustChangePassword = 0 WHERE UserID = ?;

-- Q009  Update own contact details  [userUpdateProfile]
UPDATE Users SET FirstName = ?, LastName = ?, Email = ?, Phone = ? WHERE UserID = ?;

-- Q010  Student details for the profile page  [studentProfile]
SELECT StudentNumber, Major, AcademicYear, EnrollmentDate FROM Student WHERE UserID = ?;

-- Q011  Advisor details for the profile page  [advisorProfile]
SELECT StaffNumber, Title, Department, OfficeLocation FROM FacultyAdvisor WHERE UserID = ?;

-- Q012  Admin details for the profile page  [adminProfile]
SELECT a.Position, a.Office, CONCAT(c.FirstName, ' ', c.LastName) AS CreatedBy
       FROM Admin a LEFT JOIN Users c ON c.UserID = a.CreatedByAdminID WHERE a.UserID = ?;

-- Q013  Clubs in which a student holds an active board role (Club Leader)  [leaderClubs]
SELECT c.ClubID, c.Name, m.Role
       FROM Membership m JOIN Club c ON c.ClubID = m.ClubID
       WHERE m.StudentID = ? AND m.Status = 'Active' AND m.Role <> 'Member' AND c.Status = 'Active'
       ORDER BY c.Name;

-- Q014  Announcements visible to advisors and admins  [staffAnnouncements]
SELECT a.AnnouncementID, a.Title, a.Body, a.Audience, a.PublishedAt, c.Name AS ClubName, e.Title AS EventTitle,
              CONCAT(u.FirstName, ' ', u.LastName) AS AuthorName, NULL AS ReadAt
       FROM Announcement a JOIN Users u ON u.UserID = a.AuthorUserID
       LEFT JOIN Club c ON c.ClubID = a.ClubID LEFT JOIN Event e ON e.EventID = a.EventID
       WHERE ? = 'Admin' OR a.Audience = 'Everyone'
          OR (a.ClubID IN (SELECT ClubID FROM Club WHERE AdvisorID = ?))
          OR (a.EventID IN (SELECT e2.EventID FROM Event e2 JOIN Club c2 ON c2.ClubID = e2.ClubID WHERE c2.AdvisorID = ?))
       ORDER BY a.PublishedAt DESC LIMIT 100;

-- =====================================================================
-- STUDENT (26 statements)
-- =====================================================================

-- Q015  Search and browse active clubs (name, category, activity level)  [browseClubs]
SELECT c.ClubID, c.Name, c.Category, c.Description, c.MeetingSchedule, s.MemberCount, s.EventCount, s.LastEventDate,
              (SELECT m.Status FROM Membership m WHERE m.ClubID = c.ClubID AND m.StudentID = ?) AS MyStatus
       FROM Club c JOIN vw_ClubSummary s ON s.ClubID = c.ClubID
       WHERE c.Status = 'Active' AND (? = '' OR c.Name LIKE CONCAT('%', ?, '%') OR c.Description LIKE CONCAT('%', ?, '%'))
         AND (? = '' OR c.Category = ?)
       ORDER BY CASE WHEN ? = 'activity' THEN s.EventCount END DESC,
                CASE WHEN ? = 'members' THEN s.MemberCount END DESC, c.Name;

-- Q016  Club details with advisor and statistics  [clubDetail]
SELECT c.*, s.MemberCount, s.EventCount, s.LastEventDate,
              CONCAT(au.FirstName, ' ', au.LastName) AS AdvisorName, fa.Title AS AdvisorTitle,
              CONCAT(fu.FirstName, ' ', fu.LastName) AS FounderName,
              (SELECT ROUND(AVG(f.Rating), 2) FROM Feedback f JOIN Event e ON e.EventID = f.EventID WHERE e.ClubID = c.ClubID) AS AvgRating
       FROM Club c JOIN vw_ClubSummary s ON s.ClubID = c.ClubID
       LEFT JOIN Users au ON au.UserID = c.AdvisorID
       LEFT JOIN FacultyAdvisor fa ON fa.UserID = c.AdvisorID
       JOIN Users fu ON fu.UserID = c.FounderStudentID
       WHERE c.ClubID = ?;

-- Q017  Board members of a club  [clubBoard]
SELECT CONCAT(u.FirstName, ' ', u.LastName) AS Name, m.Role
       FROM Membership m JOIN Users u ON u.UserID = m.StudentID
       WHERE m.ClubID = ? AND m.Status = 'Active' AND m.Role <> 'Member'
       ORDER BY FIELD(m.Role, 'President', 'VicePresident', 'Treasurer', 'Secretary');

-- Q018  Upcoming approved events of a club  [clubUpcomingEvents]
SELECT s.EventID, s.Title, s.Category, s.StartDateTime, e.EndDateTime, s.Capacity, s.RegisteredCount
       FROM vw_EventStatistics s JOIN Event e ON e.EventID = s.EventID
       WHERE s.ClubID = ? AND s.Status = 'Approved' AND s.StartDateTime >= NOW()
       ORDER BY s.StartDateTime;

-- Q019  My membership record in a club  [myMembership]
SELECT * FROM Membership WHERE StudentID = ? AND ClubID = ?;

-- Q020  Apply to join a club (new application)  [membershipApply]
INSERT INTO Membership (StudentID, ClubID, Role, Status, ApplicationDate) VALUES (?, ?, 'Member', 'Pending', CURDATE());

-- Q021  Re-apply after withdrawal or rejection (re-activates the same record)  [membershipReapply]
UPDATE Membership SET Status = 'Pending', Role = 'Member', ApplicationDate = CURDATE(), JoinDate = NULL
       WHERE StudentID = ? AND ClubID = ? AND Status IN ('Withdrawn', 'Rejected', 'Removed');

-- Q022  Withdraw an application or a membership  [membershipWithdraw]
UPDATE Membership SET Status = 'Withdrawn', Role = 'Member'
       WHERE StudentID = ? AND ClubID = ? AND Status IN ('Pending', 'Active');

-- Q023  Submit a request to found a new club  [clubRequestInsert]
INSERT INTO Club (Name, Category, Description, MeetingSchedule, ContactEmail, Status, FounderStudentID)
       VALUES (?, ?, ?, ?, ?, 'Pending', ?);

-- Q024  Club founding requests I submitted  [myClubRequests]
SELECT ClubID, Name, Category, Status, RequestDate, ApprovalDecisionDate FROM Club WHERE FounderStudentID = ? ORDER BY RequestDate DESC;

-- Q025  Browse upcoming approved events filtered by date, club and category  [browseEvents]
SELECT s.EventID, s.Title, s.ClubID, s.ClubName, s.Category, s.StartDateTime, s.Capacity, s.RegisteredCount,
              e.EndDateTime, v.Name AS VenueName,
              (SELECT r.Status FROM Registration r WHERE r.EventID = s.EventID AND r.StudentID = ?) AS MyStatus
       FROM vw_EventStatistics s JOIN Event e ON e.EventID = s.EventID
       LEFT JOIN VenueBooking b ON b.EventID = s.EventID AND b.Status = 'Confirmed'
       LEFT JOIN Venue v ON v.VenueID = b.VenueID
       WHERE s.Status = 'Approved' AND e.EndDateTime >= NOW()
         AND (? IS NULL OR s.StartDateTime >= ?) AND (? IS NULL OR s.StartDateTime < DATE_ADD(?, INTERVAL 1 DAY))
         AND (? = 0 OR s.ClubID = ?) AND (? = '' OR s.Category = ?)
         AND (? = '' OR s.Title LIKE CONCAT('%', ?, '%'))
       ORDER BY s.StartDateTime;

-- Q026  Event details with club, venue, seats and rating  [eventDetail]
SELECT e.*, c.Name AS ClubName, c.AdvisorID, s.RegisteredCount, s.AttendedCount, s.AttendanceRatePct, s.AverageRating, s.FeedbackCount,
              v.Name AS VenueName, v.Building, v.RoomNumber, b.StartTime AS BookingStart, b.EndTime AS BookingEnd,
              CONCAT(cu.FirstName, ' ', cu.LastName) AS CreatedByName, CONCAT(au.FirstName, ' ', au.LastName) AS ApprovedByName
       FROM Event e JOIN Club c ON c.ClubID = e.ClubID
       JOIN vw_EventStatistics s ON s.EventID = e.EventID
       LEFT JOIN VenueBooking b ON b.EventID = e.EventID AND b.Status = 'Confirmed'
       LEFT JOIN Venue v ON v.VenueID = b.VenueID
       LEFT JOIN Users cu ON cu.UserID = e.CreatedByStudentID
       LEFT JOIN Users au ON au.UserID = e.ApprovedByAdvisorID
       WHERE e.EventID = ?;

-- Q027  My registration for an event  [myRegistration]
SELECT * FROM Registration WHERE StudentID = ? AND EventID = ?;

-- Q028  Register for an event (trigger checks approval and capacity)  [registrationInsert]
INSERT INTO Registration (StudentID, EventID) VALUES (?, ?);

-- Q029  Register again after cancelling  [registrationReactivate]
UPDATE Registration SET Status = 'Registered', RegisteredAt = NOW() WHERE StudentID = ? AND EventID = ? AND Status = 'Cancelled';

-- Q030  Cancel my registration (frees a seat)  [registrationCancel]
UPDATE Registration r JOIN Event e ON e.EventID = r.EventID
       SET r.Status = 'Cancelled'
       WHERE r.StudentID = ? AND r.EventID = ? AND r.Status = 'Registered' AND e.StartDateTime > NOW();

-- Q031  My feedback on an event  [myFeedback]
SELECT * FROM Feedback WHERE StudentID = ? AND EventID = ?;

-- Q032  Rate and comment on an attended event (trigger: attendees only)  [feedbackUpsert]
INSERT INTO Feedback (StudentID, EventID, Rating, Comment) VALUES (?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE Rating = VALUES(Rating), Comment = VALUES(Comment), SubmittedAt = NOW();

-- Q033  Feedback comments of an event  [eventFeedbackList]
SELECT f.Rating, f.Comment, f.SubmittedAt, CONCAT(u.FirstName, ' ', u.LastName) AS StudentName
       FROM Feedback f JOIN Users u ON u.UserID = f.StudentID WHERE f.EventID = ? ORDER BY f.SubmittedAt DESC;

-- Q034  My activity points (derived attribute view)  [myActivityPoints]
SELECT p.*, (SELECT COUNT(*) + 1 FROM vw_StudentActivityPoints x WHERE x.ActivityPoints > p.ActivityPoints) AS CampusRank,
              (SELECT COUNT(*) FROM Student) AS StudentCount
       FROM vw_StudentActivityPoints p WHERE p.StudentID = ?;

-- Q035  Participation history: my clubs  [myMemberships]
SELECT c.ClubID, c.Name, c.Category, m.Role, m.Status, m.ApplicationDate, m.JoinDate
       FROM Membership m JOIN Club c ON c.ClubID = m.ClubID WHERE m.StudentID = ?
       ORDER BY FIELD(m.Status, 'Active', 'Pending', 'Withdrawn', 'Rejected', 'Removed'), c.Name;

-- Q036  Participation history: my events  [myRegistrations]
SELECT e.EventID, e.Title, c.Name AS ClubName, e.StartDateTime, e.Status AS EventStatus, r.Status, r.AttendanceStatus,
              f.Rating AS MyRating
       FROM Registration r JOIN Event e ON e.EventID = r.EventID JOIN Club c ON c.ClubID = e.ClubID
       LEFT JOIN Feedback f ON f.StudentID = r.StudentID AND f.EventID = r.EventID
       WHERE r.StudentID = ? ORDER BY e.StartDateTime DESC;

-- Q037  My upcoming registered events  [myUpcoming]
SELECT e.EventID, e.Title, c.Name AS ClubName, e.StartDateTime, v.Name AS VenueName
       FROM Registration r JOIN Event e ON e.EventID = r.EventID JOIN Club c ON c.ClubID = e.ClubID
       LEFT JOIN VenueBooking b ON b.EventID = e.EventID AND b.Status = 'Confirmed'
       LEFT JOIN Venue v ON v.VenueID = b.VenueID
       WHERE r.StudentID = ? AND r.Status = 'Registered' AND e.Status = 'Approved' AND e.EndDateTime >= NOW()
       ORDER BY e.StartDateTime LIMIT 5;

-- Q038  Attended events I have not rated yet  [pendingFeedback]
SELECT e.EventID, e.Title, e.StartDateTime FROM Registration r JOIN Event e ON e.EventID = r.EventID
       WHERE r.StudentID = ? AND r.AttendanceStatus = 'Attended'
         AND NOT EXISTS (SELECT 1 FROM Feedback f WHERE f.StudentID = r.StudentID AND f.EventID = r.EventID)
       ORDER BY e.StartDateTime DESC;

-- Q039  Announcements for a student (admin, joined clubs, registered events) with read status  [studentAnnouncements]
SELECT a.AnnouncementID, a.Title, a.Body, a.Audience, a.PublishedAt, c.Name AS ClubName, e.Title AS EventTitle,
              CONCAT(u.FirstName, ' ', u.LastName) AS AuthorName, ar.ReadAt
       FROM Announcement a JOIN Users u ON u.UserID = a.AuthorUserID
       LEFT JOIN Club c ON c.ClubID = a.ClubID LEFT JOIN Event e ON e.EventID = a.EventID
       LEFT JOIN AnnouncementRead ar ON ar.AnnouncementID = a.AnnouncementID AND ar.StudentID = ?
       WHERE a.Audience IN ('Everyone', 'AllStudents')
          OR (a.Audience = 'AllClubLeaders' AND EXISTS (SELECT 1 FROM Membership m WHERE m.StudentID = ? AND m.Status = 'Active' AND m.Role <> 'Member'))
          OR (a.Audience = 'ClubMembers' AND EXISTS (SELECT 1 FROM Membership m WHERE m.StudentID = ? AND m.ClubID = a.ClubID AND m.Status = 'Active'))
          OR (a.Audience = 'EventRegistrants' AND EXISTS (SELECT 1 FROM Registration r WHERE r.StudentID = ? AND r.EventID = a.EventID))
       ORDER BY a.PublishedAt DESC;

-- Q040  Mark an announcement as read  [markRead]
INSERT IGNORE INTO AnnouncementRead (StudentID, AnnouncementID) VALUES (?, ?);

-- =====================================================================
-- CLUB LEADER (29 statements)
-- =====================================================================

-- Q041  Is the student an active board member of this active club?  [leaderCheck]
SELECT m.Role, c.Name, c.Status FROM Membership m JOIN Club c ON c.ClubID = m.ClubID
       WHERE m.StudentID = ? AND m.ClubID = ? AND m.Status = 'Active' AND m.Role <> 'Member' AND c.Status = 'Active';

-- Q042  Club statistics: members, events, attendance, rating, pending items  [clubStats]
SELECT s.MemberCount, s.EventCount,
              (SELECT COUNT(*) FROM Membership m WHERE m.ClubID = ? AND m.Status = 'Pending') AS PendingApplications,
              (SELECT ROUND(100 * SUM(r.AttendanceStatus = 'Attended') / NULLIF(SUM(r.Status = 'Registered'), 0), 1)
                 FROM Registration r JOIN Event e ON e.EventID = r.EventID WHERE e.ClubID = ? AND e.Status = 'Completed') AS AttendanceRatePct,
              (SELECT ROUND(AVG(f.Rating), 2) FROM Feedback f JOIN Event e ON e.EventID = f.EventID WHERE e.ClubID = ?) AS AvgRating,
              (SELECT COUNT(*) FROM Event e WHERE e.ClubID = ? AND e.Status = 'Proposed') AS ProposedEvents
       FROM vw_ClubSummary s WHERE s.ClubID = ?;

-- Q043  Update the club profile  [clubUpdateProfile]
UPDATE Club SET Description = ?, Category = ?, MeetingSchedule = ?, ContactEmail = ? WHERE ClubID = ?;

-- Q044  Members and applications of a club  [clubMembers]
SELECT m.StudentID, CONCAT(u.FirstName, ' ', u.LastName) AS Name, u.Email, s.Major, s.AcademicYear,
              m.Role, m.Status, m.ApplicationDate, m.JoinDate
       FROM Membership m JOIN Users u ON u.UserID = m.StudentID JOIN Student s ON s.UserID = m.StudentID
       WHERE m.ClubID = ? AND m.Status IN ('Active', 'Pending')
       ORDER BY m.Status = 'Pending' DESC, FIELD(m.Role, 'President', 'VicePresident', 'Treasurer', 'Secretary', 'Member'), Name;

-- Q045  Accept or reject a pending application  [membershipDecide]
UPDATE Membership SET Status = ?, JoinDate = IF(? = 'Active', CURDATE(), NULL)
       WHERE ClubID = ? AND StudentID = ? AND Status = 'Pending';

-- Q046  Assign a board role (unique index: one active President)  [membershipSetRole]
UPDATE Membership SET Role = ? WHERE ClubID = ? AND StudentID = ? AND Status = 'Active';

-- Q047  Remove a member from the club  [membershipRemove]
UPDATE Membership SET Status = 'Removed', Role = 'Member' WHERE ClubID = ? AND StudentID = ? AND Status = 'Active';

-- Q048  All events of a club with statistics  [clubEvents]
SELECT s.*, e.EndDateTime, (SELECT b.Status FROM VenueBooking b WHERE b.EventID = s.EventID ORDER BY b.BookingID DESC LIMIT 1) AS BookingStatus
       FROM vw_EventStatistics s JOIN Event e ON e.EventID = s.EventID WHERE s.ClubID = ? ORDER BY s.StartDateTime DESC;

-- Q049  Create an event proposal  [eventInsert]
INSERT INTO Event (ClubID, CreatedByStudentID, Title, Description, Category, StartDateTime, EndDateTime, ExpectedAttendance, Capacity, Status)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'Proposed');

-- Q050  Edit an event that is still a proposal  [eventUpdateProposal]
UPDATE Event SET Title = ?, Description = ?, Category = ?, StartDateTime = ?, EndDateTime = ?, ExpectedAttendance = ?, Capacity = ?
       WHERE EventID = ? AND ClubID = ? AND Status = 'Proposed';

-- Q051  Reschedule an approved event (needs approval again)  [eventReschedule]
UPDATE Event SET StartDateTime = ?, EndDateTime = ?, Status = 'Proposed',
              ApprovedByAdvisorID = NULL, ApprovalDecisionDate = NULL, ApprovalComment = NULL
       WHERE EventID = ? AND ClubID = ? AND Status = 'Approved';

-- Q052  Cancel an event  [eventCancel]
UPDATE Event SET Status = 'Cancelled' WHERE EventID = ? AND ClubID = ? AND Status IN ('Proposed', 'Approved');

-- Q053  Mark an event as completed after it ends  [eventComplete]
UPDATE Event SET Status = 'Completed' WHERE EventID = ? AND ClubID = ? AND Status = 'Approved' AND EndDateTime <= NOW();

-- Q054  Release the venue bookings of a cancelled or rescheduled event  [bookingsCancelForEvent]
UPDATE VenueBooking SET Status = 'Cancelled', AdminNote = ? WHERE EventID = ? AND Status IN ('Requested', 'Confirmed');

-- Q055  Venue bookings of an event  [eventBookings]
SELECT b.*, v.Name AS VenueName, v.Capacity AS VenueCapacity, CONCAT(au.FirstName, ' ', au.LastName) AS HandledByName
       FROM VenueBooking b JOIN Venue v ON v.VenueID = b.VenueID LEFT JOIN Users au ON au.UserID = b.HandledByAdminID
       WHERE b.EventID = ? ORDER BY b.BookingID DESC;

-- Q056  Active venues big enough for the event, with a free/busy flag for its time slot  [venuesForEvent]
SELECT v.VenueID, v.Name, v.VenueType, v.Building, v.Capacity,
              GROUP_CONCAT(f.Facility ORDER BY f.Facility SEPARATOR ', ') AS Facilities,
              EXISTS (SELECT 1 FROM VenueBooking b WHERE b.VenueID = v.VenueID AND b.Status = 'Confirmed'
                      AND b.StartTime < ? AND ? < b.EndTime) AS Busy
       FROM Venue v LEFT JOIN VenueFacility f ON f.VenueID = v.VenueID
       WHERE v.Status = 'Active' AND v.Capacity >= ?
       GROUP BY v.VenueID, v.Name, v.VenueType, v.Building, v.Capacity ORDER BY Busy, v.Capacity;

-- Q057  Request a venue for an event (trigger checks the rules)  [bookingInsert]
INSERT INTO VenueBooking (EventID, VenueID, RequestedByStudentID, StartTime, EndTime, Status) VALUES (?, ?, ?, ?, ?, 'Requested');

-- Q058  Registered students of an event (attendance sheet)  [eventRegistrants]
SELECT r.StudentID, CONCAT(u.FirstName, ' ', u.LastName) AS Name, s.StudentNumber, r.Status, r.AttendanceStatus, r.RegisteredAt
       FROM Registration r JOIN Users u ON u.UserID = r.StudentID JOIN Student s ON s.UserID = r.StudentID
       WHERE r.EventID = ? ORDER BY r.Status, Name;

-- Q059  Record attendance of one student  [attendanceSet]
UPDATE Registration SET AttendanceStatus = ? WHERE EventID = ? AND StudentID = ? AND Status = 'Registered';

-- Q060  Budget utilization of a club (all fiscal years)  [clubBudgets]
SELECT * FROM vw_BudgetUtilization WHERE ClubID = ? ORDER BY FiscalYear DESC;

-- Q061  Expense requests of a club  [clubExpenses]
SELECT x.*, e.Title AS EventTitle, CONCAT(su.FirstName, ' ', su.LastName) AS SubmittedByName,
              CONCAT(ru.FirstName, ' ', ru.LastName) AS ReviewedByName
       FROM ExpenseRequest x JOIN Event e ON e.EventID = x.EventID JOIN Users su ON su.UserID = x.SubmittedByStudentID
       LEFT JOIN Users ru ON ru.UserID = x.ReviewedByAdvisorID
       WHERE x.ClubID = ? ORDER BY x.SubmittedAt DESC;

-- Q062  Expense requests of one event  [eventExpenses]
SELECT x.*, CONCAT(su.FirstName, ' ', su.LastName) AS SubmittedByName FROM ExpenseRequest x
       JOIN Users su ON su.UserID = x.SubmittedByStudentID WHERE x.EventID = ? ORDER BY x.SubmittedAt DESC;

-- Q063  Submit an expense request for an event  [expenseInsert]
INSERT INTO ExpenseRequest (EventID, ClubID, FiscalYear, SubmittedByStudentID, Amount, Category, Description) VALUES (?, ?, ?, ?, ?, ?, ?);

-- Q064  Does the club have a budget for the fiscal year?  [budgetExists]
SELECT AllocatedAmount FROM Budget WHERE ClubID = ? AND FiscalYear = ?;

-- Q065  Publish an announcement (club members, event registrants or campus-wide)  [announcementInsert]
INSERT INTO Announcement (AuthorUserID, ClubID, EventID, Title, Body, Audience) VALUES (?, ?, ?, ?, ?, ?);

-- Q066  Announcements published for a club and its events  [clubAnnouncements]
SELECT a.*, e.Title AS EventTitle, CONCAT(u.FirstName, ' ', u.LastName) AS AuthorName,
              (SELECT COUNT(*) FROM AnnouncementRead r WHERE r.AnnouncementID = a.AnnouncementID) AS ReadCount
       FROM Announcement a JOIN Users u ON u.UserID = a.AuthorUserID LEFT JOIN Event e ON e.EventID = a.EventID
       WHERE a.ClubID = ? OR e.ClubID = ? ORDER BY a.PublishedAt DESC;

-- Q067  Advisor notes, remarks and warnings about a club  [clubNotes]
SELECT n.*, CONCAT(u.FirstName, ' ', u.LastName) AS AdvisorName FROM AdvisorNote n JOIN Users u ON u.UserID = n.AdvisorID
       WHERE n.ClubID = ? ORDER BY n.CreatedAt DESC;

-- Q068  Report: new members per month  [clubMemberGrowth]
SELECT DATE_FORMAT(JoinDate, '%Y-%m') AS Month, COUNT(*) AS NewMembers
       FROM Membership WHERE ClubID = ? AND JoinDate IS NOT NULL GROUP BY Month ORDER BY Month;

-- Q069  Report: distribution of ratings for the club events  [clubRatingDistribution]
SELECT f.Rating, COUNT(*) AS Votes FROM Feedback f JOIN Event e ON e.EventID = f.EventID
       WHERE e.ClubID = ? GROUP BY f.Rating ORDER BY f.Rating DESC;

-- =====================================================================
-- FACULTY ADVISOR (12 statements)
-- =====================================================================

-- Q070  Clubs supervised by the advisor with activity summary  [advisorClubs]
SELECT s.*, c.MeetingSchedule,
              (SELECT COUNT(*) FROM Event e WHERE e.ClubID = s.ClubID AND e.Status = 'Proposed') AS PendingEvents,
              (SELECT COUNT(*) FROM ExpenseRequest x WHERE x.ClubID = s.ClubID AND x.Status = 'Pending') AS PendingExpenses,
              (SELECT ROUND(AVG(f.Rating), 2) FROM Feedback f JOIN Event e ON e.EventID = f.EventID WHERE e.ClubID = s.ClubID) AS AvgRating
       FROM vw_ClubSummary s JOIN Club c ON c.ClubID = s.ClubID WHERE c.AdvisorID = ? ORDER BY s.Name;

-- Q071  Event proposals waiting for the advisor  [advisorPendingEvents]
SELECT e.*, c.Name AS ClubName, CONCAT(u.FirstName, ' ', u.LastName) AS CreatedByName,
              (SELECT v.Name FROM VenueBooking b JOIN Venue v ON v.VenueID = b.VenueID WHERE b.EventID = e.EventID
                AND b.Status IN ('Requested', 'Confirmed') ORDER BY b.BookingID DESC LIMIT 1) AS VenueName
       FROM Event e JOIN Club c ON c.ClubID = e.ClubID LEFT JOIN Users u ON u.UserID = e.CreatedByStudentID
       WHERE c.AdvisorID = ? AND e.Status = 'Proposed' ORDER BY e.StartDateTime;

-- Q072  Event decisions made by the advisor  [advisorDecidedEvents]
SELECT e.EventID, e.Title, c.Name AS ClubName, e.StartDateTime, e.Status, e.ApprovalDecisionDate, e.ApprovalComment
       FROM Event e JOIN Club c ON c.ClubID = e.ClubID WHERE e.ApprovedByAdvisorID = ? ORDER BY e.ApprovalDecisionDate DESC LIMIT 30;

-- Q073  Approve or reject an event proposal (trigger: only the club advisor)  [eventDecide]
UPDATE Event SET Status = ?, ApprovedByAdvisorID = ?, ApprovalDecisionDate = NOW(), ApprovalComment = ?
       WHERE EventID = ? AND Status = 'Proposed';

-- Q074  Expense requests waiting for the advisor, with remaining budget  [advisorPendingExpenses]
SELECT x.*, e.Title AS EventTitle, c.Name AS ClubName, CONCAT(u.FirstName, ' ', u.LastName) AS SubmittedByName,
              bu.AllocatedAmount, bu.SpentAmount, bu.RemainingAmount
       FROM ExpenseRequest x JOIN Event e ON e.EventID = x.EventID JOIN Club c ON c.ClubID = x.ClubID
       JOIN Users u ON u.UserID = x.SubmittedByStudentID
       JOIN vw_BudgetUtilization bu ON bu.ClubID = x.ClubID AND bu.FiscalYear = x.FiscalYear
       WHERE c.AdvisorID = ? AND x.Status = 'Pending' ORDER BY x.SubmittedAt;

-- Q075  Expense decisions made by the advisor  [advisorDecidedExpenses]
SELECT x.ExpenseID, x.Amount, x.Category, x.Status, x.DecisionDate, x.Justification, e.Title AS EventTitle, c.Name AS ClubName
       FROM ExpenseRequest x JOIN Event e ON e.EventID = x.EventID JOIN Club c ON c.ClubID = x.ClubID
       WHERE x.ReviewedByAdvisorID = ? ORDER BY x.DecisionDate DESC LIMIT 30;

-- Q076  Approve or reject an expense (trigger: club advisor, budget ceiling)  [expenseDecide]
UPDATE ExpenseRequest SET Status = ?, ReviewedByAdvisorID = ?, DecisionDate = NOW(), Justification = ?
       WHERE ExpenseID = ? AND Status = 'Pending';

-- Q077  Feedback and ratings for the supervised clubs  [advisorFeedback]
SELECT s.EventID, s.Title, s.ClubName, s.StartDateTime, s.RegisteredCount, s.AttendedCount, s.AttendanceRatePct,
              s.AverageRating, s.FeedbackCount
       FROM vw_EventStatistics s JOIN Club c ON c.ClubID = s.ClubID
       WHERE c.AdvisorID = ? AND s.Status = 'Completed' ORDER BY s.StartDateTime DESC;

-- Q078  Budget consumption of the supervised clubs  [advisorBudgets]
SELECT bu.* FROM vw_BudgetUtilization bu JOIN Club c ON c.ClubID = bu.ClubID WHERE c.AdvisorID = ? ORDER BY bu.FiscalYear DESC, bu.UtilizationPct DESC;

-- Q079  Write a note, remark or warning (trigger: club advisor only)  [noteInsert]
INSERT INTO AdvisorNote (AdvisorID, ClubID, NoteType, Content) VALUES (?, ?, ?, ?);

-- Q080  Is the advisor the current advisor of the club?  [advisorIsClubAdvisor]
SELECT ClubID, Name FROM Club WHERE ClubID = ? AND AdvisorID = ?;

-- Q081  Active members of a supervised club  [clubActiveMembers]
SELECT CONCAT(u.FirstName, ' ', u.LastName) AS Name, s.Major, m.Role, m.JoinDate,
              p.ActivityPoints
       FROM Membership m JOIN Users u ON u.UserID = m.StudentID JOIN Student s ON s.UserID = m.StudentID
       JOIN vw_StudentActivityPoints p ON p.StudentID = m.StudentID
       WHERE m.ClubID = ? AND m.Status = 'Active'
       ORDER BY FIELD(m.Role, 'President', 'VicePresident', 'Treasurer', 'Secretary', 'Member'), Name;

-- =====================================================================
-- ADMIN (26 statements)
-- =====================================================================

-- Q082  Search accounts by name/username, type and status  [adminUsers]
SELECT u.UserID, u.Username, CONCAT(u.FirstName, ' ', u.LastName) AS Name, u.Email, u.UserType, u.AccountStatus,
              u.CreatedAt, u.LastLoginAt
       FROM Users u
       WHERE (? = '' OR u.Username LIKE CONCAT('%', ?, '%') OR CONCAT(u.FirstName, ' ', u.LastName) LIKE CONCAT('%', ?, '%'))
         AND (? = '' OR u.UserType = ?) AND (? = '' OR u.AccountStatus = ?)
       ORDER BY u.UserType, u.LastName, u.FirstName;

-- Q083  Activate or deactivate an account  [userSetStatus]
UPDATE Users SET AccountStatus = ? WHERE UserID = ?;

-- Q084  Faculty advisors (for the advisor drop-down) with their club load  [advisorsList]
SELECT u.UserID, CONCAT(fa.Title, ' ', u.FirstName, ' ', u.LastName) AS Name, fa.Department,
              (SELECT COUNT(*) FROM Club c WHERE c.AdvisorID = u.UserID AND c.Status IN ('Active', 'Suspended')) AS ClubCount
       FROM FacultyAdvisor fa JOIN Users u ON u.UserID = fa.UserID WHERE u.AccountStatus = 'Active' ORDER BY u.LastName;

-- Q085  All clubs with status, advisor and activity  [adminClubs]
SELECT c.ClubID, c.Name, c.Category, c.Status, c.RequestDate, s.MemberCount, s.EventCount,
              CONCAT(au.FirstName, ' ', au.LastName) AS AdvisorName, CONCAT(fu.FirstName, ' ', fu.LastName) AS FounderName
       FROM Club c JOIN vw_ClubSummary s ON s.ClubID = c.ClubID
       LEFT JOIN Users au ON au.UserID = c.AdvisorID JOIN Users fu ON fu.UserID = c.FounderStudentID
       WHERE (? = '' OR c.Status = ?) ORDER BY FIELD(c.Status, 'Pending', 'Active', 'Suspended', 'Closed', 'Rejected'), c.Name;

-- Q086  Approve or reject a club founding request  [clubDecide]
UPDATE Club SET Status = ?, ApprovedByAdminID = ?, ApprovalDecisionDate = CURDATE() WHERE ClubID = ? AND Status = 'Pending';

-- Q087  On approval the founder becomes the first President  [founderBecomesPresident]
INSERT INTO Membership (StudentID, ClubID, Role, Status, ApplicationDate, JoinDate)
       SELECT FounderStudentID, ClubID, 'President', 'Active', CURDATE(), CURDATE() FROM Club WHERE ClubID = ?
       ON DUPLICATE KEY UPDATE Role = 'President', Status = 'Active', JoinDate = CURDATE();

-- Q088  Suspend, close or reactivate a club  [clubSetStatus]
UPDATE Club SET Status = ? WHERE ClubID = ? AND Status IN ('Active', 'Suspended');

-- Q089  Assign or reassign the faculty advisor of a club  [clubAssignAdvisor]
UPDATE Club SET AdvisorID = ?, AdvisorAssignedDate = CURDATE() WHERE ClubID = ?;

-- Q090  Budgets of all clubs for a fiscal year (allocated vs spent)  [adminBudgets]
SELECT c.ClubID, c.Name AS ClubName, c.Status, bu.AllocatedAmount, bu.SpentAmount, bu.PendingAmount, bu.RemainingAmount,
              bu.UtilizationPct, b.Notes, b.LastAdjustedAt, CONCAT(au.FirstName, ' ', au.LastName) AS AllocatedBy
       FROM Club c LEFT JOIN vw_BudgetUtilization bu ON bu.ClubID = c.ClubID AND bu.FiscalYear = ?
       LEFT JOIN Budget b ON b.ClubID = c.ClubID AND b.FiscalYear = ?
       LEFT JOIN Users au ON au.UserID = b.AllocatedByAdminID
       WHERE c.Status IN ('Active', 'Suspended') ORDER BY c.Name;

-- Q091  Allocate a yearly budget to a club  [budgetInsert]
INSERT INTO Budget (ClubID, FiscalYear, AllocatedAmount, AllocatedByAdminID, Notes) VALUES (?, ?, ?, ?, ?);

-- Q092  Adjust an allocation (trigger: not below approved spending)  [budgetAdjust]
UPDATE Budget SET AllocatedAmount = ?, AllocatedByAdminID = ?, LastAdjustedAt = NOW(), Notes = ? WHERE ClubID = ? AND FiscalYear = ?;

-- Q093  Fiscal years that have budgets  [budgetYears]
SELECT DISTINCT FiscalYear FROM Budget ORDER BY FiscalYear DESC;

-- Q094  Venues with facilities and usage  [adminVenues]
SELECT v.*, u.ConfirmedBookings, u.BookedHours,
              (SELECT GROUP_CONCAT(f.Facility ORDER BY f.Facility SEPARATOR ', ') FROM VenueFacility f WHERE f.VenueID = v.VenueID) AS Facilities
       FROM Venue v JOIN vw_VenueUsage u ON u.VenueID = v.VenueID ORDER BY v.Status, v.Name;

-- Q095  Load a venue  [venueById]
SELECT v.*, (SELECT GROUP_CONCAT(f.Facility ORDER BY f.Facility SEPARATOR ', ') FROM VenueFacility f WHERE f.VenueID = v.VenueID) AS Facilities
       FROM Venue v WHERE v.VenueID = ?;

-- Q096  Add a venue  [venueInsert]
INSERT INTO Venue (Name, VenueType, Building, RoomNumber, Capacity) VALUES (?, ?, ?, ?, ?);

-- Q097  Edit a venue  [venueUpdate]
UPDATE Venue SET Name = ?, VenueType = ?, Building = ?, RoomNumber = ?, Capacity = ? WHERE VenueID = ?;

-- Q098  Retire or reactivate a venue  [venueSetStatus]
UPDATE Venue SET Status = ? WHERE VenueID = ?;

-- Q099  Replace the facilities of a venue (1/2: delete)  [venueFacilitiesClear]
DELETE FROM VenueFacility WHERE VenueID = ?;

-- Q100  Replace the facilities of a venue (2/2: insert)  [venueFacilityInsert]
INSERT INTO VenueFacility (VenueID, Facility) VALUES (?, ?);

-- Q101  Booking requests with conflicting confirmed bookings  [adminBookingQueue]
SELECT b.*, v.Name AS VenueName, v.Capacity AS VenueCapacity, e.Title AS EventTitle, e.Capacity AS EventCapacity, e.Status AS EventStatus,
              c.Name AS ClubName, CONCAT(u.FirstName, ' ', u.LastName) AS RequestedByName,
              (SELECT GROUP_CONCAT(CONCAT(e2.Title, ' (', c2.Name, ')') SEPARATOR '; ')
                 FROM VenueBooking b2 JOIN Event e2 ON e2.EventID = b2.EventID JOIN Club c2 ON c2.ClubID = e2.ClubID
                WHERE b2.VenueID = b.VenueID AND b2.Status = 'Confirmed' AND b2.BookingID <> b.BookingID
                  AND b2.StartTime < b.EndTime AND b.StartTime < b2.EndTime) AS Conflicts
       FROM VenueBooking b JOIN Venue v ON v.VenueID = b.VenueID JOIN Event e ON e.EventID = b.EventID
       JOIN Club c ON c.ClubID = e.ClubID LEFT JOIN Users u ON u.UserID = b.RequestedByStudentID
       WHERE b.Status = 'Requested' ORDER BY b.StartTime;

-- Q102  Upcoming confirmed bookings (venue calendar)  [adminBookingsUpcoming]
SELECT b.BookingID, b.StartTime, b.EndTime, v.Name AS VenueName, e.Title AS EventTitle, c.Name AS ClubName
       FROM VenueBooking b JOIN Venue v ON v.VenueID = b.VenueID JOIN Event e ON e.EventID = b.EventID JOIN Club c ON c.ClubID = e.ClubID
       WHERE b.Status = 'Confirmed' AND b.EndTime >= NOW() ORDER BY b.StartTime;

-- Q103  Load a booking  [bookingById]
SELECT * FROM VenueBooking WHERE BookingID = ?;

-- Q104  Confirm or reject a booking request (trigger: no overlap, venue rules)  [bookingDecide]
UPDATE VenueBooking SET Status = ?, HandledByAdminID = ?, HandledAt = NOW(), AdminNote = ? WHERE BookingID = ? AND Status = 'Requested';

-- Q105  Override: mark conflicting confirmed bookings as Overridden  [bookingOverrideConflicts]
UPDATE VenueBooking SET Status = 'Overridden', HandledByAdminID = ?, HandledAt = NOW(), AdminNote = ?
       WHERE VenueID = ? AND Status = 'Confirmed' AND BookingID <> ? AND StartTime < ? AND ? < EndTime;

-- Q106  Campus-wide key figures  [adminKpis]
SELECT (SELECT COUNT(*) FROM Club WHERE Status = 'Active') AS ActiveClubs,
              (SELECT COUNT(*) FROM Club WHERE Status = 'Pending') AS PendingClubs,
              (SELECT COUNT(*) FROM Student s JOIN Users u ON u.UserID = s.UserID WHERE u.AccountStatus = 'Active') AS Students,
              (SELECT COUNT(DISTINCT StudentID) FROM Membership WHERE Status = 'Active') AS StudentsInClubs,
              (SELECT COUNT(*) FROM Event WHERE Status IN ('Approved', 'Completed')) AS Events,
              (SELECT COUNT(*) FROM VenueBooking WHERE Status = 'Requested') AS PendingBookings,
              (SELECT ROUND(100 * SUM(r.AttendanceStatus = 'Attended') / NULLIF(SUM(r.Status = 'Registered'), 0), 1)
                 FROM Registration r JOIN Event e ON e.EventID = r.EventID WHERE e.Status = 'Completed') AS AttendanceRatePct,
              (SELECT ROUND(AVG(Rating), 2) FROM Feedback) AS AvgRating,
              (SELECT COALESCE(SUM(AllocatedAmount), 0) FROM vw_BudgetUtilization WHERE FiscalYear = ?) AS Allocated,
              (SELECT COALESCE(SUM(SpentAmount), 0) FROM vw_BudgetUtilization WHERE FiscalYear = ?) AS Spent;

-- Q107  Campus-wide announcements with read counts  [adminAnnouncements]
SELECT a.*, CONCAT(u.FirstName, ' ', u.LastName) AS AuthorName,
              (SELECT COUNT(*) FROM AnnouncementRead r WHERE r.AnnouncementID = a.AnnouncementID) AS ReadCount
       FROM Announcement a JOIN Users u ON u.UserID = a.AuthorUserID
       WHERE a.Audience IN ('Everyone', 'AllStudents', 'AllClubLeaders') ORDER BY a.PublishedAt DESC;

-- =====================================================================
-- REPORTS (8 statements)
-- =====================================================================

-- Q108  Club engagement: members, events, attendance rate, rating, budget use  [rptClubEngagement]
SELECT s.ClubID, s.Name, s.Category, s.Status, s.MemberCount, s.EventCount,
              (SELECT ROUND(100 * SUM(r.AttendanceStatus = 'Attended') / NULLIF(SUM(r.Status = 'Registered'), 0), 1)
                 FROM Registration r JOIN Event e ON e.EventID = r.EventID WHERE e.ClubID = s.ClubID AND e.Status = 'Completed') AS AttendanceRatePct,
              (SELECT ROUND(AVG(f.Rating), 2) FROM Feedback f JOIN Event e ON e.EventID = f.EventID WHERE e.ClubID = s.ClubID) AS AvgRating,
              bu.UtilizationPct
       FROM vw_ClubSummary s LEFT JOIN vw_BudgetUtilization bu ON bu.ClubID = s.ClubID AND bu.FiscalYear = ?
       WHERE s.Status IN ('Active', 'Suspended') ORDER BY s.EventCount DESC, s.MemberCount DESC;

-- Q109  Events, registrations and attendance per month  [rptEventsPerMonth]
SELECT DATE_FORMAT(e.StartDateTime, '%Y-%m') AS Month, COUNT(*) AS Events,
              COALESCE(SUM(s.RegisteredCount), 0) AS Registrations, COALESCE(SUM(s.AttendedCount), 0) AS Attended
       FROM Event e JOIN vw_EventStatistics s ON s.EventID = e.EventID
       WHERE e.Status IN ('Approved', 'Completed') GROUP BY Month ORDER BY Month;

-- Q110  Attendance rate and rating by event category  [rptCategoryStats]
SELECT s.Category, COUNT(*) AS Events, SUM(s.RegisteredCount) AS Registrations, SUM(s.AttendedCount) AS Attended,
              ROUND(100 * SUM(s.AttendedCount) / NULLIF(SUM(s.RegisteredCount), 0), 1) AS AttendanceRatePct,
              ROUND(AVG(s.AverageRating), 2) AS AvgRating
       FROM vw_EventStatistics s WHERE s.Status = 'Completed' GROUP BY s.Category ORDER BY Events DESC;

-- Q111  Budget: allocated vs spent per club  [rptBudgetByClub]
SELECT * FROM vw_BudgetUtilization WHERE FiscalYear = ? ORDER BY UtilizationPct DESC;

-- Q112  Budget: approved spending per expense category  [rptSpendingByCategory]
SELECT Category, COUNT(*) AS Requests, SUM(Status = 'Approved') AS Approved, SUM(Status = 'Rejected') AS Rejected,
              COALESCE(SUM(CASE WHEN Status = 'Approved' THEN Amount END), 0) AS ApprovedAmount
       FROM ExpenseRequest WHERE FiscalYear = ? GROUP BY Category ORDER BY ApprovedAmount DESC;

-- Q113  Venue usage: confirmed bookings and booked hours  [rptVenueUsage]
SELECT * FROM vw_VenueUsage ORDER BY BookedHours DESC;

-- Q114  Top 10 students by activity points  [rptTopStudents]
SELECT * FROM vw_StudentActivityPoints ORDER BY ActivityPoints DESC, StudentName LIMIT 10;

-- Q115  Student participation by major  [rptParticipationByMajor]
SELECT s.Major, COUNT(*) AS Students,
              SUM(EXISTS (SELECT 1 FROM Membership m WHERE m.StudentID = s.UserID AND m.Status = 'Active')) AS InClubs,
              ROUND(AVG(p.ActivityPoints), 1) AS AvgPoints
       FROM Student s JOIN vw_StudentActivityPoints p ON p.StudentID = s.UserID GROUP BY s.Major ORDER BY AvgPoints DESC;
