; Tok's installer, with Inno Setup 6.
; iscc /DVersion=0.1.0 installation\tok.iss
#ifndef Version
  #define Version "0.0.0"
#endif
#define App "..\app\build\windows\x64\runner\Release"

[Setup]
AppId={{6B0F6E43-2C1B-4B0E-9B0B-70C4B1A5D0E1}
AppName=Tok
AppVersion={#Version}
AppPublisher=Anthony Béal
AppPublisherURL=https://github.com/anthozb3x/tok
; For the current user only: no administrator rights.
PrivilegesRequired=lowest
DefaultDirName={autopf}\Tok
DisableProgramGroupPage=yes
DisableDirPage=yes
LicenseFile=..\LICENSE
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
SetupIconFile=..\app\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\tok.exe
CloseApplications=yes
OutputDir=sortie
OutputBaseFilename=Tok-{#Version}

[Languages]
Name: "fr"; MessagesFile: "compiler:Languages\French.isl"

[Messages]
fr.ConfirmUninstall=Désinstaller %1 ?%n%nTes morceaux, tes prises et tes réglages restent sur ton PC.
fr.UninstalledAll=%1 est désinstallé.%n%nTes morceaux, tes prises et tes réglages sont toujours là. Pour les effacer aussi, supprime le dossier « Tok » dans %%APPDATA%%\fr.tok.

[Tasks]
Name: "bureau"; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked

[InstallDelete]
; An update keeps nothing of the old atelier.
Type: filesandordirs; Name: "{app}\atelier"

[Files]
Source: "{#App}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Tok"; Filename: "{app}\tok.exe"
Name: "{autodesktop}\Tok"; Filename: "{app}\tok.exe"; Tasks: bureau

[Run]
Filename: "{app}\tok.exe"; Description: "{cm:LaunchProgram,Tok}"; Flags: nowait postinstall skipifsilent
; An update launched by Tok opens it again.
Filename: "{app}\tok.exe"; Flags: nowait; Check: Relaunch

[Code]
function Relaunch: Boolean;
begin
  Result := ExpandConstant('{param:relancer|0}') = '1';
end;
