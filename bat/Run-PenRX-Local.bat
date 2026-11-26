@echo off
chcp 65001 >nul
title PenRX+ - Local Runner (Windows EXE and Android APK)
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

REM Ensure Flutter SDK and Android platform-tools in PATH
if exist "D:\flutter\bin\flutter.bat" (
    set "PATH=D:\flutter\bin;%PATH%"
)
if exist "%LOCALAPPDATA%\Android\Sdk\platform-tools" (
    set "PATH=%LOCALAPPDATA%\Android\Sdk\platform-tools;%PATH%"
)

:MENU
cls
echo ===============================================================================
echo        PenRX+ ^| Local Application Runner (Chrome Web, Windows EXE, Android)
echo ===============================================================================
echo.
echo [i] Project Root: %CD%
echo.
echo   [1] Preview Desktop / EXE App in Chrome (flutter run -d chrome) [Default]
echo   [2] Preview Android Mobile UI in Chrome (430x932 Mobile Window)
echo   [3] Run Local Next.js Web & Cloud APIs (http://localhost:3000)
echo   [4] Run Native Windows Desktop (.exe / flutter run -d windows)
echo   [5] Install ^& Run Android APK on Connected Device / Emulator
echo   [0] Exit
echo.
echo ===============================================================================
set "RUN_CHOICE="
set /p "RUN_CHOICE=>> Select an option [Default: 1]: "

if "%RUN_CHOICE%"=="0" exit /b 0
if "%RUN_CHOICE%"=="2" goto RUN_CHROME_MOBILE
if "%RUN_CHOICE%"=="3" goto RUN_NEXT_WEB
if "%RUN_CHOICE%"=="4" goto RUN_EXE
if "%RUN_CHOICE%"=="5" goto RUN_APK

:RUN_CHROME_DESKTOP
echo.
set "WEB_PORT=8085"
for /f %%P in ('powershell -NoProfile -Command "$l=[System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback,0);$l.Start();$p=$l.LocalEndpoint.Port;$l.Stop();$p"') do set "WEB_PORT=%%P"
echo [i] Enabling Flutter Web and compiling for http://127.0.0.1:%WEB_PORT% (Chrome will open automatically once ready)...
call flutter config --enable-web >nul 2>&1
start "" /b powershell -NoProfile -WindowStyle Hidden -Command "for($i=0;$i -lt 180;$i++){try{$r=Invoke-WebRequest -Uri 'http://127.0.0.1:%WEB_PORT%/main.dart.js' -Method Head -UseBasicParsing -TimeoutSec 2;if($r.Headers['Content-Type'] -match 'javascript'){Start-Process 'chrome.exe' 'http://127.0.0.1:%WEB_PORT%';break}}catch{};Start-Sleep -Seconds 1}"
call flutter run -d web-server --web-hostname 127.0.0.1 --web-port %WEB_PORT%
pause
exit /b 0

:RUN_CHROME_MOBILE
echo.
set "WEB_PORT=8086"
for /f %%P in ('powershell -NoProfile -Command "$l=[System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback,0);$l.Start();$p=$l.LocalEndpoint.Port;$l.Stop();$p"') do set "WEB_PORT=%%P"
echo [i] Enabling Flutter Web and compiling Android Mobile preview (430x932) for http://127.0.0.1:%WEB_PORT% (Chrome will open automatically once ready)...
call flutter config --enable-web >nul 2>&1
start "" /b powershell -NoProfile -WindowStyle Hidden -Command "for($i=0;$i -lt 180;$i++){try{$r=Invoke-WebRequest -Uri 'http://127.0.0.1:%WEB_PORT%/main.dart.js' -Method Head -UseBasicParsing -TimeoutSec 2;if($r.Headers['Content-Type'] -match 'javascript'){Start-Process 'chrome.exe' '--app=http://127.0.0.1:%WEB_PORT% --window-size=430,932';break}}catch{};Start-Sleep -Seconds 1}"
call flutter run -d web-server --web-hostname 127.0.0.1 --web-port %WEB_PORT%
pause
exit /b 0

:RUN_NEXT_WEB
echo.
if not exist "node_modules" (
    echo [i] Installing Node.js packages...
    call npm install
)
echo [i] Starting local Next.js Web & APIs server on http://localhost:3000 ...
start "" /b powershell -NoProfile -WindowStyle Hidden -Command "for($i=0;$i -lt 60;$i++){try{$c=New-Object System.Net.Sockets.TcpClient('127.0.0.1',3000);$c.Close();Start-Process 'http://localhost:3000';break}catch{Start-Sleep -Milliseconds 500}}"
call npm run dev
pause
exit /b 0

:RUN_EXE
echo.
set "EXE_PATH="
if exist "releases\PenRX-Windows-Portable\penrx_plus.exe" (
    set "EXE_PATH=%CD%\releases\PenRX-Windows-Portable\penrx_plus.exe"
) else if exist "build\windows\x64\runner\Release\penrx_plus.exe" (
    set "EXE_PATH=%CD%\build\windows\x64\runner\Release\penrx_plus.exe"
)

if not "%EXE_PATH%"=="" (
    echo [i] Launching compiled Windows executable: %EXE_PATH%
    start "" "%EXE_PATH%"
    ping 127.0.0.1 -n 3 >nul
    exit /b 0
) else (
    echo [i] Compiled .exe not found yet. Launching via Flutter Windows Desktop...
    goto RUN_FLUTTER_WIN
)

:RUN_APK
echo.
set "APK_PATH="
if exist "releases\PenRX+.apk" (
    set "APK_PATH=%CD%\releases\PenRX+.apk"
) else if exist "build\app\outputs\flutter-apk\app-release.apk" (
    set "APK_PATH=%CD%\build\app\outputs\flutter-apk\app-release.apk"
)

if not "%APK_PATH%"=="" (
    where adb >nul 2>&1
    if %errorlevel% equ 0 (
        echo [i] Installing APK onto connected Android device/emulator...
        adb install -r "%APK_PATH%"
        if %errorlevel% equ 0 (
            echo [i] Launching PenRX+ on Android device...
            adb shell monkey -p com.penrxplus.app -c android.intent.category.LAUNCHER 1 >nul 2>&1
            echo [OK] PenRX+ launched on Android!
            pause
            exit /b 0
        )
    )
)
echo [i] Switching to Flutter Android live runner...
goto RUN_FLUTTER_ANDROID

:RUN_FLUTTER_WIN
echo.
echo [i] Running Flutter Windows Desktop...
call flutter run -d windows
if %errorlevel% neq 0 (
    echo.
    echo [IMPORTANT] Flutter Windows requires Developer Mode enabled.
    echo Opening Windows Developer Settings...
    start ms-settings:developers
)
pause
exit /b 0

:RUN_FLUTTER_ANDROID
echo.
echo [i] Running Flutter on connected Android device...
call flutter run -d android
pause
exit /b 0
