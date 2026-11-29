; ============================================================================
; PenRX+ v2.1.0 — Windows 10/11 (64-bit) Standalone Installer (Inno Setup)
; Bundles Visual C++ Runtime DLLs so the app runs on ANY clinic PC with zero
; missing DLL errors and zero external tool requirements.
; ============================================================================

#define MyAppName "PenRX+"
#define MyAppVersion "2.1.17"
#define MyAppPublisher "PenRX+ Medical Systems"
#define MyAppURL "https://pen-rx.vercel.app"
#define MyAppExeName "penrx_plus.exe"

[Setup]
AppId={{8E9B7F42-3D5C-4A91-9B12-PENRXPLUS210}}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} v{#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}/download
DefaultDirName={autopf}\PenRX-Plus
DefaultGroupName={#MyAppName}
AllowNoIcons=yes
OutputDir=..\dist-windows
OutputBaseFilename=PenRX-Plus-Setup-v{#MyAppVersion}
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#MyAppExeName}
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=lowest
DisableProgramGroupPage=yes
CloseApplications=yes
RestartApplications=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Create a Desktop shortcut for PenRX+"; GroupDescription: "Additional icons:"; Flags: checkedonce

[Files]
; Full Flutter Windows Release Build (includes penrx_plus.exe, flutter_windows.dll, data/, assets/, and bundled VC++ Runtime DLLs)
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "Launch {#MyAppName} now"; Flags: nowait postinstall runasoriginaluser
