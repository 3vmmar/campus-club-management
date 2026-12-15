// Writes every SQL statement the application runs (Data/Queries.cs) into
// database/mysql/03_application_queries.sql, grouped by user type.
// Usage: dotnet run -- export-queries
using System.Text;
using System.Text.RegularExpressions;
using CampusClub.Data;
using CampusClub.Infrastructure;

namespace CampusClub.Tools;

public static class QueryExport
{
    public static void Run()
    {
        string[] areas = ["Accounts", "Student", "Club Leader", "Faculty Advisor", "Admin", "Reports"];
        var groups = Queries.All.GroupBy(q => q.Area).OrderBy(g => Array.IndexOf(areas, g.Key) is var i && i < 0 ? int.MaxValue : i).ToList();
        var o = new StringBuilder();
        void L(string s = "") => o.Append(s).Append('\n');
        L("/* =====================================================================");
        L("   Campus Club & Event Management System - application queries (MySQL)");
        L("   CSAI 202 - Introduction to Database Systems - Fall 2026");
        L();
        L($"   All {Queries.All.Count} SQL statements used by the web application, generated from");
        L("   app/Data/Queries.cs (dotnet run -- export-queries). Do not edit by hand.");
        L("   Each \"?\" is a parameter bound by the application (prepared statement),");
        L("   so user input is never concatenated into SQL.");
        L("   Business rules enforced by triggers are in 01_create_database.sql.");
        L("   ===================================================================== */");
        L("USE CampusClubDB;");
        var n = 0;
        foreach (var g in groups)
        {
            L(); L("-- =====================================================================");
            L($"-- {g.Key.ToUpperInvariant()} ({g.Count()} statements)");
            L("-- =====================================================================");
            foreach (var q in g)
            {
                n++;
                var sql = string.Join('\n', q.Sql.Replace("\r\n", "\n").Split('\n').Select(l => Regex.Replace(l, "^ {10}", "       "))).Trim();
                L(); L($"-- Q{n:000}  {q.Title}  [{q.Name}]"); L($"{sql};");
            }
        }
        var root = EnvFile.RepositoryRoot() ?? throw new DirectoryNotFoundException("database/mysql folder not found");
        var file = Path.Combine(root, "database", "mysql", "03_application_queries.sql");
        File.WriteAllText(file, o.ToString(), new UTF8Encoding(false));
        Console.WriteLine($"Wrote {n} statements to {Path.GetRelativePath(Directory.GetCurrentDirectory(), file)}");
    }
}
