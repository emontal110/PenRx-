@echo off
chcp 65001 >nul
title PenRX+ - Admin Cloud Portal
color 05

if exist "%~dp0pubspec.yaml" (
    set "PROJECT_ROOT=%~dp0"
) else if exist "%~dp0..\pubspec.yaml" (
    set "PROJECT_ROOT=%~dp0..\"
) else if exist "%CD%\pubspec.yaml" (
    set "PROJECT_ROOT=%CD%\"
) else (
    set "PROJECT_ROOT=C:\Users\Ayman\Desktop\PenRX+\"
)

cd /d "%PROJECT_ROOT%"

echo ===============================================================================
echo            PenRX+ ^| Admin Cloud Portal Launcher
echo ===============================================================================
echo.
echo [i] Project Root: %CD%
echo.
echo   [1] Open Live Cloud Portal (https://pen-rx.vercel.app/portal)
echo   [2] Start Local Server ^& Open Local Portal (http://localhost:3000/portal)
echo   [3] Open Standalone Offline Portal (public\portal.html)
echo.
set "PORTAL_CHOICE="
set /p "PORTAL_CHOICE=>> Select an option [Default: 1]: "

if "%PORTAL_CHOICE%"=="2" (
    if not exist "node_modules" (
        echo [i] Installing Node.js packages...
        call npm install
    )
    echo [i] Starting local Next.js server and opening http://localhost:3000/portal ...
    start "" cmd /c "ping 127.0.0.1 -n 4 >nul & start http://localhost:3000/portal"
    call npm run dev
    pause
    exit /b 0
) else if "%PORTAL_CHOICE%"=="3" (
    if exist "%CD%\public\portal.html" (
        echo [i] Opening Standalone Offline Portal: %CD%\public\portal.html ...
        start "" "%CD%\public\portal.html"
    ) else (
        echo [!] Standalone file not found, opening Live Cloud Portal instead...
        start "" "https://pen-rx.vercel.app/portal"
    )
) else (
    echo [i] Opening Live Cloud Portal: https://pen-rx.vercel.app/portal ...
    start "" "https://pen-rx.vercel.app/portal"
)

echo.
echo [OK] Portal launched successfully.
ping 127.0.0.1 -n 3 >nul
exit /b 0
