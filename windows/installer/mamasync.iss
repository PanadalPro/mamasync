#define AppName "MamaSync"
#define AppPublisher "AtendAI"
#define AppExeName "mamasync.exe"
#define BuildDirectory "..\..\build\windows\x64\runner\Release"
#define AppVersion GetFileVersion(BuildDirectory + "\" + AppExeName)

[Setup]
AppId={{73A65089-9A72-4F93-8D25-55E7C5644209}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppPublisher}
DefaultDirName={localappdata}\Programs\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\..\dist\windows
OutputBaseFilename={#AppName}-{#AppVersion}-Setup
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExeName}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no
AppMutex=Local\ai.atendai.mamasync
ChangesAssociations=yes
VersionInfoVersion={#AppVersion}
VersionInfoCompany={#AppPublisher}
VersionInfoDescription={#AppName} installer
VersionInfoProductName={#AppName}

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Additional shortcuts:"; Flags: unchecked

[Files]
Source: "{#BuildDirectory}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[InstallDelete]
Type: files; Name: "{localappdata}\MamaSync\ShellIcons\*.ico"

[UninstallDelete]
Type: filesandordirs; Name: "{localappdata}\MamaSync\ShellIcons"

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExeName}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExeName}"; Tasks: desktopicon

[Registry]
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "{#AppName}"; ValueData: """{app}\{#AppExeName}"" --autostart"; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\MamaSync.Document"; ValueType: string; ValueData: "MamaSync Document"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\MamaSync.Document"; ValueType: string; ValueName: "CanUseForDirectory"; ValueData: ""
Root: HKCU; Subkey: "Software\Classes\MamaSync.Document\DefaultIcon"; ValueType: string; ValueData: """{app}\{#AppExeName}"",0"
Root: HKCU; Subkey: "Software\Classes\MamaSync.Document\shell"; ValueType: string; ValueData: "open"
Root: HKCU; Subkey: "Software\Classes\MamaSync.Document\shell\open"; ValueType: string; ValueData: "Open with MamaSync"
Root: HKCU; Subkey: "Software\Classes\MamaSync.Document\shell\open\command"; ValueType: string; ValueData: """{app}\{#AppExeName}"" ""%1"""

[Run]
Filename: "{app}\{#AppExeName}"; Description: "Launch {#AppName}"; Flags: nowait postinstall skipifsilent
