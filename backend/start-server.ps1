# Starts Django using backend\.env, falling back to interactive prompts for missing secrets.
Set-Location $PSScriptRoot

if (Get-NetTCPConnection -LocalPort 8000 -State Listen -ErrorAction SilentlyContinue) {
    Write-Host 'A server is already running on port 8000. Press Ctrl+C in its window, then run this again.' -ForegroundColor Red
    exit 1
}

function Read-Secret($prompt) {
    [Net.NetworkCredential]::new('', (Read-Host $prompt -AsSecureString)).Password
}

function Import-DotEnv($path) {
    if (-not (Test-Path $path)) { return }
    foreach ($rawLine in Get-Content $path) {
        $line = $rawLine.Trim()
        if (-not $line -or $line.StartsWith('#')) { continue }
        if ($line.StartsWith('export ')) { $line = $line.Substring(7).Trim() }
        $idx = $line.IndexOf('=')
        if ($idx -lt 1) { continue }
        $key = $line.Substring(0, $idx).Trim()
        $val = $line.Substring($idx + 1).Trim()
        if ($val.Length -ge 2 -and (($val.StartsWith('"') -and $val.EndsWith('"')) -or ($val.StartsWith("'") -and $val.EndsWith("'")))) {
            $val = $val.Substring(1, $val.Length - 2)
        }
        if ($key -and $val -and -not [Environment]::GetEnvironmentVariable($key, 'Process')) {
            [Environment]::SetEnvironmentVariable($key, $val, 'Process')
        }
    }
}

Import-DotEnv (Join-Path $PSScriptRoot '.env')

if (-not $env:DJANGO_SECRET_KEY) {
    $env:DJANGO_SECRET_KEY = [Environment]::GetEnvironmentVariable('DJANGO_SECRET_KEY', 'User')
}
if (-not $env:QENT_EMAIL_HOST_USER) {
    $env:QENT_EMAIL_HOST_USER = (Read-Host 'Gmail address').Trim()
}
if (-not $env:QENT_EMAIL_HOST_PASSWORD) {
    $env:QENT_EMAIL_HOST_PASSWORD = Read-Secret 'Gmail App Password (16 letters)'
}
$env:QENT_EMAIL_HOST_PASSWORD = $env:QENT_EMAIL_HOST_PASSWORD -replace '\s', ''

Write-Host 'Checking Gmail login...'
.venv\Scripts\python.exe -c @'
import os, smtplib, ssl, sys
try:
    with smtplib.SMTP('smtp.gmail.com', 587, timeout=10) as server:
        server.starttls(context=ssl.create_default_context())
        server.login(os.environ['QENT_EMAIL_HOST_USER'], os.environ['QENT_EMAIL_HOST_PASSWORD'])
except smtplib.SMTPAuthenticationError:
    sys.exit('Gmail rejected the login. Use an App Password, not your normal password.')
except Exception as error:
    sys.exit(f'Could not reach Gmail ({type(error).__name__}).')
print('Gmail login OK.')
'@
if ($LASTEXITCODE -ne 0) { exit 1 }

if (-not $env:QENT_DB_PASSWORD) {
    $env:QENT_DB_PASSWORD = Read-Secret 'PostgreSQL password'
}

# Lets connected phone(s) reach this server through ADB (works with multiple wireless/USB entries).
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
if (Test-Path $adb) {
    $serials = & $adb devices | Select-Object -Skip 1 | ForEach-Object {
        if ($_ -match '^(\S+)\s+device$') { $Matches[1] }
    }
    if (-not $serials) {
        Write-Host 'Phone not connected. Connect it and run: adb reverse tcp:8000 tcp:8000' -ForegroundColor Yellow
    } else {
        foreach ($serial in $serials) {
            & $adb -s $serial reverse tcp:8000 tcp:8000 | Out-Null
            if ($LASTEXITCODE -eq 0) {
                Write-Host "ADB reverse OK for $serial (tcp:8000 -> tcp:8000)" -ForegroundColor Green
            }
        }
    }
}

.venv\Scripts\python.exe manage.py runserver 127.0.0.1:8000
