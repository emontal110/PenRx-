@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul
set "PYTHONIOENCODING=utf-8"
title PenRX+ - Release Manager (Version Bump, Build APK/EXE and GitHub Push)
color 0B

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

REM Verify Node.js is available
where node >nul 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] Node.js is not installed or not in PATH.
    echo         Please install Node.js from https://nodejs.org/ and try again.
    pause
    exit /b 1
)

REM Ensure Flutter SDK in PATH
if exist "D:\flutter\bin\flutter.bat" (
    set "PATH=D:\flutter\bin;%PATH%"
)
where flutter >nul 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] Flutter SDK is not installed or not in PATH.
    pause
    exit /b 1
)

REM Verify Git is available
where git >nul 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] Git is not installed or not in PATH.
    pause
    exit /b 1
)

REM Auto-detect ANDROID_HOME
if "%ANDROID_HOME%"=="" (
    if exist "%LOCALAPPDATA%\Android\Sdk" set "ANDROID_HOME=%LOCALAPPDATA%\Android\Sdk"
)

REM Auto-detect JAVA_HOME
if "%JAVA_HOME%"=="" (
    if exist "C:\Program Files\Android\Android Studio\jbr" (
        set "JAVA_HOME=C:\Program Files\Android\Android Studio\jbr"
    ) else if exist "%LOCALAPPDATA%\Programs\Android Studio\jbr" (
        set "JAVA_HOME=%LOCALAPPDATA%\Programs\Android Studio\jbr"
    ) else if exist "C:\Program Files\Eclipse Adoptium\jdk-21" (
        set "JAVA_HOME=C:\Program Files\Eclipse Adoptium\jdk-21"
    ) else if exist "C:\Program Files\Eclipse Adoptium\jdk-17" (
        set "JAVA_HOME=C:\Program Files\Eclipse Adoptium\jdk-17"
    ) else if exist "C:\Program Files\Java\jdk-21" (
        set "JAVA_HOME=C:\Program Files\Java\jdk-21"
    ) else if exist "C:\Program Files\Java\jdk-17" (
        set "JAVA_HOME=C:\Program Files\Java\jdk-17"
    )
)
if not "%JAVA_HOME%"=="" (
    set "PATH=%JAVA_HOME%\bin;%PATH%"
)

cls
echo ===============================================================================
echo   PenRX+ ^| 1-Click Automated Release (Version Bump, Build, Tag ^& GitHub Push)
echo ===============================================================================
echo.
echo [i] Project Root: %CD%

set "TARGET_VER=%~1"
if "%TARGET_VER%"=="" set "TARGET_VER=patch"

set "NOTES=%~2"
if "%NOTES%"=="" set "NOTES=PenRX+ Official Automated Release"

echo [i] Release Mode: %TARGET_VER%
echo [i] Notes:        %NOTES%
echo.
echo [*] Closing any running PenRX+ or Gradle daemon instances...
taskkill /F /IM "penrx_plus.exe" /T >nul 2>&1
taskkill /F /IM "PenRX+.exe" /T >nul 2>&1
taskkill /F /IM "PenRX+-Setup.exe" /T >nul 2>&1
if exist "android\gradlew.bat" call android\gradlew.bat --stop >nul 2>&1

echo [*] Starting fast release pipeline (Version Bump, Analyze, Push ^& GitHub Actions Cloud Build)...
echo.
node scripts/release-builder.js %TARGET_VER% "%NOTES%"

if !errorlevel! neq 0 (
    echo.
    echo ===============================================================================
    echo [ERROR] Release pipeline stopped with error code: !errorlevel!
    echo ===============================================================================
    pause
    exit /b !errorlevel!
)

if exist "releases" (
    start "" explorer "%CD%\releases"
)

echo.
echo [OK] Release pipeline finished successfully!
ping 127.0.0.1 -n 4 >nul
endlocal
exit /b 0
