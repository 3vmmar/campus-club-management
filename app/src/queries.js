/*
 * Every SQL statement used by the application, in one place.
 * Each entry: { area, title, sql }.  Parameters use "?" placeholders and are
 * always bound by the driver (no string concatenation of user input).
 * tools/export_queries.js writes this file out as
 * database/mysql/03_application_queries.sql (Phase 1 deliverable).
 */
module.exports = {
  /* ================= Accounts & authentication ================= */
  userByUsername: { area: 'Accounts', title: 'Find an account by username (login)',
    sql: `SELECT UserID, Username, PasswordHash, FirstName, LastName, Email, UserType, AccountStatus, MustChangePassword
          FROM Users WHERE Username = ?` },
  userById: { area: 'Accounts', title: 'Load an account by id',
    sql: `SELECT UserID, Username, PasswordHash, FirstName, LastName, Email, Phone, UserType, AccountStatus,
                 MustChangePassword, CreatedAt, LastLoginAt
          FROM Users WHERE UserID = ?` },
  userTouchLogin: { area: 'Accounts', title: 'Record the time of the last login',
    sql: `UPDATE Users SET LastLoginAt = NOW() WHERE UserID = ?` },
  userInsert: { area: 'Accounts', title: 'Create an account (superclass row)',
    sql: `INSERT INTO Users (Username, PasswordHash, FirstName, LastName, Email, Phone, UserType, MustChangePassword)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?)` },
  studentInsert: { area: 'Accounts', title: 'Create the Student subclass row (sign-up)',
    sql: `INSERT INTO Student (UserID, StudentNumber, Major, AcademicYear, EnrollmentDate) VALUES (?, ?, ?, ?, ?)` },
  adminInsert: { area: 'Accounts', title: 'Create the Admin subclass row (admin creates admin)',
    sql: `INSERT INTO Admin (UserID, Position, Office, CreatedByAdminID) VALUES (?, ?, ?, ?)` },
  advisorInsert: { area: 'Accounts', title: 'Create the FacultyAdvisor subclass row',
    sql: `INSERT INTO FacultyAdvisor (UserID, StaffNumber, Title, Department, OfficeLocation) VALUES (?, ?, ?, ?, ?)` },
  userUpdatePassword: { area: 'Accounts', title: 'Change password',
    sql: `UPDATE Users SET PasswordHash = ?, MustChangePassword = 0 WHERE UserID = ?` },
  userUpdateProfile: { area: 'Accounts', title: 'Update own contact details',
    sql: `UPDATE Users SET FirstName = ?, LastName = ?, Email = ?, Phone = ? WHERE UserID = ?` },
  studentProfile: { area: 'Accounts', title: 'Student details for the profile page',
    sql: `SELECT StudentNumber, Major, AcademicYear, EnrollmentDate FROM Student WHERE UserID = ?` },
  advisorProfile: { area: 'Accounts', title: 'Advisor details for the profile page',
    sql: `SELECT StaffNumber, Title, Department, OfficeLocation FROM FacultyAdvisor WHERE UserID = ?` },
  adminProfile: { area: 'Accounts', title: 'Admin details for the profile page',
    sql: `SELECT a.Position, a.Office, CONCAT(c.FirstName, ' ', c.LastName) AS CreatedBy
          FROM Admin a LEFT JOIN Users c ON c.UserID = a.CreatedByAdminID WHERE a.UserID = ?` },
  leaderClubs: { area: 'Accounts', title: 'Clubs in which a student holds an active board role (Club Leader)',
    sql: `SELECT c.ClubID, c.Name, m.Role
          FROM Membership m JOIN Club c ON c.ClubID = m.ClubID
          WHERE m.StudentID = ? AND m.Status = 'Active' AND m.Role <> 'Member' AND c.Status = 'Active'
          ORDER BY c.Name` },

  /* ================= Student: clubs ================= */
  browseClubs: { area: 'Student', title: 'Search and browse active clubs (name, category, activity level)',
    sql: `SELECT c.ClubID, c.Name, c.Category, c.Description, c.MeetingSchedule, s.MemberCount, s.EventCount, s.LastEventDate,
                 (SELECT m.Status FROM Membership m WHERE m.ClubID = c.ClubID AND m.StudentID = ?) AS MyStatus
          FROM Club c JOIN vw_ClubSummary s ON s.ClubID = c.ClubID
          WHERE c.Status = 'Active' AND (? = '' OR c.Name LIKE CONCAT('%', ?, '%') OR c.Description LIKE CONCAT('%', ?, '%'))
            AND (? = '' OR c.Category = ?)
          ORDER BY CASE WHEN ? = 'activity' THEN s.EventCount END DESC,
                   CASE WHEN ? = 'members' THEN s.MemberCount END DESC, c.Name` },
  clubDetail: { area: 'Student', title: 'Club details with advisor and statistics',
    sql: `SELECT c.*, s.MemberCount, s.EventCount, s.LastEventDate,
                 CONCAT(au.FirstName, ' ', au.LastName) AS AdvisorName, fa.Title AS AdvisorTitle,
                 CONCAT(fu.FirstName, ' ', fu.LastName) AS FounderName,
                 (SELECT ROUND(AVG(f.Rating), 2) FROM Feedback f JOIN Event e ON e.EventID = f.EventID WHERE e.ClubID = c.ClubID) AS AvgRating
          FROM Club c JOIN vw_ClubSummary s ON s.ClubID = c.ClubID
          LEFT JOIN Users au ON au.UserID = c.AdvisorID
          LEFT JOIN FacultyAdvisor fa ON fa.UserID = c.AdvisorID
          JOIN Users fu ON fu.UserID = c.FounderStudentID
          WHERE c.ClubID = ?` },
  clubBoard: { area: 'Student', title: 'Board members of a club',
    sql: `SELECT CONCAT(u.FirstName, ' ', u.LastName) AS Name, m.Role
          FROM Membership m JOIN Users u ON u.UserID = m.StudentID
          WHERE m.ClubID = ? AND m.Status = 'Active' AND m.Role <> 'Member'
          ORDER BY FIELD(m.Role, 'President', 'VicePresident', 'Treasurer', 'Secretary')` },
  clubUpcomingEvents: { area: 'Student', title: 'Upcoming approved events of a club',
    sql: `SELECT s.EventID, s.Title, s.Category, s.StartDateTime, e.EndDateTime, s.Capacity, s.RegisteredCount
          FROM vw_EventStatistics s JOIN Event e ON e.EventID = s.EventID
          WHERE s.ClubID = ? AND s.Status = 'Approved' AND s.StartDateTime >= NOW()
          ORDER BY s.StartDateTime` },
  myMembership: { area: 'Student', title: 'My membership record in a club',
    sql: `SELECT * FROM Membership WHERE StudentID = ? AND ClubID = ?` },
  membershipApply: { area: 'Student', title: 'Apply to join a club (new application)',
    sql: `INSERT INTO Membership (StudentID, ClubID, Role, Status, ApplicationDate) VALUES (?, ?, 'Member', 'Pending', CURDATE())` },
  membershipReapply: { area: 'Student', title: 'Re-apply after withdrawal or rejection (re-activates the same record)',
    sql: `UPDATE Membership SET Status = 'Pending', Role = 'Member', ApplicationDate = CURDATE(), JoinDate = NULL
          WHERE StudentID = ? AND ClubID = ? AND Status IN ('Withdrawn', 'Rejected', 'Removed')` },
  membershipWithdraw: { area: 'Student', title: 'Withdraw an application or a membership',
    sql: `UPDATE Membership SET Status = 'Withdrawn', Role = 'Member'
          WHERE StudentID = ? AND ClubID = ? AND Status IN ('Pending', 'Active')` },
  clubRequestInsert: { area: 'Student', title: 'Submit a request to found a new club',
    sql: `INSERT INTO Club (Name, Category, Description, MeetingSchedule, ContactEmail, Status, FounderStudentID)
          VALUES (?, ?, ?, ?, ?, 'Pending', ?)` },
  myClubRequests: { area: 'Student', title: 'Club founding requests I submitted',
    sql: `SELECT ClubID, Name, Category, Status, RequestDate, ApprovalDecisionDate FROM Club WHERE FounderStudentID = ? ORDER BY RequestDate DESC` },

  /* ================= Student: events ================= */
  browseEvents: { area: 'Student', title: 'Browse upcoming approved events filtered by date, club and category',
    sql: `SELECT s.EventID, s.Title, s.ClubID, s.ClubName, s.Category, s.StartDateTime, s.Capacity, s.RegisteredCount,
                 e.EndDateTime, v.Name AS VenueName,
                 (SELECT r.Status FROM Registration r WHERE r.EventID = s.EventID AND r.StudentID = ?) AS MyStatus
          FROM vw_EventStatistics s JOIN Event e ON e.EventID = s.EventID
          LEFT JOIN VenueBooking b ON b.EventID = s.EventID AND b.Status = 'Confirmed'
          LEFT JOIN Venue v ON v.VenueID = b.VenueID
          WHERE s.Status = 'Approved' AND e.EndDateTime >= NOW()
            AND (? IS NULL OR s.StartDateTime >= ?) AND (? IS NULL OR s.StartDateTime < DATE_ADD(?, INTERVAL 1 DAY))
            AND (? = 0 OR s.ClubID = ?) AND (? = '' OR s.Category = ?)
            AND (? = '' OR s.Title LIKE CONCAT('%', ?, '%'))
          ORDER BY s.StartDateTime` },
  eventDetail: { area: 'Student', title: 'Event details with club, venue, seats and rating',
    sql: `SELECT e.*, c.Name AS ClubName, c.AdvisorID, s.RegisteredCount, s.AttendedCount, s.AttendanceRatePct, s.AverageRating, s.FeedbackCount,
                 v.Name AS VenueName, v.Building, v.RoomNumber, b.StartTime AS BookingStart, b.EndTime AS BookingEnd,
                 CONCAT(cu.FirstName, ' ', cu.LastName) AS CreatedByName, CONCAT(au.FirstName, ' ', au.LastName) AS ApprovedByName
          FROM Event e JOIN Club c ON c.ClubID = e.ClubID
          JOIN vw_EventStatistics s ON s.EventID = e.EventID
          LEFT JOIN VenueBooking b ON b.EventID = e.EventID AND b.Status = 'Confirmed'
          LEFT JOIN Venue v ON v.VenueID = b.VenueID
          LEFT JOIN Users cu ON cu.UserID = e.CreatedByStudentID
          LEFT JOIN Users au ON au.UserID = e.ApprovedByAdvisorID
          WHERE e.EventID = ?` },
  myRegistration: { area: 'Student', title: 'My registration for an event',
    sql: `SELECT * FROM Registration WHERE StudentID = ? AND EventID = ?` },
  registrationInsert: { area: 'Student', title: 'Register for an event (trigger checks approval and capacity)',
    sql: `INSERT INTO Registration (StudentID, EventID) VALUES (?, ?)` },
  registrationReactivate: { area: 'Student', title: 'Register again after cancelling',
    sql: `UPDATE Registration SET Status = 'Registered', RegisteredAt = NOW() WHERE StudentID = ? AND EventID = ? AND Status = 'Cancelled'` },
  registrationCancel: { area: 'Student', title: 'Cancel my registration (frees a seat)',
    sql: `UPDATE Registration r JOIN Event e ON e.EventID = r.EventID
          SET r.Status = 'Cancelled'
          WHERE r.StudentID = ? AND r.EventID = ? AND r.Status = 'Registered' AND e.StartDateTime > NOW()` },
  myFeedback: { area: 'Student', title: 'My feedback on an event',
    sql: `SELECT * FROM Feedback WHERE StudentID = ? AND EventID = ?` },
  feedbackUpsert: { area: 'Student', title: 'Rate and comment on an attended event (trigger: attendees only)',
    sql: `INSERT INTO Feedback (StudentID, EventID, Rating, Comment) VALUES (?, ?, ?, ?)
          ON DUPLICATE KEY UPDATE Rating = VALUES(Rating), Comment = VALUES(Comment), SubmittedAt = NOW()` },
  eventFeedbackList: { area: 'Student', title: 'Feedback comments of an event',
    sql: `SELECT f.Rating, f.Comment, f.SubmittedAt, CONCAT(u.FirstName, ' ', u.LastName) AS StudentName
          FROM Feedback f JOIN Users u ON u.UserID = f.StudentID WHERE f.EventID = ? ORDER BY f.SubmittedAt DESC` },

  /* ================= Student: participation & announcements ================= */
  myActivityPoints: { area: 'Student', title: 'My activity points (derived attribute view)',
    sql: `SELECT p.*, (SELECT COUNT(*) + 1 FROM vw_StudentActivityPoints x WHERE x.ActivityPoints > p.ActivityPoints) AS CampusRank,
                 (SELECT COUNT(*) FROM Student) AS StudentCount
          FROM vw_StudentActivityPoints p WHERE p.StudentID = ?` },
  myMemberships: { area: 'Student', title: 'Participation history: my clubs',
    sql: `SELECT c.ClubID, c.Name, c.Category, m.Role, m.Status, m.ApplicationDate, m.JoinDate
          FROM Membership m JOIN Club c ON c.ClubID = m.ClubID WHERE m.StudentID = ?
          ORDER BY FIELD(m.Status, 'Active', 'Pending', 'Withdrawn', 'Rejected', 'Removed'), c.Name` },
  myRegistrations: { area: 'Student', title: 'Participation history: my events',
    sql: `SELECT e.EventID, e.Title, c.Name AS ClubName, e.StartDateTime, e.Status AS EventStatus, r.Status, r.AttendanceStatus,
                 f.Rating AS MyRating
          FROM Registration r JOIN Event e ON e.EventID = r.EventID JOIN Club c ON c.ClubID = e.ClubID
          LEFT JOIN Feedback f ON f.StudentID = r.StudentID AND f.EventID = r.EventID
          WHERE r.StudentID = ? ORDER BY e.StartDateTime DESC` },
  myUpcoming: { area: 'Student', title: 'My upcoming registered events',
    sql: `SELECT e.EventID, e.Title, c.Name AS ClubName, e.StartDateTime, v.Name AS VenueName
          FROM Registration r JOIN Event e ON e.EventID = r.EventID JOIN Club c ON c.ClubID = e.ClubID
          LEFT JOIN VenueBooking b ON b.EventID = e.EventID AND b.Status = 'Confirmed'
          LEFT JOIN Venue v ON v.VenueID = b.VenueID
          WHERE r.StudentID = ? AND r.Status = 'Registered' AND e.Status = 'Approved' AND e.EndDateTime >= NOW()
          ORDER BY e.StartDateTime LIMIT 5` },
  pendingFeedback: { area: 'Student', title: 'Attended events I have not rated yet',
    sql: `SELECT e.EventID, e.Title, e.StartDateTime FROM Registration r JOIN Event e ON e.EventID = r.EventID
          WHERE r.StudentID = ? AND r.AttendanceStatus = 'Attended'
            AND NOT EXISTS (SELECT 1 FROM Feedback f WHERE f.StudentID = r.StudentID AND f.EventID = r.EventID)
          ORDER BY e.StartDateTime DESC` },
  studentAnnouncements: { area: 'Student', title: 'Announcements for a student (admin, joined clubs, registered events) with read status',
    sql: `SELECT a.AnnouncementID, a.Title, a.Body, a.Audience, a.PublishedAt, c.Name AS ClubName, e.Title AS EventTitle,
                 CONCAT(u.FirstName, ' ', u.LastName) AS AuthorName, ar.ReadAt
          FROM Announcement a JOIN Users u ON u.UserID = a.AuthorUserID
          LEFT JOIN Club c ON c.ClubID = a.ClubID LEFT JOIN Event e ON e.EventID = a.EventID
          LEFT JOIN AnnouncementRead ar ON ar.AnnouncementID = a.AnnouncementID AND ar.StudentID = ?
          WHERE a.Audience IN ('Everyone', 'AllStudents')
             OR (a.Audience = 'AllClubLeaders' AND EXISTS (SELECT 1 FROM Membership m WHERE m.StudentID = ? AND m.Status = 'Active' AND m.Role <> 'Member'))
             OR (a.Audience = 'ClubMembers' AND EXISTS (SELECT 1 FROM Membership m WHERE m.StudentID = ? AND m.ClubID = a.ClubID AND m.Status = 'Active'))
             OR (a.Audience = 'EventRegistrants' AND EXISTS (SELECT 1 FROM Registration r WHERE r.StudentID = ? AND r.EventID = a.EventID))
          ORDER BY a.PublishedAt DESC` },
  markRead: { area: 'Student', title: 'Mark an announcement as read',
    sql: `INSERT IGNORE INTO AnnouncementRead (StudentID, AnnouncementID) VALUES (?, ?)` },
  staffAnnouncements: { area: 'Accounts', title: 'Announcements visible to advisors and admins',
    sql: `SELECT a.AnnouncementID, a.Title, a.Body, a.Audience, a.PublishedAt, c.Name AS ClubName, e.Title AS EventTitle,
                 CONCAT(u.FirstName, ' ', u.LastName) AS AuthorName, NULL AS ReadAt
          FROM Announcement a JOIN Users u ON u.UserID = a.AuthorUserID
          LEFT JOIN Club c ON c.ClubID = a.ClubID LEFT JOIN Event e ON e.EventID = a.EventID
          WHERE ? = 'Admin' OR a.Audience = 'Everyone'
             OR (a.ClubID IN (SELECT ClubID FROM Club WHERE AdvisorID = ?))
             OR (a.EventID IN (SELECT e2.EventID FROM Event e2 JOIN Club c2 ON c2.ClubID = e2.ClubID WHERE c2.AdvisorID = ?))
          ORDER BY a.PublishedAt DESC LIMIT 100` },

  /* ================= Club leader ================= */
  leaderCheck: { area: 'Club Leader', title: 'Is the student an active board member of this active club?',
    sql: `SELECT m.Role, c.Name, c.Status FROM Membership m JOIN Club c ON c.ClubID = m.ClubID
          WHERE m.StudentID = ? AND m.ClubID = ? AND m.Status = 'Active' AND m.Role <> 'Member' AND c.Status = 'Active'` },
  clubStats: { area: 'Club Leader', title: 'Club statistics: members, events, attendance, rating, pending items',
    sql: `SELECT s.MemberCount, s.EventCount,
                 (SELECT COUNT(*) FROM Membership m WHERE m.ClubID = ? AND m.Status = 'Pending') AS PendingApplications,
                 (SELECT ROUND(100 * SUM(r.AttendanceStatus = 'Attended') / NULLIF(SUM(r.Status = 'Registered'), 0), 1)
                    FROM Registration r JOIN Event e ON e.EventID = r.EventID WHERE e.ClubID = ? AND e.Status = 'Completed') AS AttendanceRatePct,
                 (SELECT ROUND(AVG(f.Rating), 2) FROM Feedback f JOIN Event e ON e.EventID = f.EventID WHERE e.ClubID = ?) AS AvgRating,
                 (SELECT COUNT(*) FROM Event e WHERE e.ClubID = ? AND e.Status = 'Proposed') AS ProposedEvents
          FROM vw_ClubSummary s WHERE s.ClubID = ?` },
  clubUpdateProfile: { area: 'Club Leader', title: 'Update the club profile',
    sql: `UPDATE Club SET Description = ?, Category = ?, MeetingSchedule = ?, ContactEmail = ? WHERE ClubID = ?` },
  clubMembers: { area: 'Club Leader', title: 'Members and applications of a club',
    sql: `SELECT m.StudentID, CONCAT(u.FirstName, ' ', u.LastName) AS Name, u.Email, s.Major, s.AcademicYear,
                 m.Role, m.Status, m.ApplicationDate, m.JoinDate
          FROM Membership m JOIN Users u ON u.UserID = m.StudentID JOIN Student s ON s.UserID = m.StudentID
          WHERE m.ClubID = ? AND m.Status IN ('Active', 'Pending')
          ORDER BY m.Status = 'Pending' DESC, FIELD(m.Role, 'President', 'VicePresident', 'Treasurer', 'Secretary', 'Member'), Name` },
  membershipDecide: { area: 'Club Leader', title: 'Accept or reject a pending application',
    sql: `UPDATE Membership SET Status = ?, JoinDate = IF(? = 'Active', CURDATE(), NULL)
          WHERE ClubID = ? AND StudentID = ? AND Status = 'Pending'` },
  membershipSetRole: { area: 'Club Leader', title: 'Assign a board role (unique index: one active President)',
    sql: `UPDATE Membership SET Role = ? WHERE ClubID = ? AND StudentID = ? AND Status = 'Active'` },
  membershipRemove: { area: 'Club Leader', title: 'Remove a member from the club',
    sql: `UPDATE Membership SET Status = 'Removed', Role = 'Member' WHERE ClubID = ? AND StudentID = ? AND Status = 'Active'` },
  clubEvents: { area: 'Club Leader', title: 'All events of a club with statistics',
    sql: `SELECT s.*, e.EndDateTime, (SELECT b.Status FROM VenueBooking b WHERE b.EventID = s.EventID ORDER BY b.BookingID DESC LIMIT 1) AS BookingStatus
          FROM vw_EventStatistics s JOIN Event e ON e.EventID = s.EventID WHERE s.ClubID = ? ORDER BY s.StartDateTime DESC` },
  eventInsert: { area: 'Club Leader', title: 'Create an event proposal',
    sql: `INSERT INTO Event (ClubID, CreatedByStudentID, Title, Description, Category, StartDateTime, EndDateTime, ExpectedAttendance, Capacity, Status)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'Proposed')` },
  eventUpdateProposal: { area: 'Club Leader', title: 'Edit an event that is still a proposal',
    sql: `UPDATE Event SET Title = ?, Description = ?, Category = ?, StartDateTime = ?, EndDateTime = ?, ExpectedAttendance = ?, Capacity = ?
          WHERE EventID = ? AND ClubID = ? AND Status = 'Proposed'` },
  eventReschedule: { area: 'Club Leader', title: 'Reschedule an approved event (needs approval again)',
    sql: `UPDATE Event SET StartDateTime = ?, EndDateTime = ?, Status = 'Proposed',
                 ApprovedByAdvisorID = NULL, ApprovalDecisionDate = NULL, ApprovalComment = NULL
          WHERE EventID = ? AND ClubID = ? AND Status = 'Approved'` },
  eventCancel: { area: 'Club Leader', title: 'Cancel an event',
    sql: `UPDATE Event SET Status = 'Cancelled' WHERE EventID = ? AND ClubID = ? AND Status IN ('Proposed', 'Approved')` },
  eventComplete: { area: 'Club Leader', title: 'Mark an event as completed after it ends',
    sql: `UPDATE Event SET Status = 'Completed' WHERE EventID = ? AND ClubID = ? AND Status = 'Approved' AND EndDateTime <= NOW()` },
  bookingsCancelForEvent: { area: 'Club Leader', title: 'Release the venue bookings of a cancelled or rescheduled event',
    sql: `UPDATE VenueBooking SET Status = 'Cancelled', AdminNote = ? WHERE EventID = ? AND Status IN ('Requested', 'Confirmed')` },
  eventBookings: { area: 'Club Leader', title: 'Venue bookings of an event',
    sql: `SELECT b.*, v.Name AS VenueName, v.Capacity AS VenueCapacity, CONCAT(au.FirstName, ' ', au.LastName) AS HandledByName
          FROM VenueBooking b JOIN Venue v ON v.VenueID = b.VenueID LEFT JOIN Users au ON au.UserID = b.HandledByAdminID
          WHERE b.EventID = ? ORDER BY b.BookingID DESC` },
  venuesForEvent: { area: 'Club Leader', title: 'Active venues big enough for the event, with a free/busy flag for its time slot',
    sql: `SELECT v.VenueID, v.Name, v.VenueType, v.Building, v.Capacity,
                 GROUP_CONCAT(f.Facility ORDER BY f.Facility SEPARATOR ', ') AS Facilities,
                 EXISTS (SELECT 1 FROM VenueBooking b WHERE b.VenueID = v.VenueID AND b.Status = 'Confirmed'
                         AND b.StartTime < ? AND ? < b.EndTime) AS Busy
          FROM Venue v LEFT JOIN VenueFacility f ON f.VenueID = v.VenueID
          WHERE v.Status = 'Active' AND v.Capacity >= ?
          GROUP BY v.VenueID, v.Name, v.VenueType, v.Building, v.Capacity ORDER BY Busy, v.Capacity` },
  bookingInsert: { area: 'Club Leader', title: 'Request a venue for an event (trigger checks the rules)',
    sql: `INSERT INTO VenueBooking (EventID, VenueID, RequestedByStudentID, StartTime, EndTime, Status) VALUES (?, ?, ?, ?, ?, 'Requested')` },
  eventRegistrants: { area: 'Club Leader', title: 'Registered students of an event (attendance sheet)',
    sql: `SELECT r.StudentID, CONCAT(u.FirstName, ' ', u.LastName) AS Name, s.StudentNumber, r.Status, r.AttendanceStatus, r.RegisteredAt
          FROM Registration r JOIN Users u ON u.UserID = r.StudentID JOIN Student s ON s.UserID = r.StudentID
          WHERE r.EventID = ? ORDER BY r.Status, Name` },
  attendanceSet: { area: 'Club Leader', title: 'Record attendance of one student',
    sql: `UPDATE Registration SET AttendanceStatus = ? WHERE EventID = ? AND StudentID = ? AND Status = 'Registered'` },
  clubBudgets: { area: 'Club Leader', title: 'Budget utilization of a club (all fiscal years)',
    sql: `SELECT * FROM vw_BudgetUtilization WHERE ClubID = ? ORDER BY FiscalYear DESC` },
  clubExpenses: { area: 'Club Leader', title: 'Expense requests of a club',
    sql: `SELECT x.*, e.Title AS EventTitle, CONCAT(su.FirstName, ' ', su.LastName) AS SubmittedByName,
                 CONCAT(ru.FirstName, ' ', ru.LastName) AS ReviewedByName
          FROM ExpenseRequest x JOIN Event e ON e.EventID = x.EventID JOIN Users su ON su.UserID = x.SubmittedByStudentID
          LEFT JOIN Users ru ON ru.UserID = x.ReviewedByAdvisorID
          WHERE x.ClubID = ? ORDER BY x.SubmittedAt DESC` },
  eventExpenses: { area: 'Club Leader', title: 'Expense requests of one event',
    sql: `SELECT x.*, CONCAT(su.FirstName, ' ', su.LastName) AS SubmittedByName FROM ExpenseRequest x
          JOIN Users su ON su.UserID = x.SubmittedByStudentID WHERE x.EventID = ? ORDER BY x.SubmittedAt DESC` },
  expenseInsert: { area: 'Club Leader', title: 'Submit an expense request for an event',
    sql: `INSERT INTO ExpenseRequest (EventID, ClubID, FiscalYear, SubmittedByStudentID, Amount, Category, Description) VALUES (?, ?, ?, ?, ?, ?, ?)` },
  budgetExists: { area: 'Club Leader', title: 'Does the club have a budget for the fiscal year?',
    sql: `SELECT AllocatedAmount FROM Budget WHERE ClubID = ? AND FiscalYear = ?` },
  announcementInsert: { area: 'Club Leader', title: 'Publish an announcement (club members, event registrants or campus-wide)',
    sql: `INSERT INTO Announcement (AuthorUserID, ClubID, EventID, Title, Body, Audience) VALUES (?, ?, ?, ?, ?, ?)` },
  clubAnnouncements: { area: 'Club Leader', title: 'Announcements published for a club and its events',
    sql: `SELECT a.*, e.Title AS EventTitle, CONCAT(u.FirstName, ' ', u.LastName) AS AuthorName,
                 (SELECT COUNT(*) FROM AnnouncementRead r WHERE r.AnnouncementID = a.AnnouncementID) AS ReadCount
          FROM Announcement a JOIN Users u ON u.UserID = a.AuthorUserID LEFT JOIN Event e ON e.EventID = a.EventID
          WHERE a.ClubID = ? OR e.ClubID = ? ORDER BY a.PublishedAt DESC` },
  clubNotes: { area: 'Club Leader', title: 'Advisor notes, remarks and warnings about a club',
    sql: `SELECT n.*, CONCAT(u.FirstName, ' ', u.LastName) AS AdvisorName FROM AdvisorNote n JOIN Users u ON u.UserID = n.AdvisorID
          WHERE n.ClubID = ? ORDER BY n.CreatedAt DESC` },
  clubMemberGrowth: { area: 'Club Leader', title: 'Report: new members per month',
    sql: `SELECT DATE_FORMAT(JoinDate, '%Y-%m') AS Month, COUNT(*) AS NewMembers
          FROM Membership WHERE ClubID = ? AND JoinDate IS NOT NULL GROUP BY Month ORDER BY Month` },
  clubRatingDistribution: { area: 'Club Leader', title: 'Report: distribution of ratings for the club events',
    sql: `SELECT f.Rating, COUNT(*) AS Votes FROM Feedback f JOIN Event e ON e.EventID = f.EventID
          WHERE e.ClubID = ? GROUP BY f.Rating ORDER BY f.Rating DESC` },

  /* ================= Faculty advisor ================= */
  advisorClubs: { area: 'Faculty Advisor', title: 'Clubs supervised by the advisor with activity summary',
    sql: `SELECT s.*, c.MeetingSchedule,
                 (SELECT COUNT(*) FROM Event e WHERE e.ClubID = s.ClubID AND e.Status = 'Proposed') AS PendingEvents,
                 (SELECT COUNT(*) FROM ExpenseRequest x WHERE x.ClubID = s.ClubID AND x.Status = 'Pending') AS PendingExpenses,
                 (SELECT ROUND(AVG(f.Rating), 2) FROM Feedback f JOIN Event e ON e.EventID = f.EventID WHERE e.ClubID = s.ClubID) AS AvgRating
          FROM vw_ClubSummary s JOIN Club c ON c.ClubID = s.ClubID WHERE c.AdvisorID = ? ORDER BY s.Name` },
  advisorPendingEvents: { area: 'Faculty Advisor', title: 'Event proposals waiting for the advisor',
    sql: `SELECT e.*, c.Name AS ClubName, CONCAT(u.FirstName, ' ', u.LastName) AS CreatedByName,
                 (SELECT v.Name FROM VenueBooking b JOIN Venue v ON v.VenueID = b.VenueID WHERE b.EventID = e.EventID
                   AND b.Status IN ('Requested', 'Confirmed') ORDER BY b.BookingID DESC LIMIT 1) AS VenueName
          FROM Event e JOIN Club c ON c.ClubID = e.ClubID LEFT JOIN Users u ON u.UserID = e.CreatedByStudentID
          WHERE c.AdvisorID = ? AND e.Status = 'Proposed' ORDER BY e.StartDateTime` },
  advisorDecidedEvents: { area: 'Faculty Advisor', title: 'Event decisions made by the advisor',
    sql: `SELECT e.EventID, e.Title, c.Name AS ClubName, e.StartDateTime, e.Status, e.ApprovalDecisionDate, e.ApprovalComment
          FROM Event e JOIN Club c ON c.ClubID = e.ClubID WHERE e.ApprovedByAdvisorID = ? ORDER BY e.ApprovalDecisionDate DESC LIMIT 30` },
  eventDecide: { area: 'Faculty Advisor', title: 'Approve or reject an event proposal (trigger: only the club advisor)',
    sql: `UPDATE Event SET Status = ?, ApprovedByAdvisorID = ?, ApprovalDecisionDate = NOW(), ApprovalComment = ?
          WHERE EventID = ? AND Status = 'Proposed'` },
  advisorPendingExpenses: { area: 'Faculty Advisor', title: 'Expense requests waiting for the advisor, with remaining budget',
    sql: `SELECT x.*, e.Title AS EventTitle, c.Name AS ClubName, CONCAT(u.FirstName, ' ', u.LastName) AS SubmittedByName,
                 bu.AllocatedAmount, bu.SpentAmount, bu.RemainingAmount
          FROM ExpenseRequest x JOIN Event e ON e.EventID = x.EventID JOIN Club c ON c.ClubID = x.ClubID
          JOIN Users u ON u.UserID = x.SubmittedByStudentID
          JOIN vw_BudgetUtilization bu ON bu.ClubID = x.ClubID AND bu.FiscalYear = x.FiscalYear
          WHERE c.AdvisorID = ? AND x.Status = 'Pending' ORDER BY x.SubmittedAt` },
  advisorDecidedExpenses: { area: 'Faculty Advisor', title: 'Expense decisions made by the advisor',
    sql: `SELECT x.ExpenseID, x.Amount, x.Category, x.Status, x.DecisionDate, x.Justification, e.Title AS EventTitle, c.Name AS ClubName
          FROM ExpenseRequest x JOIN Event e ON e.EventID = x.EventID JOIN Club c ON c.ClubID = x.ClubID
          WHERE x.ReviewedByAdvisorID = ? ORDER BY x.DecisionDate DESC LIMIT 30` },
  expenseDecide: { area: 'Faculty Advisor', title: 'Approve or reject an expense (trigger: club advisor, budget ceiling)',
    sql: `UPDATE ExpenseRequest SET Status = ?, ReviewedByAdvisorID = ?, DecisionDate = NOW(), Justification = ?
          WHERE ExpenseID = ? AND Status = 'Pending'` },
  advisorFeedback: { area: 'Faculty Advisor', title: 'Feedback and ratings for the supervised clubs',
    sql: `SELECT s.EventID, s.Title, s.ClubName, s.StartDateTime, s.RegisteredCount, s.AttendedCount, s.AttendanceRatePct,
                 s.AverageRating, s.FeedbackCount
          FROM vw_EventStatistics s JOIN Club c ON c.ClubID = s.ClubID
          WHERE c.AdvisorID = ? AND s.Status = 'Completed' ORDER BY s.StartDateTime DESC` },
  advisorBudgets: { area: 'Faculty Advisor', title: 'Budget consumption of the supervised clubs',
    sql: `SELECT bu.* FROM vw_BudgetUtilization bu JOIN Club c ON c.ClubID = bu.ClubID WHERE c.AdvisorID = ? ORDER BY bu.FiscalYear DESC, bu.UtilizationPct DESC` },
  noteInsert: { area: 'Faculty Advisor', title: 'Write a note, remark or warning (trigger: club advisor only)',
    sql: `INSERT INTO AdvisorNote (AdvisorID, ClubID, NoteType, Content) VALUES (?, ?, ?, ?)` },
  advisorIsClubAdvisor: { area: 'Faculty Advisor', title: 'Is the advisor the current advisor of the club?',
    sql: `SELECT ClubID, Name FROM Club WHERE ClubID = ? AND AdvisorID = ?` },
  clubActiveMembers: { area: 'Faculty Advisor', title: 'Active members of a supervised club',
    sql: `SELECT CONCAT(u.FirstName, ' ', u.LastName) AS Name, s.Major, m.Role, m.JoinDate,
                 p.ActivityPoints
          FROM Membership m JOIN Users u ON u.UserID = m.StudentID JOIN Student s ON s.UserID = m.StudentID
          JOIN vw_StudentActivityPoints p ON p.StudentID = m.StudentID
          WHERE m.ClubID = ? AND m.Status = 'Active'
          ORDER BY FIELD(m.Role, 'President', 'VicePresident', 'Treasurer', 'Secretary', 'Member'), Name` },

  /* ================= Admin: accounts ================= */
  adminUsers: { area: 'Admin', title: 'Search accounts by name/username, type and status',
    sql: `SELECT u.UserID, u.Username, CONCAT(u.FirstName, ' ', u.LastName) AS Name, u.Email, u.UserType, u.AccountStatus,
                 u.CreatedAt, u.LastLoginAt
          FROM Users u
          WHERE (? = '' OR u.Username LIKE CONCAT('%', ?, '%') OR CONCAT(u.FirstName, ' ', u.LastName) LIKE CONCAT('%', ?, '%'))
            AND (? = '' OR u.UserType = ?) AND (? = '' OR u.AccountStatus = ?)
          ORDER BY u.UserType, u.LastName, u.FirstName` },
  userSetStatus: { area: 'Admin', title: 'Activate or deactivate an account',
    sql: `UPDATE Users SET AccountStatus = ? WHERE UserID = ?` },
  advisorsList: { area: 'Admin', title: 'Faculty advisors (for the advisor drop-down) with their club load',
    sql: `SELECT u.UserID, CONCAT(fa.Title, ' ', u.FirstName, ' ', u.LastName) AS Name, fa.Department,
                 (SELECT COUNT(*) FROM Club c WHERE c.AdvisorID = u.UserID AND c.Status IN ('Active', 'Suspended')) AS ClubCount
          FROM FacultyAdvisor fa JOIN Users u ON u.UserID = fa.UserID WHERE u.AccountStatus = 'Active' ORDER BY u.LastName` },

  /* ================= Admin: clubs ================= */
  adminClubs: { area: 'Admin', title: 'All clubs with status, advisor and activity',
    sql: `SELECT c.ClubID, c.Name, c.Category, c.Status, c.RequestDate, s.MemberCount, s.EventCount,
                 CONCAT(au.FirstName, ' ', au.LastName) AS AdvisorName, CONCAT(fu.FirstName, ' ', fu.LastName) AS FounderName
          FROM Club c JOIN vw_ClubSummary s ON s.ClubID = c.ClubID
          LEFT JOIN Users au ON au.UserID = c.AdvisorID JOIN Users fu ON fu.UserID = c.FounderStudentID
          WHERE (? = '' OR c.Status = ?) ORDER BY FIELD(c.Status, 'Pending', 'Active', 'Suspended', 'Closed', 'Rejected'), c.Name` },
  clubDecide: { area: 'Admin', title: 'Approve or reject a club founding request',
    sql: `UPDATE Club SET Status = ?, ApprovedByAdminID = ?, ApprovalDecisionDate = CURDATE() WHERE ClubID = ? AND Status = 'Pending'` },
  founderBecomesPresident: { area: 'Admin', title: 'On approval the founder becomes the first President',
    sql: `INSERT INTO Membership (StudentID, ClubID, Role, Status, ApplicationDate, JoinDate)
          SELECT FounderStudentID, ClubID, 'President', 'Active', CURDATE(), CURDATE() FROM Club WHERE ClubID = ?
          ON DUPLICATE KEY UPDATE Role = 'President', Status = 'Active', JoinDate = CURDATE()` },
  clubSetStatus: { area: 'Admin', title: 'Suspend, close or reactivate a club',
    sql: `UPDATE Club SET Status = ? WHERE ClubID = ? AND Status IN ('Active', 'Suspended')` },
  clubAssignAdvisor: { area: 'Admin', title: 'Assign or reassign the faculty advisor of a club',
    sql: `UPDATE Club SET AdvisorID = ?, AdvisorAssignedDate = CURDATE() WHERE ClubID = ?` },

  /* ================= Admin: budgets ================= */
  adminBudgets: { area: 'Admin', title: 'Budgets of all clubs for a fiscal year (allocated vs spent)',
    sql: `SELECT c.ClubID, c.Name AS ClubName, c.Status, bu.AllocatedAmount, bu.SpentAmount, bu.PendingAmount, bu.RemainingAmount,
                 bu.UtilizationPct, b.Notes, b.LastAdjustedAt, CONCAT(au.FirstName, ' ', au.LastName) AS AllocatedBy
          FROM Club c LEFT JOIN vw_BudgetUtilization bu ON bu.ClubID = c.ClubID AND bu.FiscalYear = ?
          LEFT JOIN Budget b ON b.ClubID = c.ClubID AND b.FiscalYear = ?
          LEFT JOIN Users au ON au.UserID = b.AllocatedByAdminID
          WHERE c.Status IN ('Active', 'Suspended') ORDER BY c.Name` },
  budgetInsert: { area: 'Admin', title: 'Allocate a yearly budget to a club',
    sql: `INSERT INTO Budget (ClubID, FiscalYear, AllocatedAmount, AllocatedByAdminID, Notes) VALUES (?, ?, ?, ?, ?)` },
  budgetAdjust: { area: 'Admin', title: 'Adjust an allocation (trigger: not below approved spending)',
    sql: `UPDATE Budget SET AllocatedAmount = ?, AllocatedByAdminID = ?, LastAdjustedAt = NOW(), Notes = ? WHERE ClubID = ? AND FiscalYear = ?` },
  budgetYears: { area: 'Admin', title: 'Fiscal years that have budgets',
    sql: `SELECT DISTINCT FiscalYear FROM Budget ORDER BY FiscalYear DESC` },

  /* ================= Admin: venues & bookings ================= */
  adminVenues: { area: 'Admin', title: 'Venues with facilities and usage',
    sql: `SELECT v.*, u.ConfirmedBookings, u.BookedHours,
                 (SELECT GROUP_CONCAT(f.Facility ORDER BY f.Facility SEPARATOR ', ') FROM VenueFacility f WHERE f.VenueID = v.VenueID) AS Facilities
          FROM Venue v JOIN vw_VenueUsage u ON u.VenueID = v.VenueID ORDER BY v.Status, v.Name` },
  venueById: { area: 'Admin', title: 'Load a venue',
    sql: `SELECT v.*, (SELECT GROUP_CONCAT(f.Facility ORDER BY f.Facility SEPARATOR ', ') FROM VenueFacility f WHERE f.VenueID = v.VenueID) AS Facilities
          FROM Venue v WHERE v.VenueID = ?` },
  venueInsert: { area: 'Admin', title: 'Add a venue',
    sql: `INSERT INTO Venue (Name, VenueType, Building, RoomNumber, Capacity) VALUES (?, ?, ?, ?, ?)` },
  venueUpdate: { area: 'Admin', title: 'Edit a venue',
    sql: `UPDATE Venue SET Name = ?, VenueType = ?, Building = ?, RoomNumber = ?, Capacity = ? WHERE VenueID = ?` },
  venueSetStatus: { area: 'Admin', title: 'Retire or reactivate a venue',
    sql: `UPDATE Venue SET Status = ? WHERE VenueID = ?` },
  venueFacilitiesClear: { area: 'Admin', title: 'Replace the facilities of a venue (1/2: delete)',
    sql: `DELETE FROM VenueFacility WHERE VenueID = ?` },
  venueFacilityInsert: { area: 'Admin', title: 'Replace the facilities of a venue (2/2: insert)',
    sql: `INSERT INTO VenueFacility (VenueID, Facility) VALUES ?` },
  adminBookingQueue: { area: 'Admin', title: 'Booking requests with conflicting confirmed bookings',
    sql: `SELECT b.*, v.Name AS VenueName, v.Capacity AS VenueCapacity, e.Title AS EventTitle, e.Capacity AS EventCapacity, e.Status AS EventStatus,
                 c.Name AS ClubName, CONCAT(u.FirstName, ' ', u.LastName) AS RequestedByName,
                 (SELECT GROUP_CONCAT(CONCAT(e2.Title, ' (', c2.Name, ')') SEPARATOR '; ')
                    FROM VenueBooking b2 JOIN Event e2 ON e2.EventID = b2.EventID JOIN Club c2 ON c2.ClubID = e2.ClubID
                   WHERE b2.VenueID = b.VenueID AND b2.Status = 'Confirmed' AND b2.BookingID <> b.BookingID
                     AND b2.StartTime < b.EndTime AND b.StartTime < b2.EndTime) AS Conflicts
          FROM VenueBooking b JOIN Venue v ON v.VenueID = b.VenueID JOIN Event e ON e.EventID = b.EventID
          JOIN Club c ON c.ClubID = e.ClubID LEFT JOIN Users u ON u.UserID = b.RequestedByStudentID
          WHERE b.Status = 'Requested' ORDER BY b.StartTime` },
  adminBookingsUpcoming: { area: 'Admin', title: 'Upcoming confirmed bookings (venue calendar)',
    sql: `SELECT b.BookingID, b.StartTime, b.EndTime, v.Name AS VenueName, e.Title AS EventTitle, c.Name AS ClubName
          FROM VenueBooking b JOIN Venue v ON v.VenueID = b.VenueID JOIN Event e ON e.EventID = b.EventID JOIN Club c ON c.ClubID = e.ClubID
          WHERE b.Status = 'Confirmed' AND b.EndTime >= NOW() ORDER BY b.StartTime` },
  bookingById: { area: 'Admin', title: 'Load a booking',
    sql: `SELECT * FROM VenueBooking WHERE BookingID = ?` },
  bookingDecide: { area: 'Admin', title: 'Confirm or reject a booking request (trigger: no overlap, venue rules)',
    sql: `UPDATE VenueBooking SET Status = ?, HandledByAdminID = ?, HandledAt = NOW(), AdminNote = ? WHERE BookingID = ? AND Status = 'Requested'` },
  bookingOverrideConflicts: { area: 'Admin', title: 'Override: mark conflicting confirmed bookings as Overridden',
    sql: `UPDATE VenueBooking SET Status = 'Overridden', HandledByAdminID = ?, HandledAt = NOW(), AdminNote = ?
          WHERE VenueID = ? AND Status = 'Confirmed' AND BookingID <> ? AND StartTime < ? AND ? < EndTime` },

  /* ================= Admin: dashboard & announcements ================= */
  adminKpis: { area: 'Admin', title: 'Campus-wide key figures',
    sql: `SELECT (SELECT COUNT(*) FROM Club WHERE Status = 'Active') AS ActiveClubs,
                 (SELECT COUNT(*) FROM Club WHERE Status = 'Pending') AS PendingClubs,
                 (SELECT COUNT(*) FROM Student s JOIN Users u ON u.UserID = s.UserID WHERE u.AccountStatus = 'Active') AS Students,
                 (SELECT COUNT(DISTINCT StudentID) FROM Membership WHERE Status = 'Active') AS StudentsInClubs,
                 (SELECT COUNT(*) FROM Event WHERE Status IN ('Approved', 'Completed')) AS Events,
                 (SELECT COUNT(*) FROM VenueBooking WHERE Status = 'Requested') AS PendingBookings,
                 (SELECT ROUND(100 * SUM(r.AttendanceStatus = 'Attended') / NULLIF(SUM(r.Status = 'Registered'), 0), 1)
                    FROM Registration r JOIN Event e ON e.EventID = r.EventID WHERE e.Status = 'Completed') AS AttendanceRatePct,
                 (SELECT ROUND(AVG(Rating), 2) FROM Feedback) AS AvgRating,
                 (SELECT COALESCE(SUM(AllocatedAmount), 0) FROM vw_BudgetUtilization WHERE FiscalYear = ?) AS Allocated,
                 (SELECT COALESCE(SUM(SpentAmount), 0) FROM vw_BudgetUtilization WHERE FiscalYear = ?) AS Spent` },
  adminAnnouncements: { area: 'Admin', title: 'Campus-wide announcements with read counts',
    sql: `SELECT a.*, CONCAT(u.FirstName, ' ', u.LastName) AS AuthorName,
                 (SELECT COUNT(*) FROM AnnouncementRead r WHERE r.AnnouncementID = a.AnnouncementID) AS ReadCount
          FROM Announcement a JOIN Users u ON u.UserID = a.AuthorUserID
          WHERE a.Audience IN ('Everyone', 'AllStudents', 'AllClubLeaders') ORDER BY a.PublishedAt DESC` },

  /* ================= Reports (statistical and managerial) ================= */
  rptClubEngagement: { area: 'Reports', title: 'Club engagement: members, events, attendance rate, rating, budget use',
    sql: `SELECT s.ClubID, s.Name, s.Category, s.Status, s.MemberCount, s.EventCount,
                 (SELECT ROUND(100 * SUM(r.AttendanceStatus = 'Attended') / NULLIF(SUM(r.Status = 'Registered'), 0), 1)
                    FROM Registration r JOIN Event e ON e.EventID = r.EventID WHERE e.ClubID = s.ClubID AND e.Status = 'Completed') AS AttendanceRatePct,
                 (SELECT ROUND(AVG(f.Rating), 2) FROM Feedback f JOIN Event e ON e.EventID = f.EventID WHERE e.ClubID = s.ClubID) AS AvgRating,
                 bu.UtilizationPct
          FROM vw_ClubSummary s LEFT JOIN vw_BudgetUtilization bu ON bu.ClubID = s.ClubID AND bu.FiscalYear = ?
          WHERE s.Status IN ('Active', 'Suspended') ORDER BY s.EventCount DESC, s.MemberCount DESC` },
  rptEventsPerMonth: { area: 'Reports', title: 'Events, registrations and attendance per month',
    sql: `SELECT DATE_FORMAT(e.StartDateTime, '%Y-%m') AS Month, COUNT(*) AS Events,
                 COALESCE(SUM(s.RegisteredCount), 0) AS Registrations, COALESCE(SUM(s.AttendedCount), 0) AS Attended
          FROM Event e JOIN vw_EventStatistics s ON s.EventID = e.EventID
          WHERE e.Status IN ('Approved', 'Completed') GROUP BY Month ORDER BY Month` },
  rptCategoryStats: { area: 'Reports', title: 'Attendance rate and rating by event category',
    sql: `SELECT s.Category, COUNT(*) AS Events, SUM(s.RegisteredCount) AS Registrations, SUM(s.AttendedCount) AS Attended,
                 ROUND(100 * SUM(s.AttendedCount) / NULLIF(SUM(s.RegisteredCount), 0), 1) AS AttendanceRatePct,
                 ROUND(AVG(s.AverageRating), 2) AS AvgRating
          FROM vw_EventStatistics s WHERE s.Status = 'Completed' GROUP BY s.Category ORDER BY Events DESC` },
  rptBudgetByClub: { area: 'Reports', title: 'Budget: allocated vs spent per club',
    sql: `SELECT * FROM vw_BudgetUtilization WHERE FiscalYear = ? ORDER BY UtilizationPct DESC` },
  rptSpendingByCategory: { area: 'Reports', title: 'Budget: approved spending per expense category',
    sql: `SELECT Category, COUNT(*) AS Requests, SUM(Status = 'Approved') AS Approved, SUM(Status = 'Rejected') AS Rejected,
                 COALESCE(SUM(CASE WHEN Status = 'Approved' THEN Amount END), 0) AS ApprovedAmount
          FROM ExpenseRequest WHERE FiscalYear = ? GROUP BY Category ORDER BY ApprovedAmount DESC` },
  rptVenueUsage: { area: 'Reports', title: 'Venue usage: confirmed bookings and booked hours',
    sql: `SELECT * FROM vw_VenueUsage ORDER BY BookedHours DESC` },
  rptTopStudents: { area: 'Reports', title: 'Top 10 students by activity points',
    sql: `SELECT * FROM vw_StudentActivityPoints ORDER BY ActivityPoints DESC, StudentName LIMIT 10` },
  rptParticipationByMajor: { area: 'Reports', title: 'Student participation by major',
    sql: `SELECT s.Major, COUNT(*) AS Students,
                 SUM(EXISTS (SELECT 1 FROM Membership m WHERE m.StudentID = s.UserID AND m.Status = 'Active')) AS InClubs,
                 ROUND(AVG(p.ActivityPoints), 1) AS AvgPoints
          FROM Student s JOIN vw_StudentActivityPoints p ON p.StudentID = s.UserID GROUP BY s.Major ORDER BY AvgPoints DESC` },
};
