// Database access layer: runs the named queries from Queries.cs with bound
// parameters, wraps multi-step operations in transactions and turns database
// errors into messages an end user can read.
using System.Data.Common;
using System.Globalization;
using MySqlConnector;

namespace CampusClub.Data;

/// <summary>Result of an INSERT, UPDATE or DELETE.</summary>
public sealed record DbResult(long AffectedRows, long InsertId);

/// <summary>A business rule that the application checks itself (same handling as a trigger's SIGNAL).</summary>
public sealed class BusinessRuleException(string message) : Exception(message);

/// <summary>Runs named queries on one connection, optionally inside a transaction.</summary>
public class QueryRunner(MySqlConnection conn, MySqlTransaction? tx = null)
{
    private MySqlCommand Command(string name, object?[] args)
    {
        var cmd = new MySqlCommand(Queries.Get(name).Sql, conn, tx);
        foreach (var a in args) cmd.Parameters.Add(new MySqlParameter { Value = a ?? DBNull.Value });
        return cmd;
    }

    /// <summary>Runs a SELECT and returns its rows.</summary>
    public async Task<List<Row>> Q(string name, params object?[] args)
    {
        await using var cmd = Command(name, args);
        await using var reader = await cmd.ExecuteReaderAsync();
        var rows = new List<Row>();
        while (await reader.ReadAsync())
        {
            var row = new Row();
            for (var i = 0; i < reader.FieldCount; i++)
                row.Set(reader.GetName(i), reader.IsDBNull(i) ? null : Normalize(reader.GetValue(i), reader.GetDataTypeName(i)));
            rows.Add(row);
        }
        return rows;
    }

    /// <summary>Runs a SELECT and returns the first row, or null.</summary>
    public async Task<Row?> One(string name, params object?[] args) => (await Q(name, args)).FirstOrDefault();

    /// <summary>Runs an INSERT, UPDATE or DELETE.</summary>
    public async Task<DbResult> Exec(string name, params object?[] args)
    {
        await using var cmd = Command(name, args);
        var affected = await cmd.ExecuteNonQueryAsync();
        return new DbResult(affected, cmd.LastInsertedId);
    }

    // Dates come back as text ('YYYY-MM-DD HH:MM:SS' or 'YYYY-MM-DD'), whole
    // numbers as long and other numbers as decimal, so pages format them alike.
    private static object Normalize(object v, string type) => v switch
    {
        DateTime d => type.Equals("DATE", StringComparison.OrdinalIgnoreCase)
            ? d.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)
            : d.ToString("yyyy-MM-dd HH:mm:ss", CultureInfo.InvariantCulture),
        DateOnly d => d.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
        TimeSpan t => t.ToString(@"hh\:mm\:ss", CultureInfo.InvariantCulture),
        bool b => b ? 1L : 0L,
        sbyte or byte or short or ushort or int or uint or long => Convert.ToInt64(v, CultureInfo.InvariantCulture),
        ulong u => u <= long.MaxValue ? (long)u : (decimal)u,
        float or double => Convert.ToDecimal(v, CultureInfo.InvariantCulture),
        byte[] bytes => System.Text.Encoding.UTF8.GetString(bytes),
        _ => v,
    };
}

public sealed class Db(string connectionString)
{
    private async Task<MySqlConnection> Open()
    {
        var conn = new MySqlConnection(connectionString);
        await conn.OpenAsync();
        return conn;
    }

    public async Task<List<Row>> Q(string name, params object?[] args)
    {
        await using var conn = await Open();
        return await new QueryRunner(conn).Q(name, args);
    }

    public async Task<Row?> One(string name, params object?[] args) => (await Q(name, args)).FirstOrDefault();

    public async Task<DbResult> Exec(string name, params object?[] args)
    {
        await using var conn = await Open();
        return await new QueryRunner(conn).Exec(name, args);
    }

    /// <summary>Runs <paramref name="fn"/> inside a transaction; rolls back on any error.</summary>
    public async Task Tx(Func<QueryRunner, Task> fn)
    {
        await using var conn = await Open();
        await using var tx = await conn.BeginTransactionAsync();
        try
        {
            await fn(new QueryRunner(conn, tx));
            await tx.CommitAsync();
        }
        catch
        {
            await tx.RollbackAsync();
            throw;
        }
    }

    /// <summary>Builds the connection string from the DB_* environment variables.</summary>
    public static string ConnectionStringFromEnvironment()
    {
        string Env(string key, string fallback) => Environment.GetEnvironmentVariable(key) is { Length: > 0 } v ? v : fallback;
        var host = Env("DB_HOST", "127.0.0.1");
        var b = new MySqlConnectionStringBuilder
        {
            Server = host,
            Port = uint.Parse(Env("DB_PORT", "3306"), CultureInfo.InvariantCulture),
            UserID = Env("DB_USER", "campusclub_app"),
            Password = Env("DB_PASSWORD", ""),
            Database = Env("DB_NAME", "CampusClubDB"),
            CharacterSet = "utf8mb4",
            TreatTinyAsBoolean = false,
            MaximumPoolSize = 10,
        };
        // TLS to the database. MySQL 8+ accounts use caching_sha2_password, whose
        // first login after a server restart must travel over an encrypted
        // connection. MySQL generates a self-signed certificate at install time:
        // for a server on this machine we encrypt without verifying it (no network
        // path to intercept); for a remote server set DB_SSL_CA to its CA file.
        var ca = Environment.GetEnvironmentVariable("DB_SSL_CA");
        var isLocal = host is "127.0.0.1" or "localhost" or "::1";
        if (!string.IsNullOrEmpty(ca)) { b.SslMode = MySqlSslMode.VerifyCA; b.SslCa = ca; }
        else b.SslMode = isLocal ? MySqlSslMode.Required : MySqlSslMode.VerifyFull;
        return b.ConnectionString;
    }

    /// <summary>Turns a database error into a message an end user can read, or null if it is unexpected.</summary>
    public static string? FriendlyError(Exception err)
    {
        if (err is BusinessRuleException br) return br.Message;
        if (err is not MySqlException ex) return null;
        var m = ex.Message ?? "";
        switch (ex.Number)
        {
            case 1644: return m; // SIGNAL from a business-rule trigger
            case 1062:
                if (m.Contains("UQ_Users_Username")) return "That username is already taken.";
                if (m.Contains("UQ_Users_Email")) return "That e-mail address is already registered.";
                if (m.Contains("UQ_Student_StudentNumber")) return "That student number is already registered.";
                if (m.Contains("UQ_FacultyAdvisor_StaffNumber")) return "That staff number is already registered.";
                if (m.Contains("UQ_Club_Name")) return "A club with this name already exists.";
                if (m.Contains("UQ_Venue_Name")) return "A venue with this name already exists.";
                if (m.Contains("UX_Membership_OnePresident")) return "This club already has an active President. Change the current President's role first.";
                if (m.Contains("PK_Budget") || m.Contains("Budget.PRIMARY")) return "This club already has a budget for that fiscal year. Adjust it instead.";
                return "This record already exists.";
            case 3819:
                var name = System.Text.RegularExpressions.Regex.Match(m, "'([^']+)'");
                return $"A value is not allowed ({(name.Success ? name.Groups[1].Value : "check constraint")}).";
            case 1452: return "A referenced record does not exist.";
            case 1451: return "This record is still in use and cannot be removed.";
            default: return null;
        }
    }
}
