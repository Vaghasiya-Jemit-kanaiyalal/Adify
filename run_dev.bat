@echo off
title GO Poster - Dev Server (127.0.0.1:8085)
cd /d "%~dp0"

set "FLUTTER_BIN=C:\src\flutter\bin\flutter.bat"
if not exist "%FLUTTER_BIN%" (
    where flutter >nul 2>nul
    if errorlevel 1 (
        echo [ERROR] Flutter was not found at C:\src\flutter\bin\flutter.bat or in PATH.
        pause
        exit /b 1
    )
    set "FLUTTER_BIN=flutter"
)

echo.
echo ======================================================
echo   GO Poster - Local Chrome Dev Server (Hot Reload)
echo   URL:  http://127.0.0.1:8085
echo   Keys: [r] Hot Reload   [R] Hot Restart   [q] Quit
echo ======================================================
echo.

netstat -ano | findstr ":8085 " | findstr "LISTENING" >nul 2>nul
if not errorlevel 1 (
    echo [INFO] Port 8085 is already in use. Trying port 8086 instead...
    set "PORT=8086"
) else (
    set "PORT=8085"
)

call "%FLUTTER_BIN%" run -d chrome --web-hostname=127.0.0.1 --web-port=%PORT%
if errorlevel 1 (
    echo.
    echo [ERROR] Dev server exited with an error.
    pause
)
