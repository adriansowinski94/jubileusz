; Instalator JubileuszApp (Inno Setup 6). Budowany w release.yml:
;   ISCC /DAppVersion=0.3.0 windows\installer\jubileusz.iss
; Wczesniej: flutter build windows --release

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif

[Setup]
; AppId zostaje na zawsze - po nim instalator rozpoznaje aktualizacje.
AppId={{7E0B5B3E-6C1A-4C57-9C2F-2B7E1D8A2601}
AppName=JubileuszApp
AppVersion={#AppVersion}
AppVerName=JubileuszApp {#AppVersion}
AppPublisher=Adrian Sowinski
AppPublisherURL=https://github.com/adriansowinski94/jubileusz
; Tylko dla biezacego uzytkownika - bez hasla administratora.
PrivilegesRequired=lowest
; Folder zalozy tez zwykly uzytkownik; obok apki moze lezec folder media.
DefaultDirName={sd}\Jubileusz
DisableDirPage=auto
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
CloseApplications=yes
RestartApplications=no
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\jubileusz.exe
OutputDir=..\..\build\installer
OutputBaseFilename=JubileuszApp-Setup-v{#AppVersion}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "polish"; MessagesFile: "compiler:Languages\Polish.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[InstallDelete]
; Sprzata pliki poprzedniej wersji. Media i ustawienia sa poza tym folderem.
Type: filesandordirs; Name: "{app}\data"
Type: files; Name: "{app}\*.dll"

[Files]
Source: "..\..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\JubileuszApp"; Filename: "{app}\jubileusz.exe"
Name: "{autodesktop}\JubileuszApp"; Filename: "{app}\jubileusz.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\jubileusz.exe"; Description: "{cm:LaunchProgram,JubileuszApp}"; Flags: nowait postinstall skipifsilent
