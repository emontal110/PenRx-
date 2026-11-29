@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul
set "PYTHONIOENCODING=utf-8"
title PenRX+ - Local Direct Build (APK + Windows EXE)
color 0A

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

if exist "D:\flutter\bin\flutter.bat" (
    set "PATH=D:\flutter\bin;%PATH%"
)
where flutter >nul 2>&1
if !errorlevel! neq 0 (
    echo [ERROR] Flutter SDK is not in PATH.
    pause
    exit /b 1
)

if "%ANDROID_HOME%"=="" (
    if exist "%LOCALAPPDATA%\Android\Sdk" set "ANDROID_HOME=%LOCALAPPDATA%\Android\Sdk"
)

echo ===============================================================================
echo   PenRX+ ^| Direct Local Build (Android APK + Windows EXE Setup) - No Prompts
echo ===============================================================================
echo.
echo [*] Stopping running instances and Gradle daemon...
taskkill /F /IM "penrx_plus.exe" /T >nul 2>&1
taskkill /F /IM "PenRX+.exe" /T >nul 2>&1
taskkill /F /IM "PenRX+-Setup.exe" /T >nul 2>&1
if exist "android\gradlew.bat" call android\gradlew.bat --stop >nul 2>&1

for /f "usebackq delims=" %%v in (`node -e "console.log(JSON.parse(require('fs').readFileSync('version.json','utf8')).version)"`) do set "APP_VER=%%v"
if "%APP_VER%"=="" set "APP_VER=2.1.15"
echo [i] Building Version: v%APP_VER%
echo.

echo [1/4] Fetching Flutter dependencies...
call flutter pub get
if !errorlevel! neq 0 exit /b !errorlevel!

echo.
echo [2/4] Building Android Release APK...
call flutter build apk --release
if !errorlevel! neq 0 (
    echo [ERROR] Android APK build failed.
    pause
    exit /b 1
)

if not exist "releases" mkdir "releases"
if not exist "public\downloads" mkdir "public\downloads"
del /Q "releases\PenRX-Plus-v*.apk" >nul 2>&1
copy /Y "build\app\outputs\flutter-apk\app-release.apk" "releases\PenRX+.apk" >nul
copy /Y "build\app\outputs\flutter-apk\app-release.apk" "releases\PenRX-Plus-v%APP_VER%.apk" >nul
copy /Y "build\app\outputs\flutter-apk\app-release.apk" "public\downloads\PenRX+.apk" >nul
echo [OK] Android APK saved to releases\PenRX+.apk ^& releases\PenRX-Plus-v%APP_VER%.apk

echo.
echo [3/4] Building Windows Release EXE...
call flutter config --enable-windows-desktop >nul 2>&1
call flutter build windows --release
if !errorlevel! neq 0 (
    echo [ERROR] Windows EXE build failed.
    pause
    exit /b 1
)

set "WIN_REL=build\windows\x64\runner\Release"
for %%d in (vcruntime140.dll vcruntime140_1.dll msvcp140.dll concrt140.dll) do (
    if exist "C:\Windows\System32\%%d" copy /Y "C:\Windows\System32\%%d" "%WIN_REL%\" >nul
)

if exist "releases\PenRX-Windows-Portable" rmdir /S /Q "releases\PenRX-Windows-Portable"
xcopy /E /I /Y "%WIN_REL%" "releases\PenRX-Windows-Portable" >nul
echo [OK] Portable EXE saved to releases\PenRX-Windows-Portable\penrx_plus.exe

echo.
echo [4/4] Compiling Windows Setup Installer (Inno Setup)...
set "ISCC_EXE="
if exist "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" set "ISCC_EXE=C:\Program Files (x86)\Inno Setup 6\ISCC.exe"
if exist "C:\Program Files\Inno Setup 6\ISCC.exe" set "ISCC_EXE=C:\Program Files\Inno Setup 6\ISCC.exe"
if exist "%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe" set "ISCC_EXE=%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe"

if not "%ISCC_EXE%"=="" (
    del /Q "dist-windows\PenRX-Plus-Setup-v*.exe" >nul 2>&1
    del /Q "releases\PenRX-Plus-Setup-v*.exe" >nul 2>&1
    "%ISCC_EXE%" "installer\penrx_windows_setup.iss"
    if exist "dist-windows\PenRX-Plus-Setup-v%APP_VER%.exe" (
        copy /Y "dist-windows\PenRX-Plus-Setup-v%APP_VER%.exe" "releases\PenRX-Plus-Setup-v%APP_VER%.exe" >nul
        copy /Y "dist-windows\PenRX-Plus-Setup-v%APP_VER%.exe" "releases\PenRX+-Setup.exe" >nul
        echo [OK] Windows Setup saved to releases\PenRX+-Setup.exe
    )
) else (
    echo [!] Inno Setup 6 not found — skipped Setup.exe compilation.
)

echo.
echo ===============================================================================
echo   [DONE] Built APK and Windows EXE v%APP_VER% successfully!
echo ===============================================================================
start "" explorer "%CD%\releases"
ping 127.0.0.1 -n 3 >nul
endlocal
exit /b 0
