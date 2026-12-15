// Reads settings from app/.env (written by database/setup_database.ps1).
// Variables already set in the environment take precedence.
namespace CampusClub.Infrastructure;

public static class EnvFile
{
    public static void Load()
    {
        var file = Candidates().FirstOrDefault(File.Exists);
        if (file == null) return;
        foreach (var raw in File.ReadAllLines(file))
        {
            var line = raw.Trim();
            if (line.Length == 0 || line.StartsWith('#')) continue;
            var eq = line.IndexOf('=');
            if (eq <= 0) continue;
            var key = line[..eq].Trim();
            var value = line[(eq + 1)..].Trim();
            if (value.Length >= 2 && (value[0] == '"' || value[0] == '\'') && value[^1] == value[0]) value = value[1..^1];
            if (Environment.GetEnvironmentVariable(key) == null) Environment.SetEnvironmentVariable(key, value);
        }
    }

    // the current folder, then the project folder above bin/<configuration>/<framework>/
    private static IEnumerable<string> Candidates()
    {
        yield return Path.Combine(Directory.GetCurrentDirectory(), ".env");
        var dir = new DirectoryInfo(AppContext.BaseDirectory);
        for (var i = 0; i < 5 && dir != null; i++, dir = dir.Parent)
            if (File.Exists(Path.Combine(dir.FullName, "CampusClub.csproj"))) yield return Path.Combine(dir.FullName, ".env");
    }

    /// <summary>The repository folder (the one that contains database/mysql), or null.</summary>
    public static string? RepositoryRoot()
    {
        foreach (var start in new[] { Directory.GetCurrentDirectory(), AppContext.BaseDirectory })
            for (var dir = new DirectoryInfo(start); dir != null; dir = dir.Parent)
                if (Directory.Exists(Path.Combine(dir.FullName, "database", "mysql"))) return dir.FullName;
        return null;
    }
}
