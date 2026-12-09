-- MySQL dump 10.13  Distrib 8.4.3, for Win64 (x86_64)
--
-- Host: 127.0.0.1    Database: CampusClubDB
-- ------------------------------------------------------
-- Server version	8.4.3

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Current Database: `CampusClubDB`
--

CREATE DATABASE /*!32312 IF NOT EXISTS*/ `CampusClubDB` /*!40100 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci */ /*!80016 DEFAULT ENCRYPTION='N' */;

USE `CampusClubDB`;

--
-- Table structure for table `admin`
--

DROP TABLE IF EXISTS `admin`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `admin` (
  `UserID` int NOT NULL,
  `Position` varchar(60) NOT NULL,
  `Office` varchar(60) DEFAULT NULL,
  `CreatedByAdminID` int DEFAULT NULL,
  PRIMARY KEY (`UserID`),
  KEY `FK_Admin_CreatedByAdminID` (`CreatedByAdminID`),
  CONSTRAINT `FK_Admin_CreatedByAdminID` FOREIGN KEY (`CreatedByAdminID`) REFERENCES `admin` (`UserID`),
  CONSTRAINT `FK_Admin_UserID` FOREIGN KEY (`UserID`) REFERENCES `users` (`UserID`),
  CONSTRAINT `CK_Admin_NotSelfCreated` CHECK (((`CreatedByAdminID` is null) or (`CreatedByAdminID` <> `UserID`)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `admin`
--

LOCK TABLES `admin` WRITE;
/*!40000 ALTER TABLE `admin` DISABLE KEYS */;
INSERT INTO `admin` VALUES (1,'Student Affairs Director','Student Affairs, Room 101',NULL),(2,'Student Activities Officer','Student Affairs, Room 104',1),(3,'Venue & Events Coordinator','Student Affairs, Room 108',1);
/*!40000 ALTER TABLE `admin` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_Admin_Subtype` BEFORE INSERT ON `admin` FOR EACH ROW BEGIN
    IF (SELECT UserType FROM Users WHERE UserID = NEW.UserID) <> 'Admin' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only users of type Admin can be stored in Admin.';
    END IF;
    -- only the very first admin may have no creator
    IF NEW.CreatedByAdminID IS NULL AND EXISTS (SELECT 1 FROM Admin) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only the first admin can be created without a creating admin.';
    END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `advisornote`
--

DROP TABLE IF EXISTS `advisornote`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `advisornote` (
  `NoteID` int NOT NULL AUTO_INCREMENT,
  `AdvisorID` int NOT NULL,
  `ClubID` int NOT NULL,
  `NoteType` varchar(10) NOT NULL,
  `Content` varchar(1000) NOT NULL,
  `CreatedAt` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`NoteID`),
  KEY `FK_AdvisorNote_AdvisorID` (`AdvisorID`),
  KEY `IX_AdvisorNote_ClubID` (`ClubID`,`CreatedAt`),
  CONSTRAINT `FK_AdvisorNote_AdvisorID` FOREIGN KEY (`AdvisorID`) REFERENCES `facultyadvisor` (`UserID`),
  CONSTRAINT `FK_AdvisorNote_ClubID` FOREIGN KEY (`ClubID`) REFERENCES `club` (`ClubID`),
  CONSTRAINT `CK_AdvisorNote_NoteType` CHECK ((`NoteType` in (_utf8mb4'Note',_utf8mb4'Remark',_utf8mb4'Warning')))
) ENGINE=InnoDB AUTO_INCREMENT=21 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `advisornote`
--

LOCK TABLES `advisornote` WRITE;
/*!40000 ALTER TABLE `advisornote` DISABLE KEYS */;
INSERT INTO `advisornote` VALUES (1,4,1,'Remark','Attendance at the last two events was below 60% of registrations; consider reminders.','2026-10-05 12:00:00'),(2,4,1,'Remark','Attendance at the last two events was below 60% of registrations; consider reminders.','2026-11-05 12:00:00'),(3,5,2,'Remark','Budget usage is on track for the term.','2026-10-06 12:00:00'),(4,6,3,'Remark','Attendance at the last two events was below 60% of registrations; consider reminders.','2026-10-07 12:00:00'),(5,7,4,'Remark','Attendance at the last two events was below 60% of registrations; consider reminders.','2026-10-08 12:00:00'),(6,7,4,'Remark','Attendance at the last two events was below 60% of registrations; consider reminders.','2026-11-08 12:00:00'),(7,8,5,'Note','Remember to record attendance right after every event.','2026-10-09 12:00:00'),(8,9,6,'Note','Please send me the agenda one week before each event.','2026-10-10 12:00:00'),(9,4,7,'Remark','Budget usage is on track for the term.','2026-10-11 12:00:00'),(10,4,7,'Remark','Feedback ratings are excellent, keep it up.','2026-11-11 12:00:00'),(11,5,8,'Note','Remember to record attendance right after every event.','2026-10-12 12:00:00'),(12,6,9,'Remark','Attendance at the last two events was below 60% of registrations; consider reminders.','2026-10-13 12:00:00'),(13,7,10,'Note','Good progress on the membership drive this month.','2026-10-14 12:00:00'),(14,7,10,'Remark','Feedback ratings are excellent, keep it up.','2026-11-14 12:00:00'),(15,8,11,'Note','Good progress on the membership drive this month.','2026-10-15 12:00:00'),(16,9,12,'Remark','Attendance at the last two events was below 60% of registrations; consider reminders.','2026-10-16 12:00:00'),(17,4,13,'Note','Remember to record attendance right after every event.','2026-10-17 12:00:00'),(18,4,13,'Remark','Feedback ratings are excellent, keep it up.','2026-11-17 12:00:00'),(19,4,13,'Warning','Two expense requests were submitted after the event date. This must not happen again.','2026-11-10 10:00:00'),(20,4,7,'Warning','The club held an unapproved gathering in a booked room. Next time the club may be suspended.','2026-11-15 10:00:00');
/*!40000 ALTER TABLE `advisornote` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_AdvisorNote_Insert` BEFORE INSERT ON `advisornote` FOR EACH ROW BEGIN
    IF NOT (NEW.AdvisorID <=> (SELECT AdvisorID FROM Club WHERE ClubID = NEW.ClubID)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only the current advisor of the club can write notes about it.';
    END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `announcement`
--

DROP TABLE IF EXISTS `announcement`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `announcement` (
  `AnnouncementID` int NOT NULL AUTO_INCREMENT,
  `AuthorUserID` int NOT NULL,
  `ClubID` int DEFAULT NULL,
  `EventID` int DEFAULT NULL,
  `Title` varchar(150) NOT NULL,
  `Body` text NOT NULL,
  `Audience` varchar(20) NOT NULL,
  `PublishedAt` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`AnnouncementID`),
  KEY `FK_Announcement_AuthorUserID` (`AuthorUserID`),
  KEY `FK_Announcement_ClubID` (`ClubID`),
  KEY `FK_Announcement_EventID` (`EventID`),
  KEY `IX_Announcement_Published` (`PublishedAt`),
  CONSTRAINT `FK_Announcement_AuthorUserID` FOREIGN KEY (`AuthorUserID`) REFERENCES `users` (`UserID`),
  CONSTRAINT `FK_Announcement_ClubID` FOREIGN KEY (`ClubID`) REFERENCES `club` (`ClubID`),
  CONSTRAINT `FK_Announcement_EventID` FOREIGN KEY (`EventID`) REFERENCES `event` (`EventID`),
  CONSTRAINT `CK_Announcement_Audience` CHECK ((`Audience` in (_utf8mb4'Everyone',_utf8mb4'AllStudents',_utf8mb4'AllClubLeaders',_utf8mb4'ClubMembers',_utf8mb4'EventRegistrants'))),
  CONSTRAINT `CK_Announcement_Target` CHECK ((((`Audience` = _utf8mb4'ClubMembers') and (`ClubID` is not null) and (`EventID` is null)) or ((`Audience` = _utf8mb4'EventRegistrants') and (`EventID` is not null) and (`ClubID` is null)) or ((`Audience` in (_utf8mb4'Everyone',_utf8mb4'AllStudents',_utf8mb4'AllClubLeaders')) and (`ClubID` is null) and (`EventID` is null))))
) ENGINE=InnoDB AUTO_INCREMENT=32 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `announcement`
--

LOCK TABLES `announcement` WRITE;
/*!40000 ALTER TABLE `announcement` DISABLE KEYS */;
INSERT INTO `announcement` VALUES (1,1,NULL,NULL,'Welcome to the new club management system','All club activities for 2026/2027 are now managed through this system: memberships, events, venue bookings and budgets.','Everyone','2026-09-10 09:00:00'),(2,2,NULL,NULL,'Club fair on September 22','Meet all active clubs at the Central Plaza on Tuesday, September 22, from 12:00 to 16:00.','AllStudents','2026-09-15 10:30:00'),(3,2,NULL,NULL,'Budget requests deadline','Club leaders: submit all expense requests for autumn events at least 5 days before the event date.','AllClubLeaders','2026-09-26 11:00:00'),(4,3,NULL,NULL,'Venue booking rules','Venue requests must cover the full event time including set-up. The Old Seminar Room is retired and can no longer be booked.','AllClubLeaders','2026-10-02 09:30:00'),(5,1,NULL,NULL,'Final exams: no events in the exam weeks','No club events will be approved during the final exam period (January 3 - January 15).','AllStudents','2026-11-20 13:00:00'),(6,2,NULL,NULL,'Activity points now visible','Students can now see their activity points from event attendance, feedback and board roles on the My activity page.','Everyone','2026-11-28 15:00:00'),(7,37,1,NULL,'Robotics & AI Club: first meeting','Welcome to the Robotics & AI Club! Our first general meeting is next week (Mondays 17:00, Lab 2).','ClubMembers','2026-09-20 18:00:00'),(8,37,1,NULL,'Robotics & AI Club: board elections results','Thank you for voting. The new board for this year is now listed on the club page.','ClubMembers','2026-10-05 19:00:00'),(9,45,2,NULL,'Competitive Programming Club: first meeting','Welcome to the Competitive Programming Club! Our first general meeting is next week (Wednesdays 16:00).','ClubMembers','2026-09-21 18:00:00'),(10,29,3,NULL,'Debate Society: first meeting','Welcome to the Debate Society! Our first general meeting is next week (Tuesdays 18:00).','ClubMembers','2026-09-22 18:00:00'),(11,29,3,NULL,'Debate Society: board elections results','Thank you for voting. The new board for this year is now listed on the club page.','ClubMembers','2026-10-07 19:00:00'),(12,46,4,NULL,'Astronomy Club: first meeting','Welcome to the Astronomy Club! Our first general meeting is next week (Thursdays 19:00).','ClubMembers','2026-09-23 18:00:00'),(13,10,5,NULL,'Photography Club: first meeting','Welcome to the Photography Club! Our first general meeting is next week (Sundays 15:00).','ClubMembers','2026-09-24 18:00:00'),(14,10,5,NULL,'Photography Club: board elections results','Thank you for voting. The new board for this year is now listed on the club page.','ClubMembers','2026-10-09 19:00:00'),(15,22,6,NULL,'Music Ensemble: first meeting','Welcome to the Music Ensemble! Our first general meeting is next week (Saturdays 14:00).','ClubMembers','2026-09-25 18:00:00'),(16,27,7,NULL,'Football Club: first meeting','Welcome to the Football Club! Our first general meeting is next week (Mondays & Thursdays 18:00).','ClubMembers','2026-09-26 18:00:00'),(17,27,7,NULL,'Football Club: board elections results','Thank you for voting. The new board for this year is now listed on the club page.','ClubMembers','2026-10-11 19:00:00'),(18,39,8,NULL,'Chess Club: first meeting','Welcome to the Chess Club! Our first general meeting is next week (Wednesdays 18:00).','ClubMembers','2026-09-27 18:00:00'),(19,35,9,NULL,'Volunteering Circle: first meeting','Welcome to the Volunteering Circle! Our first general meeting is next week (Fridays 10:00).','ClubMembers','2026-09-28 18:00:00'),(20,35,9,NULL,'Volunteering Circle: board elections results','Thank you for voting. The new board for this year is now listed on the club page.','ClubMembers','2026-10-13 19:00:00'),(21,47,10,NULL,'Entrepreneurship Club: first meeting','Welcome to the Entrepreneurship Club! Our first general meeting is next week (Tuesdays 17:00).','ClubMembers','2026-09-20 18:00:00'),(22,40,11,NULL,'Model United Nations: first meeting','Welcome to the Model United Nations! Our first general meeting is next week (Sundays 17:00).','ClubMembers','2026-09-21 18:00:00'),(23,40,11,NULL,'Model United Nations: board elections results','Thank you for voting. The new board for this year is now listed on the club page.','ClubMembers','2026-10-15 19:00:00'),(24,21,12,NULL,'Biotech Research Club: first meeting','Welcome to the Biotech Research Club! Our first general meeting is next week (Thursdays 16:00).','ClubMembers','2026-09-22 18:00:00'),(25,17,13,NULL,'Gaming Club: first meeting','Welcome to the Gaming Club! Our first general meeting is next week (Fridays 18:00).','ClubMembers','2026-09-23 18:00:00'),(26,17,13,NULL,'Gaming Club: board elections results','Thank you for voting. The new board for this year is now listed on the club page.','ClubMembers','2026-10-17 19:00:00'),(27,37,NULL,6,'Cancelled: Computer Vision in Robotics','Unfortunately \"Computer Vision in Robotics\" has been cancelled. We apologise for the inconvenience.','EventRegistrants','2026-10-04 16:00:00'),(28,29,NULL,17,'Cancelled: Public Speaking Clinic','Unfortunately \"Public Speaking Clinic\" has been cancelled. We apologise for the inconvenience.','EventRegistrants','2026-11-11 17:30:00'),(29,47,NULL,25,'Reminder: Founder Fireside Chat','A reminder that \"Founder Fireside Chat\" takes place on 2026-12-09. Please arrive 10 minutes early.','EventRegistrants','2026-12-08 09:00:00'),(30,35,NULL,26,'Reminder: Orphanage Visit','A reminder that \"Orphanage Visit\" takes place on 2026-12-13. Please arrive 10 minutes early.','EventRegistrants','2026-12-08 09:00:00'),(31,47,NULL,28,'Reminder: Startup Pitch Night','A reminder that \"Startup Pitch Night\" takes place on 2026-12-19. Please arrive 10 minutes early.','EventRegistrants','2026-12-08 09:00:00');
/*!40000 ALTER TABLE `announcement` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `announcementread`
--

DROP TABLE IF EXISTS `announcementread`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `announcementread` (
  `StudentID` int NOT NULL,
  `AnnouncementID` int NOT NULL,
  `ReadAt` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`StudentID`,`AnnouncementID`),
  KEY `FK_AnnouncementRead_AnnouncementID` (`AnnouncementID`),
  CONSTRAINT `FK_AnnouncementRead_AnnouncementID` FOREIGN KEY (`AnnouncementID`) REFERENCES `announcement` (`AnnouncementID`) ON DELETE CASCADE,
  CONSTRAINT `FK_AnnouncementRead_StudentID` FOREIGN KEY (`StudentID`) REFERENCES `student` (`UserID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `announcementread`
--

LOCK TABLES `announcementread` WRITE;
/*!40000 ALTER TABLE `announcementread` DISABLE KEYS */;
INSERT INTO `announcementread` VALUES (10,3,'2026-09-27 05:56:00'),(10,13,'2026-09-25 12:04:00'),(10,14,'2026-10-10 16:34:00'),(11,5,'2026-11-22 15:05:00'),(11,13,'2026-09-27 00:44:00'),(11,30,'2026-12-08 18:56:00'),(12,2,'2026-09-17 12:39:00'),(12,5,'2026-11-22 07:29:00'),(12,6,'2026-11-30 19:51:00'),(12,16,'2026-09-26 22:02:00'),(12,24,'2026-09-25 07:21:00'),(12,27,'2026-10-05 00:15:00'),(12,28,'2026-11-13 16:53:00'),(13,1,'2026-09-12 12:37:00'),(13,2,'2026-09-17 00:20:00'),(14,1,'2026-09-12 15:59:00'),(14,5,'2026-11-22 11:21:00'),(14,19,'2026-09-29 18:07:00'),(14,21,'2026-09-22 23:56:00'),(14,30,'2026-12-09 01:18:00'),(15,2,'2026-09-17 16:16:00'),(15,3,'2026-09-27 00:52:00'),(15,5,'2026-11-22 06:11:00'),(15,9,'2026-09-22 05:25:00'),(15,27,'2026-10-06 07:45:00'),(15,28,'2026-11-14 10:50:00'),(16,18,'2026-09-28 05:11:00'),(16,27,'2026-10-06 02:20:00'),(17,1,'2026-09-10 16:51:00'),(17,3,'2026-09-28 19:39:00'),(17,4,'2026-10-02 20:22:00'),(17,20,'2026-10-16 09:32:00'),(17,24,'2026-09-25 03:10:00'),(18,1,'2026-09-12 11:18:00'),(18,4,'2026-10-02 13:35:00'),(18,13,'2026-09-25 05:28:00'),(18,14,'2026-10-10 06:35:00'),(18,15,'2026-09-26 09:17:00'),(18,18,'2026-09-29 12:53:00'),(18,21,'2026-09-22 23:12:00'),(18,27,'2026-10-07 03:05:00'),(18,29,'2026-12-08 10:54:00'),(18,31,'2026-12-11 02:11:00'),(19,1,'2026-09-10 15:29:00'),(19,3,'2026-09-26 12:42:00'),(19,5,'2026-11-21 19:48:00'),(19,6,'2026-11-30 11:55:00'),(19,18,'2026-09-28 06:05:00'),(19,23,'2026-10-17 10:21:00'),(20,1,'2026-09-12 07:43:00'),(20,4,'2026-10-03 10:07:00'),(20,10,'2026-09-22 20:08:00'),(20,13,'2026-09-26 06:49:00'),(20,27,'2026-10-07 07:03:00'),(21,1,'2026-09-13 00:11:00'),(21,4,'2026-10-02 17:32:00'),(21,6,'2026-11-30 07:24:00'),(21,16,'2026-09-27 00:49:00'),(21,26,'2026-10-19 05:34:00'),(21,27,'2026-10-07 04:40:00'),(22,2,'2026-09-16 08:16:00'),(22,3,'2026-09-26 15:06:00'),(22,4,'2026-10-02 17:41:00'),(22,5,'2026-11-22 23:04:00'),(22,6,'2026-11-30 06:05:00'),(22,8,'2026-10-08 00:10:00'),(22,15,'2026-09-26 04:05:00'),(22,30,'2026-12-10 17:54:00'),(23,1,'2026-09-12 23:04:00'),(23,2,'2026-09-17 14:58:00'),(23,4,'2026-10-03 20:03:00'),(23,7,'2026-09-22 00:31:00'),(23,12,'2026-09-26 04:30:00'),(23,26,'2026-10-19 18:38:00'),(24,1,'2026-09-12 02:59:00'),(24,3,'2026-09-26 22:16:00'),(24,4,'2026-10-03 03:50:00'),(24,5,'2026-11-22 03:45:00'),(24,22,'2026-09-24 11:15:00'),(25,2,'2026-09-16 04:47:00'),(25,27,'2026-10-06 02:26:00'),(25,31,'2026-12-10 20:46:00'),(26,5,'2026-11-21 19:31:00'),(26,6,'2026-11-30 12:10:00'),(27,2,'2026-09-15 11:23:00'),(27,3,'2026-09-26 17:29:00'),(27,23,'2026-10-17 09:47:00'),(28,3,'2026-09-27 20:46:00'),(28,5,'2026-11-22 10:32:00'),(28,6,'2026-11-30 10:15:00'),(28,19,'2026-09-29 22:55:00'),(28,20,'2026-10-16 10:14:00'),(28,21,'2026-09-21 11:27:00'),(28,28,'2026-11-13 12:52:00'),(28,31,'2026-12-09 11:21:00'),(29,1,'2026-09-11 22:39:00'),(29,4,'2026-10-04 12:11:00'),(29,5,'2026-11-20 16:15:00'),(29,16,'2026-09-27 15:48:00'),(29,24,'2026-09-24 03:28:00'),(29,31,'2026-12-10 13:11:00'),(30,1,'2026-09-12 07:48:00'),(30,6,'2026-11-30 13:53:00'),(30,27,'2026-10-06 20:54:00'),(30,28,'2026-11-12 07:04:00'),(31,5,'2026-11-21 17:03:00'),(31,18,'2026-09-28 20:15:00'),(31,22,'2026-09-23 04:10:00'),(31,31,'2026-12-10 22:51:00'),(32,3,'2026-09-27 17:09:00'),(32,12,'2026-09-24 18:57:00'),(32,15,'2026-09-27 19:03:00'),(32,16,'2026-09-29 10:22:00'),(32,19,'2026-09-30 05:54:00'),(33,1,'2026-09-10 22:11:00'),(33,2,'2026-09-15 22:46:00'),(33,5,'2026-11-20 20:38:00'),(33,9,'2026-09-23 13:27:00'),(33,12,'2026-09-24 04:20:00'),(33,13,'2026-09-25 16:17:00'),(33,16,'2026-09-28 01:21:00'),(33,20,'2026-10-16 11:53:00'),(34,2,'2026-09-17 03:28:00'),(34,3,'2026-09-27 05:34:00'),(34,5,'2026-11-20 17:02:00'),(34,9,'2026-09-23 03:34:00'),(34,24,'2026-09-22 22:30:00'),(34,27,'2026-10-06 02:05:00'),(35,3,'2026-09-28 20:27:00'),(35,5,'2026-11-21 02:22:00'),(35,19,'2026-09-30 15:07:00'),(35,26,'2026-10-18 00:04:00'),(35,27,'2026-10-06 14:44:00'),(35,30,'2026-12-10 00:16:00'),(36,27,'2026-10-05 17:39:00'),(36,28,'2026-11-13 10:47:00'),(37,3,'2026-09-27 12:39:00'),(37,5,'2026-11-23 00:08:00'),(37,10,'2026-09-23 07:47:00'),(37,11,'2026-10-09 23:28:00'),(37,12,'2026-09-24 15:23:00'),(37,16,'2026-09-28 00:25:00'),(37,17,'2026-10-12 08:29:00'),(37,27,'2026-10-06 08:21:00'),(37,28,'2026-11-14 08:52:00'),(38,1,'2026-09-11 15:25:00'),(38,5,'2026-11-22 00:56:00'),(38,27,'2026-10-05 12:36:00'),(39,1,'2026-09-12 04:29:00'),(39,4,'2026-10-04 09:40:00'),(39,5,'2026-11-22 03:03:00'),(39,6,'2026-11-29 20:11:00'),(39,13,'2026-09-25 02:48:00'),(39,14,'2026-10-10 03:05:00'),(39,15,'2026-09-25 22:17:00'),(39,22,'2026-09-22 17:26:00'),(39,29,'2026-12-10 05:01:00'),(40,1,'2026-09-11 05:41:00'),(40,4,'2026-10-03 00:30:00'),(40,5,'2026-11-21 23:44:00'),(40,23,'2026-10-16 00:34:00'),(40,27,'2026-10-06 01:23:00'),(41,4,'2026-10-04 07:54:00'),(41,18,'2026-09-28 04:13:00'),(41,27,'2026-10-06 03:48:00'),(42,1,'2026-09-10 17:20:00'),(42,2,'2026-09-17 02:11:00'),(43,5,'2026-11-22 15:07:00'),(43,6,'2026-11-30 01:19:00'),(43,9,'2026-09-24 06:32:00'),(43,11,'2026-10-09 19:04:00'),(43,22,'2026-09-22 19:52:00'),(43,23,'2026-10-18 02:26:00'),(43,24,'2026-09-23 05:18:00'),(43,29,'2026-12-10 01:24:00'),(43,30,'2026-12-09 01:52:00'),(43,31,'2026-12-09 14:02:00'),(44,1,'2026-09-11 19:00:00'),(44,2,'2026-09-17 23:35:00'),(44,16,'2026-09-29 06:24:00'),(44,26,'2026-10-19 21:46:00'),(44,27,'2026-10-04 20:35:00'),(45,3,'2026-09-28 18:32:00'),(45,5,'2026-11-20 19:55:00'),(45,6,'2026-12-01 02:26:00'),(45,22,'2026-09-22 19:13:00'),(45,23,'2026-10-18 03:03:00'),(45,24,'2026-09-24 14:27:00'),(45,26,'2026-10-20 10:50:00'),(46,1,'2026-09-12 18:30:00'),(46,6,'2026-11-28 16:31:00'),(46,13,'2026-09-26 14:26:00'),(46,15,'2026-09-26 22:46:00'),(46,27,'2026-10-04 23:10:00'),(47,3,'2026-09-28 15:56:00'),(47,5,'2026-11-21 00:17:00'),(47,7,'2026-09-22 21:18:00'),(47,10,'2026-09-23 00:30:00'),(47,19,'2026-09-30 13:21:00'),(47,29,'2026-12-10 15:09:00'),(48,1,'2026-09-10 17:39:00'),(48,2,'2026-09-17 08:18:00'),(48,3,'2026-09-27 02:24:00'),(48,4,'2026-10-03 09:38:00'),(48,5,'2026-11-22 22:54:00'),(48,7,'2026-09-22 04:21:00'),(48,11,'2026-10-09 08:27:00'),(48,12,'2026-09-25 00:42:00'),(48,13,'2026-09-26 18:08:00'),(48,15,'2026-09-27 08:18:00'),(48,28,'2026-11-13 22:14:00'),(48,30,'2026-12-08 22:16:00'),(49,1,'2026-09-10 21:43:00'),(49,2,'2026-09-16 08:09:00'),(49,5,'2026-11-20 19:49:00'),(49,17,'2026-10-13 20:00:00'),(49,26,'2026-10-20 05:13:00'),(49,29,'2026-12-08 12:25:00');
/*!40000 ALTER TABLE `announcementread` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `budget`
--

DROP TABLE IF EXISTS `budget`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `budget` (
  `ClubID` int NOT NULL,
  `FiscalYear` smallint NOT NULL,
  `AllocatedAmount` decimal(12,2) NOT NULL,
  `AllocatedByAdminID` int NOT NULL,
  `AllocationDate` date NOT NULL DEFAULT (curdate()),
  `LastAdjustedAt` datetime DEFAULT NULL,
  `Notes` varchar(500) DEFAULT NULL,
  PRIMARY KEY (`ClubID`,`FiscalYear`),
  KEY `FK_Budget_AllocatedByAdminID` (`AllocatedByAdminID`),
  CONSTRAINT `FK_Budget_AllocatedByAdminID` FOREIGN KEY (`AllocatedByAdminID`) REFERENCES `admin` (`UserID`),
  CONSTRAINT `FK_Budget_ClubID` FOREIGN KEY (`ClubID`) REFERENCES `club` (`ClubID`),
  CONSTRAINT `CK_Budget_AllocatedAmount` CHECK ((`AllocatedAmount` >= 0)),
  CONSTRAINT `CK_Budget_FiscalYear` CHECK ((`FiscalYear` between 2000 and 2100))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `budget`
--

LOCK TABLES `budget` WRITE;
/*!40000 ALTER TABLE `budget` DISABLE KEYS */;
INSERT INTO `budget` VALUES (1,2025,11000.00,1,'2025-09-28',NULL,'Annual allocation for 2025/2026.'),(1,2026,15000.00,1,'2026-09-25','2026-11-15 12:00:00','Annual allocation for 2026/2027.'),(2,2025,10000.00,1,'2025-09-28',NULL,'Annual allocation for 2025/2026.'),(2,2026,29000.00,1,'2026-09-25',NULL,'Annual allocation for 2026/2027.'),(3,2025,18000.00,1,'2025-09-28',NULL,'Annual allocation for 2025/2026.'),(3,2026,16000.00,2,'2026-09-25',NULL,'Annual allocation for 2026/2027.'),(4,2025,9000.00,1,'2025-09-28',NULL,'Annual allocation for 2025/2026.'),(4,2026,9000.00,1,'2026-09-25',NULL,'Annual allocation for 2026/2027.'),(5,2025,7000.00,1,'2025-09-28',NULL,'Annual allocation for 2025/2026.'),(5,2026,22000.00,1,'2026-09-25',NULL,'Annual allocation for 2026/2027.'),(6,2025,12000.00,1,'2025-09-28',NULL,'Annual allocation for 2025/2026.'),(6,2026,13000.00,1,'2026-09-25',NULL,'Annual allocation for 2026/2027.'),(7,2026,24000.00,1,'2026-09-25',NULL,'Annual allocation for 2026/2027.'),(8,2026,13000.00,1,'2026-09-25',NULL,'Annual allocation for 2026/2027.'),(9,2026,15000.00,1,'2026-09-25',NULL,'Annual allocation for 2026/2027.'),(10,2026,11000.00,1,'2026-09-25',NULL,'Annual allocation for 2026/2027.'),(11,2026,24000.00,1,'2026-09-25',NULL,'Annual allocation for 2026/2027.'),(12,2026,10000.00,2,'2026-09-25',NULL,'Annual allocation for 2026/2027.'),(13,2026,20000.00,1,'2026-09-25',NULL,'Annual allocation for 2026/2027.');
/*!40000 ALTER TABLE `budget` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_Budget_NotBelowSpent` BEFORE UPDATE ON `budget` FOR EACH ROW BEGIN
    IF NEW.AllocatedAmount < (SELECT COALESCE(SUM(x.Amount), 0) FROM ExpenseRequest x
                              WHERE x.ClubID = NEW.ClubID AND x.FiscalYear = NEW.FiscalYear
                                AND x.Status = 'Approved') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The allocated amount cannot be lower than the already approved expenses.';
    END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `club`
--

DROP TABLE IF EXISTS `club`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `club` (
  `ClubID` int NOT NULL AUTO_INCREMENT,
  `Name` varchar(100) NOT NULL,
  `Category` varchar(30) NOT NULL,
  `Description` varchar(1000) DEFAULT NULL,
  `MeetingSchedule` varchar(100) DEFAULT NULL,
  `ContactEmail` varchar(100) DEFAULT NULL,
  `Status` varchar(10) NOT NULL DEFAULT 'Pending',
  `RequestDate` date NOT NULL DEFAULT (curdate()),
  `FounderStudentID` int NOT NULL,
  `ApprovedByAdminID` int DEFAULT NULL,
  `ApprovalDecisionDate` date DEFAULT NULL,
  `AdvisorID` int DEFAULT NULL,
  `AdvisorAssignedDate` date DEFAULT NULL,
  PRIMARY KEY (`ClubID`),
  UNIQUE KEY `UQ_Club_Name` (`Name`),
  KEY `FK_Club_FounderStudentID` (`FounderStudentID`),
  KEY `FK_Club_ApprovedByAdminID` (`ApprovedByAdminID`),
  KEY `FK_Club_AdvisorID` (`AdvisorID`),
  CONSTRAINT `FK_Club_AdvisorID` FOREIGN KEY (`AdvisorID`) REFERENCES `facultyadvisor` (`UserID`),
  CONSTRAINT `FK_Club_ApprovedByAdminID` FOREIGN KEY (`ApprovedByAdminID`) REFERENCES `admin` (`UserID`),
  CONSTRAINT `FK_Club_FounderStudentID` FOREIGN KEY (`FounderStudentID`) REFERENCES `student` (`UserID`),
  CONSTRAINT `CK_Club_Category` CHECK ((`Category` in (_utf8mb4'Academic',_utf8mb4'Technical',_utf8mb4'Cultural',_utf8mb4'Sports',_utf8mb4'Arts',_utf8mb4'Social',_utf8mb4'Volunteering',_utf8mb4'Other'))),
  CONSTRAINT `CK_Club_Status` CHECK ((`Status` in (_utf8mb4'Pending',_utf8mb4'Active',_utf8mb4'Rejected',_utf8mb4'Suspended',_utf8mb4'Closed')))
) ENGINE=InnoDB AUTO_INCREMENT=17 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `club`
--

LOCK TABLES `club` WRITE;
/*!40000 ALTER TABLE `club` DISABLE KEYS */;
INSERT INTO `club` VALUES (1,'Robotics & AI Club','Technical','Builds robots and AI projects; weekly build nights and an annual robotics competition.','Mondays 17:00, Lab 2','robotics.ai.club@example.edu','Active','2026-09-01',10,1,'2026-09-12',4,'2026-09-14'),(2,'Competitive Programming Club','Technical','Training for ICPC-style contests with weekly problem-solving sessions.','Wednesdays 16:00','competitive.programming.club@example.edu','Active','2026-09-02',13,2,'2026-09-13',5,'2026-09-15'),(3,'Debate Society','Academic','British Parliamentary debate practice and inter-university tournaments.','Tuesdays 18:00','debate.society@example.edu','Active','2026-09-03',16,1,'2026-09-14',6,'2026-09-16'),(4,'Astronomy Club','Academic','Stargazing nights, telescope sessions and talks on astrophysics.','Thursdays 19:00','astronomy.club@example.edu','Active','2026-09-04',19,2,'2026-09-15',7,'2026-09-17'),(5,'Photography Club','Arts','Photo walks, editing workshops and an end-of-term exhibition.','Sundays 15:00','photography.club@example.edu','Active','2026-09-05',22,1,'2026-09-16',8,'2026-09-18'),(6,'Music Ensemble','Arts','Student musicians rehearsing for campus concerts.','Saturdays 14:00','music.ensemble@example.edu','Active','2026-09-06',25,2,'2026-09-17',9,'2026-09-19'),(7,'Football Club','Sports','Five-a-side training and the inter-school football league.','Mondays & Thursdays 18:00','football.club@example.edu','Active','2026-09-07',28,1,'2026-09-18',4,'2026-09-20'),(8,'Chess Club','Social','Casual games, rapid tournaments and chess strategy lessons.','Wednesdays 18:00','chess.club@example.edu','Active','2026-09-08',31,2,'2026-09-19',5,'2026-09-21'),(9,'Volunteering Circle','Volunteering','Community service projects and charity drives in 6th of October City.','Fridays 10:00','volunteering.circle@example.edu','Active','2026-09-09',34,1,'2026-09-20',6,'2026-09-22'),(10,'Entrepreneurship Club','Other','Startup talks, pitch nights and founder mentoring.','Tuesdays 17:00','entrepreneurship.club@example.edu','Active','2026-09-10',37,2,'2026-09-21',7,'2026-09-23'),(11,'Model United Nations','Cultural','MUN training, resolution writing and the campus MUN conference.','Sundays 17:00','model.united.nations@example.edu','Active','2026-09-01',40,1,'2026-09-12',8,'2026-09-14'),(12,'Biotech Research Club','Academic','Journal club and hands-on lab skills for biotech students.','Thursdays 16:00','biotech.research.club@example.edu','Active','2026-09-02',43,2,'2026-09-13',9,'2026-09-15'),(13,'Gaming Club','Social','Esports teams and game-night socials.','Fridays 18:00','gaming.club@example.edu','Suspended','2026-09-03',46,1,'2026-09-14',4,'2026-09-16'),(14,'Film Society','Arts','Weekly screenings and discussions of classic and modern films.','Thursdays 20:00','film.society@example.edu','Pending','2026-11-20',49,NULL,NULL,NULL,NULL),(15,'Hiking & Outdoors Club','Sports','Weekend hikes and desert camping trips.','Saturdays 08:00','hiking.outdoors.club@example.edu','Pending','2026-11-21',12,NULL,NULL,NULL,NULL),(16,'Crypto Trading Club','Other','Discussion group on cryptocurrency trading strategies.',NULL,'crypto.trading.club@example.edu','Rejected','2026-11-22',15,2,'2026-12-01',NULL,NULL);
/*!40000 ALTER TABLE `club` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `event`
--

DROP TABLE IF EXISTS `event`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `event` (
  `EventID` int NOT NULL AUTO_INCREMENT,
  `ClubID` int NOT NULL,
  `CreatedByStudentID` int DEFAULT NULL,
  `Title` varchar(150) NOT NULL,
  `Description` varchar(2000) DEFAULT NULL,
  `Category` varchar(20) NOT NULL,
  `StartDateTime` datetime NOT NULL,
  `EndDateTime` datetime NOT NULL,
  `ExpectedAttendance` int DEFAULT NULL,
  `Capacity` int NOT NULL,
  `Status` varchar(10) NOT NULL DEFAULT 'Proposed',
  `CreatedAt` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `ApprovedByAdvisorID` int DEFAULT NULL,
  `ApprovalDecisionDate` datetime DEFAULT NULL,
  `ApprovalComment` varchar(500) DEFAULT NULL,
  PRIMARY KEY (`EventID`),
  KEY `FK_Event_CreatedByStudentID` (`CreatedByStudentID`),
  KEY `FK_Event_ApprovedByAdvisorID` (`ApprovedByAdvisorID`),
  KEY `IX_Event_ClubID_Start` (`ClubID`,`StartDateTime`),
  KEY `IX_Event_Start` (`StartDateTime`,`Status`,`Category`),
  CONSTRAINT `FK_Event_ApprovedByAdvisorID` FOREIGN KEY (`ApprovedByAdvisorID`) REFERENCES `facultyadvisor` (`UserID`),
  CONSTRAINT `FK_Event_ClubID` FOREIGN KEY (`ClubID`) REFERENCES `club` (`ClubID`),
  CONSTRAINT `FK_Event_CreatedByStudentID` FOREIGN KEY (`CreatedByStudentID`) REFERENCES `student` (`UserID`),
  CONSTRAINT `CK_Event_Capacity` CHECK ((`Capacity` > 0)),
  CONSTRAINT `CK_Event_Category` CHECK ((`Category` in (_utf8mb4'Workshop',_utf8mb4'Talk',_utf8mb4'Competition',_utf8mb4'Social',_utf8mb4'Trip',_utf8mb4'Meeting',_utf8mb4'Other'))),
  CONSTRAINT `CK_Event_ExpectedAttendance` CHECK (((`ExpectedAttendance` is null) or (`ExpectedAttendance` >= 0))),
  CONSTRAINT `CK_Event_Status` CHECK ((`Status` in (_utf8mb4'Proposed',_utf8mb4'Approved',_utf8mb4'Rejected',_utf8mb4'Cancelled',_utf8mb4'Completed'))),
  CONSTRAINT `CK_Event_Time` CHECK ((`EndDateTime` > `StartDateTime`))
) ENGINE=InnoDB AUTO_INCREMENT=39 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `event`
--

LOCK TABLES `event` WRITE;
/*!40000 ALTER TABLE `event` DISABLE KEYS */;
INSERT INTO `event` VALUES (1,7,27,'Fitness & Conditioning Session','Fitness & Conditioning Session organized by the Football Club. Open to all students; registration is required.','Workshop','2026-09-20 14:30:00','2026-09-20 16:00:00',33,40,'Completed','2026-08-31 14:30:00',4,'2026-09-01 14:30:00','Approved.'),(2,9,35,'Blood Donation Day','Blood Donation Day organized by the Volunteering Circle. Open to all students; registration is required.','Social','2026-09-23 10:00:00','2026-09-23 12:00:00',119,150,'Completed','2026-09-08 10:00:00',6,'2026-09-11 10:00:00','Approved, good initiative.'),(3,13,17,'Esports Qualifier','Esports Qualifier organized by the Gaming Club. Open to all students; registration is required.','Competition','2026-09-28 18:30:00','2026-09-28 20:30:00',22,30,'Completed','2026-09-04 18:30:00',4,'2026-09-08 18:30:00','Approved; keep attendance records.'),(4,6,22,'Winter Concert','Winter Concert organized by the Music Ensemble. Open to all students; registration is required.','Social','2026-09-30 10:30:00','2026-09-30 12:00:00',307,380,'Completed','2026-09-02 10:30:00',9,'2026-09-04 10:30:00','Approved, good initiative.'),(5,3,29,'Inter-University Debate Open','Inter-University Debate Open organized by the Debate Society. Open to all students; registration is required.','Competition','2026-10-05 17:00:00','2026-10-05 19:00:00',114,150,'Completed','2026-09-08 17:00:00',6,'2026-09-12 17:00:00','Approved.'),(6,1,37,'Computer Vision in Robotics','Computer Vision in Robotics organized by the Robotics & AI Club. Open to all students; registration is required.','Talk','2026-10-06 16:00:00','2026-10-06 18:00:00',88,100,'Cancelled','2026-09-20 16:00:00',4,'2026-09-21 16:00:00','Approved.'),(7,11,40,'Campus MUN Conference','Campus MUN Conference organized by the Model United Nations. Open to all students; registration is required.','Competition','2026-10-12 16:00:00','2026-10-12 18:00:00',131,200,'Completed','2026-09-24 16:00:00',8,'2026-09-26 16:00:00','Approved.'),(8,2,45,'Dynamic Programming Masterclass','Dynamic Programming Masterclass organized by the Competitive Programming Club. Open to all students; registration is required.','Talk','2026-10-15 14:00:00','2026-10-15 17:00:00',34,40,'Rejected','2026-09-25 14:00:00',5,'2026-09-27 14:00:00','Please merge with the similar event already approved.'),(9,1,37,'Intro to ROS Workshop','Intro to ROS Workshop organized by the Robotics & AI Club. Open to all students; registration is required.','Workshop','2026-10-19 18:30:00','2026-10-19 21:30:00',20,30,'Completed','2026-10-01 18:30:00',4,'2026-10-05 18:30:00','Approved, good initiative.'),(10,11,40,'MUN Delegate Training','MUN Delegate Training organized by the Model United Nations. Open to all students; registration is required.','Workshop','2026-10-21 14:30:00','2026-10-21 16:30:00',34,40,'Completed','2026-10-06 14:30:00',8,'2026-10-07 14:30:00','Approved; keep attendance records.'),(11,5,10,'Campus Photo Walk','Campus Photo Walk organized by the Photography Club. Open to all students; registration is required.','Trip','2026-10-25 18:30:00','2026-10-25 21:30:00',23,35,'Completed','2026-10-05 18:30:00',8,'2026-10-09 18:30:00','Approved - please share the agenda with members.'),(12,7,27,'Inter-School League Final','Inter-School League Final organized by the Football Club. Open to all students; registration is required.','Competition','2026-10-28 17:30:00','2026-10-28 19:30:00',176,250,'Completed','2026-10-06 17:30:00',4,'2026-10-08 17:30:00','Approved, good initiative.'),(13,1,37,'Robot Build Night','Robot Build Night organized by the Robotics & AI Club. Open to all students; registration is required.','Meeting','2026-10-31 12:30:00','2026-10-31 14:30:00',21,25,'Completed','2026-10-15 13:30:00',4,'2026-10-17 13:30:00','Approved; keep attendance records.'),(14,4,46,'Black Holes Explained','Black Holes Explained organized by the Astronomy Club. Open to all students; registration is required.','Talk','2026-11-04 10:00:00','2026-11-04 12:00:00',98,120,'Completed','2026-10-21 11:00:00',7,'2026-10-24 11:00:00','Approved, good initiative.'),(15,4,46,'Stargazing Night: Geminids','Stargazing Night: Geminids organized by the Astronomy Club. Open to all students; registration is required.','Social','2026-11-06 18:00:00','2026-11-06 21:00:00',165,200,'Completed','2026-10-19 19:00:00',7,'2026-10-20 19:00:00','Approved; keep attendance records.'),(16,2,45,'Weekly Contest Training #5','Weekly Contest Training #5 organized by the Competitive Programming Club. Open to all students; registration is required.','Workshop','2026-11-08 10:00:00','2026-11-08 13:00:00',24,30,'Completed','2026-10-17 11:00:00',5,'2026-10-18 11:00:00','Approved.'),(17,3,29,'Public Speaking Clinic','Public Speaking Clinic organized by the Debate Society. Open to all students; registration is required.','Workshop','2026-11-13 17:30:00','2026-11-13 19:00:00',21,35,'Cancelled','2026-10-25 18:30:00',6,'2026-10-29 18:30:00','Approved.'),(18,8,39,'Openings Strategy Lesson','Openings Strategy Lesson organized by the Chess Club. Open to all students; registration is required.','Workshop','2026-11-16 10:00:00','2026-11-16 11:30:00',13,20,'Completed','2026-10-30 10:00:00',5,'2026-11-03 10:00:00','Approved, good initiative.'),(19,6,22,'Autumn Acoustic Night','Autumn Acoustic Night organized by the Music Ensemble. Open to all students; registration is required.','Social','2026-11-20 10:30:00','2026-11-20 12:30:00',121,200,'Completed','2026-11-02 10:30:00',9,'2026-11-04 10:30:00','Approved; keep attendance records.'),(20,4,46,'Telescope Basics','Telescope Basics organized by the Astronomy Club. Open to all students; registration is required.','Workshop','2026-11-24 16:00:00','2026-11-24 19:00:00',15,25,'Completed','2026-11-08 16:00:00',7,'2026-11-11 16:00:00','Approved; keep attendance records.'),(21,12,21,'CRISPR Journal Club','CRISPR Journal Club organized by the Biotech Research Club. Open to all students; registration is required.','Meeting','2026-11-25 12:30:00','2026-11-25 14:00:00',17,20,'Rejected','2026-10-30 12:30:00',9,'2026-11-03 12:30:00','Budget plan is missing; please resubmit with details.'),(22,1,37,'Line-Follower Robot Competition','Line-Follower Robot Competition organized by the Robotics & AI Club. Open to all students; registration is required.','Competition','2026-11-29 17:00:00','2026-11-29 18:30:00',88,120,'Completed','2026-11-11 17:00:00',4,'2026-11-14 17:00:00','Approved; keep attendance records.'),(23,10,47,'From Idea to MVP','From Idea to MVP organized by the Entrepreneurship Club. Open to all students; registration is required.','Talk','2026-12-03 12:30:00','2026-12-03 15:30:00',69,100,'Completed','2026-11-16 12:30:00',7,'2026-11-17 12:30:00','Approved.'),(24,8,39,'Simultaneous Exhibition','Simultaneous Exhibition organized by the Chess Club. Open to all students; registration is required.','Social','2026-12-07 12:00:00','2026-12-07 13:30:00',22,35,'Completed','2026-11-20 12:00:00',5,'2026-11-22 12:00:00','Approved - please share the agenda with members.'),(25,10,47,'Founder Fireside Chat','Founder Fireside Chat organized by the Entrepreneurship Club. Open to all students; registration is required.','Talk','2026-12-09 10:30:00','2026-12-09 12:30:00',99,150,'Approved','2026-11-17 10:30:00',7,'2026-11-18 10:30:00','Approved - please share the agenda with members.'),(26,9,35,'Orphanage Visit','Orphanage Visit organized by the Volunteering Circle. Open to all students; registration is required.','Trip','2026-12-13 12:30:00','2026-12-13 14:30:00',12,12,'Approved','2026-11-18 12:30:00',6,'2026-11-20 12:30:00','Approved; keep attendance records.'),(27,5,10,'Lightroom Editing Workshop','Lightroom Editing Workshop organized by the Photography Club. Open to all students; registration is required.','Workshop','2026-12-17 10:30:00','2026-12-17 13:30:00',20,30,'Proposed','2026-11-28 10:30:00',NULL,NULL,NULL),(28,10,47,'Startup Pitch Night','Startup Pitch Night organized by the Entrepreneurship Club. Open to all students; registration is required.','Competition','2026-12-19 12:30:00','2026-12-19 14:30:00',87,120,'Approved','2026-11-27 12:30:00',7,'2026-11-29 12:30:00','Approved, good initiative.'),(29,8,39,'Rapid Chess Tournament','Rapid Chess Tournament organized by the Chess Club. Open to all students; registration is required.','Competition','2026-12-24 14:30:00','2026-12-24 17:30:00',29,40,'Approved','2026-12-07 14:30:00',5,'2026-12-08 14:30:00','Approved, good initiative.'),(30,9,35,'Winter Clothes Drive','Winter Clothes Drive organized by the Volunteering Circle. Open to all students; registration is required.','Social','2026-12-28 12:00:00','2026-12-28 13:30:00',79,120,'Proposed','2026-11-28 12:00:00',NULL,NULL,NULL),(31,7,27,'Five-a-Side Tournament','Five-a-Side Tournament organized by the Football Club. Open to all students; registration is required.','Competition','2026-12-31 10:00:00','2026-12-31 11:30:00',101,120,'Approved','2026-12-02 10:00:00',4,'2026-12-06 10:00:00','Approved; keep attendance records.'),(32,5,10,'Term Photo Exhibition','Term Photo Exhibition organized by the Photography Club. Open to all students; registration is required.','Social','2027-01-02 10:00:00','2027-01-02 12:00:00',117,150,'Approved','2026-12-06 10:00:00',8,'2026-12-09 10:00:00','Approved - please share the agenda with members.'),(33,13,17,'Retro Game Night','Retro Game Night organized by the Gaming Club. Open to all students; registration is required.','Social','2027-01-06 12:30:00','2027-01-06 15:30:00',31,35,'Rejected','2026-12-22 12:30:00',4,'2026-12-25 12:30:00','Please merge with the similar event already approved.'),(34,3,29,'Novice Debate Workshop','Novice Debate Workshop organized by the Debate Society. Open to all students; registration is required.','Workshop','2027-01-11 17:30:00','2027-01-11 19:30:00',32,40,'Approved','2026-12-12 17:30:00',6,'2026-12-16 17:30:00','Approved, good initiative.'),(35,2,45,'Campus Programming Contest','Campus Programming Contest organized by the Competitive Programming Club. Open to all students; registration is required.','Competition','2027-01-13 18:00:00','2027-01-13 21:00:00',72,100,'Approved','2026-12-14 18:00:00',5,'2026-12-15 18:00:00','Approved; keep attendance records.'),(36,12,21,'Biotech Careers Panel','Biotech Careers Panel organized by the Biotech Research Club. Open to all students; registration is required.','Talk','2027-01-16 16:30:00','2027-01-16 18:00:00',93,120,'Proposed','2026-12-24 16:30:00',NULL,NULL,NULL),(37,6,22,'Open Rehearsal','Open Rehearsal organized by the Music Ensemble. Open to all students; registration is required.','Meeting','2027-01-21 14:30:00','2027-01-21 16:30:00',22,35,'Approved','2026-12-29 14:30:00',9,'2026-12-30 14:30:00','Approved.'),(38,12,21,'Lab Skills: PCR Basics','Lab Skills: PCR Basics organized by the Biotech Research Club. Open to all students; registration is required.','Workshop','2027-01-23 12:30:00','2027-01-23 14:30:00',18,25,'Rejected','2026-12-31 12:30:00',9,'2027-01-03 12:30:00','Budget plan is missing; please resubmit with details.');
/*!40000 ALTER TABLE `event` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_Event_Insert` BEFORE INSERT ON `event` FOR EACH ROW BEGIN
    IF (SELECT Status FROM Club WHERE ClubID = NEW.ClubID) <> 'Active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only active clubs can create events.';
    END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_Event_Update` BEFORE UPDATE ON `event` FOR EACH ROW BEGIN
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
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `expenserequest`
--

DROP TABLE IF EXISTS `expenserequest`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `expenserequest` (
  `ExpenseID` int NOT NULL AUTO_INCREMENT,
  `EventID` int NOT NULL,
  `ClubID` int NOT NULL,
  `FiscalYear` smallint NOT NULL,
  `SubmittedByStudentID` int NOT NULL,
  `Amount` decimal(12,2) NOT NULL,
  `Category` varchar(15) NOT NULL,
  `Description` varchar(500) DEFAULT NULL,
  `SubmittedAt` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `Status` varchar(10) NOT NULL DEFAULT 'Pending',
  `ReviewedByAdvisorID` int DEFAULT NULL,
  `DecisionDate` datetime DEFAULT NULL,
  `Justification` varchar(500) DEFAULT NULL,
  PRIMARY KEY (`ExpenseID`),
  KEY `FK_ExpenseRequest_EventID` (`EventID`),
  KEY `FK_ExpenseRequest_SubmittedBy` (`SubmittedByStudentID`),
  KEY `FK_ExpenseRequest_ReviewedBy` (`ReviewedByAdvisorID`),
  KEY `IX_Expense_Budget` (`ClubID`,`FiscalYear`,`Status`),
  CONSTRAINT `FK_Expense_Budget` FOREIGN KEY (`ClubID`, `FiscalYear`) REFERENCES `budget` (`ClubID`, `FiscalYear`),
  CONSTRAINT `FK_ExpenseRequest_EventID` FOREIGN KEY (`EventID`) REFERENCES `event` (`EventID`),
  CONSTRAINT `FK_ExpenseRequest_ReviewedBy` FOREIGN KEY (`ReviewedByAdvisorID`) REFERENCES `facultyadvisor` (`UserID`),
  CONSTRAINT `FK_ExpenseRequest_SubmittedBy` FOREIGN KEY (`SubmittedByStudentID`) REFERENCES `student` (`UserID`),
  CONSTRAINT `CK_ExpenseRequest_Amount` CHECK ((`Amount` > 0)),
  CONSTRAINT `CK_ExpenseRequest_Category` CHECK ((`Category` in (_utf8mb4'Catering',_utf8mb4'Printing',_utf8mb4'Equipment',_utf8mb4'Transport',_utf8mb4'Prizes',_utf8mb4'Marketing',_utf8mb4'Other'))),
  CONSTRAINT `CK_ExpenseRequest_Status` CHECK ((`Status` in (_utf8mb4'Pending',_utf8mb4'Approved',_utf8mb4'Rejected')))
) ENGINE=InnoDB AUTO_INCREMENT=45 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `expenserequest`
--

LOCK TABLES `expenserequest` WRITE;
/*!40000 ALTER TABLE `expenserequest` DISABLE KEYS */;
INSERT INTO `expenserequest` VALUES (1,1,7,2026,27,200.00,'Printing','Printing for \"Fitness & Conditioning Session\"','2026-09-14 14:30:00','Approved',4,'2026-09-15 14:30:00','Approved within budget.'),(2,2,9,2026,35,1900.00,'Catering','Catering for \"Blood Donation Day\"','2026-09-18 10:00:00','Approved',6,'2026-09-21 10:00:00','Quotation attached; approved.'),(3,2,9,2026,32,1750.00,'Marketing','Marketing for \"Blood Donation Day\"','2026-09-15 10:00:00','Approved',6,'2026-09-17 10:00:00','Reasonable cost.'),(4,3,13,2026,17,200.00,'Prizes','Prizes for \"Esports Qualifier\"','2026-09-16 18:30:00','Approved',4,'2026-09-17 18:30:00','Approved within budget.'),(5,4,6,2026,22,650.00,'Catering','Catering for \"Winter Concert\"','2026-09-22 10:30:00','Approved',9,'2026-09-23 10:30:00','Quotation attached; approved.'),(6,4,6,2026,32,700.00,'Marketing','Marketing for \"Winter Concert\"','2026-09-23 10:30:00','Approved',9,'2026-09-24 10:30:00','Approved within budget.'),(7,5,3,2026,29,750.00,'Prizes','Prizes for \"Inter-University Debate Open\"','2026-09-23 17:00:00','Rejected',6,'2026-09-26 17:00:00','Amount too high for the expected attendance.'),(8,5,3,2026,37,1700.00,'Catering','Catering for \"Inter-University Debate Open\"','2026-09-30 17:00:00','Approved',6,'2026-10-01 17:00:00','Approved within budget.'),(9,7,11,2026,40,800.00,'Prizes','Prizes for \"Campus MUN Conference\"','2026-09-30 16:00:00','Approved',8,'2026-10-03 16:00:00','Quotation attached; approved.'),(10,7,11,2026,19,850.00,'Catering','Catering for \"Campus MUN Conference\"','2026-10-04 16:00:00','Rejected',8,'2026-10-05 16:00:00','Amount too high for the expected attendance.'),(11,9,1,2026,37,750.00,'Printing','Printing for \"Intro to ROS Workshop\"','2026-10-11 18:30:00','Approved',4,'2026-10-12 18:30:00','Approved within budget.'),(12,10,11,2026,40,250.00,'Printing','Printing for \"MUN Delegate Training\"','2026-10-10 14:30:00','Approved',8,'2026-10-11 14:30:00','Reasonable cost.'),(13,11,5,2026,10,1900.00,'Transport','Transport for \"Campus Photo Walk\"','2026-10-18 18:30:00','Approved',8,'2026-10-19 18:30:00','Reasonable cost.'),(14,12,7,2026,27,1700.00,'Prizes','Prizes for \"Inter-School League Final\"','2026-10-16 17:30:00','Approved',4,'2026-10-19 17:30:00','Approved within budget.'),(15,12,7,2026,29,650.00,'Catering','Catering for \"Inter-School League Final\"','2026-10-20 17:30:00','Approved',4,'2026-10-23 17:30:00','Quotation attached; approved.'),(16,13,1,2026,37,450.00,'Catering','Catering for \"Robot Build Night\"','2026-10-24 13:30:00','Approved',4,'2026-10-25 13:30:00','Approved within budget.'),(17,14,4,2026,46,700.00,'Catering','Catering for \"Black Holes Explained\"','2026-10-27 11:00:00','Approved',7,'2026-10-30 10:00:00','Reasonable cost.'),(18,14,4,2026,48,450.00,'Marketing','Marketing for \"Black Holes Explained\"','2026-10-26 11:00:00','Rejected',7,'2026-10-28 11:00:00','Please get a second quotation.'),(19,15,4,2026,46,800.00,'Catering','Catering for \"Stargazing Night: Geminids\"','2026-10-31 18:00:00','Approved',7,'2026-11-02 18:00:00','Approved within budget.'),(20,15,4,2026,48,1450.00,'Marketing','Marketing for \"Stargazing Night: Geminids\"','2026-10-29 19:00:00','Approved',7,'2026-10-31 18:00:00','Quotation attached; approved.'),(21,16,2,2026,45,350.00,'Printing','Printing for \"Weekly Contest Training #5\"','2026-11-03 10:00:00','Approved',5,'2026-11-04 10:00:00','Approved within budget.'),(22,18,8,2026,39,1000.00,'Printing','Printing for \"Openings Strategy Lesson\"','2026-11-09 10:00:00','Approved',5,'2026-11-10 10:00:00','Reasonable cost.'),(23,19,6,2026,22,1750.00,'Catering','Catering for \"Autumn Acoustic Night\"','2026-11-13 10:30:00','Approved',9,'2026-11-15 10:30:00','Approved within budget.'),(24,19,6,2026,32,900.00,'Marketing','Marketing for \"Autumn Acoustic Night\"','2026-11-11 10:30:00','Approved',9,'2026-11-12 10:30:00','Quotation attached; approved.'),(25,20,4,2026,46,1550.00,'Printing','Printing for \"Telescope Basics\"','2026-11-14 16:00:00','Approved',7,'2026-11-15 16:00:00','Quotation attached; approved.'),(26,22,1,2026,37,1500.00,'Prizes','Prizes for \"Line-Follower Robot Competition\"','2026-11-17 17:00:00','Approved',4,'2026-11-18 17:00:00','Approved within budget.'),(27,22,1,2026,48,800.00,'Catering','Catering for \"Line-Follower Robot Competition\"','2026-11-20 17:00:00','Approved',4,'2026-11-21 17:00:00','Quotation attached; approved.'),(28,23,10,2026,47,1800.00,'Catering','Catering for \"From Idea to MVP\"','2026-11-26 12:30:00','Approved',7,'2026-11-29 12:30:00','Reasonable cost.'),(29,23,10,2026,18,1950.00,'Marketing','Marketing for \"From Idea to MVP\"','2026-11-27 12:30:00','Rejected',7,'2026-11-28 12:30:00','Not an eligible expense category.'),(30,24,8,2026,39,450.00,'Catering','Catering for \"Simultaneous Exhibition\"','2026-11-30 12:00:00','Rejected',5,'2026-12-01 12:00:00','Please get a second quotation.'),(31,25,10,2026,47,1450.00,'Catering','Catering for \"Founder Fireside Chat\"','2026-12-04 10:30:00','Pending',NULL,NULL,NULL),(32,25,10,2026,18,200.00,'Marketing','Marketing for \"Founder Fireside Chat\"','2026-12-03 10:30:00','Pending',NULL,NULL,NULL),(33,26,9,2026,35,1150.00,'Transport','Transport for \"Orphanage Visit\"','2026-12-07 12:30:00','Approved',6,'2026-12-09 12:30:00','Approved within budget.'),(34,28,10,2026,47,600.00,'Prizes','Prizes for \"Startup Pitch Night\"','2026-12-08 12:30:00','Approved',7,'2026-12-10 12:30:00','Approved within budget.'),(35,28,10,2026,18,500.00,'Catering','Catering for \"Startup Pitch Night\"','2026-12-07 12:30:00','Approved',7,'2026-12-09 12:30:00','Quotation attached; approved.'),(36,29,8,2026,39,200.00,'Prizes','Prizes for \"Rapid Chess Tournament\"','2026-12-17 14:30:00','Pending',NULL,NULL,NULL),(37,31,7,2026,27,1050.00,'Prizes','Prizes for \"Five-a-Side Tournament\"','2026-12-21 10:00:00','Pending',NULL,NULL,NULL),(38,31,7,2026,29,800.00,'Catering','Catering for \"Five-a-Side Tournament\"','2026-12-22 10:00:00','Approved',4,'2026-12-24 10:00:00','Approved within budget.'),(39,32,5,2026,10,1450.00,'Catering','Catering for \"Term Photo Exhibition\"','2026-12-27 10:00:00','Pending',NULL,NULL,NULL),(40,32,5,2026,20,750.00,'Marketing','Marketing for \"Term Photo Exhibition\"','2026-12-26 10:00:00','Approved',8,'2026-12-28 10:00:00','Reasonable cost.'),(41,34,3,2026,29,850.00,'Printing','Printing for \"Novice Debate Workshop\"','2027-01-02 17:30:00','Pending',NULL,NULL,NULL),(42,35,2,2026,45,300.00,'Prizes','Prizes for \"Campus Programming Contest\"','2027-01-06 18:00:00','Pending',NULL,NULL,NULL),(43,35,2,2026,21,1000.00,'Catering','Catering for \"Campus Programming Contest\"','2027-01-04 18:00:00','Pending',NULL,NULL,NULL),(44,37,6,2026,22,1250.00,'Catering','Catering for \"Open Rehearsal\"','2027-01-11 14:30:00','Pending',NULL,NULL,NULL);
/*!40000 ALTER TABLE `expenserequest` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_ExpenseRequest_Insert` BEFORE INSERT ON `expenserequest` FOR EACH ROW BEGIN
    IF NOT EXISTS (SELECT 1 FROM Membership m WHERE m.StudentID = NEW.SubmittedByStudentID
                   AND m.ClubID = NEW.ClubID AND m.Status = 'Active' AND m.Role <> 'Member') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only a board member (club leader) of the club can submit expense requests.';
    END IF;
    CALL sp_CheckExpense(NULL, NEW.EventID, NEW.ClubID, NEW.FiscalYear, NEW.Amount, NEW.Status,
                         NEW.ReviewedByAdvisorID, 1);
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_ExpenseRequest_Update` BEFORE UPDATE ON `expenserequest` FOR EACH ROW BEGIN
    CALL sp_CheckExpense(NEW.ExpenseID, NEW.EventID, NEW.ClubID, NEW.FiscalYear, NEW.Amount, NEW.Status,
                         NEW.ReviewedByAdvisorID,
                         IF(NEW.ReviewedByAdvisorID <=> OLD.ReviewedByAdvisorID, 0, 1));
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `facultyadvisor`
--

DROP TABLE IF EXISTS `facultyadvisor`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `facultyadvisor` (
  `UserID` int NOT NULL,
  `StaffNumber` varchar(15) NOT NULL,
  `Title` varchar(30) NOT NULL,
  `Department` varchar(60) NOT NULL,
  `OfficeLocation` varchar(60) DEFAULT NULL,
  PRIMARY KEY (`UserID`),
  UNIQUE KEY `UQ_FacultyAdvisor_StaffNumber` (`StaffNumber`),
  CONSTRAINT `FK_FacultyAdvisor_UserID` FOREIGN KEY (`UserID`) REFERENCES `users` (`UserID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `facultyadvisor`
--

LOCK TABLES `facultyadvisor` WRITE;
/*!40000 ALTER TABLE `facultyadvisor` DISABLE KEYS */;
INSERT INTO `facultyadvisor` VALUES (4,'FAC-1001','Associate Professor','Computer Science & AI','Academic Building A, Office 268'),(5,'FAC-1002','Professor','Physics','Academic Building A, Office 271'),(6,'FAC-1003','Assistant Professor','Biomedical Sciences','Academic Building A, Office 216'),(7,'FAC-1004','Associate Professor','Engineering','Academic Building C, Office 246'),(8,'FAC-1005','Assistant Professor','Humanities','Academic Building A, Office 203'),(9,'FAC-1006','Lecturer','Business','Academic Building A, Office 235');
/*!40000 ALTER TABLE `facultyadvisor` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_FacultyAdvisor_Subtype` BEFORE INSERT ON `facultyadvisor` FOR EACH ROW BEGIN
    IF (SELECT UserType FROM Users WHERE UserID = NEW.UserID) <> 'Advisor' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only users of type Advisor can be stored in FacultyAdvisor.';
    END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `feedback`
--

DROP TABLE IF EXISTS `feedback`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `feedback` (
  `StudentID` int NOT NULL,
  `EventID` int NOT NULL,
  `Rating` tinyint NOT NULL,
  `Comment` varchar(1000) DEFAULT NULL,
  `SubmittedAt` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`StudentID`,`EventID`),
  KEY `FK_Feedback_EventID` (`EventID`),
  CONSTRAINT `FK_Feedback_EventID` FOREIGN KEY (`EventID`) REFERENCES `event` (`EventID`),
  CONSTRAINT `FK_Feedback_StudentID` FOREIGN KEY (`StudentID`) REFERENCES `student` (`UserID`),
  CONSTRAINT `CK_Feedback_Rating` CHECK ((`Rating` between 1 and 5))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `feedback`
--

LOCK TABLES `feedback` WRITE;
/*!40000 ALTER TABLE `feedback` DISABLE KEYS */;
INSERT INTO `feedback` VALUES (10,1,4,'Needed more hands-on time.','2026-09-20 16:00:00'),(10,4,4,NULL,'2026-10-02 12:00:00'),(10,5,5,'Started late but content was good.','2026-10-06 19:00:00'),(10,10,4,'Needed more hands-on time.','2026-10-21 16:30:00'),(10,12,3,'Would love a follow-up session.','2026-10-28 19:30:00'),(10,14,5,'Would love a follow-up session.','2026-11-05 12:00:00'),(10,15,3,'Fun and useful.','2026-11-09 21:00:00'),(10,24,5,'Good atmosphere.','2026-12-08 13:30:00'),(11,1,3,'Fun and useful.','2026-09-23 16:00:00'),(11,3,3,'Started late but content was good.','2026-10-01 20:30:00'),(11,4,4,'Excellent event.','2026-10-02 12:00:00'),(11,5,4,'Would love a follow-up session.','2026-10-05 19:00:00'),(11,9,5,'Learned a lot, thanks!','2026-10-22 21:30:00'),(11,12,4,'Started late but content was good.','2026-10-30 18:30:00'),(11,14,4,'Would love a follow-up session.','2026-11-04 12:00:00'),(11,19,1,'Good atmosphere.','2026-11-23 12:30:00'),(11,20,4,'Needed more hands-on time.','2026-11-24 19:00:00'),(12,20,3,NULL,'2026-11-24 19:00:00'),(12,24,3,'Fun and useful.','2026-12-09 13:30:00'),(13,10,3,'Needed more hands-on time.','2026-10-21 16:30:00'),(13,20,4,'Excellent event.','2026-11-25 19:00:00'),(14,1,5,'Good atmosphere.','2026-09-21 16:00:00'),(14,2,5,'Great speakers.','2026-09-26 12:00:00'),(14,10,3,'Excellent event.','2026-10-21 16:30:00'),(14,15,3,'Would love a follow-up session.','2026-11-06 21:00:00'),(14,19,3,'Excellent event.','2026-11-23 12:30:00'),(15,1,3,'Very well organized.','2026-09-21 16:00:00'),(15,4,5,'Would love a follow-up session.','2026-10-03 12:00:00'),(15,15,1,NULL,'2026-11-06 21:00:00'),(16,2,3,'Excellent event.','2026-09-24 12:00:00'),(16,3,3,'Very well organized.','2026-09-28 20:30:00'),(16,14,3,'Good atmosphere.','2026-11-04 12:00:00'),(16,16,3,'Would love a follow-up session.','2026-11-09 13:00:00'),(16,18,5,'Fun and useful.','2026-11-18 11:30:00'),(16,22,4,'Very well organized.','2026-11-29 18:30:00'),(16,24,5,'Needed more hands-on time.','2026-12-10 13:30:00'),(17,2,3,'Excellent event.','2026-09-25 12:00:00'),(17,4,5,'Excellent event.','2026-10-02 12:00:00'),(17,11,4,NULL,'2026-10-27 21:30:00'),(17,12,4,'Needed more hands-on time.','2026-10-31 18:30:00'),(17,20,1,'Great speakers.','2026-11-24 19:00:00'),(18,2,4,'Very well organized.','2026-09-23 12:00:00'),(18,10,4,'Learned a lot, thanks!','2026-10-21 16:30:00'),(18,11,4,'Excellent event.','2026-10-25 21:30:00'),(18,20,4,'Good atmosphere.','2026-11-25 19:00:00'),(18,23,2,'Great speakers.','2026-12-04 15:30:00'),(19,1,2,'Learned a lot, thanks!','2026-09-21 16:00:00'),(19,7,3,'Started late but content was good.','2026-10-14 18:00:00'),(19,9,1,'The room was too crowded.','2026-10-19 21:30:00'),(19,14,4,'Started late but content was good.','2026-11-06 12:00:00'),(19,18,4,NULL,'2026-11-18 11:30:00'),(19,22,4,'Started late but content was good.','2026-12-01 18:30:00'),(20,15,3,'Needed more hands-on time.','2026-11-07 21:00:00'),(20,24,4,'Excellent event.','2026-12-10 13:30:00'),(21,1,1,'The room was too crowded.','2026-09-21 16:00:00'),(21,12,5,'The room was too crowded.','2026-10-31 18:30:00'),(21,20,4,NULL,'2026-11-27 19:00:00'),(21,23,3,'Needed more hands-on time.','2026-12-03 15:30:00'),(21,24,5,NULL,'2026-12-07 13:30:00'),(22,2,4,'Started late but content was good.','2026-09-25 12:00:00'),(22,4,3,'Learned a lot, thanks!','2026-10-02 12:00:00'),(22,19,5,'Great speakers.','2026-11-23 12:30:00'),(22,20,5,'Great speakers.','2026-11-27 19:00:00'),(22,22,5,NULL,'2026-12-01 18:30:00'),(23,4,5,'Good atmosphere.','2026-10-03 12:00:00'),(23,13,5,'Needed more hands-on time.','2026-11-02 14:30:00'),(23,20,1,NULL,'2026-11-26 19:00:00'),(23,23,5,'Great speakers.','2026-12-06 15:30:00'),(24,4,3,'The room was too crowded.','2026-10-02 12:00:00'),(24,7,3,'Fun and useful.','2026-10-12 18:00:00'),(24,14,4,'Very well organized.','2026-11-04 12:00:00'),(25,2,5,'Great speakers.','2026-09-23 12:00:00'),(25,10,3,NULL,'2026-10-23 16:30:00'),(25,24,2,'Excellent event.','2026-12-10 13:30:00'),(26,2,5,'Excellent event.','2026-09-23 12:00:00'),(26,5,4,NULL,'2026-10-05 19:00:00'),(26,11,3,'Excellent event.','2026-10-26 21:30:00'),(26,13,5,'Needed more hands-on time.','2026-10-31 14:30:00'),(26,14,5,NULL,'2026-11-07 12:00:00'),(27,1,4,'Good atmosphere.','2026-09-22 16:00:00'),(27,11,4,'Excellent event.','2026-10-26 21:30:00'),(27,12,1,'Started late but content was good.','2026-10-29 19:30:00'),(27,13,1,'Great speakers.','2026-11-02 14:30:00'),(27,19,5,'Great speakers.','2026-11-20 12:30:00'),(27,24,4,'Good atmosphere.','2026-12-10 13:30:00'),(28,1,3,'Needed more hands-on time.','2026-09-23 16:00:00'),(28,7,3,'Very well organized.','2026-10-14 18:00:00'),(28,24,4,'Fun and useful.','2026-12-07 13:30:00'),(29,1,1,NULL,'2026-09-20 16:00:00'),(29,5,5,'Great speakers.','2026-10-07 19:00:00'),(29,12,4,'Good atmosphere.','2026-10-28 19:30:00'),(29,15,5,'Excellent event.','2026-11-07 21:00:00'),(30,2,2,'Good atmosphere.','2026-09-26 12:00:00'),(30,10,5,NULL,'2026-10-23 16:30:00'),(30,14,5,'Good atmosphere.','2026-11-04 12:00:00'),(30,15,1,'Excellent event.','2026-11-08 21:00:00'),(30,20,4,'Great speakers.','2026-11-24 19:00:00'),(30,24,5,'The room was too crowded.','2026-12-07 13:30:00'),(31,7,3,'Great speakers.','2026-10-14 18:00:00'),(31,14,5,'Good atmosphere.','2026-11-06 12:00:00'),(31,15,4,'Fun and useful.','2026-11-08 21:00:00'),(31,18,3,'Would love a follow-up session.','2026-11-17 11:30:00'),(31,22,5,NULL,'2026-12-02 18:30:00'),(32,1,4,'Needed more hands-on time.','2026-09-22 16:00:00'),(32,11,2,'Learned a lot, thanks!','2026-10-28 21:30:00'),(32,19,1,'The room was too crowded.','2026-11-22 12:30:00'),(32,20,4,'Excellent event.','2026-11-26 19:00:00'),(33,9,5,'Fun and useful.','2026-10-19 21:30:00'),(33,13,4,'Needed more hands-on time.','2026-11-02 14:30:00'),(33,14,4,'Very well organized.','2026-11-06 12:00:00'),(33,15,4,'Learned a lot, thanks!','2026-11-09 21:00:00'),(34,13,4,'The room was too crowded.','2026-11-02 14:30:00'),(34,15,5,'Excellent event.','2026-11-07 21:00:00'),(35,1,3,'Great speakers.','2026-09-21 16:00:00'),(35,3,4,'Great speakers.','2026-09-29 20:30:00'),(35,10,5,'Very well organized.','2026-10-21 16:30:00'),(35,11,2,NULL,'2026-10-25 21:30:00'),(35,15,3,'Would love a follow-up session.','2026-11-06 21:00:00'),(35,20,4,'Excellent event.','2026-11-27 19:00:00'),(35,22,4,NULL,'2026-12-02 18:30:00'),(36,20,2,'Good atmosphere.','2026-11-24 19:00:00'),(36,23,5,'Needed more hands-on time.','2026-12-03 15:30:00'),(36,24,3,'Fun and useful.','2026-12-08 13:30:00'),(37,3,5,'Good atmosphere.','2026-09-30 20:30:00'),(37,5,3,'The room was too crowded.','2026-10-05 19:00:00'),(37,20,3,NULL,'2026-11-26 19:00:00'),(37,22,3,'Fun and useful.','2026-12-02 18:30:00'),(38,2,3,'Started late but content was good.','2026-09-23 12:00:00'),(38,4,3,'Would love a follow-up session.','2026-10-02 12:00:00'),(38,5,1,'The room was too crowded.','2026-10-07 19:00:00'),(38,9,3,'Needed more hands-on time.','2026-10-20 21:30:00'),(38,10,4,'Fun and useful.','2026-10-23 16:30:00'),(38,11,3,'Needed more hands-on time.','2026-10-26 21:30:00'),(38,14,2,NULL,'2026-11-06 12:00:00'),(38,19,4,'Good atmosphere.','2026-11-22 12:30:00'),(39,3,2,NULL,'2026-09-30 20:30:00'),(39,4,4,'Fun and useful.','2026-10-02 12:00:00'),(39,5,3,NULL,'2026-10-07 19:00:00'),(39,10,5,'Good atmosphere.','2026-10-21 16:30:00'),(39,18,3,'Learned a lot, thanks!','2026-11-16 11:30:00'),(39,19,5,NULL,'2026-11-22 12:30:00'),(39,24,5,'Would love a follow-up session.','2026-12-08 13:30:00'),(40,7,4,'The room was too crowded.','2026-10-13 18:00:00'),(40,14,5,'Excellent event.','2026-11-07 12:00:00'),(40,23,5,'Learned a lot, thanks!','2026-12-04 15:30:00'),(41,9,4,'Would love a follow-up session.','2026-10-20 21:30:00'),(41,14,5,NULL,'2026-11-05 12:00:00'),(41,24,5,'Learned a lot, thanks!','2026-12-09 13:30:00'),(42,4,4,'Excellent event.','2026-09-30 12:00:00'),(42,13,4,'Fun and useful.','2026-11-01 14:30:00'),(42,22,4,'Very well organized.','2026-12-01 18:30:00'),(43,1,5,'The room was too crowded.','2026-09-20 16:00:00'),(43,3,4,'Needed more hands-on time.','2026-09-29 20:30:00'),(43,7,3,NULL,'2026-10-15 18:00:00'),(43,11,4,NULL,'2026-10-27 21:30:00'),(43,12,5,'Needed more hands-on time.','2026-10-28 19:30:00'),(43,19,5,NULL,'2026-11-22 12:30:00'),(43,24,5,'The room was too crowded.','2026-12-07 13:30:00'),(44,1,5,'Excellent event.','2026-09-23 16:00:00'),(44,3,5,'Started late but content was good.','2026-10-01 20:30:00'),(44,11,5,'The room was too crowded.','2026-10-28 21:30:00'),(44,14,3,NULL,'2026-11-04 12:00:00'),(44,15,3,NULL,'2026-11-06 21:00:00'),(44,16,3,NULL,'2026-11-09 13:00:00'),(44,22,3,'The room was too crowded.','2026-11-29 18:30:00'),(45,3,5,NULL,'2026-09-29 20:30:00'),(45,22,3,'Very well organized.','2026-11-30 18:30:00'),(46,4,4,'Would love a follow-up session.','2026-10-02 12:00:00'),(46,5,4,'Great speakers.','2026-10-07 19:00:00'),(46,7,4,'Excellent event.','2026-10-14 18:00:00'),(46,11,5,'Great speakers.','2026-10-26 21:30:00'),(46,13,3,'Excellent event.','2026-11-01 14:30:00'),(46,14,5,'Started late but content was good.','2026-11-05 12:00:00'),(46,15,5,'Good atmosphere.','2026-11-06 21:00:00'),(46,19,4,'Would love a follow-up session.','2026-11-22 12:30:00'),(46,20,5,'Excellent event.','2026-11-24 19:00:00'),(47,1,5,'Very well organized.','2026-09-20 16:00:00'),(47,2,4,'Fun and useful.','2026-09-26 12:00:00'),(47,7,4,'Excellent event.','2026-10-12 18:00:00'),(47,22,5,NULL,'2026-11-30 18:30:00'),(47,23,5,'Learned a lot, thanks!','2026-12-04 15:30:00'),(48,3,5,'Good atmosphere.','2026-09-28 20:30:00'),(48,11,3,'Fun and useful.','2026-10-26 21:30:00'),(48,15,2,'Started late but content was good.','2026-11-08 21:00:00'),(48,19,4,'Started late but content was good.','2026-11-22 12:30:00'),(48,22,4,NULL,'2026-11-29 18:30:00'),(48,23,3,NULL,'2026-12-06 15:30:00'),(49,5,5,'Would love a follow-up session.','2026-10-07 19:00:00'),(49,7,5,'Excellent event.','2026-10-15 18:00:00'),(49,12,4,'Very well organized.','2026-10-31 18:30:00'),(49,13,5,NULL,'2026-11-02 14:30:00'),(49,16,3,'Good atmosphere.','2026-11-10 13:00:00'),(49,23,3,NULL,'2026-12-04 15:30:00'),(49,24,4,NULL,'2026-12-10 13:30:00');
/*!40000 ALTER TABLE `feedback` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_Feedback_Insert` BEFORE INSERT ON `feedback` FOR EACH ROW BEGIN
    IF NOT EXISTS (SELECT 1 FROM Registration r WHERE r.StudentID = NEW.StudentID
                   AND r.EventID = NEW.EventID AND r.AttendanceStatus = 'Attended') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only students who attended the event can submit feedback.';
    END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `membership`
--

DROP TABLE IF EXISTS `membership`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `membership` (
  `StudentID` int NOT NULL,
  `ClubID` int NOT NULL,
  `Role` varchar(15) NOT NULL DEFAULT 'Member',
  `Status` varchar(10) NOT NULL DEFAULT 'Pending',
  `ApplicationDate` date NOT NULL DEFAULT (curdate()),
  `JoinDate` date DEFAULT NULL,
  `PresidentOfClubID` int GENERATED ALWAYS AS ((case when ((`Role` = _utf8mb4'President') and (`Status` = _utf8mb4'Active')) then `ClubID` end)) STORED,
  PRIMARY KEY (`StudentID`,`ClubID`),
  UNIQUE KEY `UX_Membership_OnePresident` (`PresidentOfClubID`),
  KEY `IX_Membership_ClubID` (`ClubID`,`Status`),
  CONSTRAINT `FK_Membership_ClubID` FOREIGN KEY (`ClubID`) REFERENCES `club` (`ClubID`),
  CONSTRAINT `FK_Membership_StudentID` FOREIGN KEY (`StudentID`) REFERENCES `student` (`UserID`),
  CONSTRAINT `CK_Membership_JoinDate` CHECK (((`JoinDate` is null) or (`JoinDate` >= `ApplicationDate`))),
  CONSTRAINT `CK_Membership_Role` CHECK ((`Role` in (_utf8mb4'Member',_utf8mb4'President',_utf8mb4'VicePresident',_utf8mb4'Treasurer',_utf8mb4'Secretary'))),
  CONSTRAINT `CK_Membership_Status` CHECK ((`Status` in (_utf8mb4'Pending',_utf8mb4'Active',_utf8mb4'Rejected',_utf8mb4'Withdrawn',_utf8mb4'Removed')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `membership`
--

LOCK TABLES `membership` WRITE;
/*!40000 ALTER TABLE `membership` DISABLE KEYS */;
INSERT INTO `membership` (`StudentID`, `ClubID`, `Role`, `Status`, `ApplicationDate`, `JoinDate`) VALUES (10,5,'President','Active','2026-09-26','2026-10-01'),(11,5,'Member','Active','2026-10-04','2026-10-07'),(11,6,'Member','Active','2026-09-30','2026-10-03'),(11,9,'Member','Active','2026-09-27','2026-09-29'),(12,1,'Member','Pending','2026-09-13',NULL),(12,3,'Member','Active','2026-09-24','2026-09-29'),(12,7,'Member','Active','2026-09-22','2026-09-23'),(12,9,'Member','Withdrawn','2026-09-20','2026-09-22'),(12,12,'Member','Active','2026-09-19','2026-09-20'),(13,8,'Member','Active','2026-09-27','2026-10-02'),(13,12,'Member','Withdrawn','2026-10-03','2026-10-06'),(14,9,'Member','Active','2026-09-29','2026-10-03'),(14,10,'Member','Active','2026-09-27','2026-10-01'),(15,2,'Member','Active','2026-09-22','2026-09-24'),(15,3,'Member','Active','2026-09-22','2026-09-23'),(15,6,'Secretary','Active','2026-09-30','2026-10-01'),(15,8,'Member','Pending','2026-09-22',NULL),(16,2,'Member','Active','2026-09-24','2026-09-28'),(16,7,'Member','Withdrawn','2026-10-06','2026-10-07'),(16,8,'Member','Active','2026-09-22','2026-09-24'),(16,13,'Member','Active','2026-09-27','2026-09-29'),(17,6,'Member','Active','2026-09-21','2026-09-23'),(17,9,'Member','Active','2026-10-05','2026-10-08'),(17,12,'Member','Active','2026-09-28','2026-09-29'),(17,13,'President','Active','2026-10-03','2026-10-06'),(18,3,'Member','Pending','2026-10-01',NULL),(18,4,'Member','Withdrawn','2026-10-05','2026-10-08'),(18,5,'Secretary','Active','2026-09-24','2026-09-26'),(18,6,'Member','Active','2026-09-28','2026-09-30'),(18,8,'Secretary','Active','2026-09-19','2026-09-24'),(18,10,'Treasurer','Active','2026-09-24','2026-09-27'),(19,2,'Member','Active','2026-09-22','2026-09-24'),(19,8,'Member','Active','2026-09-24','2026-09-25'),(19,11,'Treasurer','Active','2026-09-25','2026-09-28'),(20,3,'Member','Active','2026-09-23','2026-09-25'),(20,5,'Treasurer','Active','2026-10-02','2026-10-07'),(20,12,'Member','Active','2026-10-03','2026-10-04'),(21,2,'Treasurer','Active','2026-09-22','2026-09-24'),(21,7,'Member','Active','2026-10-02','2026-10-07'),(21,10,'Member','Active','2026-10-09','2026-10-10'),(21,12,'President','Active','2026-09-17','2026-09-18'),(21,13,'Member','Active','2026-09-29','2026-10-01'),(22,1,'Member','Active','2026-09-26','2026-10-01'),(22,6,'President','Active','2026-09-30','2026-10-02'),(22,7,'Member','Active','2026-09-28','2026-10-02'),(22,11,'Member','Withdrawn','2026-09-27','2026-10-01'),(23,1,'Secretary','Active','2026-09-21','2026-09-23'),(23,4,'Member','Active','2026-09-17','2026-09-19'),(23,10,'Member','Active','2026-10-10','2026-10-15'),(23,13,'Member','Active','2026-09-17','2026-09-20'),(24,1,'Member','Pending','2026-09-30',NULL),(24,11,'Secretary','Active','2026-10-02','2026-10-07'),(26,2,'Member','Pending','2026-09-16',NULL),(26,5,'Member','Pending','2026-09-29',NULL),(27,2,'Member','Active','2026-09-22','2026-09-26'),(27,7,'President','Active','2026-10-01','2026-10-06'),(27,11,'Member','Active','2026-09-19','2026-09-20'),(28,9,'Member','Active','2026-09-23','2026-09-27'),(28,10,'Secretary','Active','2026-09-25','2026-09-29'),(29,3,'President','Active','2026-09-18','2026-09-20'),(29,7,'Treasurer','Active','2026-09-25','2026-09-28'),(29,12,'Member','Active','2026-09-14','2026-09-15'),(29,13,'Member','Pending','2026-09-27',NULL),(30,4,'Member','Active','2026-09-23','2026-09-24'),(30,6,'Member','Active','2026-10-04','2026-10-06'),(30,12,'Member','Active','2026-09-18','2026-09-19'),(31,8,'Member','Active','2026-10-04','2026-10-08'),(31,11,'Member','Active','2026-09-22','2026-09-25'),(32,2,'Member','Active','2026-09-15','2026-09-20'),(32,4,'Secretary','Active','2026-09-24','2026-09-29'),(32,6,'Treasurer','Active','2026-10-05','2026-10-07'),(32,7,'Member','Active','2026-10-08','2026-10-13'),(32,9,'Treasurer','Active','2026-09-20','2026-09-21'),(32,12,'Treasurer','Active','2026-09-29','2026-09-30'),(33,2,'Member','Active','2026-09-30','2026-10-04'),(33,4,'Member','Active','2026-09-23','2026-09-26'),(33,5,'Member','Active','2026-09-20','2026-09-25'),(33,6,'Member','Rejected','2026-10-03',NULL),(33,7,'Secretary','Active','2026-09-19','2026-09-24'),(33,9,'Member','Active','2026-10-06','2026-10-10'),(33,13,'Member','Active','2026-09-29','2026-10-01'),(34,2,'Secretary','Active','2026-09-22','2026-09-23'),(34,11,'Member','Withdrawn','2026-10-02','2026-10-07'),(34,12,'Member','Active','2026-09-15','2026-09-20'),(35,3,'Member','Pending','2026-09-26',NULL),(35,4,'Member','Active','2026-10-03','2026-10-04'),(35,9,'President','Active','2026-10-05','2026-10-08'),(35,13,'Member','Active','2026-09-20','2026-09-25'),(36,2,'Member','Active','2026-09-18','2026-09-21'),(36,3,'Member','Active','2026-10-02','2026-10-03'),(37,1,'President','Active','2026-09-22','2026-09-25'),(37,3,'Treasurer','Active','2026-09-21','2026-09-26'),(37,4,'Member','Active','2026-09-19','2026-09-21'),(37,7,'Member','Active','2026-10-06','2026-10-09'),(37,13,'Treasurer','Active','2026-09-20','2026-09-25'),(38,1,'Member','Active','2026-09-16','2026-09-21'),(38,6,'Member','Active','2026-10-07','2026-10-12'),(38,10,'Member','Withdrawn','2026-09-23','2026-09-27'),(38,12,'Member','Pending','2026-09-15',NULL),(38,13,'Member','Active','2026-09-23','2026-09-26'),(39,2,'Member','Withdrawn','2026-09-18','2026-09-23'),(39,5,'Member','Active','2026-10-05','2026-10-06'),(39,6,'Member','Active','2026-09-17','2026-09-19'),(39,8,'President','Active','2026-09-24','2026-09-26'),(39,10,'Member','Active','2026-09-27','2026-09-28'),(39,11,'Member','Active','2026-09-17','2026-09-20'),(40,11,'President','Active','2026-09-24','2026-09-28'),(41,1,'Member','Active','2026-09-29','2026-10-04'),(41,8,'Treasurer','Active','2026-09-30','2026-10-05'),(42,5,'Member','Rejected','2026-10-01',NULL),(42,8,'Member','Active','2026-09-19','2026-09-24'),(42,10,'Member','Pending','2026-09-21',NULL),(42,12,'Member','Active','2026-09-26','2026-09-28'),(42,13,'Member','Active','2026-09-19','2026-09-24'),(43,2,'Member','Active','2026-09-28','2026-10-01'),(43,3,'Member','Active','2026-09-19','2026-09-20'),(43,4,'Member','Active','2026-09-25','2026-09-27'),(43,7,'Member','Active','2026-09-26','2026-09-29'),(43,10,'Member','Active','2026-10-10','2026-10-14'),(43,11,'Member','Active','2026-09-22','2026-09-24'),(43,12,'Member','Active','2026-09-30','2026-10-05'),(44,1,'Member','Active','2026-09-27','2026-09-29'),(44,2,'Member','Active','2026-09-24','2026-09-28'),(44,6,'Member','Rejected','2026-10-05',NULL),(44,7,'Member','Active','2026-09-28','2026-09-29'),(44,13,'Member','Active','2026-10-04','2026-10-07'),(45,2,'President','Active','2026-09-27','2026-09-30'),(45,4,'Member','Rejected','2026-10-02',NULL),(45,7,'Member','Pending','2026-09-26',NULL),(45,11,'Member','Active','2026-09-19','2026-09-24'),(45,12,'Secretary','Active','2026-09-21','2026-09-24'),(45,13,'Member','Active','2026-09-26','2026-09-30'),(46,4,'President','Active','2026-09-20','2026-09-24'),(46,5,'Member','Active','2026-09-28','2026-10-03'),(46,6,'Member','Active','2026-09-29','2026-09-30'),(46,13,'Secretary','Active','2026-09-20','2026-09-24'),(47,1,'Member','Active','2026-09-24','2026-09-27'),(47,3,'Member','Active','2026-09-27','2026-09-29'),(47,7,'Member','Active','2026-10-07','2026-10-08'),(47,9,'Member','Active','2026-09-29','2026-10-01'),(47,10,'President','Active','2026-09-25','2026-09-26'),(47,11,'Member','Active','2026-09-26','2026-09-29'),(48,1,'Treasurer','Active','2026-09-30','2026-10-02'),(48,3,'Secretary','Active','2026-09-28','2026-10-01'),(48,4,'Treasurer','Active','2026-10-02','2026-10-07'),(48,5,'Member','Active','2026-09-19','2026-09-24'),(48,6,'Member','Active','2026-09-17','2026-09-22'),(48,8,'Member','Pending','2026-09-26',NULL),(48,9,'Secretary','Active','2026-09-29','2026-10-02'),(48,13,'Member','Withdrawn','2026-09-28','2026-10-01'),(49,7,'Member','Active','2026-09-22','2026-09-24'),(49,9,'Member','Pending','2026-10-09',NULL),(49,10,'Member','Active','2026-10-03','2026-10-04'),(49,13,'Member','Active','2026-09-28','2026-10-02');
/*!40000 ALTER TABLE `membership` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `registration`
--

DROP TABLE IF EXISTS `registration`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `registration` (
  `StudentID` int NOT NULL,
  `EventID` int NOT NULL,
  `RegisteredAt` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `Status` varchar(10) NOT NULL DEFAULT 'Registered',
  `AttendanceStatus` varchar(10) NOT NULL DEFAULT 'Pending',
  PRIMARY KEY (`StudentID`,`EventID`),
  KEY `IX_Registration_EventID` (`EventID`,`Status`),
  CONSTRAINT `FK_Registration_EventID` FOREIGN KEY (`EventID`) REFERENCES `event` (`EventID`),
  CONSTRAINT `FK_Registration_StudentID` FOREIGN KEY (`StudentID`) REFERENCES `student` (`UserID`),
  CONSTRAINT `CK_Registration_AttendanceStatus` CHECK ((`AttendanceStatus` in (_utf8mb4'Pending',_utf8mb4'Attended',_utf8mb4'Absent'))),
  CONSTRAINT `CK_Registration_Status` CHECK ((`Status` in (_utf8mb4'Registered',_utf8mb4'Cancelled')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `registration`
--

LOCK TABLES `registration` WRITE;
/*!40000 ALTER TABLE `registration` DISABLE KEYS */;
INSERT INTO `registration` VALUES (10,1,'2026-09-16 14:30:00','Registered','Attended'),(10,4,'2026-09-27 10:30:00','Registered','Attended'),(10,5,'2026-09-29 17:00:00','Registered','Attended'),(10,7,'2026-10-05 16:00:00','Cancelled','Pending'),(10,10,'2026-10-12 14:30:00','Registered','Attended'),(10,11,'2026-10-20 18:30:00','Cancelled','Pending'),(10,12,'2026-10-27 17:30:00','Registered','Attended'),(10,14,'2026-10-30 10:00:00','Registered','Attended'),(10,15,'2026-11-02 18:00:00','Registered','Attended'),(10,17,'2026-11-12 17:30:00','Registered','Pending'),(10,22,'2026-11-28 17:00:00','Registered','Attended'),(10,23,'2026-11-28 12:30:00','Registered','Absent'),(10,24,'2026-12-05 12:00:00','Registered','Attended'),(10,29,'2026-12-14 14:30:00','Registered','Pending'),(10,32,'2026-12-24 10:00:00','Registered','Pending'),(11,1,'2026-09-18 14:30:00','Registered','Attended'),(11,2,'2026-09-15 10:00:00','Registered','Attended'),(11,3,'2026-09-27 18:30:00','Registered','Attended'),(11,4,'2026-09-29 10:30:00','Registered','Attended'),(11,5,'2026-10-02 17:00:00','Registered','Attended'),(11,7,'2026-10-05 16:00:00','Registered','Attended'),(11,9,'2026-10-13 18:30:00','Registered','Attended'),(11,11,'2026-10-15 18:30:00','Registered','Attended'),(11,12,'2026-10-24 17:30:00','Registered','Attended'),(11,14,'2026-10-26 11:00:00','Registered','Attended'),(11,15,'2026-11-01 18:00:00','Registered','Attended'),(11,19,'2026-11-17 10:30:00','Registered','Attended'),(11,20,'2026-11-19 16:00:00','Registered','Attended'),(11,23,'2026-11-23 12:30:00','Registered','Attended'),(11,26,'2026-12-10 12:30:00','Registered','Pending'),(11,28,'2026-12-15 12:30:00','Registered','Pending'),(11,32,'2026-12-26 10:00:00','Registered','Pending'),(11,37,'2027-01-19 14:30:00','Registered','Pending'),(12,1,'2026-09-17 14:30:00','Registered','Attended'),(12,3,'2026-09-22 18:30:00','Registered','Absent'),(12,4,'2026-09-20 10:30:00','Registered','Attended'),(12,5,'2026-09-27 17:00:00','Registered','Attended'),(12,6,'2026-09-27 16:00:00','Registered','Pending'),(12,11,'2026-10-16 18:30:00','Cancelled','Pending'),(12,12,'2026-10-26 17:30:00','Cancelled','Pending'),(12,14,'2026-10-28 11:00:00','Registered','Absent'),(12,17,'2026-11-08 17:30:00','Registered','Pending'),(12,19,'2026-11-18 10:30:00','Registered','Absent'),(12,20,'2026-11-23 16:00:00','Registered','Attended'),(12,24,'2026-12-06 12:00:00','Registered','Attended'),(12,31,'2026-12-25 10:00:00','Registered','Pending'),(12,34,'2027-01-03 17:30:00','Registered','Pending'),(12,37,'2027-01-17 14:30:00','Registered','Pending'),(13,1,'2026-09-17 14:30:00','Registered','Attended'),(13,2,'2026-09-14 10:00:00','Registered','Absent'),(13,4,'2026-09-27 10:30:00','Registered','Absent'),(13,5,'2026-09-30 17:00:00','Registered','Absent'),(13,7,'2026-10-11 16:00:00','Registered','Attended'),(13,10,'2026-10-15 14:30:00','Registered','Attended'),(13,13,'2026-10-24 13:30:00','Registered','Attended'),(13,14,'2026-10-26 11:00:00','Registered','Attended'),(13,18,'2026-11-14 10:00:00','Registered','Attended'),(13,19,'2026-11-12 10:30:00','Registered','Absent'),(13,20,'2026-11-16 16:00:00','Registered','Attended'),(13,22,'2026-11-19 17:00:00','Registered','Absent'),(13,24,'2026-12-03 12:00:00','Registered','Absent'),(13,29,'2026-12-21 14:30:00','Registered','Pending'),(14,1,'2026-09-11 14:30:00','Registered','Attended'),(14,2,'2026-09-16 10:00:00','Registered','Attended'),(14,3,'2026-09-22 18:30:00','Registered','Absent'),(14,6,'2026-10-05 16:00:00','Registered','Pending'),(14,7,'2026-10-07 16:00:00','Registered','Absent'),(14,10,'2026-10-19 14:30:00','Registered','Attended'),(14,15,'2026-11-05 18:00:00','Registered','Attended'),(14,17,'2026-11-12 17:30:00','Registered','Pending'),(14,19,'2026-11-16 10:30:00','Registered','Attended'),(14,22,'2026-11-21 17:00:00','Registered','Attended'),(14,23,'2026-11-27 12:30:00','Registered','Attended'),(14,25,'2026-12-03 10:30:00','Registered','Pending'),(14,26,'2026-12-10 12:30:00','Registered','Pending'),(14,28,'2026-12-15 12:30:00','Registered','Pending'),(15,1,'2026-09-15 14:30:00','Registered','Attended'),(15,2,'2026-09-20 10:00:00','Registered','Attended'),(15,3,'2026-09-27 18:30:00','Registered','Absent'),(15,4,'2026-09-25 10:30:00','Registered','Attended'),(15,5,'2026-10-02 17:00:00','Registered','Absent'),(15,6,'2026-09-28 16:00:00','Registered','Pending'),(15,10,'2026-10-16 14:30:00','Registered','Absent'),(15,14,'2026-11-02 10:00:00','Registered','Absent'),(15,15,'2026-10-27 19:00:00','Registered','Attended'),(15,16,'2026-11-05 10:00:00','Registered','Attended'),(15,17,'2026-11-09 17:30:00','Registered','Pending'),(15,19,'2026-11-19 10:30:00','Registered','Attended'),(15,22,'2026-11-19 17:00:00','Registered','Attended'),(15,23,'2026-12-02 12:30:00','Registered','Absent'),(15,24,'2026-12-03 12:00:00','Cancelled','Pending'),(15,34,'2027-01-08 17:30:00','Cancelled','Pending'),(15,35,'2027-01-05 18:00:00','Registered','Pending'),(15,37,'2027-01-13 14:30:00','Registered','Pending'),(16,2,'2026-09-17 10:00:00','Registered','Attended'),(16,3,'2026-09-21 18:30:00','Registered','Attended'),(16,5,'2026-09-26 17:00:00','Registered','Attended'),(16,6,'2026-10-01 16:00:00','Registered','Pending'),(16,7,'2026-10-09 16:00:00','Registered','Attended'),(16,11,'2026-10-19 18:30:00','Registered','Attended'),(16,14,'2026-10-29 11:00:00','Registered','Attended'),(16,16,'2026-11-07 10:00:00','Registered','Attended'),(16,18,'2026-11-08 10:00:00','Registered','Attended'),(16,19,'2026-11-11 10:30:00','Registered','Absent'),(16,22,'2026-11-21 17:00:00','Registered','Attended'),(16,24,'2026-12-03 12:00:00','Registered','Attended'),(16,29,'2026-12-15 14:30:00','Registered','Pending'),(16,35,'2027-01-04 18:00:00','Registered','Pending'),(17,2,'2026-09-22 10:00:00','Registered','Attended'),(17,3,'2026-09-24 18:30:00','Registered','Attended'),(17,4,'2026-09-27 10:30:00','Registered','Attended'),(17,9,'2026-10-09 18:30:00','Cancelled','Pending'),(17,11,'2026-10-23 18:30:00','Registered','Attended'),(17,12,'2026-10-26 17:30:00','Registered','Attended'),(17,14,'2026-11-02 10:00:00','Registered','Absent'),(17,17,'2026-11-12 17:30:00','Registered','Pending'),(17,19,'2026-11-15 10:30:00','Registered','Absent'),(17,20,'2026-11-23 16:00:00','Registered','Attended'),(17,24,'2026-11-30 12:00:00','Cancelled','Pending'),(17,26,'2026-12-10 12:30:00','Registered','Pending'),(17,29,'2026-12-23 14:30:00','Registered','Pending'),(17,37,'2027-01-14 14:30:00','Registered','Pending'),(18,1,'2026-09-18 14:30:00','Cancelled','Pending'),(18,2,'2026-09-17 10:00:00','Registered','Attended'),(18,4,'2026-09-20 10:30:00','Registered','Attended'),(18,5,'2026-10-04 17:00:00','Registered','Attended'),(18,6,'2026-10-03 16:00:00','Registered','Pending'),(18,7,'2026-10-06 16:00:00','Cancelled','Pending'),(18,10,'2026-10-12 14:30:00','Registered','Attended'),(18,11,'2026-10-23 18:30:00','Registered','Attended'),(18,14,'2026-10-27 11:00:00','Registered','Attended'),(18,18,'2026-11-14 10:00:00','Registered','Attended'),(18,19,'2026-11-13 10:30:00','Registered','Attended'),(18,20,'2026-11-22 16:00:00','Registered','Attended'),(18,22,'2026-11-20 17:00:00','Registered','Absent'),(18,23,'2026-11-24 12:30:00','Registered','Attended'),(18,24,'2026-12-02 12:00:00','Registered','Attended'),(18,25,'2026-12-02 10:30:00','Registered','Pending'),(18,28,'2026-12-13 12:30:00','Registered','Pending'),(18,29,'2026-12-14 14:30:00','Registered','Pending'),(18,32,'2026-12-30 10:00:00','Registered','Pending'),(18,34,'2027-01-01 17:30:00','Cancelled','Pending'),(18,37,'2027-01-16 14:30:00','Registered','Pending'),(19,1,'2026-09-16 14:30:00','Registered','Attended'),(19,7,'2026-10-04 16:00:00','Registered','Attended'),(19,9,'2026-10-13 18:30:00','Registered','Attended'),(19,10,'2026-10-13 14:30:00','Registered','Attended'),(19,14,'2026-10-28 11:00:00','Registered','Attended'),(19,15,'2026-10-29 19:00:00','Registered','Absent'),(19,16,'2026-11-07 10:00:00','Registered','Attended'),(19,17,'2026-11-12 17:30:00','Registered','Pending'),(19,18,'2026-11-13 10:00:00','Registered','Attended'),(19,20,'2026-11-23 16:00:00','Registered','Absent'),(19,22,'2026-11-27 17:00:00','Registered','Attended'),(19,24,'2026-11-28 12:00:00','Registered','Attended'),(19,28,'2026-12-09 12:30:00','Registered','Pending'),(19,29,'2026-12-14 14:30:00','Registered','Pending'),(19,32,'2026-12-24 10:00:00','Registered','Pending'),(19,35,'2027-01-08 18:00:00','Registered','Pending'),(20,1,'2026-09-16 14:30:00','Registered','Attended'),(20,2,'2026-09-16 10:00:00','Registered','Attended'),(20,5,'2026-09-27 17:00:00','Registered','Attended'),(20,6,'2026-10-05 16:00:00','Registered','Pending'),(20,11,'2026-10-15 18:30:00','Registered','Attended'),(20,14,'2026-11-03 10:00:00','Registered','Attended'),(20,15,'2026-10-28 19:00:00','Registered','Attended'),(20,17,'2026-11-12 17:30:00','Registered','Pending'),(20,22,'2026-11-24 17:00:00','Registered','Absent'),(20,24,'2026-11-27 12:00:00','Registered','Attended'),(20,32,'2026-12-23 10:00:00','Registered','Pending'),(20,34,'2027-01-08 17:30:00','Registered','Pending'),(21,1,'2026-09-11 14:30:00','Registered','Attended'),(21,2,'2026-09-16 10:00:00','Registered','Attended'),(21,3,'2026-09-18 18:30:00','Registered','Attended'),(21,5,'2026-09-25 17:00:00','Registered','Attended'),(21,6,'2026-09-28 16:00:00','Registered','Pending'),(21,9,'2026-10-12 18:30:00','Cancelled','Pending'),(21,12,'2026-10-26 17:30:00','Registered','Attended'),(21,14,'2026-10-26 11:00:00','Registered','Attended'),(21,16,'2026-10-31 10:00:00','Registered','Attended'),(21,19,'2026-11-19 10:30:00','Registered','Attended'),(21,20,'2026-11-17 16:00:00','Registered','Attended'),(21,22,'2026-11-27 17:00:00','Registered','Attended'),(21,23,'2026-11-23 12:30:00','Registered','Attended'),(21,24,'2026-11-29 12:00:00','Registered','Attended'),(21,25,'2026-11-29 10:30:00','Registered','Pending'),(21,28,'2026-12-11 12:30:00','Registered','Pending'),(21,31,'2026-12-26 10:00:00','Registered','Pending'),(21,35,'2027-01-05 18:00:00','Cancelled','Pending'),(21,37,'2027-01-11 14:30:00','Registered','Pending'),(22,1,'2026-09-11 14:30:00','Cancelled','Pending'),(22,2,'2026-09-13 10:00:00','Registered','Attended'),(22,4,'2026-09-29 10:30:00','Registered','Attended'),(22,5,'2026-10-04 17:00:00','Registered','Absent'),(22,6,'2026-10-05 16:00:00','Registered','Pending'),(22,9,'2026-10-15 18:30:00','Registered','Absent'),(22,12,'2026-10-19 17:30:00','Registered','Absent'),(22,13,'2026-10-21 13:30:00','Registered','Attended'),(22,14,'2026-10-25 11:00:00','Registered','Absent'),(22,15,'2026-10-31 18:00:00','Cancelled','Pending'),(22,19,'2026-11-11 10:30:00','Registered','Attended'),(22,20,'2026-11-16 16:00:00','Registered','Attended'),(22,22,'2026-11-22 17:00:00','Registered','Attended'),(22,26,'2026-12-04 12:30:00','Registered','Pending'),(22,29,'2026-12-23 14:30:00','Registered','Pending'),(22,31,'2026-12-24 10:00:00','Registered','Pending'),(22,34,'2027-01-06 17:30:00','Registered','Pending'),(22,37,'2027-01-18 14:30:00','Registered','Pending'),(23,1,'2026-09-10 14:30:00','Registered','Attended'),(23,3,'2026-09-25 18:30:00','Registered','Absent'),(23,4,'2026-09-27 10:30:00','Registered','Attended'),(23,5,'2026-10-02 17:00:00','Registered','Attended'),(23,6,'2026-10-01 16:00:00','Registered','Pending'),(23,7,'2026-10-08 16:00:00','Registered','Absent'),(23,9,'2026-10-14 18:30:00','Cancelled','Pending'),(23,13,'2026-10-23 13:30:00','Registered','Attended'),(23,14,'2026-10-26 11:00:00','Registered','Attended'),(23,15,'2026-10-27 19:00:00','Registered','Absent'),(23,20,'2026-11-21 16:00:00','Registered','Attended'),(23,22,'2026-11-26 17:00:00','Registered','Attended'),(23,23,'2026-11-30 12:30:00','Registered','Attended'),(23,25,'2026-12-06 10:30:00','Registered','Pending'),(23,28,'2026-12-18 12:30:00','Registered','Pending'),(23,34,'2027-01-10 17:30:00','Registered','Pending'),(23,37,'2027-01-15 14:30:00','Registered','Pending'),(24,4,'2026-09-23 10:30:00','Registered','Attended'),(24,5,'2026-09-28 17:00:00','Cancelled','Pending'),(24,7,'2026-10-07 16:00:00','Registered','Attended'),(24,10,'2026-10-19 14:30:00','Registered','Absent'),(24,11,'2026-10-18 18:30:00','Registered','Attended'),(24,13,'2026-10-21 13:30:00','Registered','Absent'),(24,14,'2026-11-01 10:00:00','Registered','Attended'),(24,22,'2026-11-22 17:00:00','Registered','Attended'),(24,28,'2026-12-10 12:30:00','Registered','Pending'),(25,2,'2026-09-18 10:00:00','Registered','Attended'),(25,5,'2026-09-25 17:00:00','Registered','Attended'),(25,6,'2026-09-26 16:00:00','Registered','Pending'),(25,9,'2026-10-14 18:30:00','Registered','Absent'),(25,10,'2026-10-15 14:30:00','Registered','Attended'),(25,11,'2026-10-17 18:30:00','Registered','Attended'),(25,12,'2026-10-24 17:30:00','Registered','Attended'),(25,13,'2026-10-23 13:30:00','Registered','Attended'),(25,14,'2026-10-25 11:00:00','Registered','Absent'),(25,24,'2026-12-01 12:00:00','Registered','Attended'),(25,28,'2026-12-17 12:30:00','Cancelled','Pending'),(25,34,'2027-01-04 17:30:00','Registered','Pending'),(26,2,'2026-09-21 10:00:00','Registered','Attended'),(26,5,'2026-10-02 17:00:00','Registered','Attended'),(26,7,'2026-10-04 16:00:00','Registered','Absent'),(26,10,'2026-10-16 14:30:00','Registered','Attended'),(26,11,'2026-10-18 18:30:00','Registered','Attended'),(26,12,'2026-10-20 17:30:00','Registered','Absent'),(26,13,'2026-10-21 13:30:00','Registered','Attended'),(26,14,'2026-10-26 11:00:00','Registered','Attended'),(26,15,'2026-11-01 18:00:00','Registered','Attended'),(26,22,'2026-11-27 17:00:00','Registered','Attended'),(27,1,'2026-09-19 14:30:00','Registered','Attended'),(27,2,'2026-09-16 10:00:00','Registered','Absent'),(27,3,'2026-09-19 18:30:00','Registered','Attended'),(27,4,'2026-09-23 10:30:00','Registered','Absent'),(27,5,'2026-09-26 17:00:00','Cancelled','Pending'),(27,6,'2026-10-04 16:00:00','Registered','Pending'),(27,7,'2026-10-09 16:00:00','Cancelled','Pending'),(27,10,'2026-10-16 14:30:00','Registered','Absent'),(27,11,'2026-10-18 18:30:00','Registered','Attended'),(27,12,'2026-10-20 17:30:00','Registered','Attended'),(27,13,'2026-10-27 13:30:00','Registered','Attended'),(27,14,'2026-10-25 11:00:00','Registered','Absent'),(27,16,'2026-11-07 10:00:00','Registered','Attended'),(27,19,'2026-11-13 10:30:00','Registered','Attended'),(27,22,'2026-11-24 17:00:00','Registered','Attended'),(27,23,'2026-12-02 12:30:00','Registered','Attended'),(27,24,'2026-12-05 12:00:00','Registered','Attended'),(27,29,'2026-12-14 14:30:00','Registered','Pending'),(27,31,'2026-12-24 10:00:00','Registered','Pending'),(27,35,'2027-01-11 18:00:00','Registered','Pending'),(28,1,'2026-09-11 14:30:00','Registered','Attended'),(28,2,'2026-09-22 10:00:00','Registered','Attended'),(28,5,'2026-09-27 17:00:00','Registered','Absent'),(28,7,'2026-10-05 16:00:00','Registered','Attended'),(28,12,'2026-10-20 17:30:00','Registered','Absent'),(28,17,'2026-11-09 17:30:00','Registered','Pending'),(28,19,'2026-11-14 10:30:00','Registered','Attended'),(28,23,'2026-11-30 12:30:00','Registered','Attended'),(28,24,'2026-12-02 12:00:00','Registered','Attended'),(28,25,'2026-12-01 10:30:00','Registered','Pending'),(28,26,'2026-12-04 12:30:00','Registered','Pending'),(28,28,'2026-12-15 12:30:00','Registered','Pending'),(29,1,'2026-09-10 14:30:00','Registered','Attended'),(29,2,'2026-09-17 10:00:00','Registered','Absent'),(29,5,'2026-09-28 17:00:00','Registered','Attended'),(29,9,'2026-10-14 18:30:00','Registered','Attended'),(29,11,'2026-10-23 18:30:00','Registered','Attended'),(29,12,'2026-10-19 17:30:00','Registered','Attended'),(29,13,'2026-10-30 12:30:00','Cancelled','Pending'),(29,15,'2026-11-05 18:00:00','Registered','Attended'),(29,17,'2026-11-10 17:30:00','Registered','Pending'),(29,28,'2026-12-11 12:30:00','Registered','Pending'),(29,31,'2026-12-21 10:00:00','Registered','Pending'),(29,34,'2027-01-08 17:30:00','Registered','Pending'),(30,1,'2026-09-11 14:30:00','Registered','Absent'),(30,2,'2026-09-22 10:00:00','Registered','Attended'),(30,4,'2026-09-29 10:30:00','Registered','Absent'),(30,6,'2026-09-27 16:00:00','Registered','Pending'),(30,10,'2026-10-16 14:30:00','Registered','Attended'),(30,14,'2026-10-29 11:00:00','Registered','Attended'),(30,15,'2026-10-31 18:00:00','Registered','Attended'),(30,17,'2026-11-03 17:30:00','Registered','Pending'),(30,19,'2026-11-14 10:30:00','Registered','Absent'),(30,20,'2026-11-18 16:00:00','Registered','Attended'),(30,22,'2026-11-27 17:00:00','Registered','Absent'),(30,24,'2026-11-28 12:00:00','Registered','Attended'),(30,29,'2026-12-21 14:30:00','Registered','Pending'),(30,32,'2026-12-24 10:00:00','Registered','Pending'),(30,34,'2027-01-10 17:30:00','Registered','Pending'),(30,37,'2027-01-18 14:30:00','Registered','Pending'),(31,7,'2026-10-02 16:00:00','Registered','Attended'),(31,10,'2026-10-13 14:30:00','Registered','Absent'),(31,11,'2026-10-17 18:30:00','Registered','Absent'),(31,14,'2026-11-02 10:00:00','Registered','Attended'),(31,15,'2026-11-01 18:00:00','Registered','Attended'),(31,18,'2026-11-06 10:00:00','Registered','Attended'),(31,22,'2026-11-28 17:00:00','Registered','Attended'),(31,23,'2026-11-24 12:30:00','Registered','Absent'),(31,24,'2026-11-29 12:00:00','Registered','Attended'),(31,28,'2026-12-18 12:30:00','Registered','Pending'),(31,29,'2026-12-14 14:30:00','Registered','Pending'),(32,1,'2026-09-11 14:30:00','Registered','Attended'),(32,2,'2026-09-14 10:00:00','Registered','Absent'),(32,4,'2026-09-25 10:30:00','Registered','Attended'),(32,5,'2026-09-25 17:00:00','Cancelled','Pending'),(32,6,'2026-09-29 16:00:00','Registered','Pending'),(32,9,'2026-10-15 18:30:00','Registered','Attended'),(32,11,'2026-10-17 18:30:00','Registered','Attended'),(32,12,'2026-10-19 17:30:00','Registered','Absent'),(32,14,'2026-10-30 10:00:00','Registered','Attended'),(32,15,'2026-10-31 18:00:00','Registered','Absent'),(32,16,'2026-11-02 10:00:00','Registered','Attended'),(32,19,'2026-11-14 10:30:00','Registered','Attended'),(32,20,'2026-11-17 16:00:00','Registered','Attended'),(32,26,'2026-12-06 12:30:00','Registered','Pending'),(32,28,'2026-12-13 12:30:00','Registered','Pending'),(32,31,'2026-12-25 10:00:00','Registered','Pending'),(32,35,'2027-01-04 18:00:00','Cancelled','Pending'),(32,37,'2027-01-19 14:30:00','Cancelled','Pending'),(33,1,'2026-09-10 14:30:00','Registered','Attended'),(33,2,'2026-09-13 10:00:00','Registered','Absent'),(33,3,'2026-09-21 18:30:00','Registered','Absent'),(33,7,'2026-10-10 16:00:00','Registered','Absent'),(33,9,'2026-10-15 18:30:00','Registered','Attended'),(33,11,'2026-10-18 18:30:00','Registered','Absent'),(33,12,'2026-10-27 17:30:00','Registered','Absent'),(33,13,'2026-10-24 13:30:00','Registered','Attended'),(33,14,'2026-10-25 11:00:00','Registered','Attended'),(33,15,'2026-10-30 18:00:00','Registered','Attended'),(33,16,'2026-11-06 10:00:00','Registered','Absent'),(33,20,'2026-11-23 16:00:00','Registered','Attended'),(33,22,'2026-11-24 17:00:00','Registered','Attended'),(33,26,'2026-12-03 12:30:00','Registered','Pending'),(33,31,'2026-12-21 10:00:00','Registered','Pending'),(33,32,'2026-12-24 10:00:00','Registered','Pending'),(33,35,'2027-01-08 18:00:00','Cancelled','Pending'),(34,2,'2026-09-21 10:00:00','Registered','Absent'),(34,4,'2026-09-29 10:30:00','Registered','Attended'),(34,6,'2026-10-05 16:00:00','Registered','Pending'),(34,7,'2026-10-06 16:00:00','Registered','Attended'),(34,9,'2026-10-13 18:30:00','Registered','Attended'),(34,13,'2026-10-28 13:30:00','Registered','Attended'),(34,15,'2026-11-03 18:00:00','Registered','Attended'),(34,16,'2026-11-07 10:00:00','Registered','Attended'),(34,22,'2026-11-20 17:00:00','Registered','Absent'),(34,34,'2027-01-06 17:30:00','Registered','Pending'),(34,35,'2027-01-04 18:00:00','Registered','Pending'),(35,1,'2026-09-18 14:30:00','Registered','Attended'),(35,2,'2026-09-19 10:00:00','Registered','Absent'),(35,3,'2026-09-26 18:30:00','Registered','Attended'),(35,5,'2026-09-26 17:00:00','Registered','Attended'),(35,6,'2026-10-02 16:00:00','Registered','Pending'),(35,7,'2026-10-04 16:00:00','Registered','Absent'),(35,10,'2026-10-15 14:30:00','Registered','Attended'),(35,11,'2026-10-20 18:30:00','Registered','Attended'),(35,14,'2026-11-01 10:00:00','Registered','Absent'),(35,15,'2026-10-31 18:00:00','Registered','Attended'),(35,20,'2026-11-22 16:00:00','Registered','Attended'),(35,22,'2026-11-27 17:00:00','Registered','Attended'),(35,23,'2026-12-01 12:30:00','Registered','Absent'),(35,24,'2026-12-06 12:00:00','Cancelled','Pending'),(35,26,'2026-12-04 12:30:00','Registered','Pending'),(36,3,'2026-09-19 18:30:00','Registered','Attended'),(36,5,'2026-09-25 17:00:00','Registered','Attended'),(36,6,'2026-09-27 16:00:00','Registered','Pending'),(36,10,'2026-10-17 14:30:00','Cancelled','Pending'),(36,11,'2026-10-15 18:30:00','Registered','Attended'),(36,16,'2026-10-31 10:00:00','Cancelled','Pending'),(36,17,'2026-11-05 17:30:00','Registered','Pending'),(36,20,'2026-11-19 16:00:00','Registered','Attended'),(36,23,'2026-11-26 12:30:00','Registered','Attended'),(36,24,'2026-11-28 12:00:00','Registered','Attended'),(36,34,'2027-01-07 17:30:00','Registered','Pending'),(36,35,'2027-01-09 18:00:00','Registered','Pending'),(37,1,'2026-09-18 14:30:00','Registered','Attended'),(37,2,'2026-09-16 10:00:00','Registered','Attended'),(37,3,'2026-09-25 18:30:00','Registered','Attended'),(37,5,'2026-09-25 17:00:00','Registered','Attended'),(37,6,'2026-09-27 16:00:00','Registered','Pending'),(37,7,'2026-10-10 16:00:00','Registered','Attended'),(37,9,'2026-10-18 18:30:00','Cancelled','Pending'),(37,10,'2026-10-17 14:30:00','Registered','Absent'),(37,12,'2026-10-22 17:30:00','Cancelled','Pending'),(37,13,'2026-10-28 13:30:00','Cancelled','Pending'),(37,14,'2026-10-29 11:00:00','Registered','Attended'),(37,15,'2026-10-28 19:00:00','Registered','Absent'),(37,17,'2026-11-04 17:30:00','Registered','Pending'),(37,20,'2026-11-23 16:00:00','Registered','Attended'),(37,22,'2026-11-25 17:00:00','Registered','Attended'),(37,31,'2026-12-22 10:00:00','Registered','Pending'),(37,34,'2027-01-03 17:30:00','Registered','Pending'),(38,2,'2026-09-20 10:00:00','Registered','Attended'),(38,3,'2026-09-20 18:30:00','Registered','Absent'),(38,4,'2026-09-27 10:30:00','Registered','Attended'),(38,5,'2026-10-03 17:00:00','Registered','Attended'),(38,6,'2026-10-01 16:00:00','Registered','Pending'),(38,9,'2026-10-13 18:30:00','Registered','Attended'),(38,10,'2026-10-13 14:30:00','Registered','Attended'),(38,11,'2026-10-18 18:30:00','Registered','Attended'),(38,13,'2026-10-29 13:30:00','Registered','Absent'),(38,14,'2026-11-03 10:00:00','Registered','Attended'),(38,19,'2026-11-16 10:30:00','Registered','Attended'),(38,20,'2026-11-23 16:00:00','Registered','Absent'),(38,22,'2026-11-26 17:00:00','Registered','Attended'),(38,24,'2026-12-04 12:00:00','Registered','Absent'),(38,26,'2026-12-12 12:30:00','Registered','Pending'),(38,34,'2027-01-01 17:30:00','Cancelled','Pending'),(38,37,'2027-01-14 14:30:00','Registered','Pending'),(39,1,'2026-09-18 14:30:00','Registered','Absent'),(39,3,'2026-09-22 18:30:00','Registered','Attended'),(39,4,'2026-09-27 10:30:00','Registered','Attended'),(39,5,'2026-09-27 17:00:00','Registered','Attended'),(39,7,'2026-10-10 16:00:00','Registered','Attended'),(39,10,'2026-10-19 14:30:00','Registered','Attended'),(39,11,'2026-10-23 18:30:00','Registered','Absent'),(39,13,'2026-10-21 13:30:00','Registered','Attended'),(39,14,'2026-10-27 11:00:00','Registered','Attended'),(39,15,'2026-10-31 18:00:00','Registered','Absent'),(39,18,'2026-11-06 10:00:00','Registered','Attended'),(39,19,'2026-11-14 10:30:00','Registered','Attended'),(39,22,'2026-11-28 17:00:00','Cancelled','Pending'),(39,23,'2026-11-23 12:30:00','Registered','Attended'),(39,24,'2026-11-28 12:00:00','Registered','Attended'),(39,25,'2026-12-07 10:30:00','Registered','Pending'),(39,28,'2026-12-09 12:30:00','Registered','Pending'),(39,29,'2026-12-14 14:30:00','Registered','Pending'),(39,32,'2026-12-23 10:00:00','Registered','Pending'),(39,37,'2027-01-15 14:30:00','Cancelled','Pending'),(40,1,'2026-09-10 14:30:00','Cancelled','Pending'),(40,6,'2026-09-27 16:00:00','Registered','Pending'),(40,7,'2026-10-07 16:00:00','Registered','Attended'),(40,10,'2026-10-16 14:30:00','Registered','Absent'),(40,12,'2026-10-21 17:30:00','Registered','Attended'),(40,13,'2026-10-27 13:30:00','Registered','Absent'),(40,14,'2026-10-26 11:00:00','Registered','Attended'),(40,15,'2026-11-02 18:00:00','Registered','Attended'),(40,23,'2026-11-26 12:30:00','Registered','Attended'),(40,24,'2026-12-03 12:00:00','Registered','Attended'),(40,37,'2027-01-18 14:30:00','Registered','Pending'),(41,6,'2026-10-03 16:00:00','Registered','Pending'),(41,9,'2026-10-18 18:30:00','Registered','Attended'),(41,11,'2026-10-20 18:30:00','Cancelled','Pending'),(41,13,'2026-10-22 13:30:00','Registered','Attended'),(41,14,'2026-10-27 11:00:00','Registered','Attended'),(41,15,'2026-11-04 18:00:00','Cancelled','Pending'),(41,18,'2026-11-06 10:00:00','Registered','Absent'),(41,19,'2026-11-10 10:30:00','Registered','Attended'),(41,22,'2026-11-28 17:00:00','Registered','Absent'),(41,24,'2026-12-01 12:00:00','Registered','Attended'),(41,29,'2026-12-21 14:30:00','Registered','Pending'),(42,3,'2026-09-19 18:30:00','Registered','Attended'),(42,4,'2026-09-22 10:30:00','Registered','Attended'),(42,9,'2026-10-18 18:30:00','Registered','Absent'),(42,10,'2026-10-13 14:30:00','Registered','Absent'),(42,11,'2026-10-21 18:30:00','Registered','Attended'),(42,13,'2026-10-23 13:30:00','Registered','Attended'),(42,14,'2026-10-25 11:00:00','Registered','Attended'),(42,18,'2026-11-11 10:00:00','Registered','Absent'),(42,19,'2026-11-11 10:30:00','Registered','Absent'),(42,22,'2026-11-23 17:00:00','Registered','Attended'),(42,23,'2026-11-25 12:30:00','Registered','Attended'),(42,24,'2026-12-03 12:00:00','Registered','Absent'),(42,29,'2026-12-19 14:30:00','Registered','Pending'),(43,1,'2026-09-18 14:30:00','Registered','Attended'),(43,3,'2026-09-19 18:30:00','Registered','Attended'),(43,5,'2026-09-29 17:00:00','Registered','Absent'),(43,7,'2026-10-05 16:00:00','Registered','Attended'),(43,9,'2026-10-16 18:30:00','Registered','Attended'),(43,10,'2026-10-15 14:30:00','Registered','Attended'),(43,11,'2026-10-24 18:30:00','Registered','Attended'),(43,12,'2026-10-26 17:30:00','Registered','Attended'),(43,14,'2026-10-26 11:00:00','Registered','Attended'),(43,15,'2026-10-30 18:00:00','Registered','Attended'),(43,16,'2026-10-30 10:00:00','Registered','Absent'),(43,17,'2026-11-12 17:30:00','Registered','Pending'),(43,19,'2026-11-13 10:30:00','Registered','Attended'),(43,20,'2026-11-16 16:00:00','Registered','Attended'),(43,22,'2026-11-20 17:00:00','Registered','Absent'),(43,23,'2026-11-25 12:30:00','Cancelled','Pending'),(43,24,'2026-11-27 12:00:00','Registered','Attended'),(43,25,'2026-11-29 10:30:00','Registered','Pending'),(43,26,'2026-12-10 12:30:00','Registered','Pending'),(43,28,'2026-12-16 12:30:00','Registered','Pending'),(43,34,'2027-01-08 17:30:00','Registered','Pending'),(43,35,'2027-01-07 18:00:00','Registered','Pending'),(44,1,'2026-09-17 14:30:00','Registered','Attended'),(44,3,'2026-09-27 18:30:00','Registered','Attended'),(44,6,'2026-10-03 16:00:00','Registered','Pending'),(44,9,'2026-10-14 18:30:00','Registered','Attended'),(44,11,'2026-10-15 18:30:00','Registered','Attended'),(44,12,'2026-10-21 17:30:00','Registered','Attended'),(44,13,'2026-10-25 13:30:00','Registered','Absent'),(44,14,'2026-10-25 11:00:00','Registered','Attended'),(44,15,'2026-11-05 18:00:00','Registered','Attended'),(44,16,'2026-11-02 10:00:00','Registered','Attended'),(44,20,'2026-11-20 16:00:00','Registered','Attended'),(44,22,'2026-11-22 17:00:00','Registered','Attended'),(44,28,'2026-12-11 12:30:00','Registered','Pending'),(44,31,'2026-12-22 10:00:00','Registered','Pending'),(44,35,'2027-01-07 18:00:00','Registered','Pending'),(45,1,'2026-09-16 14:30:00','Registered','Absent'),(45,2,'2026-09-21 10:00:00','Cancelled','Pending'),(45,3,'2026-09-18 18:30:00','Registered','Attended'),(45,5,'2026-10-01 17:00:00','Cancelled','Pending'),(45,6,'2026-10-01 16:00:00','Registered','Pending'),(45,7,'2026-10-09 16:00:00','Cancelled','Pending'),(45,10,'2026-10-16 14:30:00','Registered','Absent'),(45,12,'2026-10-20 17:30:00','Registered','Attended'),(45,14,'2026-11-03 10:00:00','Registered','Absent'),(45,16,'2026-11-05 10:00:00','Registered','Attended'),(45,22,'2026-11-23 17:00:00','Registered','Attended'),(45,23,'2026-11-29 12:30:00','Registered','Attended'),(45,24,'2026-11-29 12:00:00','Registered','Attended'),(45,29,'2026-12-16 14:30:00','Registered','Pending'),(45,35,'2027-01-09 18:00:00','Registered','Pending'),(45,37,'2027-01-19 14:30:00','Registered','Pending'),(46,1,'2026-09-12 14:30:00','Registered','Attended'),(46,3,'2026-09-26 18:30:00','Registered','Attended'),(46,4,'2026-09-22 10:30:00','Registered','Attended'),(46,5,'2026-10-04 17:00:00','Registered','Attended'),(46,6,'2026-10-02 16:00:00','Registered','Pending'),(46,7,'2026-10-02 16:00:00','Registered','Attended'),(46,11,'2026-10-16 18:30:00','Registered','Attended'),(46,12,'2026-10-26 17:30:00','Registered','Attended'),(46,13,'2026-10-28 13:30:00','Registered','Attended'),(46,14,'2026-10-27 11:00:00','Registered','Attended'),(46,15,'2026-11-01 18:00:00','Registered','Attended'),(46,19,'2026-11-14 10:30:00','Registered','Attended'),(46,20,'2026-11-20 16:00:00','Registered','Attended'),(46,23,'2026-11-25 12:30:00','Registered','Attended'),(46,24,'2026-11-29 12:00:00','Registered','Attended'),(46,32,'2026-12-31 10:00:00','Registered','Pending'),(46,37,'2027-01-11 14:30:00','Registered','Pending'),(47,1,'2026-09-11 14:30:00','Registered','Attended'),(47,2,'2026-09-14 10:00:00','Registered','Attended'),(47,4,'2026-09-22 10:30:00','Registered','Attended'),(47,5,'2026-09-28 17:00:00','Registered','Attended'),(47,6,'2026-10-04 16:00:00','Registered','Pending'),(47,7,'2026-10-11 16:00:00','Registered','Attended'),(47,9,'2026-10-17 18:30:00','Registered','Attended'),(47,10,'2026-10-17 14:30:00','Registered','Attended'),(47,12,'2026-10-22 17:30:00','Registered','Attended'),(47,13,'2026-10-26 13:30:00','Registered','Absent'),(47,17,'2026-11-03 17:30:00','Registered','Pending'),(47,22,'2026-11-21 17:00:00','Registered','Attended'),(47,23,'2026-11-27 12:30:00','Registered','Attended'),(47,24,'2026-12-05 12:00:00','Registered','Attended'),(47,25,'2026-12-04 10:30:00','Registered','Pending'),(47,26,'2026-12-09 12:30:00','Registered','Pending'),(47,28,'2026-12-17 12:30:00','Registered','Pending'),(47,31,'2026-12-21 10:00:00','Registered','Pending'),(47,32,'2026-12-28 10:00:00','Registered','Pending'),(47,34,'2027-01-05 17:30:00','Registered','Pending'),(48,1,'2026-09-14 14:30:00','Registered','Absent'),(48,2,'2026-09-20 10:00:00','Registered','Absent'),(48,3,'2026-09-18 18:30:00','Registered','Attended'),(48,4,'2026-09-26 10:30:00','Registered','Attended'),(48,5,'2026-09-26 17:00:00','Registered','Attended'),(48,6,'2026-10-04 16:00:00','Registered','Pending'),(48,9,'2026-10-15 18:30:00','Registered','Attended'),(48,11,'2026-10-24 18:30:00','Registered','Attended'),(48,13,'2026-10-28 13:30:00','Registered','Absent'),(48,14,'2026-10-31 10:00:00','Registered','Attended'),(48,15,'2026-11-02 18:00:00','Registered','Attended'),(48,17,'2026-11-12 17:30:00','Registered','Pending'),(48,19,'2026-11-19 10:30:00','Registered','Attended'),(48,20,'2026-11-14 16:00:00','Registered','Attended'),(48,22,'2026-11-27 17:00:00','Registered','Attended'),(48,23,'2026-11-29 12:30:00','Registered','Attended'),(48,26,'2026-12-11 12:30:00','Registered','Pending'),(48,32,'2026-12-24 10:00:00','Registered','Pending'),(48,34,'2027-01-09 17:30:00','Registered','Pending'),(48,37,'2027-01-12 14:30:00','Registered','Pending'),(49,1,'2026-09-10 14:30:00','Registered','Absent'),(49,3,'2026-09-20 18:30:00','Registered','Attended'),(49,5,'2026-10-02 17:00:00','Registered','Attended'),(49,7,'2026-10-10 16:00:00','Registered','Attended'),(49,12,'2026-10-25 17:30:00','Registered','Attended'),(49,13,'2026-10-22 13:30:00','Registered','Attended'),(49,14,'2026-11-03 10:00:00','Registered','Absent'),(49,16,'2026-11-06 10:00:00','Registered','Attended'),(49,17,'2026-11-07 17:30:00','Registered','Pending'),(49,20,'2026-11-22 16:00:00','Registered','Attended'),(49,22,'2026-11-22 17:00:00','Registered','Attended'),(49,23,'2026-11-24 12:30:00','Registered','Attended'),(49,24,'2026-11-29 12:00:00','Registered','Attended'),(49,25,'2026-11-30 10:30:00','Registered','Pending'),(49,28,'2026-12-13 12:30:00','Registered','Pending'),(49,31,'2026-12-24 10:00:00','Registered','Pending');
/*!40000 ALTER TABLE `registration` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_Registration_Insert` BEFORE INSERT ON `registration` FOR EACH ROW BEGIN
    IF NEW.Status = 'Registered' THEN
        IF (SELECT Status FROM Event WHERE EventID = NEW.EventID) <> 'Approved' THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Registration is only possible for approved events.';
        END IF;
        IF (SELECT COUNT(*) FROM Registration r WHERE r.EventID = NEW.EventID AND r.Status = 'Registered')
           >= (SELECT Capacity FROM Event WHERE EventID = NEW.EventID) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The event is full: capacity has been reached.';
        END IF;
    END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_Registration_Update` BEFORE UPDATE ON `registration` FOR EACH ROW BEGIN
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
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `student`
--

DROP TABLE IF EXISTS `student`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `student` (
  `UserID` int NOT NULL,
  `StudentNumber` char(9) NOT NULL,
  `Major` varchar(60) NOT NULL,
  `AcademicYear` tinyint NOT NULL,
  `EnrollmentDate` date NOT NULL,
  PRIMARY KEY (`UserID`),
  UNIQUE KEY `UQ_Student_StudentNumber` (`StudentNumber`),
  CONSTRAINT `FK_Student_UserID` FOREIGN KEY (`UserID`) REFERENCES `users` (`UserID`),
  CONSTRAINT `CK_Student_AcademicYear` CHECK ((`AcademicYear` between 1 and 6))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `student`
--

LOCK TABLES `student` WRITE;
/*!40000 ALTER TABLE `student` DISABLE KEYS */;
INSERT INTO `student` VALUES (10,'202501000','Computer Science & AI',2,'2025-09-01'),(11,'202501037','Physics of Universe',2,'2025-09-01'),(12,'202501074','Biomedical Sciences',2,'2025-09-01'),(13,'202601111','Biomedical Sciences',1,'2026-09-01'),(14,'202401148','Biomedical Sciences',3,'2024-09-01'),(15,'202301185','Computer Science & AI',4,'2023-09-01'),(16,'202301222','Biomedical Sciences',4,'2023-09-01'),(17,'202501259','Computer Science & AI',2,'2025-09-01'),(18,'202601296','Physics of Universe',1,'2026-09-01'),(19,'202301333','Biomedical Sciences',4,'2023-09-01'),(20,'202501370','Communications & Information Eng.',2,'2025-09-01'),(21,'202601407','Nanotechnology',1,'2026-09-01'),(22,'202401444','Computer Science & AI',3,'2024-09-01'),(23,'202501481','Aerospace Engineering',2,'2025-09-01'),(24,'202601518','Nanotechnology',1,'2026-09-01'),(25,'202601555','Aerospace Engineering',1,'2026-09-01'),(26,'202301592','Physics of Universe',4,'2023-09-01'),(27,'202301629','Aerospace Engineering',4,'2023-09-01'),(28,'202601666','Nanotechnology',1,'2026-09-01'),(29,'202501703','Aerospace Engineering',2,'2025-09-01'),(30,'202301740','Biomedical Sciences',4,'2023-09-01'),(31,'202501777','Computer Science & AI',2,'2025-09-01'),(32,'202401814','Business Analytics',3,'2024-09-01'),(33,'202301851','Renewable Energy Engineering',4,'2023-09-01'),(34,'202601888','Aerospace Engineering',1,'2026-09-01'),(35,'202501925','Business Analytics',2,'2025-09-01'),(36,'202501962','Communications & Information Eng.',2,'2025-09-01'),(37,'202601999','Biomedical Sciences',1,'2026-09-01'),(38,'202402036','Computer Science & AI',3,'2024-09-01'),(39,'202402073','Nanotechnology',3,'2024-09-01'),(40,'202502110','Biomedical Sciences',2,'2025-09-01'),(41,'202402147','Computer Science & AI',3,'2024-09-01'),(42,'202502184','Renewable Energy Engineering',2,'2025-09-01'),(43,'202602221','Business Analytics',1,'2026-09-01'),(44,'202302258','Aerospace Engineering',4,'2023-09-01'),(45,'202502295','Biomedical Sciences',2,'2025-09-01'),(46,'202402332','Aerospace Engineering',3,'2024-09-01'),(47,'202402369','Renewable Energy Engineering',3,'2024-09-01'),(48,'202302406','Nanotechnology',4,'2023-09-01'),(49,'202402443','Biomedical Sciences',3,'2024-09-01');
/*!40000 ALTER TABLE `student` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_Student_Subtype` BEFORE INSERT ON `student` FOR EACH ROW BEGIN
    IF (SELECT UserType FROM Users WHERE UserID = NEW.UserID) <> 'Student' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only users of type Student can be stored in Student.';
    END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `users`
--

DROP TABLE IF EXISTS `users`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `users` (
  `UserID` int NOT NULL AUTO_INCREMENT,
  `Username` varchar(50) NOT NULL,
  `PasswordHash` varchar(255) NOT NULL,
  `FirstName` varchar(50) NOT NULL,
  `LastName` varchar(50) NOT NULL,
  `Email` varchar(100) NOT NULL,
  `Phone` varchar(20) DEFAULT NULL,
  `UserType` varchar(10) NOT NULL,
  `AccountStatus` varchar(10) NOT NULL DEFAULT 'Active',
  `MustChangePassword` tinyint(1) NOT NULL DEFAULT '0',
  `CreatedAt` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `LastLoginAt` datetime DEFAULT NULL,
  PRIMARY KEY (`UserID`),
  UNIQUE KEY `UQ_Users_Username` (`Username`),
  UNIQUE KEY `UQ_Users_Email` (`Email`),
  CONSTRAINT `CK_Users_AccountStatus` CHECK ((`AccountStatus` in (_utf8mb4'Active',_utf8mb4'Inactive'))),
  CONSTRAINT `CK_Users_UserType` CHECK ((`UserType` in (_utf8mb4'Student',_utf8mb4'Admin',_utf8mb4'Advisor')))
) ENGINE=InnoDB AUTO_INCREMENT=50 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `users`
--

LOCK TABLES `users` WRITE;
/*!40000 ALTER TABLE `users` DISABLE KEYS */;
INSERT INTO `users` VALUES (1,'admin','$2b$10$7ystkSNxtz6FSN.TlDjWsO4sPd072j7.LG16shapD4OGA4HhMCjFS','System','Administrator','admin@example.edu',NULL,'Admin','Active',1,'2026-12-09 11:16:20',NULL),(2,'mona.hassan','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Mona','Hassan','mona.hassan@example.edu','01054628420','Admin','Active',0,'2026-08-20 10:00:00',NULL),(3,'karim.fathy','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Karim','Fathy','karim.fathy@example.edu','01142708218','Admin','Active',0,'2026-08-20 10:00:00',NULL),(4,'dr.ahmed.samir','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Ahmed','Samir','dr.ahmed.samir@example.edu','01250405573','Advisor','Active',0,'2026-08-25 11:00:00',NULL),(5,'dr.nour.mahmoud','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Nour','Mahmoud','dr.nour.mahmoud@example.edu','01184838694','Advisor','Active',0,'2026-08-25 11:00:00',NULL),(6,'dr.heba.mostafa','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Heba','Mostafa','dr.heba.mostafa@example.edu','01030661618','Advisor','Active',0,'2026-08-25 11:00:00',NULL),(7,'dr.tarek.youssef','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Tarek','Youssef','dr.tarek.youssef@example.edu','01166734427','Advisor','Active',0,'2026-08-25 11:00:00',NULL),(8,'dr.salma.ibrahim','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Salma','Ibrahim','dr.salma.ibrahim@example.edu','01036438686','Advisor','Active',0,'2026-08-25 11:00:00',NULL),(9,'dr.omar.khaled','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Omar','Khaled','dr.omar.khaled@example.edu','01230853049','Advisor','Active',0,'2026-08-25 11:00:00',NULL),(10,'youssef.adel','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Youssef','Adel','youssef.adel@example.edu','01114362679','Student','Active',0,'2026-09-01 13:10:00',NULL),(11,'mariam.fawzy','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Mariam','Fawzy','mariam.fawzy@example.edu','01261217148','Student','Active',0,'2026-09-07 16:00:00',NULL),(12,'omar.nabil','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Omar','Nabil','omar.nabil@example.edu','01279798406','Student','Active',0,'2026-09-11 15:33:00',NULL),(13,'salma.saeed','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Salma','Saeed','salma.saeed@example.edu','01122420173','Student','Active',0,'2026-09-11 11:33:00',NULL),(14,'ahmed.hamdy','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Ahmed','Hamdy','ahmed.hamdy@example.edu','01221600380','Student','Active',0,'2026-09-10 19:01:00',NULL),(15,'nour.gaber','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Nour','Gaber','nour.gaber@example.edu','01162559236','Student','Active',0,'2026-09-01 13:54:00',NULL),(16,'mohamed.ragab','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Mohamed','Ragab','mohamed.ragab@example.edu','01148353504','Student','Active',0,'2026-09-11 09:27:00',NULL),(17,'farida.sherif','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Farida','Sherif','farida.sherif@example.edu','01074467221','Student','Active',0,'2026-09-08 15:27:00',NULL),(18,'ali.kamal','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Ali','Kamal','ali.kamal@example.edu','01153225543','Student','Active',0,'2026-09-07 19:03:00',NULL),(19,'habiba.lotfy','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Habiba','Lotfy','habiba.lotfy@example.edu','01079225733','Student','Active',0,'2026-09-03 20:50:00',NULL),(20,'hassan.mansour','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Hassan','Mansour','hassan.mansour@example.edu','01078988369','Student','Active',0,'2026-09-08 10:40:00',NULL),(21,'laila.zaki','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Laila','Zaki','laila.zaki@example.edu','01112756636','Student','Active',0,'2026-09-12 14:58:00',NULL),(22,'mostafa.shawky','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Mostafa','Shawky','mostafa.shawky@example.edu','01279020194','Student','Active',0,'2026-09-09 20:18:00',NULL),(23,'jana.fouad','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Jana','Fouad','jana.fouad@example.edu','01067281003','Student','Active',0,'2026-09-06 14:54:00',NULL),(24,'khaled.helmy','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Khaled','Helmy','khaled.helmy@example.edu','01139432716','Student','Active',0,'2026-09-04 18:06:00',NULL),(25,'malak.taha','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Malak','Taha','malak.taha@example.edu','01282097784','Student','Active',0,'2026-09-11 12:02:00',NULL),(26,'ziad.wahba','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Ziad','Wahba','ziad.wahba@example.edu','01127132388','Student','Active',0,'2026-09-07 15:20:00',NULL),(27,'rana.attia','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Rana','Attia','rana.attia@example.edu','01154363993','Student','Active',0,'2026-09-11 19:20:00',NULL),(28,'adham.barakat','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Adham','Barakat','adham.barakat@example.edu','01114249830','Student','Active',0,'2026-09-07 09:12:00',NULL),(29,'yara.soliman','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Yara','Soliman','yara.soliman@example.edu','01056298169','Student','Active',0,'2026-09-04 16:59:00',NULL),(30,'seif.adel','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Seif','Adel','seif.adel@example.edu','01045861475','Student','Active',0,'2026-09-14 09:07:00',NULL),(31,'hana.fawzy','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Hana','Fawzy','hana.fawzy@example.edu','01167469010','Student','Active',0,'2026-09-05 15:39:00',NULL),(32,'amr.nabil','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Amr','Nabil','amr.nabil@example.edu','01042576843','Student','Active',0,'2026-09-07 09:05:00',NULL),(33,'dina.saeed','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Dina','Saeed','dina.saeed@example.edu','01118109487','Student','Active',0,'2026-09-06 09:18:00',NULL),(34,'karim.hamdy','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Karim','Hamdy','karim.hamdy@example.edu','01043706750','Student','Active',0,'2026-09-13 15:55:00',NULL),(35,'reem.gaber','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Reem','Gaber','reem.gaber@example.edu','01295602481','Student','Active',0,'2026-09-02 18:52:00',NULL),(36,'tamer.ragab','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Tamer','Ragab','tamer.ragab@example.edu','01299047629','Student','Active',0,'2026-09-06 20:26:00',NULL),(37,'lina.sherif','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Lina','Sherif','lina.sherif@example.edu','01077740533','Student','Active',0,'2026-09-10 11:48:00',NULL),(38,'marwan.kamal','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Marwan','Kamal','marwan.kamal@example.edu','01027168175','Student','Active',0,'2026-09-09 09:49:00',NULL),(39,'aya.lotfy','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Aya','Lotfy','aya.lotfy@example.edu','01196469361','Student','Active',0,'2026-09-01 17:38:00',NULL),(40,'hazem.mansour','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Hazem','Mansour','hazem.mansour@example.edu','01122029162','Student','Active',0,'2026-09-05 15:20:00',NULL),(41,'nada.zaki','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Nada','Zaki','nada.zaki@example.edu','01222057349','Student','Active',0,'2026-09-13 14:50:00',NULL),(42,'ibrahim.shawky','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Ibrahim','Shawky','ibrahim.shawky@example.edu','01075145768','Student','Active',0,'2026-09-01 15:24:00',NULL),(43,'sara.fouad','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Sara','Fouad','sara.fouad@example.edu','01161799583','Student','Active',0,'2026-09-10 10:04:00',NULL),(44,'mahmoud.helmy','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Mahmoud','Helmy','mahmoud.helmy@example.edu','01294143427','Student','Active',0,'2026-09-10 12:45:00',NULL),(45,'noha.taha','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Noha','Taha','noha.taha@example.edu','01252168335','Student','Active',0,'2026-09-03 12:23:00',NULL),(46,'abdelrahman.wahba','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Abdelrahman','Wahba','abdelrahman.wahba@example.edu','01176660962','Student','Active',0,'2026-09-09 11:42:00',NULL),(47,'menna.attia','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Menna','Attia','menna.attia@example.edu','01183565079','Student','Active',0,'2026-09-04 15:51:00',NULL),(48,'fady.barakat','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Fady','Barakat','fady.barakat@example.edu','01142404727','Student','Active',0,'2026-09-04 18:44:00',NULL),(49,'rawan.soliman','$2b$10$GINUOC8Vq0jAQLPt0ajPp.zt6YEbW7VjZBbUv369O66RPJeT3qH.K','Rawan','Soliman','rawan.soliman@example.edu','01289166325','Student','Active',0,'2026-09-02 19:12:00',NULL);
/*!40000 ALTER TABLE `users` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_Users_TypeFixed` BEFORE UPDATE ON `users` FOR EACH ROW BEGIN
    IF NEW.UserType <> OLD.UserType THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The type of an existing account cannot be changed.';
    END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `venue`
--

DROP TABLE IF EXISTS `venue`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `venue` (
  `VenueID` int NOT NULL AUTO_INCREMENT,
  `Name` varchar(80) NOT NULL,
  `VenueType` varchar(15) NOT NULL,
  `Building` varchar(50) NOT NULL,
  `RoomNumber` varchar(15) DEFAULT NULL,
  `Capacity` int NOT NULL,
  `Status` varchar(10) NOT NULL DEFAULT 'Active',
  PRIMARY KEY (`VenueID`),
  UNIQUE KEY `UQ_Venue_Name` (`Name`),
  CONSTRAINT `CK_Venue_Capacity` CHECK ((`Capacity` > 0)),
  CONSTRAINT `CK_Venue_Status` CHECK ((`Status` in (_utf8mb4'Active',_utf8mb4'Retired'))),
  CONSTRAINT `CK_Venue_VenueType` CHECK ((`VenueType` in (_utf8mb4'Hall',_utf8mb4'Lab',_utf8mb4'Auditorium',_utf8mb4'Classroom',_utf8mb4'Outdoor',_utf8mb4'Other')))
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `venue`
--

LOCK TABLES `venue` WRITE;
/*!40000 ALTER TABLE `venue` DISABLE KEYS */;
INSERT INTO `venue` VALUES (1,'Main Auditorium','Auditorium','Academic Building A',NULL,400,'Active'),(2,'Multipurpose Hall','Hall','Student Center',NULL,200,'Active'),(3,'Lecture Hall A','Hall','Academic Building B','B-001',150,'Active'),(4,'Lecture Hall B','Hall','Academic Building B','B-002',120,'Active'),(5,'Open Air Theater','Outdoor','Central Plaza',NULL,250,'Active'),(6,'Sports Field','Outdoor','Sports Complex',NULL,300,'Active'),(7,'Computer Lab 2','Lab','Academic Building C','C-210',30,'Active'),(8,'Physics Lab','Lab','Science Building','S-120',25,'Active'),(9,'Classroom S-101','Classroom','Science Building','S-101',40,'Active'),(10,'Classroom S-205','Classroom','Science Building','S-205',35,'Active'),(11,'Conference Room 1','Classroom','Student Center','SC-12',20,'Active'),(12,'Old Seminar Room','Classroom','Academic Building A','A-015',30,'Retired');
/*!40000 ALTER TABLE `venue` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `venuebooking`
--

DROP TABLE IF EXISTS `venuebooking`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `venuebooking` (
  `BookingID` int NOT NULL AUTO_INCREMENT,
  `EventID` int NOT NULL,
  `VenueID` int NOT NULL,
  `RequestedByStudentID` int DEFAULT NULL,
  `StartTime` datetime NOT NULL,
  `EndTime` datetime NOT NULL,
  `Status` varchar(12) NOT NULL DEFAULT 'Requested',
  `RequestedAt` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `HandledByAdminID` int DEFAULT NULL,
  `HandledAt` datetime DEFAULT NULL,
  `AdminNote` varchar(500) DEFAULT NULL,
  PRIMARY KEY (`BookingID`),
  KEY `FK_VenueBooking_EventID` (`EventID`),
  KEY `FK_VenueBooking_RequestedBy` (`RequestedByStudentID`),
  KEY `FK_VenueBooking_HandledByAdminID` (`HandledByAdminID`),
  KEY `IX_VenueBooking_Venue_Time` (`VenueID`,`StartTime`,`EndTime`,`Status`),
  CONSTRAINT `FK_VenueBooking_EventID` FOREIGN KEY (`EventID`) REFERENCES `event` (`EventID`),
  CONSTRAINT `FK_VenueBooking_HandledByAdminID` FOREIGN KEY (`HandledByAdminID`) REFERENCES `admin` (`UserID`),
  CONSTRAINT `FK_VenueBooking_RequestedBy` FOREIGN KEY (`RequestedByStudentID`) REFERENCES `student` (`UserID`),
  CONSTRAINT `FK_VenueBooking_VenueID` FOREIGN KEY (`VenueID`) REFERENCES `venue` (`VenueID`),
  CONSTRAINT `CK_Booking_Time` CHECK ((`EndTime` > `StartTime`)),
  CONSTRAINT `CK_VenueBooking_Status` CHECK ((`Status` in (_utf8mb4'Requested',_utf8mb4'Confirmed',_utf8mb4'Rejected',_utf8mb4'Cancelled',_utf8mb4'Overridden')))
) ENGINE=InnoDB AUTO_INCREMENT=39 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `venuebooking`
--

LOCK TABLES `venuebooking` WRITE;
/*!40000 ALTER TABLE `venuebooking` DISABLE KEYS */;
INSERT INTO `venuebooking` VALUES (1,1,9,27,'2026-09-20 14:00:00','2026-09-20 16:30:00','Confirmed','2026-09-10 14:30:00',3,'2026-09-12 14:30:00','Confirmed.'),(2,2,3,35,'2026-09-23 09:30:00','2026-09-23 12:30:00','Confirmed','2026-09-12 10:00:00',2,'2026-09-13 10:00:00','Confirmed.'),(3,3,7,17,'2026-09-28 18:00:00','2026-09-28 21:00:00','Confirmed','2026-09-20 18:30:00',3,'2026-09-22 18:30:00','Confirmed.'),(4,4,1,22,'2026-09-30 10:00:00','2026-09-30 12:30:00','Rejected','2026-09-19 10:30:00',3,'2026-09-20 10:30:00','Venue is larger than needed; please request a smaller room.'),(5,4,1,22,'2026-09-30 10:00:00','2026-09-30 12:30:00','Confirmed','2026-09-19 10:30:00',3,'2026-09-21 10:30:00','Confirmed.'),(6,5,3,29,'2026-10-05 16:30:00','2026-10-05 19:30:00','Confirmed','2026-09-27 17:00:00',2,'2026-09-29 17:00:00','Confirmed.'),(7,6,4,37,'2026-10-06 15:30:00','2026-10-06 18:30:00','Cancelled','2026-09-28 16:00:00',2,'2026-09-29 16:00:00','Event cancelled by the club.'),(8,7,2,40,'2026-10-12 15:30:00','2026-10-12 18:30:00','Confirmed','2026-10-02 16:00:00',2,'2026-10-03 16:00:00','Confirmed.'),(9,9,7,37,'2026-10-19 18:00:00','2026-10-19 22:00:00','Confirmed','2026-10-10 18:30:00',3,'2026-10-12 18:30:00','Confirmed.'),(10,10,9,40,'2026-10-21 14:00:00','2026-10-21 17:00:00','Confirmed','2026-10-12 14:30:00',2,'2026-10-13 14:30:00','Confirmed.'),(11,11,10,10,'2026-10-25 18:00:00','2026-10-25 22:00:00','Confirmed','2026-10-17 18:30:00',3,'2026-10-19 18:30:00','Confirmed.'),(12,12,5,27,'2026-10-28 17:00:00','2026-10-28 20:00:00','Confirmed','2026-10-21 17:30:00',3,'2026-10-22 17:30:00','Confirmed.'),(13,13,1,37,'2026-10-31 12:00:00','2026-10-31 15:00:00','Rejected','2026-10-21 13:30:00',3,'2026-10-22 13:30:00','Venue is larger than needed; please request a smaller room.'),(14,13,8,37,'2026-10-31 12:00:00','2026-10-31 15:00:00','Confirmed','2026-10-21 13:30:00',2,'2026-10-22 13:30:00','Confirmed.'),(15,14,4,46,'2026-11-04 09:30:00','2026-11-04 12:30:00','Confirmed','2026-10-28 11:00:00',3,'2026-10-29 11:00:00','Confirmed.'),(16,15,2,46,'2026-11-06 17:30:00','2026-11-06 21:30:00','Confirmed','2026-10-28 19:00:00',2,'2026-10-30 18:00:00','Confirmed.'),(17,16,7,45,'2026-11-08 09:30:00','2026-11-08 13:30:00','Confirmed','2026-11-01 10:00:00',3,'2026-11-02 10:00:00','Confirmed.'),(18,17,10,29,'2026-11-13 17:00:00','2026-11-13 19:30:00','Cancelled','2026-11-01 17:30:00',2,'2026-11-03 17:30:00','Event cancelled by the club.'),(19,18,11,39,'2026-11-16 09:30:00','2026-11-16 12:00:00','Confirmed','2026-11-09 10:00:00',2,'2026-11-10 10:00:00','Confirmed.'),(20,19,2,22,'2026-11-20 10:00:00','2026-11-20 13:00:00','Confirmed','2026-11-10 10:30:00',2,'2026-11-12 10:30:00','Confirmed.'),(21,20,8,46,'2026-11-24 15:30:00','2026-11-24 19:30:00','Confirmed','2026-11-12 16:00:00',2,'2026-11-13 16:00:00','Confirmed.'),(22,22,1,37,'2026-11-29 16:30:00','2026-11-29 19:00:00','Rejected','2026-11-21 17:00:00',3,'2026-11-22 17:00:00','Venue is larger than needed; please request a smaller room.'),(23,22,4,37,'2026-11-29 16:30:00','2026-11-29 19:00:00','Confirmed','2026-11-21 17:00:00',3,'2026-11-22 17:00:00','Confirmed.'),(24,23,4,47,'2026-12-03 12:00:00','2026-12-03 16:00:00','Confirmed','2026-11-24 12:30:00',2,'2026-11-26 12:30:00','Confirmed.'),(25,24,10,39,'2026-12-07 11:30:00','2026-12-07 14:00:00','Confirmed','2026-11-26 12:00:00',2,'2026-11-27 12:00:00','Confirmed.'),(26,25,3,47,'2026-12-09 10:00:00','2026-12-09 13:00:00','Confirmed','2026-11-28 10:30:00',2,'2026-11-29 10:30:00','Confirmed.'),(27,26,11,35,'2026-12-13 12:00:00','2026-12-13 15:00:00','Confirmed','2026-12-02 12:30:00',2,'2026-12-03 12:30:00','Confirmed.'),(28,27,7,10,'2026-12-17 10:00:00','2026-12-17 14:00:00','Requested','2026-12-08 10:30:00',NULL,NULL,NULL),(29,28,4,47,'2026-12-19 12:00:00','2026-12-19 15:00:00','Confirmed','2026-12-09 12:30:00',3,'2026-12-10 12:30:00','Confirmed.'),(30,29,9,39,'2026-12-24 14:00:00','2026-12-24 18:00:00','Confirmed','2026-12-16 14:30:00',2,'2026-12-18 14:30:00','Confirmed.'),(31,30,4,35,'2026-12-28 11:30:00','2026-12-28 14:00:00','Requested','2026-12-18 12:00:00',NULL,NULL,NULL),(32,31,1,27,'2026-12-31 09:30:00','2026-12-31 12:00:00','Rejected','2026-12-24 10:00:00',3,'2026-12-25 10:00:00','Venue is larger than needed; please request a smaller room.'),(33,31,4,27,'2026-12-31 09:30:00','2026-12-31 12:00:00','Confirmed','2026-12-24 10:00:00',3,'2026-12-26 10:00:00','Confirmed.'),(34,32,3,10,'2027-01-02 09:30:00','2027-01-02 12:30:00','Confirmed','2026-12-23 10:00:00',2,'2026-12-24 10:00:00','Confirmed.'),(35,34,9,29,'2027-01-11 17:00:00','2027-01-11 20:00:00','Confirmed','2027-01-04 17:30:00',3,'2027-01-05 17:30:00','Confirmed.'),(36,35,4,45,'2027-01-13 17:30:00','2027-01-13 21:30:00','Confirmed','2027-01-03 18:00:00',3,'2027-01-04 18:00:00','Confirmed.'),(37,36,4,21,'2027-01-16 16:00:00','2027-01-16 18:30:00','Requested','2027-01-08 16:30:00',NULL,NULL,NULL),(38,37,10,22,'2027-01-21 14:00:00','2027-01-21 17:00:00','Confirmed','2027-01-14 14:30:00',3,'2027-01-15 14:30:00','Confirmed.');
/*!40000 ALTER TABLE `venuebooking` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_VenueBooking_Insert` BEFORE INSERT ON `venuebooking` FOR EACH ROW BEGIN
    CALL sp_CheckBooking(NULL, NEW.EventID, NEW.VenueID, NEW.StartTime, NEW.EndTime, NEW.Status);
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER `trg_VenueBooking_Update` BEFORE UPDATE ON `venuebooking` FOR EACH ROW BEGIN
    CALL sp_CheckBooking(NEW.BookingID, NEW.EventID, NEW.VenueID, NEW.StartTime, NEW.EndTime, NEW.Status);
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `venuefacility`
--

DROP TABLE IF EXISTS `venuefacility`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `venuefacility` (
  `VenueID` int NOT NULL,
  `Facility` varchar(40) NOT NULL,
  PRIMARY KEY (`VenueID`,`Facility`),
  CONSTRAINT `FK_VenueFacility_VenueID` FOREIGN KEY (`VenueID`) REFERENCES `venue` (`VenueID`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `venuefacility`
--

LOCK TABLES `venuefacility` WRITE;
/*!40000 ALTER TABLE `venuefacility` DISABLE KEYS */;
INSERT INTO `venuefacility` VALUES (1,'Air Conditioning'),(1,'Projector'),(1,'Sound System'),(1,'Stage Lighting'),(1,'Wheelchair Access'),(2,'Air Conditioning'),(2,'Projector'),(2,'Sound System'),(3,'Air Conditioning'),(3,'Projector'),(3,'Whiteboard'),(4,'Projector'),(4,'Whiteboard'),(5,'Sound System'),(5,'Stage Lighting'),(6,'Floodlights'),(7,'Computers'),(7,'Projector'),(7,'Wi-Fi'),(8,'Lab Benches'),(8,'Projector'),(9,'Projector'),(9,'Whiteboard'),(10,'Whiteboard'),(11,'Air Conditioning'),(11,'Screen'),(11,'Wi-Fi'),(12,'Whiteboard');
/*!40000 ALTER TABLE `venuefacility` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Temporary view structure for view `vw_budgetutilization`
--

DROP TABLE IF EXISTS `vw_budgetutilization`;
/*!50001 DROP VIEW IF EXISTS `vw_budgetutilization`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `vw_budgetutilization` AS SELECT 
 1 AS `ClubID`,
 1 AS `ClubName`,
 1 AS `FiscalYear`,
 1 AS `AllocatedAmount`,
 1 AS `SpentAmount`,
 1 AS `PendingAmount`,
 1 AS `RemainingAmount`,
 1 AS `UtilizationPct`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `vw_clubsummary`
--

DROP TABLE IF EXISTS `vw_clubsummary`;
/*!50001 DROP VIEW IF EXISTS `vw_clubsummary`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `vw_clubsummary` AS SELECT 
 1 AS `ClubID`,
 1 AS `Name`,
 1 AS `Category`,
 1 AS `Status`,
 1 AS `AdvisorID`,
 1 AS `MemberCount`,
 1 AS `EventCount`,
 1 AS `LastEventDate`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `vw_eventstatistics`
--

DROP TABLE IF EXISTS `vw_eventstatistics`;
/*!50001 DROP VIEW IF EXISTS `vw_eventstatistics`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `vw_eventstatistics` AS SELECT 
 1 AS `EventID`,
 1 AS `Title`,
 1 AS `ClubID`,
 1 AS `ClubName`,
 1 AS `Category`,
 1 AS `StartDateTime`,
 1 AS `Capacity`,
 1 AS `Status`,
 1 AS `RegisteredCount`,
 1 AS `AttendedCount`,
 1 AS `AttendanceRatePct`,
 1 AS `AverageRating`,
 1 AS `FeedbackCount`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `vw_studentactivitypoints`
--

DROP TABLE IF EXISTS `vw_studentactivitypoints`;
/*!50001 DROP VIEW IF EXISTS `vw_studentactivitypoints`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `vw_studentactivitypoints` AS SELECT 
 1 AS `StudentID`,
 1 AS `StudentName`,
 1 AS `Major`,
 1 AS `AttendedEvents`,
 1 AS `FeedbackCount`,
 1 AS `BoardRoles`,
 1 AS `ActivityPoints`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `vw_venueusage`
--

DROP TABLE IF EXISTS `vw_venueusage`;
/*!50001 DROP VIEW IF EXISTS `vw_venueusage`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `vw_venueusage` AS SELECT 
 1 AS `VenueID`,
 1 AS `VenueName`,
 1 AS `VenueType`,
 1 AS `Building`,
 1 AS `Capacity`,
 1 AS `Status`,
 1 AS `ConfirmedBookings`,
 1 AS `BookedHours`*/;
SET character_set_client = @saved_cs_client;

--
-- Dumping events for database 'CampusClubDB'
--

--
-- Dumping routines for database 'CampusClubDB'
--
/*!50003 DROP PROCEDURE IF EXISTS `sp_CheckBooking` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_CheckBooking`(IN pBookingID INT, IN pEventID INT, IN pVenueID INT,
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
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_CheckExpense` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = cp850 */ ;
/*!50003 SET character_set_results = cp850 */ ;
/*!50003 SET collation_connection  = cp850_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_CheckExpense`(IN pExpenseID INT, IN pEventID INT, IN pClubID INT, IN pYear SMALLINT,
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
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Current Database: `CampusClubDB`
--

USE `CampusClubDB`;

--
-- Final view structure for view `vw_budgetutilization`
--

/*!50001 DROP VIEW IF EXISTS `vw_budgetutilization`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = cp850 */;
/*!50001 SET character_set_results     = cp850 */;
/*!50001 SET collation_connection      = cp850_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `vw_budgetutilization` AS select `b`.`ClubID` AS `ClubID`,`c`.`Name` AS `ClubName`,`b`.`FiscalYear` AS `FiscalYear`,`b`.`AllocatedAmount` AS `AllocatedAmount`,coalesce(sum((case when (`x`.`Status` = 'Approved') then `x`.`Amount` end)),0) AS `SpentAmount`,coalesce(sum((case when (`x`.`Status` = 'Pending') then `x`.`Amount` end)),0) AS `PendingAmount`,(`b`.`AllocatedAmount` - coalesce(sum((case when (`x`.`Status` = 'Approved') then `x`.`Amount` end)),0)) AS `RemainingAmount`,(case when (`b`.`AllocatedAmount` = 0) then 0 else round(((100.0 * coalesce(sum((case when (`x`.`Status` = 'Approved') then `x`.`Amount` end)),0)) / `b`.`AllocatedAmount`),1) end) AS `UtilizationPct` from ((`budget` `b` join `club` `c` on((`c`.`ClubID` = `b`.`ClubID`))) left join `expenserequest` `x` on(((`x`.`ClubID` = `b`.`ClubID`) and (`x`.`FiscalYear` = `b`.`FiscalYear`)))) group by `b`.`ClubID`,`c`.`Name`,`b`.`FiscalYear`,`b`.`AllocatedAmount` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `vw_clubsummary`
--

/*!50001 DROP VIEW IF EXISTS `vw_clubsummary`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = cp850 */;
/*!50001 SET character_set_results     = cp850 */;
/*!50001 SET collation_connection      = cp850_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `vw_clubsummary` AS select `c`.`ClubID` AS `ClubID`,`c`.`Name` AS `Name`,`c`.`Category` AS `Category`,`c`.`Status` AS `Status`,`c`.`AdvisorID` AS `AdvisorID`,(select count(0) from `membership` `m` where ((`m`.`ClubID` = `c`.`ClubID`) and (`m`.`Status` = 'Active'))) AS `MemberCount`,(select count(0) from `event` `e` where ((`e`.`ClubID` = `c`.`ClubID`) and (`e`.`Status` in ('Approved','Completed')))) AS `EventCount`,(select max(`e`.`StartDateTime`) from `event` `e` where ((`e`.`ClubID` = `c`.`ClubID`) and (`e`.`Status` in ('Approved','Completed')))) AS `LastEventDate` from `club` `c` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `vw_eventstatistics`
--

/*!50001 DROP VIEW IF EXISTS `vw_eventstatistics`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = cp850 */;
/*!50001 SET character_set_results     = cp850 */;
/*!50001 SET collation_connection      = cp850_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `vw_eventstatistics` AS select `e`.`EventID` AS `EventID`,`e`.`Title` AS `Title`,`e`.`ClubID` AS `ClubID`,`c`.`Name` AS `ClubName`,`e`.`Category` AS `Category`,`e`.`StartDateTime` AS `StartDateTime`,`e`.`Capacity` AS `Capacity`,`e`.`Status` AS `Status`,coalesce(`r`.`RegisteredCount`,0) AS `RegisteredCount`,coalesce(`r`.`AttendedCount`,0) AS `AttendedCount`,(case when (coalesce(`r`.`RegisteredCount`,0) = 0) then NULL else round(((100.0 * `r`.`AttendedCount`) / `r`.`RegisteredCount`),1) end) AS `AttendanceRatePct`,`f`.`AverageRating` AS `AverageRating`,coalesce(`f`.`FeedbackCount`,0) AS `FeedbackCount` from (((`event` `e` join `club` `c` on((`c`.`ClubID` = `e`.`ClubID`))) left join (select `registration`.`EventID` AS `EventID`,sum((`registration`.`Status` = 'Registered')) AS `RegisteredCount`,sum((`registration`.`AttendanceStatus` = 'Attended')) AS `AttendedCount` from `registration` group by `registration`.`EventID`) `r` on((`r`.`EventID` = `e`.`EventID`))) left join (select `feedback`.`EventID` AS `EventID`,round(avg(`feedback`.`Rating`),2) AS `AverageRating`,count(0) AS `FeedbackCount` from `feedback` group by `feedback`.`EventID`) `f` on((`f`.`EventID` = `e`.`EventID`))) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `vw_studentactivitypoints`
--

/*!50001 DROP VIEW IF EXISTS `vw_studentactivitypoints`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = cp850 */;
/*!50001 SET character_set_results     = cp850 */;
/*!50001 SET collation_connection      = cp850_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `vw_studentactivitypoints` AS select `s`.`UserID` AS `StudentID`,concat(`u`.`FirstName`,' ',`u`.`LastName`) AS `StudentName`,`s`.`Major` AS `Major`,coalesce(`a`.`AttendedEvents`,0) AS `AttendedEvents`,coalesce(`f`.`FeedbackCount`,0) AS `FeedbackCount`,coalesce(`m`.`BoardRoles`,0) AS `BoardRoles`,(((10 * coalesce(`a`.`AttendedEvents`,0)) + (5 * coalesce(`f`.`FeedbackCount`,0))) + (20 * coalesce(`m`.`BoardRoles`,0))) AS `ActivityPoints` from ((((`student` `s` join `users` `u` on((`u`.`UserID` = `s`.`UserID`))) left join (select `registration`.`StudentID` AS `StudentID`,count(0) AS `AttendedEvents` from `registration` where (`registration`.`AttendanceStatus` = 'Attended') group by `registration`.`StudentID`) `a` on((`a`.`StudentID` = `s`.`UserID`))) left join (select `feedback`.`StudentID` AS `StudentID`,count(0) AS `FeedbackCount` from `feedback` group by `feedback`.`StudentID`) `f` on((`f`.`StudentID` = `s`.`UserID`))) left join (select `membership`.`StudentID` AS `StudentID`,count(0) AS `BoardRoles` from `membership` where ((`membership`.`Status` = 'Active') and (`membership`.`Role` <> 'Member')) group by `membership`.`StudentID`) `m` on((`m`.`StudentID` = `s`.`UserID`))) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `vw_venueusage`
--

/*!50001 DROP VIEW IF EXISTS `vw_venueusage`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = cp850 */;
/*!50001 SET character_set_results     = cp850 */;
/*!50001 SET collation_connection      = cp850_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `vw_venueusage` AS select `v`.`VenueID` AS `VenueID`,`v`.`Name` AS `VenueName`,`v`.`VenueType` AS `VenueType`,`v`.`Building` AS `Building`,`v`.`Capacity` AS `Capacity`,`v`.`Status` AS `Status`,count(`b`.`BookingID`) AS `ConfirmedBookings`,coalesce(round((sum(timestampdiff(MINUTE,`b`.`StartTime`,`b`.`EndTime`)) / 60.0),1),0) AS `BookedHours` from (`venue` `v` left join `venuebooking` `b` on(((`b`.`VenueID` = `v`.`VenueID`) and (`b`.`Status` = 'Confirmed')))) group by `v`.`VenueID`,`v`.`Name`,`v`.`VenueType`,`v`.`Building`,`v`.`Capacity`,`v`.`Status` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-12-09 11:16:20
