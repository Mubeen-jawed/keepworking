; keepworking for Windows: per-user installer (no admin prompt).
; Build with: iscc installer\keepworking.iss   (or run ..\build.ps1)

#define AppName "keepworking"
#define AppVersion "1.0.0"
#define AppExe "keepworking.exe"
#define BuildDir "..\Sleepless\bin\Release\net48"

[Setup]
AppId={{7C1E2B4A-5D3F-4E8B-9A61-2F0C8D4B6E17}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppName}
AppVerName={#AppName} {#AppVersion}
; Per-user install into %LOCALAPPDATA%\Programs\keepworking: no UAC prompt, like the app itself.
PrivilegesRequired=lowest
DefaultDirName={autopf}\{#AppName}
DisableWelcomePage=no
DisableDirPage=yes
DisableProgramGroupPage=yes
DisableReadyPage=yes
DefaultGroupName={#AppName}
UninstallDisplayName={#AppName}
UninstallDisplayIcon={app}\{#AppExe}
SetupIconFile=..\Sleepless\app.ico
WizardStyle=modern
WizardSizePercent=100
OutputDir=..\dist
OutputBaseFilename=keepworking-setup
Compression=lzma2/ultra64
SolidCompression=yes
MinVersion=10.0
ArchitecturesAllowed=x64compatible arm64
CloseApplications=no

[Messages]
WelcomeLabel2=This installs [name] on your computer.%n%nkeepworking puts a cup next to the clock. Turn it on and your laptop keeps working with the lid closed, so Claude Code, Codex and other agents finish the job.%n%nNo administrator rights are needed.

[Files]
Source: "{#BuildDir}\{#AppExe}"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#BuildDir}\{#AppExe}.config"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{userprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"; Comment: "Keep your laptop working with the lid closed"

[Registry]
; Start with Windows (the app's own "Start with Windows" menu item reads and writes this same value).
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "keepworking"; ValueData: """{app}\{#AppExe}"""; Flags: uninsdeletevalue
; Versions before the rename used a value named "Sleepless".
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueName: "Sleepless"; ValueType: none; Flags: deletevalue

[Run]
Filename: "{app}\{#AppExe}"; Description: "Start keepworking now"; Flags: nowait postinstall skipifsilent

[UninstallRun]
; Quit the app and put the user's normal lid/sleep setting back before files are removed.
Filename: "{app}\{#AppExe}"; Parameters: "--quit"; Flags: runhidden waituntilterminated; RunOnceId: "QuitAndRestore"

[InstallDelete]
; The exe was called Sleepless.exe before the rename.
Type: files; Name: "{app}\Sleepless.exe"
Type: files; Name: "{app}\Sleepless.exe.config"

[UninstallDelete]
Type: filesandordirs; Name: "{localappdata}\keepworking"
Type: filesandordirs; Name: "{localappdata}\Sleepless"

[Code]
// Quit any copy that's already running (an older install, or the portable exe from the website)
// before installing. Copies that understand --quit restore the lid setting as they quit.
// Older copies that don't are closed, then --quit restores the lid setting from their saved state,
// so nothing is ever left switched on.
procedure QuitRunningCopies();
var
  ResultCode: Integer;
  Exe: String;
begin
  Exe := ExpandConstant('{tmp}\{#AppExe}');
  Exec(Exe, '--quit', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  if CheckForMutexes('Local\Sleepless.SingleInstance') then
  begin
    Exec(ExpandConstant('{sys}\taskkill.exe'), '/F /IM keepworking.exe /IM Sleepless.exe /IM keepworking-windows.exe', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    Sleep(500);
    Exec(Exe, '--quit', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  end;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  Result := '';
  ExtractTemporaryFile('{#AppExe}');
  QuitRunningCopies();
end;
