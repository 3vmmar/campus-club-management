<#
  Campus Club & Event Management System - one-step database setup (MySQL 8.0+)

  Creates CampusClubDB with tables, triggers, views and sample data, creates the
  least-privilege account the web app uses (campusclub_app: SELECT/INSERT/UPDATE/
  DELETE/EXECUTE on CampusClubDB only) with a random password, and writes app\.env.

  WARNING: drops and re-creates CampusClubDB if it already exists.

  Usage (PowerShell, from the project folder):
      .\database\setup_database.ps1
      .\database\setup_database.ps1 -Port 3307 -MySqlBin "C:\Program Files\MySQL\MySQL Server 8.4\bin"

  The MySQL root password is asked with a hidden prompt, written only to a
  temporary option file for the mysql client, and that file is always deleted.
#>
param(
    [string]$MySqlBin = "C:\Program Files\MySQL\MySQL Server 9.1\bin",
    [string]$HostName = "127.0.0.1",
    [int]$Port = 3306,
    [string]$AdminUser = "root",
    [System.Security.SecureString]$Password,
    [string]$EnvFile = (Join-Path $PSScriptRoot "..\app\.env"),
    [int]$AppPort = 3000
)
$ErrorActionPreference = "Stop"
$mysql = Join-Path $MySqlBin "mysql.exe"
if (-not (Test-Path $mysql)) { throw "mysql.exe not found in $MySqlBin. Pass -MySqlBin <folder of mysql.exe>." }
$scripts = Join-Path $PSScriptRoot "mysql"

if (-not $Password) { $Password = Read-Host "MySQL password for '$AdminUser'@$HostName`:$Port" -AsSecureString }
$plain = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($Password))
$cnf = Join-Path ([IO.Path]::GetTempPath()) ("campusclub_" + [guid]::NewGuid().ToString("N") + ".cnf")

function Invoke-MySql([string]$File, [string]$Sql) {
    $opts = @("--defaults-extra-file=$cnf", "--default-character-set=utf8mb4")
    # mysql reads the file itself (source), so the UTF-8 data is not re-encoded by PowerShell
    if ($File) { & $mysql @opts "--execute=source $(([IO.Path]::GetFullPath($File)) -replace '\\', '/')" }
    else { $Sql | & $mysql @opts -t }
    if ($LASTEXITCODE -ne 0) { throw "mysql failed (exit code $LASTEXITCODE)." }
}

try {
    $lines = @("[client]", "user=$AdminUser", "host=$HostName", "port=$Port")
    if ($plain) { $lines += "password=`"$($plain.Replace('\', '\\').Replace('"', '\"'))`"" }
    Set-Content -Path $cnf -Value $lines -Encoding ascii
    Remove-Variable plain

    Write-Host "1/4 Creating CampusClubDB (tables, indexes, triggers, views, first admin)..."
    Invoke-MySql -File (Join-Path $scripts "01_create_database.sql")
    Write-Host "2/4 Loading sample data..."
    Invoke-MySql -File (Join-Path $scripts "02_sample_data.sql")

    Write-Host "3/4 Creating the application account campusclub_app..."
    $bytes = New-Object byte[] 18
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    $appPw = ([Convert]::ToBase64String($bytes)) -replace '[+/=]', 'x'
    $sql = ""
    foreach ($h in @("localhost", "127.0.0.1")) {
        $sql += "CREATE USER IF NOT EXISTS 'campusclub_app'@'$h' IDENTIFIED BY '$appPw';`n"
        $sql += "ALTER USER 'campusclub_app'@'$h' IDENTIFIED BY '$appPw';`n"
        $sql += "GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE ON CampusClubDB.* TO 'campusclub_app'@'$h';`n"
    }
    $sql | & $mysql "--defaults-extra-file=$cnf"
    if ($LASTEXITCODE -ne 0) { throw "Creating campusclub_app failed." }

    $secretBytes = New-Object byte[] 24
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($secretBytes)
    $secret = -join ($secretBytes | ForEach-Object { $_.ToString("x2") })
    $envText = "DB_HOST=$HostName`nDB_PORT=$Port`nDB_USER=campusclub_app`nDB_PASSWORD=$appPw`nDB_NAME=CampusClubDB`nPORT=$AppPort`nSESSION_SECRET=$secret`n"
    [IO.File]::WriteAllText([IO.Path]::GetFullPath($EnvFile), $envText)
    Remove-Variable appPw, sql, envText
    Write-Host "    Wrote $([IO.Path]::GetFullPath($EnvFile)) (the password is not shown)."

    Write-Host "4/4 Checking row counts..."
    Invoke-MySql -Sql @"
SELECT 'Users' AS TableName, COUNT(*) AS RowsLoaded FROM CampusClubDB.Users UNION ALL
SELECT 'Club', COUNT(*) FROM CampusClubDB.Club UNION ALL
SELECT 'Membership', COUNT(*) FROM CampusClubDB.Membership UNION ALL
SELECT 'Event', COUNT(*) FROM CampusClubDB.Event UNION ALL
SELECT 'Registration', COUNT(*) FROM CampusClubDB.Registration UNION ALL
SELECT 'Feedback', COUNT(*) FROM CampusClubDB.Feedback UNION ALL
SELECT 'ExpenseRequest', COUNT(*) FROM CampusClubDB.ExpenseRequest;
"@
    Write-Host "Done. Start the app with:  cd app; npm install; npm start"
}
finally {
    if (Test-Path $cnf) { Remove-Item $cnf -Force }
}
