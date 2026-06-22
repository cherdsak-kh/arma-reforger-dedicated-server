@echo off
title Arma Reforger Server Manager - Elite Gaming Society
setlocal enabledelayedexpansion
color 0A

:: ============================================================
::  ARMA REFORGER - SELF-CONTAINED SERVER MANAGER
::  Every path is relative to this script. Nothing is written
::  outside this project folder.
:: ============================================================

:: ---- Paths (all derived from this .bat location) ----
set "ROOT=%~dp0"
set "STEAMCMD_DIR=%ROOT%steamcmd"
set "STEAMCMD_EXE=%STEAMCMD_DIR%\steamcmd.exe"
set "SERVER_DIR=%ROOT%arma_reforger"
set "SERVER_EXE=%SERVER_DIR%\ArmaReforgerServer.exe"
set "CONFIG=%ROOT%config_saved.json"
set "PROFILE_DIR=%ROOT%saves"
set "ADDONS_DIR=%ROOT%saves\addons"
set "LOGS_DIR=%ROOT%saves\logs"
set "BACKUP_DIR=%ROOT%saves\backups"
:: Engine auto-creates saves\logs, saves\profile, saves\addons and saves\.save under PROFILE_DIR.
set "APPID=1874900"

:: ---- Tunables ----
set "MAXFPS=60"
set "LOGSTATS=30000"
set "LOGLEVEL=normal"
set "RESTART_DELAY=10"
set "MAX_RETRIES=5"
set "RETRY_DELAY=5"

:MENU
cls
echo ============================================================
echo            ARMA REFORGER  -  SERVER MANAGER
echo            Elite Gaming Society  ^|  AppID %APPID%
echo ============================================================
echo.
echo   [ INSTALL / UPDATE ]
echo     1.  Install / Update Server (SteamCMD)
echo     9.  Bootstrap / Update SteamCMD only
echo.
echo   [ RUN ]
echo     2.  Start Server
echo     3.  Start Server  (Auto-Restart Watchdog)
echo.
echo   [ MAINTENANCE ]
echo     4.  Backup Saves   -^> saves\backups
echo     5.  Archive Logs   -^> saves\backups
echo     6.  Edit Config    (Notepad)
echo     7.  Validate Config (JSON syntax check)
echo     8.  View Latest Log
echo.
echo     0.  Exit
echo.
echo ------------------------------------------------------------
call :STATUS
echo ------------------------------------------------------------
set /p "choice=  Select an option: "

if "%choice%"=="1" goto INSTALL
if "%choice%"=="2" goto START
if "%choice%"=="3" goto WATCHDOG
if "%choice%"=="4" goto BACKUP
if "%choice%"=="5" goto ARCHIVELOGS
if "%choice%"=="6" goto EDIT
if "%choice%"=="7" goto VALIDATE
if "%choice%"=="8" goto VIEWLOG
if "%choice%"=="9" goto STEAMCMD_ONLY
if "%choice%"=="0" goto END
goto MENU

:STATUS
if exist "%STEAMCMD_EXE%" (set "S1=OK ") else (set "S1=MISSING")
if exist "%SERVER_EXE%"   (set "S2=OK ") else (set "S2=MISSING")
if exist "%CONFIG%"       (set "S3=OK ") else (set "S3=MISSING")
echo   SteamCMD: !S1!    Server: !S2!    Config: !S3!
exit /b

:: ============================================================
:INSTALL
cls
echo === Install / Update Arma Reforger Dedicated Server ===
if not exist "%STEAMCMD_EXE%" call :BOOTSTRAP
if not exist "%STEAMCMD_EXE%" (
    echo [ERROR] SteamCMD bootstrap failed. Check your internet connection.
    pause & goto MENU
)
echo.
echo Installing server into: "%SERVER_DIR%"
echo This download is several GB and may take a while...
set "ATTEMPT=0"
:INSTALL_TRY
set /a ATTEMPT+=1
echo.
echo --- SteamCMD attempt !ATTEMPT! of %MAX_RETRIES% ---
"%STEAMCMD_EXE%" +force_install_dir "%SERVER_DIR%" +login anonymous +app_update %APPID% validate +quit
set "RC=!errorlevel!"
if "!RC!"=="0" goto INSTALL_OK
if !ATTEMPT! GEQ %MAX_RETRIES% goto INSTALL_FAIL
echo [WARN] SteamCMD exited with code !RC! (transient depot error 0x602 is common).
echo        Download resumes from where it stopped. Retrying in %RETRY_DELAY%s...
timeout /t %RETRY_DELAY% /nobreak >nul
goto INSTALL_TRY

:INSTALL_OK
echo.
if exist "%SERVER_EXE%" (echo [DONE] Server installed/updated successfully.) else (echo [WARN] SteamCMD reported success but ArmaReforgerServer.exe was not found - check output above.)
pause
goto MENU

:INSTALL_FAIL
echo.
echo [ERROR] Install failed after %MAX_RETRIES% attempts. Last SteamCMD exit code: !RC!
echo         State 0x602 is usually temporary - just run option 1 again.
pause
goto MENU

:STEAMCMD_ONLY
cls
echo === Bootstrap / Update SteamCMD ===
call :BOOTSTRAP
"%STEAMCMD_EXE%" +quit
echo [DONE]
pause
goto MENU

