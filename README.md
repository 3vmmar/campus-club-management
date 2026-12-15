# Campus Club & Event Management System

[![CI](https://github.com/3vmmar/campus-club-management/actions/workflows/ci.yml/badge.svg)](https://github.com/3vmmar/campus-club-management/actions/workflows/ci.yml)
![C# / .NET 10](https://img.shields.io/badge/C%23-.NET%2010-512BD4?logo=dotnet&logoColor=white)
![ASP.NET Core MVC](https://img.shields.io/badge/ASP.NET%20Core-MVC%20%2B%20Razor-512BD4?logo=dotnet&logoColor=white)
![MySQL 8.0+](https://img.shields.io/badge/MySQL-8.0%2B-4479A1?logo=mysql&logoColor=white)

A C# (ASP.NET Core) web application for university student activities, built on a relational database that
enforces its own business rules. Students join clubs and register for events, club leaders
run their clubs, faculty advisors approve events and spending, and the student affairs office
manages clubs, venues, budgets and accounts.

Team project for **CSAI 202 – Introduction to Database Systems** (Fall 2026), Zewail City of
Science, Technology and Innovation.

![Admin dashboard](docs/screenshots/30_admin_dashboard.png)

## Contents

- [Features](#features)
- [Database design](#database-design)
- [Architecture](#architecture)
- [Screenshots](#screenshots)
- [Getting started](#getting-started)
- [Testing](#testing)
- [Project structure](#project-structure)
- [Reports and demo video](#reports-and-demo-video)
- [Team](#team)

## Features

| User | What they can do |
|---|---|
| **Student** | Sign up; search clubs by name, category or activity; apply to join or withdraw; browse and filter upcoming events; register (subject to capacity) and cancel; rate attended events; see participation history, activity points and campus rank; read announcements |
| **Club leader** | Any student with a board role in a club. Review applications; assign board roles; propose, reschedule and cancel events; request venues; record attendance; submit expense requests; message members or event registrants; view club statistics |
| **Faculty advisor** | Approve or reject event proposals and expenses for supervised clubs, with comments; monitor budget use; review feedback; write notes and warnings to club leaders |
| **Admin** | Approve new clubs; assign advisors; suspend or close clubs; allocate budgets; manage venues and facilities; resolve booking conflicts (confirm, reject, override); manage accounts; publish announcements; campus-wide reports |

All users log in, log out and change their password. Only the first admin is created by the
database script, and it must replace its temporary password at the first login. Every other
admin and advisor is created in the application.

## Database design

| | |
|---|---|
| Tables | 17 (EER design: `Users` specialized into `Student`, `Admin`, `FacultyAdvisor`; weak entity `Budget`) |
| Integrity | 34 foreign keys, 30 CHECK constraints, unique indexes (one active President per club) |
| Triggers | 15, plus 2 stored procedures: no overlapping venue bookings, event capacity, feedback only from attendees, budget ceiling, advisor-only decisions and more |
| Views | 5 derived-data views: activity points, event statistics, club summary, budget utilization, venue usage |
| Queries | 115 parameterized statements, all in [`app/Data/Queries.cs`](app/Data/Queries.cs) and exported to [`03_application_queries.sql`](database/mysql/03_application_queries.sql) |
| Sample data | 49 users, 16 clubs, 38 events, 615 registrations, 194 ratings, 44 expense requests |

Because the rules live in the database, they hold even if the application has a defect. The
application shows the trigger's message to the user, for example *"Venue time conflict: an
overlapping confirmed booking already exists."*

<details>
<summary><b>ER diagram</b></summary>

![ER diagram](docs/source/img/er_diagram.png)
</details>

<details>
<summary><b>Relational schema</b></summary>

![Relational schema](docs/source/img/schema_diagram.png)
</details>

## Architecture

```mermaid
flowchart LR
    B[Browser] -->|HTTP, session cookie| R
    subgraph App[C# application · ASP.NET Core MVC]
        R[Controllers<br/>auth · account · student<br/>leader · advisor · admin] --> V[Validation and<br/>role checks]
        V --> Q[Queries.cs<br/>115 named statements]
        R --> T[Razor views<br/>38 page templates]
    end
    Q -->|prepared statements, TLS,<br/>least-privilege account| DB[(MySQL<br/>17 tables · 15 triggers<br/>2 procedures · 5 views)]
```

- **Presentation:** server-rendered Razor views (`.cshtml`) and one stylesheet. No client framework is needed.
- **Application logic:** one ASP.NET Core MVC controller per user type, session-based login, role and ownership checks (`[Guard]` filter), and server-side validation of every field.
- **Data access:** every statement is named in one file and executed through MySqlConnector with bound parameters. Multi-step operations run in transactions.
- **Security:**
  - Passwords are stored as bcrypt hashes. No password is hard-coded.
  - Sessions are regenerated at login. Cookies are HttpOnly and SameSite=Strict.
  - All output is HTML-escaped.
  - The app connects as an account limited to SELECT/INSERT/UPDATE/DELETE/EXECUTE on its own schema.

## Screenshots

| Student | Club leader |
|---|---|
| ![Student dashboard](docs/screenshots/05_student_dashboard.png) | ![Leader event page](docs/screenshots/20_leader_event.png) |
| **Faculty advisor** | **Admin** |
| ![Advisor expenses](docs/screenshots/28_advisor_expenses.png) | ![Venue bookings](docs/screenshots/40_admin_bookings.png) |
| **Sign-in** | **Reports** |
| ![Login](docs/screenshots/01_login.png) | ![Reports](docs/screenshots/42_admin_reports.png) |

All 42 screens are in [`docs/screenshots`](docs/screenshots), and each one is described in the
[Project Phase 1 report](docs/CSAI202_F26_T0001_ProjectPhase1.pdf).

## Getting started

### Requirements

- .NET 10 SDK (C#)
- MySQL 8.0 or newer (tested with 8.4 and 9.1)

### 1. Create the database

On Windows (PowerShell), from the project folder:

```powershell
.\database\setup_database.ps1
```

The script asks for the MySQL root password at a hidden prompt and never stores it. It then:

1. creates `CampusClubDB`, dropping it first if it exists;
2. loads the sample data;
3. creates the account `campusclub_app` with a random password, limited to SELECT/INSERT/UPDATE/DELETE/EXECUTE on `CampusClubDB`;
4. writes `app/.env` with the connection settings.

Options: `-Port 3307`, `-MySqlBin "C:\Program Files\MySQL\MySQL Server 8.4\bin"`.

<details>
<summary>Any other platform (manual setup)</summary>

```bash
mysql -u root -p < database/mysql/01_create_database.sql
mysql -u root -p < database/mysql/02_sample_data.sql
mysql -u root -p -e "CREATE USER 'campusclub_app'@'localhost' IDENTIFIED BY '<choose a password>';
  GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE ON CampusClubDB.* TO 'campusclub_app'@'localhost';"
cp app/.env.example app/.env   # then fill in DB_PASSWORD and SESSION_SECRET
```

You can also restore the full backup with
`mysql -u root -p < database/backup/CampusClubDB_backup.sql`.
</details>

### 2. Run the application

```bash
cd app
dotnet run
```

Open <http://localhost:3000>. The connection settings are read from `app/.env` (or from
environment variables of the same name).

### Sample accounts

| Role | Username | Password |
|---|---|---|
| First admin (must change the password at first login) | `admin` | `Admin@2026` |
| Admin | `mona.hassan` | `Club@2026` |
| Faculty advisor (Robotics & AI Club) | `dr.ahmed.samir` | `Club@2026` |
| Club leader (President of the Robotics & AI Club) | `lina.sherif` | `Club@2026` |
| Student | `mariam.fawzy` | `Club@2026` |

All sample accounts share the test password `Club@2026`. The sample data covers the first term
of the 2026/2027 academic year.

## Testing

[`tests/SmokeTest`](tests/SmokeTest/Program.cs) is a C# console program that drives the running
application over HTTP, as a browser would.

- It signs in as every user type, opens every screen and runs the main workflows (106 checks).
- It also tries actions that must be refused: a second President, an over-capacity registration, feedback from a non-attendee, a budget below approved spending, an advisor acting on another club, and others.
- It changes data, so run it against a fresh copy of the database:

```bash
dotnet run --project tests/SmokeTest -- http://localhost:3000
```

The [CI workflow](.github/workflows/ci.yml) runs it on every push. It builds the database from
the scripts on a MySQL 8.4 service, creates the least-privilege account, starts the
application and runs all 106 checks.

## Project structure

| Path | Contents |
|---|---|
| `CampusClub.slnx` | Solution: the web application and its end-to-end test |
| `app/` | Web application (C#, ASP.NET Core MVC, Razor views, MySQL) |
| `app/Program.cs` | Start-up: configuration, sessions, error pages, routing |
| `app/Data/Queries.cs` | Every SQL statement the application runs, with `?` parameters |
| `app/Data/Db.cs` | Database access: prepared statements, transactions, database errors shown as friendly messages |
| `app/Controllers/` | One controller per user type: `Auth`, `Account`, `Student`, `Leader`, `Advisor`, `Admin` |
| `app/Infrastructure/` | Sessions, role checks, validation, formatting helpers |
| `app/Views/` | Screens (Razor `.cshtml` views), grouped by user type |
| `app/Tools/` | Sample-data generator (`dotnet run -- generate-sample-data`) and query exporter (`dotnet run -- export-queries`) |
| `tests/SmokeTest/` | End-to-end test (106 checks) |
| `database/mysql/01_create_database.sql` | Tables, constraints, indexes, triggers, views, first admin |
| `database/mysql/02_sample_data.sql` | Sample data (30–600+ rows in the major tables) |
| `database/mysql/03_application_queries.sql` | All 115 application queries, grouped by user type |
| `database/sqlserver/` | The same schema and sample data in T-SQL (SQL Server) |
| `database/backup/CampusClubDB_backup.sql` | Full backup (mysqldump) of the database with sample data; restore with `mysql -u root -p < CampusClubDB_backup.sql` |
| `database/setup_database.ps1` | One-step setup: database, sample data, app account, `app\.env` |
| `docs/` | Reports, screenshots, the demo video (`CSAI202_F26_T0001_DemoVideo.mp4`) and its timeline |
| `docs/source/` | Scripts that build the PDF reports, the screenshots and the demo video |

The SQL Server scripts mirror the tested MySQL scripts. They have not been executed, because no
SQL Server instance was available.

## Reports and demo video

| Document | Contents |
|---|---|
| [Project Phase 1 report](docs/CSAI202_F26_T0001_ProjectPhase1.pdf) | Every application screen and its functionality |
| [Final report](docs/CSAI202_F26_T0001_ProjectPhase2.pdf) | Analysis, design and implementation in one document, plus the workload distribution |
| [Demo video](docs/CSAI202_F26_T0001_DemoVideo.mp4) | 3 min 20 s walkthrough of all four user types ([timeline](docs/demo_video_script.md)) |

The packaged submission (`CSAI202_F26_T0001_FinalSubmission.zip`) is attached to the
[latest release](https://github.com/3vmmar/campus-club-management/releases/latest).

## Team

Team 0001. The work was shared equally between:

- Ammar Ahmed
- Yasmin Badran
- Amany Abdelazeem
