// Every SQL statement used by the application, in one place.
// Each entry: area, title, SQL. Parameters use "?" placeholders and are
// always bound by the driver (no string concatenation of user input).
// "dotnet run -- export-queries" writes this list to
// database/mysql/03_application_queries.sql (Phase 1 deliverable).
namespace CampusClub.Data;

public sealed record Query(string Name, string Area, string Title, string Sql);

public static class Queries
{
    public static readonly IReadOnlyList<Query> All = new List<Query>
    {
        new("userByUsername", "Accounts", "Find an account by username (login)", """
SELECT UserID, Username, PasswordHash, FirstName, LastName, Email, UserType, AccountStatus, MustChangePassword
          FROM Users WHERE Username = ?
"""),
        new("userById", "Accounts", "Load an account by id", """
SELECT UserID, Username, PasswordHash, FirstName, LastName, Email, Phone, UserType, AccountStatus,
                 MustChangePassword, CreatedAt, LastLoginAt
          FROM Users WHERE UserID = ?
"""),
        new("userTouchLogin", "Accounts", "Record the time of the last login", """
UPDATE Users SET LastLoginAt = NOW() WHERE UserID = ?
"""),
        new("userInsert", "Accounts", "Create an account (superclass row)", """
INSERT INTO Users (Username, PasswordHash, FirstName, LastName, Email, Phone, UserType, MustChangePassword)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?)
"""),
        new("studentInsert", "Accounts", "Create the Student subclass row (sign-up)", """
INSERT INTO Student (UserID, StudentNumber, Major, AcademicYear, EnrollmentDate) VALUES (?, ?, ?, ?, ?)
"""),
        new("adminInsert", "Accounts", "Create the Admin subclass row (admin creates admin)", """
INSERT INTO Admin (UserID, Position, Office, CreatedByAdminID) VALUES (?, ?, ?, ?)
"""),
        new("advisorInsert", "Accounts", "Create the FacultyAdvisor subclass row", """
INSERT INTO FacultyAdvisor (UserID, StaffNumber, Title, Department, OfficeLocation) VALUES (?, ?, ?, ?, ?)
"""),
        new("userUpdatePassword", "Accounts", "Change password", """
UPDATE Users SET PasswordHash = ?, MustChangePassword = 0 WHERE UserID = ?
"""),
        new("userUpdateProfile", "Accounts", "Update own contact details", """
UPDATE Users SET FirstName = ?, LastName = ?, Email = ?, Phone = ? WHERE UserID = ?
"""),
        new("studentProfile", "Accounts", "Student details for the profile page", """
SELECT StudentNumber, Major, AcademicYear, EnrollmentDate FROM Student WHERE UserID = ?
"""),
        new("advisorProfile", "Accounts", "Advisor details for the profile page", """
SELECT StaffNumber, Title, Department, OfficeLocation FROM FacultyAdvisor WHERE UserID = ?
"""),
        new("adminProfile", "Accounts", "Admin details for the profile page", """
SELECT a.Position, a.Office, CONCAT(c.FirstName, ' ', c.LastName) AS CreatedBy
          FROM Admin a LEFT JOIN Users c ON c.UserID = a.CreatedByAdminID WHERE a.UserID = ?
"""),
        new("leaderClubs", "Accounts", "Clubs in which a student holds an active board role (Club Leader)", """
SELECT c.ClubID, c.Name, m.Role
          FROM Membership m JOIN Club c ON c.ClubID = m.ClubID
          WHERE m.StudentID = ? AND m.Status = 'Active' AND m.Role <> 'Member' AND c.Status = 'Active'
          ORDER BY c.Name
"""),
        new("browseClubs", "Student", "Search and browse active clubs (name, category, activity level)", """
SELECT c.ClubID, c.Name, c.Category, c.Description, c.MeetingSchedule, s.MemberCount, s.EventCount, s.LastEventDate,
                 (SELECT m.Status FROM Membership m WHERE m.ClubID = c.ClubID AND m.StudentID = ?) AS MyStatus
          FROM Club c JOIN vw_ClubSummary s ON s.ClubID = c.ClubID
          WHERE c.Status = 'Active' AND (? = '' OR c.Name LIKE CONCAT('%', ?, '%') OR c.Description LIKE CONCAT('%', ?, '%'))
            AND (? = '' OR c.Category = ?)
          ORDER BY CASE WHEN ? = 'activity' THEN s.EventCount END DESC,
                   CASE WHEN ? = 'members' THEN s.MemberCount END DESC, c.Name
"""),
        new("clubDetail", "Student", "Club details with advisor and statistics", """
SELECT c.*, s.MemberCount, s.EventCount, s.LastEventDate,
                 CONCAT(au.FirstName, ' ', au.LastName) AS AdvisorName, fa.Title AS AdvisorTitle,
                 CONCAT(fu.FirstName, ' ', fu.LastName) AS FounderName,
                 (SELECT ROUND(AVG(f.Rating), 2) FROM Feedback f JOIN Event e ON e.EventID = f.EventID WHERE e.ClubID = c.ClubID) AS AvgRating
          FROM Club c JOIN vw_ClubSummary s ON s.ClubID = c.ClubID
          LEFT JOIN Users au ON au.UserID = c.AdvisorID
          LEFT JOIN FacultyAdvisor fa ON fa.UserID = c.AdvisorID
          JOIN Users fu ON fu.UserID = c.FounderStudentID
          WHERE c.ClubID = ?
"""),
        new("clubBoard", "Student", "Board members of a club", """
SELECT CONCAT(u.FirstName, ' ', u.LastName) AS Name, m.Role
          FROM Membership m JOIN Users u ON u.UserID = m.StudentID
          WHERE m.ClubID = ? AND m.Status = 'Active' AND m.Role <> 'Member'
          ORDER BY FIELD(m.Role, 'President', 'VicePresident', 'Treasurer', 'Secretary')
"""),
        new("clubUpcomingEvents", "Student", "Upcoming approved events of a club", """
SELECT s.EventID, s.Title, s.Category, s.StartDateTime, e.EndDateTime, s.Capacity, s.RegisteredCount
          FROM vw_EventStatistics s JOIN Event e ON e.EventID = s.EventID
          WHERE s.ClubID = ? AND s.Status = 'Approved' AND s.StartDateTime >= NOW()
          ORDER BY s.StartDateTime
"""),
        new("myMembership", "Student", "My membership record in a club", """
SELECT * FROM Membership WHERE StudentID = ? AND ClubID = ?
"""),
        new("membershipApply", "Student", "Apply to join a club (new application)", """
INSERT INTO Membership (StudentID, ClubID, Role, Status, ApplicationDate) VALUES (?, ?, 'Member', 'Pending', CURDATE())
"""),
        new("membershipReapply", "Student", "Re-apply after withdrawal or rejection (re-activates the same record)", """
UPDATE Membership SET Status = 'Pending', Role = 'Member', ApplicationDate = CURDATE(), JoinDate = NULL
          WHERE StudentID = ? AND ClubID = ? AND Status IN ('Withdrawn', 'Rejected', 'Removed')
"""),
        new("membershipWithdraw", "Student", "Withdraw an application or a membership", """
UPDATE Membership SET Status = 'Withdrawn', Role = 'Member'
          WHERE StudentID = ? AND ClubID = ? AND Status IN ('Pending', 'Active')
"""),
        new("clubRequestInsert", "Student", "Submit a request to found a new club", """
INSERT INTO Club (Name, Category, Description, MeetingSchedule, ContactEmail, Status, FounderStudentID)
          VALUES (?, ?, ?, ?, ?, 'Pending', ?)
"""),
        new("myClubRequests", "Student", "Club founding requests I submitted", """
SELECT ClubID, Name, Category, Status, RequestDate, ApprovalDecisionDate FROM Club WHERE FounderStudentID = ? ORDER BY RequestDate DESC
"""),
        new("browseEvents", "Student", "Browse upcoming approved events filtered by date, club and category", """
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
          ORDER BY s.StartDateTime
"""),
        new("eventDetail", "Student", "Event details with club, venue, seats and rating", """
SELECT e.*, c.Name AS ClubName, c.AdvisorID, s.RegisteredCount, s.AttendedCount, s.AttendanceRatePct, s.AverageRating, s.FeedbackCount,
                 v.Name AS VenueName, v.Building, v.RoomNumber, b.StartTime AS BookingStart, b.EndTime AS BookingEnd,
                 CONCAT(cu.FirstName, ' ', cu.LastName) AS CreatedByName, CONCAT(au.FirstName, ' ', au.LastName) AS ApprovedByName
          FROM Event e JOIN Club c ON c.ClubID = e.ClubID
          JOIN vw_EventStatistics s ON s.EventID = e.EventID
          LEFT JOIN VenueBooking b ON b.EventID = e.EventID AND b.Status = 'Confirmed'
          LEFT JOIN Venue v ON v.VenueID = b.VenueID
          LEFT JOIN Users cu ON cu.UserID = e.CreatedByStudentID
          LEFT JOIN Users au ON au.UserID = e.ApprovedByAdvisorID
          WHERE e.EventID = ?
"""),
        new("myRegistration", "Student", "My registration for an event", """
SELECT * FROM Registration WHERE StudentID = ? AND EventID = ?
"""),
        new("registrationInsert", "Student", "Register for an event (trigger checks approval and capacity)", """
INSERT INTO Registration (StudentID, EventID) VALUES (?, ?)
"""),
        new("registrationReactivate", "Student", "Register again after cancelling", """
UPDATE Registration SET Status = 'Registered', RegisteredAt = NOW() WHERE StudentID = ? AND EventID = ? AND Status = 'Cancelled'
"""),
        new("registrationCancel", "Student", "Cancel my registration (frees a seat)", """
UPDATE Registration r JOIN Event e ON e.EventID = r.EventID
          SET r.Status = 'Cancelled'
          WHERE r.StudentID = ? AND r.EventID = ? AND r.Status = 'Registered' AND e.StartDateTime > NOW()
"""),
        new("myFeedback", "Student", "My feedback on an event", """
SELECT * FROM Feedback WHERE StudentID = ? AND EventID = ?
"""),
        new("feedbackUpsert", "Student", "Rate and comment on an attended event (trigger: attendees only)", """
INSERT INTO Feedback (StudentID, EventID, Rating, Comment) VALUES (?, ?, ?, ?)
          ON DUPLICATE KEY UPDATE Rating = VALUES(Rating), Comment = VALUES(Comment), SubmittedAt = NOW()
"""),
        new("eventFeedbackList", "Student", "Feedback comments of an event", """
SELECT f.Rating, f.Comment, f.SubmittedAt, CONCAT(u.FirstName, ' ', u.LastName) AS StudentName
          FROM Feedback f JOIN Users u ON u.UserID = f.StudentID WHERE f.EventID = ? ORDER BY f.SubmittedAt DESC
"""),
        new("myActivityPoints", "Student", "My activity points (derived attribute view)", """
SELECT p.*, (SELECT COUNT(*) + 1 FROM vw_StudentActivityPoints x WHERE x.ActivityPoints > p.ActivityPoints) AS CampusRank,
                 (SELECT COUNT(*) FROM Student) AS StudentCount
          FROM vw_StudentActivityPoints p WHERE p.StudentID = ?
"""),
        new("myMemberships", "Student", "Participation history: my clubs", """
SELECT c.ClubID, c.Name, c.Category, m.Role, m.Status, m.ApplicationDate, m.JoinDate
          FROM Membership m JOIN Club c ON c.ClubID = m.ClubID WHERE m.StudentID = ?
          ORDER BY FIELD(m.Status, 'Active', 'Pending', 'Withdrawn', 'Rejected', 'Removed'), c.Name
"""),
        new("myRegistrations", "Student", "Participation history: my events", """
SELECT e.EventID, e.Title, c.Name AS ClubName, e.StartDateTime, e.Status AS EventStatus, r.Status, r.AttendanceStatus,
                 f.Rating AS MyRating
          FROM Registration r JOIN Event e ON e.EventID = r.EventID JOIN Club c ON c.ClubID = e.ClubID
          LEFT JOIN Feedback f ON f.StudentID = r.StudentID AND f.EventID = r.EventID
          WHERE r.StudentID = ? ORDER BY e.StartDateTime DESC
"""),
        new("myUpcoming", "Student", "My upcoming registered events", """
SELECT e.EventID, e.Title, c.Name AS ClubName, e.StartDateTime, v.Name AS VenueName
          FROM Registration r JOIN Event e ON e.EventID = r.EventID JOIN Club c ON c.ClubID = e.ClubID
          LEFT JOIN VenueBooking b ON b.EventID = e.EventID AND b.Status = 'Confirmed'
          LEFT JOIN Venue v ON v.VenueID = b.VenueID
          WHERE r.StudentID = ? AND r.Status = 'Registered' AND e.Status = 'Approved' AND e.EndDateTime >= NOW()
          ORDER BY e.StartDateTime LIMIT 5
"""),
        new("pendingFeedback", "Student", "Attended events I have not rated yet", """
SELECT e.EventID, e.Title, e.StartDateTime FROM Registration r JOIN Event e ON e.EventID = r.EventID
          WHERE r.StudentID = ? AND r.AttendanceStatus = 'Attended'
            AND NOT EXISTS (SELECT 1 FROM Feedback f WHERE f.StudentID = r.StudentID AND f.EventID = r.EventID)
          ORDER BY e.StartDateTime DESC
"""),
        new("studentAnnouncements", "Student", "Announcements for a student (admin, joined clubs, registered events) with read status", """
SELECT a.AnnouncementID, a.Title, a.Body, a.Audience, a.PublishedAt, c.Name AS ClubName, e.Title AS EventTitle,
                 CONCAT(u.FirstName, ' ', u.LastName) AS AuthorName, ar.ReadAt
          FROM Announcement a JOIN Users u ON u.UserID = a.AuthorUserID
          LEFT JOIN Club c ON c.ClubID = a.ClubID LEFT JOIN Event e ON e.EventID = a.EventID
          LEFT JOIN AnnouncementRead ar ON ar.AnnouncementID = a.AnnouncementID AND ar.StudentID = ?
          WHERE a.Audience IN ('Everyone', 'AllStudents')
             OR (a.Audience = 'AllClubLeaders' AND EXISTS (SELECT 1 FROM Membership m WHERE m.StudentID = ? AND m.Status = 'Active' AND m.Role <> 'Member'))
             OR (a.Audience = 'ClubMembers' AND EXISTS (SELECT 1 FROM Membership m WHERE m.StudentID = ? AND m.ClubID = a.ClubID AND m.Status = 'Active'))
             OR (a.Audience = 'EventRegistrants' AND EXISTS (SELECT 1 FROM Registration r WHERE r.StudentID = ? AND r.EventID = a.EventID))
          ORDER BY a.PublishedAt DESC
"""),
        new("markRead", "Student", "Mark an announcement as read", """
INSERT IGNORE INTO AnnouncementRead (StudentID, AnnouncementID) VALUES (?, ?)
"""),
        new("staffAnnouncements", "Accounts", "Announcements visible to advisors and admins", """
SELECT a.AnnouncementID, a.Title, a.Body, a.Audience, a.PublishedAt, c.Name AS ClubName, e.Title AS EventTitle,
                 CONCAT(u.FirstName, ' ', u.LastName) AS AuthorName, NULL AS ReadAt
          FROM Announcement a JOIN Users u ON u.UserID = a.AuthorUserID
          LEFT JOIN Club c ON c.ClubID = a.ClubID LEFT JOIN Event e ON e.EventID = a.EventID
          WHERE ? = 'Admin' OR a.Audience = 'Everyone'
             OR (a.ClubID IN (SELECT ClubID FROM Club WHERE AdvisorID = ?))
             OR (a.EventID IN (SELECT e2.EventID FROM Event e2 JOIN Club c2 ON c2.ClubID = e2.ClubID WHERE c2.AdvisorID = ?))
          ORDER BY a.PublishedAt DESC LIMIT 100
"""),
        new("leaderCheck", "Club Leader", "Is the student an active board member of this active club?", """
SELECT m.Role, c.Name, c.Status FROM Membership m JOIN Club c ON c.ClubID = m.ClubID
          WHERE m.StudentID = ? AND m.ClubID = ? AND m.Status = 'Active' AND m.Role <> 'Member' AND c.Status = 'Active'
"""),
        new("clubStats", "Club Leader", "Club statistics: members, events, attendance, rating, pending items", """
SELECT s.MemberCount, s.EventCount,
                 (SELECT COUNT(*) FROM Membership m WHERE m.ClubID = ? AND m.Status = 'Pending') AS PendingApplications,
                 (SELECT ROUND(100 * SUM(r.AttendanceStatus = 'Attended') / NULLIF(SUM(r.Status = 'Registered'), 0), 1)
                    FROM Registration r JOIN Event e ON e.EventID = r.EventID WHERE e.ClubID = ? AND e.Status = 'Completed') AS AttendanceRatePct,
                 (SELECT ROUND(AVG(f.Rating), 2) FROM Feedback f JOIN Event e ON e.EventID = f.EventID WHERE e.ClubID = ?) AS AvgRating,
                 (SELECT COUNT(*) FROM Event e WHERE e.ClubID = ? AND e.Status = 'Proposed') AS ProposedEvents
          FROM vw_ClubSummary s WHERE s.ClubID = ?
"""),
        new("clubUpdateProfile", "Club Leader", "Update the club profile", """
UPDATE Club SET Description = ?, Category = ?, MeetingSchedule = ?, ContactEmail = ? WHERE ClubID = ?
"""),
        new("clubMembers", "Club Leader", "Members and applications of a club", """
SELECT m.StudentID, CONCAT(u.FirstName, ' ', u.LastName) AS Name, u.Email, s.Major, s.AcademicYear,
                 m.Role, m.Status, m.ApplicationDate, m.JoinDate
          FROM Membership m JOIN Users u ON u.UserID = m.StudentID JOIN Student s ON s.UserID = m.StudentID
          WHERE m.ClubID = ? AND m.Status IN ('Active', 'Pending')
          ORDER BY m.Status = 'Pending' DESC, FIELD(m.Role, 'President', 'VicePresident', 'Treasurer', 'Secretary', 'Member'), Name
"""),
        new("membershipDecide", "Club Leader", "Accept or reject a pending application", """
UPDATE Membership SET Status = ?, JoinDate = IF(? = 'Active', CURDATE(), NULL)
          WHERE ClubID = ? AND StudentID = ? AND Status = 'Pending'
"""),
        new("membershipSetRole", "Club Leader", "Assign a board role (unique index: one active President)", """
UPDATE Membership SET Role = ? WHERE ClubID = ? AND StudentID = ? AND Status = 'Active'
"""),
        new("membershipRemove", "Club Leader", "Remove a member from the club", """
UPDATE Membership SET Status = 'Removed', Role = 'Member' WHERE ClubID = ? AND StudentID = ? AND Status = 'Active'
"""),
        new("clubEvents", "Club Leader", "All events of a club with statistics", """
SELECT s.*, e.EndDateTime, (SELECT b.Status FROM VenueBooking b WHERE b.EventID = s.EventID ORDER BY b.BookingID DESC LIMIT 1) AS BookingStatus
          FROM vw_EventStatistics s JOIN Event e ON e.EventID = s.EventID WHERE s.ClubID = ? ORDER BY s.StartDateTime DESC
"""),
        new("eventInsert", "Club Leader", "Create an event proposal", """
INSERT INTO Event (ClubID, CreatedByStudentID, Title, Description, Category, StartDateTime, EndDateTime, ExpectedAttendance, Capacity, Status)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'Proposed')
"""),
        new("eventUpdateProposal", "Club Leader", "Edit an event that is still a proposal", """
UPDATE Event SET Title = ?, Description = ?, Category = ?, StartDateTime = ?, EndDateTime = ?, ExpectedAttendance = ?, Capacity = ?
          WHERE EventID = ? AND ClubID = ? AND Status = 'Proposed'
"""),
        new("eventReschedule", "Club Leader", "Reschedule an approved event (needs approval again)", """
UPDATE Event SET StartDateTime = ?, EndDateTime = ?, Status = 'Proposed',
                 ApprovedByAdvisorID = NULL, ApprovalDecisionDate = NULL, ApprovalComment = NULL
          WHERE EventID = ? AND ClubID = ? AND Status = 'Approved'
"""),
        new("eventCancel", "Club Leader", "Cancel an event", """
UPDATE Event SET Status = 'Cancelled' WHERE EventID = ? AND ClubID = ? AND Status IN ('Proposed', 'Approved')
"""),
        new("eventComplete", "Club Leader", "Mark an event as completed after it ends", """
UPDATE Event SET Status = 'Completed' WHERE EventID = ? AND ClubID = ? AND Status = 'Approved' AND EndDateTime <= NOW()
"""),
        new("bookingsCancelForEvent", "Club Leader", "Release the venue bookings of a cancelled or rescheduled event", """
UPDATE VenueBooking SET Status = 'Cancelled', AdminNote = ? WHERE EventID = ? AND Status IN ('Requested', 'Confirmed')
"""),
        new("eventBookings", "Club Leader", "Venue bookings of an event", """
SELECT b.*, v.Name AS VenueName, v.Capacity AS VenueCapacity, CONCAT(au.FirstName, ' ', au.LastName) AS HandledByName
          FROM VenueBooking b JOIN Venue v ON v.VenueID = b.VenueID LEFT JOIN Users au ON au.UserID = b.HandledByAdminID
          WHERE b.EventID = ? ORDER BY b.BookingID DESC
"""),
        new("venuesForEvent", "Club Leader", "Active venues big enough for the event, with a free/busy flag for its time slot", """
SELECT v.VenueID, v.Name, v.VenueType, v.Building, v.Capacity,
                 GROUP_CONCAT(f.Facility ORDER BY f.Facility SEPARATOR ', ') AS Facilities,
                 EXISTS (SELECT 1 FROM VenueBooking b WHERE b.VenueID = v.VenueID AND b.Status = 'Confirmed'
                         AND b.StartTime < ? AND ? < b.EndTime) AS Busy
          FROM Venue v LEFT JOIN VenueFacility f ON f.VenueID = v.VenueID
          WHERE v.Status = 'Active' AND v.Capacity >= ?
          GROUP BY v.VenueID, v.Name, v.VenueType, v.Building, v.Capacity ORDER BY Busy, v.Capacity
"""),
        new("bookingInsert", "Club Leader", "Request a venue for an event (trigger checks the rules)", """
INSERT INTO VenueBooking (EventID, VenueID, RequestedByStudentID, StartTime, EndTime, Status) VALUES (?, ?, ?, ?, ?, 'Requested')
"""),
        new("eventRegistrants", "Club Leader", "Registered students of an event (attendance sheet)", """
SELECT r.StudentID, CONCAT(u.FirstName, ' ', u.LastName) AS Name, s.StudentNumber, r.Status, r.AttendanceStatus, r.RegisteredAt
          FROM Registration r JOIN Users u ON u.UserID = r.StudentID JOIN Student s ON s.UserID = r.StudentID
          WHERE r.EventID = ? ORDER BY r.Status, Name
"""),
        new("attendanceSet", "Club Leader", "Record attendance of one student", """
UPDATE Registration SET AttendanceStatus = ? WHERE EventID = ? AND StudentID = ? AND Status = 'Registered'
"""),
        new("clubBudgets", "Club Leader", "Budget utilization of a club (all fiscal years)", """
SELECT * FROM vw_BudgetUtilization WHERE ClubID = ? ORDER BY FiscalYear DESC
"""),
        new("clubExpenses", "Club Leader", "Expense requests of a club", """
SELECT x.*, e.Title AS EventTitle, CONCAT(su.FirstName, ' ', su.LastName) AS SubmittedByName,
                 CONCAT(ru.FirstName, ' ', ru.LastName) AS ReviewedByName
          FROM ExpenseRequest x JOIN Event e ON e.EventID = x.EventID JOIN Users su ON su.UserID = x.SubmittedByStudentID
          LEFT JOIN Users ru ON ru.UserID = x.ReviewedByAdvisorID
          WHERE x.ClubID = ? ORDER BY x.SubmittedAt DESC
"""),
        new("eventExpenses", "Club Leader", "Expense requests of one event", """
SELECT x.*, CONCAT(su.FirstName, ' ', su.LastName) AS SubmittedByName FROM ExpenseRequest x
          JOIN Users su ON su.UserID = x.SubmittedByStudentID WHERE x.EventID = ? ORDER BY x.SubmittedAt DESC
"""),
        new("expenseInsert", "Club Leader", "Submit an expense request for an event", """
INSERT INTO ExpenseRequest (EventID, ClubID, FiscalYear, SubmittedByStudentID, Amount, Category, Description) VALUES (?, ?, ?, ?, ?, ?, ?)
"""),
        new("budgetExists", "Club Leader", "Does the club have a budget for the fiscal year?", """
SELECT AllocatedAmount FROM Budget WHERE ClubID = ? AND FiscalYear = ?
"""),
        new("announcementInsert", "Club Leader", "Publish an announcement (club members, event registrants or campus-wide)", """
INSERT INTO Announcement (AuthorUserID, ClubID, EventID, Title, Body, Audience) VALUES (?, ?, ?, ?, ?, ?)
"""),
        new("clubAnnouncements", "Club Leader", "Announcements published for a club and its events", """
SELECT a.*, e.Title AS EventTitle, CONCAT(u.FirstName, ' ', u.LastName) AS AuthorName,
                 (SELECT COUNT(*) FROM AnnouncementRead r WHERE r.AnnouncementID = a.AnnouncementID) AS ReadCount
          FROM Announcement a JOIN Users u ON u.UserID = a.AuthorUserID LEFT JOIN Event e ON e.EventID = a.EventID
          WHERE a.ClubID = ? OR e.ClubID = ? ORDER BY a.PublishedAt DESC
"""),
        new("clubNotes", "Club Leader", "Advisor notes, remarks and warnings about a club", """
SELECT n.*, CONCAT(u.FirstName, ' ', u.LastName) AS AdvisorName FROM AdvisorNote n JOIN Users u ON u.UserID = n.AdvisorID
          WHERE n.ClubID = ? ORDER BY n.CreatedAt DESC
"""),
        new("clubMemberGrowth", "Club Leader", "Report: new members per month", """
SELECT DATE_FORMAT(JoinDate, '%Y-%m') AS Month, COUNT(*) AS NewMembers
          FROM Membership WHERE ClubID = ? AND JoinDate IS NOT NULL GROUP BY Month ORDER BY Month
"""),
        new("clubRatingDistribution", "Club Leader", "Report: distribution of ratings for the club events", """
SELECT f.Rating, COUNT(*) AS Votes FROM Feedback f JOIN Event e ON e.EventID = f.EventID
          WHERE e.ClubID = ? GROUP BY f.Rating ORDER BY f.Rating DESC
"""),
        new("advisorClubs", "Faculty Advisor", "Clubs supervised by the advisor with activity summary", """
SELECT s.*, c.MeetingSchedule,
                 (SELECT COUNT(*) FROM Event e WHERE e.ClubID = s.ClubID AND e.Status = 'Proposed') AS PendingEvents,
                 (SELECT COUNT(*) FROM ExpenseRequest x WHERE x.ClubID = s.ClubID AND x.Status = 'Pending') AS PendingExpenses,
                 (SELECT ROUND(AVG(f.Rating), 2) FROM Feedback f JOIN Event e ON e.EventID = f.EventID WHERE e.ClubID = s.ClubID) AS AvgRating
          FROM vw_ClubSummary s JOIN Club c ON c.ClubID = s.ClubID WHERE c.AdvisorID = ? ORDER BY s.Name
"""),
        new("advisorPendingEvents", "Faculty Advisor", "Event proposals waiting for the advisor", """
SELECT e.*, c.Name AS ClubName, CONCAT(u.FirstName, ' ', u.LastName) AS CreatedByName,
                 (SELECT v.Name FROM VenueBooking b JOIN Venue v ON v.VenueID = b.VenueID WHERE b.EventID = e.EventID
                   AND b.Status IN ('Requested', 'Confirmed') ORDER BY b.BookingID DESC LIMIT 1) AS VenueName
          FROM Event e JOIN Club c ON c.ClubID = e.ClubID LEFT JOIN Users u ON u.UserID = e.CreatedByStudentID
          WHERE c.AdvisorID = ? AND e.Status = 'Proposed' ORDER BY e.StartDateTime
"""),
        new("advisorDecidedEvents", "Faculty Advisor", "Event decisions made by the advisor", """
SELECT e.EventID, e.Title, c.Name AS ClubName, e.StartDateTime, e.Status, e.ApprovalDecisionDate, e.ApprovalComment
          FROM Event e JOIN Club c ON c.ClubID = e.ClubID WHERE e.ApprovedByAdvisorID = ? ORDER BY e.ApprovalDecisionDate DESC LIMIT 30
"""),
        new("eventDecide", "Faculty Advisor", "Approve or reject an event proposal (trigger: only the club advisor)", """
UPDATE Event SET Status = ?, ApprovedByAdvisorID = ?, ApprovalDecisionDate = NOW(), ApprovalComment = ?
          WHERE EventID = ? AND Status = 'Proposed'
"""),
        new("advisorPendingExpenses", "Faculty Advisor", "Expense requests waiting for the advisor, with remaining budget", """
SELECT x.*, e.Title AS EventTitle, c.Name AS ClubName, CONCAT(u.FirstName, ' ', u.LastName) AS SubmittedByName,
                 bu.AllocatedAmount, bu.SpentAmount, bu.RemainingAmount
          FROM ExpenseRequest x JOIN Event e ON e.EventID = x.EventID JOIN Club c ON c.ClubID = x.ClubID
          JOIN Users u ON u.UserID = x.SubmittedByStudentID
          JOIN vw_BudgetUtilization bu ON bu.ClubID = x.ClubID AND bu.FiscalYear = x.FiscalYear
          WHERE c.AdvisorID = ? AND x.Status = 'Pending' ORDER BY x.SubmittedAt
"""),
        new("advisorDecidedExpenses", "Faculty Advisor", "Expense decisions made by the advisor", """
SELECT x.ExpenseID, x.Amount, x.Category, x.Status, x.DecisionDate, x.Justification, e.Title AS EventTitle, c.Name AS ClubName
          FROM ExpenseRequest x JOIN Event e ON e.EventID = x.EventID JOIN Club c ON c.ClubID = x.ClubID
          WHERE x.ReviewedByAdvisorID = ? ORDER BY x.DecisionDate DESC LIMIT 30
"""),
        new("expenseDecide", "Faculty Advisor", "Approve or reject an expense (trigger: club advisor, budget ceiling)", """
UPDATE ExpenseRequest SET Status = ?, ReviewedByAdvisorID = ?, DecisionDate = NOW(), Justification = ?
          WHERE ExpenseID = ? AND Status = 'Pending'
"""),
        new("advisorFeedback", "Faculty Advisor", "Feedback and ratings for the supervised clubs", """
SELECT s.EventID, s.Title, s.ClubName, s.StartDateTime, s.RegisteredCount, s.AttendedCount, s.AttendanceRatePct,
                 s.AverageRating, s.FeedbackCount
          FROM vw_EventStatistics s JOIN Club c ON c.ClubID = s.ClubID
          WHERE c.AdvisorID = ? AND s.Status = 'Completed' ORDER BY s.StartDateTime DESC
"""),
        new("advisorBudgets", "Faculty Advisor", "Budget consumption of the supervised clubs", """
SELECT bu.* FROM vw_BudgetUtilization bu JOIN Club c ON c.ClubID = bu.ClubID WHERE c.AdvisorID = ? ORDER BY bu.FiscalYear DESC, bu.UtilizationPct DESC
"""),
        new("noteInsert", "Faculty Advisor", "Write a note, remark or warning (trigger: club advisor only)", """
INSERT INTO AdvisorNote (AdvisorID, ClubID, NoteType, Content) VALUES (?, ?, ?, ?)
"""),
        new("advisorIsClubAdvisor", "Faculty Advisor", "Is the advisor the current advisor of the club?", """
SELECT ClubID, Name FROM Club WHERE ClubID = ? AND AdvisorID = ?
"""),
        new("clubActiveMembers", "Faculty Advisor", "Active members of a supervised club", """
SELECT CONCAT(u.FirstName, ' ', u.LastName) AS Name, s.Major, m.Role, m.JoinDate,
                 p.ActivityPoints
          FROM Membership m JOIN Users u ON u.UserID = m.StudentID JOIN Student s ON s.UserID = m.StudentID
          JOIN vw_StudentActivityPoints p ON p.StudentID = m.StudentID
          WHERE m.ClubID = ? AND m.Status = 'Active'
          ORDER BY FIELD(m.Role, 'President', 'VicePresident', 'Treasurer', 'Secretary', 'Member'), Name
"""),
        new("adminUsers", "Admin", "Search accounts by name/username, type and status", """
SELECT u.UserID, u.Username, CONCAT(u.FirstName, ' ', u.LastName) AS Name, u.Email, u.UserType, u.AccountStatus,
                 u.CreatedAt, u.LastLoginAt
          FROM Users u
          WHERE (? = '' OR u.Username LIKE CONCAT('%', ?, '%') OR CONCAT(u.FirstName, ' ', u.LastName) LIKE CONCAT('%', ?, '%'))
            AND (? = '' OR u.UserType = ?) AND (? = '' OR u.AccountStatus = ?)
          ORDER BY u.UserType, u.LastName, u.FirstName
"""),
        new("userSetStatus", "Admin", "Activate or deactivate an account", """
UPDATE Users SET AccountStatus = ? WHERE UserID = ?
"""),
        new("advisorsList", "Admin", "Faculty advisors (for the advisor drop-down) with their club load", """
SELECT u.UserID, CONCAT(fa.Title, ' ', u.FirstName, ' ', u.LastName) AS Name, fa.Department,
                 (SELECT COUNT(*) FROM Club c WHERE c.AdvisorID = u.UserID AND c.Status IN ('Active', 'Suspended')) AS ClubCount
          FROM FacultyAdvisor fa JOIN Users u ON u.UserID = fa.UserID WHERE u.AccountStatus = 'Active' ORDER BY u.LastName
"""),
        new("adminClubs", "Admin", "All clubs with status, advisor and activity", """
SELECT c.ClubID, c.Name, c.Category, c.Status, c.RequestDate, s.MemberCount, s.EventCount,
                 CONCAT(au.FirstName, ' ', au.LastName) AS AdvisorName, CONCAT(fu.FirstName, ' ', fu.LastName) AS FounderName
          FROM Club c JOIN vw_ClubSummary s ON s.ClubID = c.ClubID
          LEFT JOIN Users au ON au.UserID = c.AdvisorID JOIN Users fu ON fu.UserID = c.FounderStudentID
          WHERE (? = '' OR c.Status = ?) ORDER BY FIELD(c.Status, 'Pending', 'Active', 'Suspended', 'Closed', 'Rejected'), c.Name
"""),
        new("clubDecide", "Admin", "Approve or reject a club founding request", """
UPDATE Club SET Status = ?, ApprovedByAdminID = ?, ApprovalDecisionDate = CURDATE() WHERE ClubID = ? AND Status = 'Pending'
"""),
        new("founderBecomesPresident", "Admin", "On approval the founder becomes the first President", """
INSERT INTO Membership (StudentID, ClubID, Role, Status, ApplicationDate, JoinDate)
          SELECT FounderStudentID, ClubID, 'President', 'Active', CURDATE(), CURDATE() FROM Club WHERE ClubID = ?
          ON DUPLICATE KEY UPDATE Role = 'President', Status = 'Active', JoinDate = CURDATE()
"""),
        new("clubSetStatus", "Admin", "Suspend, close or reactivate a club", """
UPDATE Club SET Status = ? WHERE ClubID = ? AND Status IN ('Active', 'Suspended')
"""),
        new("clubAssignAdvisor", "Admin", "Assign or reassign the faculty advisor of a club", """
UPDATE Club SET AdvisorID = ?, AdvisorAssignedDate = CURDATE() WHERE ClubID = ?
"""),
        new("adminBudgets", "Admin", "Budgets of all clubs for a fiscal year (allocated vs spent)", """
SELECT c.ClubID, c.Name AS ClubName, c.Status, bu.AllocatedAmount, bu.SpentAmount, bu.PendingAmount, bu.RemainingAmount,
                 bu.UtilizationPct, b.Notes, b.LastAdjustedAt, CONCAT(au.FirstName, ' ', au.LastName) AS AllocatedBy
          FROM Club c LEFT JOIN vw_BudgetUtilization bu ON bu.ClubID = c.ClubID AND bu.FiscalYear = ?
          LEFT JOIN Budget b ON b.ClubID = c.ClubID AND b.FiscalYear = ?
          LEFT JOIN Users au ON au.UserID = b.AllocatedByAdminID
          WHERE c.Status IN ('Active', 'Suspended') ORDER BY c.Name
"""),
        new("budgetInsert", "Admin", "Allocate a yearly budget to a club", """
INSERT INTO Budget (ClubID, FiscalYear, AllocatedAmount, AllocatedByAdminID, Notes) VALUES (?, ?, ?, ?, ?)
"""),
        new("budgetAdjust", "Admin", "Adjust an allocation (trigger: not below approved spending)", """
UPDATE Budget SET AllocatedAmount = ?, AllocatedByAdminID = ?, LastAdjustedAt = NOW(), Notes = ? WHERE ClubID = ? AND FiscalYear = ?
"""),
        new("budgetYears", "Admin", "Fiscal years that have budgets", """
SELECT DISTINCT FiscalYear FROM Budget ORDER BY FiscalYear DESC
"""),
        new("adminVenues", "Admin", "Venues with facilities and usage", """
SELECT v.*, u.ConfirmedBookings, u.BookedHours,
                 (SELECT GROUP_CONCAT(f.Facility ORDER BY f.Facility SEPARATOR ', ') FROM VenueFacility f WHERE f.VenueID = v.VenueID) AS Facilities
          FROM Venue v JOIN vw_VenueUsage u ON u.VenueID = v.VenueID ORDER BY v.Status, v.Name
"""),
        new("venueById", "Admin", "Load a venue", """
SELECT v.*, (SELECT GROUP_CONCAT(f.Facility ORDER BY f.Facility SEPARATOR ', ') FROM VenueFacility f WHERE f.VenueID = v.VenueID) AS Facilities
          FROM Venue v WHERE v.VenueID = ?
"""),
        new("venueInsert", "Admin", "Add a venue", """
INSERT INTO Venue (Name, VenueType, Building, RoomNumber, Capacity) VALUES (?, ?, ?, ?, ?)
"""),
        new("venueUpdate", "Admin", "Edit a venue", """
UPDATE Venue SET Name = ?, VenueType = ?, Building = ?, RoomNumber = ?, Capacity = ? WHERE VenueID = ?
"""),
        new("venueSetStatus", "Admin", "Retire or reactivate a venue", """
UPDATE Venue SET Status = ? WHERE VenueID = ?
"""),
        new("venueFacilitiesClear", "Admin", "Replace the facilities of a venue (1/2: delete)", """
DELETE FROM VenueFacility WHERE VenueID = ?
"""),
        new("venueFacilityInsert", "Admin", "Replace the facilities of a venue (2/2: insert)", """
INSERT INTO VenueFacility (VenueID, Facility) VALUES (?, ?)
"""),
        new("adminBookingQueue", "Admin", "Booking requests with conflicting confirmed bookings", """
SELECT b.*, v.Name AS VenueName, v.Capacity AS VenueCapacity, e.Title AS EventTitle, e.Capacity AS EventCapacity, e.Status AS EventStatus,
                 c.Name AS ClubName, CONCAT(u.FirstName, ' ', u.LastName) AS RequestedByName,
                 (SELECT GROUP_CONCAT(CONCAT(e2.Title, ' (', c2.Name, ')') SEPARATOR '; ')
                    FROM VenueBooking b2 JOIN Event e2 ON e2.EventID = b2.EventID JOIN Club c2 ON c2.ClubID = e2.ClubID
                   WHERE b2.VenueID = b.VenueID AND b2.Status = 'Confirmed' AND b2.BookingID <> b.BookingID
                     AND b2.StartTime < b.EndTime AND b.StartTime < b2.EndTime) AS Conflicts
          FROM VenueBooking b JOIN Venue v ON v.VenueID = b.VenueID JOIN Event e ON e.EventID = b.EventID
          JOIN Club c ON c.ClubID = e.ClubID LEFT JOIN Users u ON u.UserID = b.RequestedByStudentID
          WHERE b.Status = 'Requested' ORDER BY b.StartTime
"""),
        new("adminBookingsUpcoming", "Admin", "Upcoming confirmed bookings (venue calendar)", """
SELECT b.BookingID, b.StartTime, b.EndTime, v.Name AS VenueName, e.Title AS EventTitle, c.Name AS ClubName
          FROM VenueBooking b JOIN Venue v ON v.VenueID = b.VenueID JOIN Event e ON e.EventID = b.EventID JOIN Club c ON c.ClubID = e.ClubID
          WHERE b.Status = 'Confirmed' AND b.EndTime >= NOW() ORDER BY b.StartTime
"""),
        new("bookingById", "Admin", "Load a booking", """
SELECT * FROM VenueBooking WHERE BookingID = ?
"""),
        new("bookingDecide", "Admin", "Confirm or reject a booking request (trigger: no overlap, venue rules)", """
UPDATE VenueBooking SET Status = ?, HandledByAdminID = ?, HandledAt = NOW(), AdminNote = ? WHERE BookingID = ? AND Status = 'Requested'
"""),
        new("bookingOverrideConflicts", "Admin", "Override: mark conflicting confirmed bookings as Overridden", """
UPDATE VenueBooking SET Status = 'Overridden', HandledByAdminID = ?, HandledAt = NOW(), AdminNote = ?
          WHERE VenueID = ? AND Status = 'Confirmed' AND BookingID <> ? AND StartTime < ? AND ? < EndTime
"""),
        new("adminKpis", "Admin", "Campus-wide key figures", """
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
                 (SELECT COALESCE(SUM(SpentAmount), 0) FROM vw_BudgetUtilization WHERE FiscalYear = ?) AS Spent
"""),
        new("adminAnnouncements", "Admin", "Campus-wide announcements with read counts", """
SELECT a.*, CONCAT(u.FirstName, ' ', u.LastName) AS AuthorName,
                 (SELECT COUNT(*) FROM AnnouncementRead r WHERE r.AnnouncementID = a.AnnouncementID) AS ReadCount
          FROM Announcement a JOIN Users u ON u.UserID = a.AuthorUserID
          WHERE a.Audience IN ('Everyone', 'AllStudents', 'AllClubLeaders') ORDER BY a.PublishedAt DESC
"""),
        new("rptClubEngagement", "Reports", "Club engagement: members, events, attendance rate, rating, budget use", """
SELECT s.ClubID, s.Name, s.Category, s.Status, s.MemberCount, s.EventCount,
                 (SELECT ROUND(100 * SUM(r.AttendanceStatus = 'Attended') / NULLIF(SUM(r.Status = 'Registered'), 0), 1)
                    FROM Registration r JOIN Event e ON e.EventID = r.EventID WHERE e.ClubID = s.ClubID AND e.Status = 'Completed') AS AttendanceRatePct,
                 (SELECT ROUND(AVG(f.Rating), 2) FROM Feedback f JOIN Event e ON e.EventID = f.EventID WHERE e.ClubID = s.ClubID) AS AvgRating,
                 bu.UtilizationPct
          FROM vw_ClubSummary s LEFT JOIN vw_BudgetUtilization bu ON bu.ClubID = s.ClubID AND bu.FiscalYear = ?
          WHERE s.Status IN ('Active', 'Suspended') ORDER BY s.EventCount DESC, s.MemberCount DESC
"""),
        new("rptEventsPerMonth", "Reports", "Events, registrations and attendance per month", """
SELECT DATE_FORMAT(e.StartDateTime, '%Y-%m') AS Month, COUNT(*) AS Events,
                 COALESCE(SUM(s.RegisteredCount), 0) AS Registrations, COALESCE(SUM(s.AttendedCount), 0) AS Attended
          FROM Event e JOIN vw_EventStatistics s ON s.EventID = e.EventID
          WHERE e.Status IN ('Approved', 'Completed') GROUP BY Month ORDER BY Month
"""),
        new("rptCategoryStats", "Reports", "Attendance rate and rating by event category", """
SELECT s.Category, COUNT(*) AS Events, SUM(s.RegisteredCount) AS Registrations, SUM(s.AttendedCount) AS Attended,
                 ROUND(100 * SUM(s.AttendedCount) / NULLIF(SUM(s.RegisteredCount), 0), 1) AS AttendanceRatePct,
                 ROUND(AVG(s.AverageRating), 2) AS AvgRating
          FROM vw_EventStatistics s WHERE s.Status = 'Completed' GROUP BY s.Category ORDER BY Events DESC
"""),
        new("rptBudgetByClub", "Reports", "Budget: allocated vs spent per club", """
SELECT * FROM vw_BudgetUtilization WHERE FiscalYear = ? ORDER BY UtilizationPct DESC
"""),
        new("rptSpendingByCategory", "Reports", "Budget: approved spending per expense category", """
SELECT Category, COUNT(*) AS Requests, SUM(Status = 'Approved') AS Approved, SUM(Status = 'Rejected') AS Rejected,
                 COALESCE(SUM(CASE WHEN Status = 'Approved' THEN Amount END), 0) AS ApprovedAmount
          FROM ExpenseRequest WHERE FiscalYear = ? GROUP BY Category ORDER BY ApprovedAmount DESC
"""),
        new("rptVenueUsage", "Reports", "Venue usage: confirmed bookings and booked hours", """
SELECT * FROM vw_VenueUsage ORDER BY BookedHours DESC
"""),
        new("rptTopStudents", "Reports", "Top 10 students by activity points", """
SELECT * FROM vw_StudentActivityPoints ORDER BY ActivityPoints DESC, StudentName LIMIT 10
"""),
        new("rptParticipationByMajor", "Reports", "Student participation by major", """
SELECT s.Major, COUNT(*) AS Students,
                 SUM(EXISTS (SELECT 1 FROM Membership m WHERE m.StudentID = s.UserID AND m.Status = 'Active')) AS InClubs,
                 ROUND(AVG(p.ActivityPoints), 1) AS AvgPoints
          FROM Student s JOIN vw_StudentActivityPoints p ON p.StudentID = s.UserID GROUP BY s.Major ORDER BY AvgPoints DESC
"""),
    };

    private static readonly Dictionary<string, Query> ByName = All.ToDictionary(q => q.Name);

    public static Query Get(string name) =>
        ByName.TryGetValue(name, out var q) ? q : throw new KeyNotFoundException($"Unknown query: {name}");
}