:: ============================================================
:START
cls
if not exist "%SERVER_EXE%" (echo [ERROR] Server not installed. Run option 1 first. & pause & goto MENU)
call :ENSURE_DIRS
echo === Starting Arma Reforger Server ===
echo Config : "%CONFIG%"
echo Profile: "%PROFILE_DIR%"
echo Addons : "%ADDONS_DIR%"
echo.
pushd "%SERVER_DIR%"
"%SERVER_EXE%" -config "%CONFIG%" -profile "%PROFILE_DIR%" -maxFPS %MAXFPS% -logStats %LOGSTATS% -logLevel %LOGLEVEL%
popd
echo.
echo Server process ended.
pause
goto MENU

:WATCHDOG
cls
if not exist "%SERVER_EXE%" (echo [ERROR] Server not installed. Run option 1 first. & pause & goto MENU)
call :ENSURE_DIRS
echo === Auto-Restart Watchdog (Ctrl+C to stop) ===
:WLOOP
echo.
echo [%date% %time%] Launching server...
pushd "%SERVER_DIR%"
"%SERVER_EXE%" -config "%CONFIG%" -profile "%PROFILE_DIR%" -maxFPS %MAXFPS% -logStats %LOGSTATS% -logLevel %LOGLEVEL%
popd
echo [%date% %time%] Server exited. Restarting in %RESTART_DELAY%s...
timeout /t %RESTART_DELAY% /nobreak >nul
goto WLOOP

:: ============================================================
:BACKUP
cls
echo === Backup Saves ===
if not exist "%BACKUP_DIR%" mkdir "%BACKUP_DIR%"
for /f %%i in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "TS=%%i"
powershell -NoProfile -Command "try { $exclude=@('addons','logs','backups'); $items=Get-ChildItem -LiteralPath '%PROFILE_DIR%' -Force -ErrorAction SilentlyContinue | Where-Object { $exclude -notcontains $_.Name }; if (-not $items) { Write-Host 'Nothing to back up yet (no save data).' -ForegroundColor Yellow } else { Compress-Archive -Path $items.FullName -DestinationPath '%BACKUP_DIR%\save_!TS!.zip' -Force; Write-Host 'Backup created: save_!TS!.zip (excludes addons/logs/backups)' -ForegroundColor Green } } catch { Write-Host $_.Exception.Message -ForegroundColor Red }"
pause
goto MENU

:ARCHIVELOGS
cls
echo === Archive Logs ===
if not exist "%BACKUP_DIR%" mkdir "%BACKUP_DIR%"
for /f %%i in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "TS=%%i"
powershell -NoProfile -Command "try { if (-not (Test-Path '%LOGS_DIR%')) { Write-Host 'No logs directory yet.' -ForegroundColor Yellow } else { Compress-Archive -Path '%LOGS_DIR%\*' -DestinationPath '%BACKUP_DIR%\logs_!TS!.zip' -Force; Write-Host 'Logs archived to backups: logs_!TS!.zip' -ForegroundColor Green } } catch { Write-Host $_.Exception.Message -ForegroundColor Red }"
pause
goto MENU

:EDIT
start "" notepad "%CONFIG%"
goto MENU

:VALIDATE
cls
echo === Validate Config JSON ===
powershell -NoProfile -Command "try { Get-Content -Raw '%CONFIG%' | ConvertFrom-Json | Out-Null; Write-Host 'CONFIG JSON IS VALID' -ForegroundColor Green } catch { Write-Host 'CONFIG JSON IS INVALID:' -ForegroundColor Red; Write-Host $_.Exception.Message -ForegroundColor Red }"
pause
goto MENU

:VIEWLOG
cls
echo === Opening latest console.log ===
powershell -NoProfile -Command "$f = Get-ChildItem -Path '%PROFILE_DIR%\logs' -Recurse -Filter console.log -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1; if ($f) { Write-Host ('Opening: ' + $f.FullName); Start-Process notepad $f.FullName } else { Write-Host 'No console.log found yet. Start the server first.' -ForegroundColor Yellow }"
pause
goto MENU

:: ============================================================
:BOOTSTRAP
echo Downloading SteamCMD into "%STEAMCMD_DIR%" ...
if not exist "%STEAMCMD_DIR%" mkdir "%STEAMCMD_DIR%"
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { Invoke-WebRequest -Uri 'https://steamcdn-a.akamaihd.net/client/installer/steamcmd.zip' -OutFile '%STEAMCMD_DIR%\steamcmd.zip'; Expand-Archive -LiteralPath '%STEAMCMD_DIR%\steamcmd.zip' -DestinationPath '%STEAMCMD_DIR%' -Force; Remove-Item '%STEAMCMD_DIR%\steamcmd.zip' -Force; Write-Host 'SteamCMD ready.' -ForegroundColor Green } catch { Write-Host $_.Exception.Message -ForegroundColor Red }"
exit /b

:ENSURE_DIRS
if not exist "%PROFILE_DIR%" mkdir "%PROFILE_DIR%"
if not exist "%ADDONS_DIR%"  mkdir "%ADDONS_DIR%"
if not exist "%LOGS_DIR%"    mkdir "%LOGS_DIR%"
if not exist "%BACKUP_DIR%"  mkdir "%BACKUP_DIR%"
exit /b

:END
endlocal
exit /b 0
