; Finan's setup program for Windows (Inno Setup 6). See docs/RELEASES.md.
; Build: iscc /DAppVersion=0.0.6 /DRuntimeDir="<...>\x64\Microsoft.VC145.CRT" windows\installer\finan.iss
;
; Installs for the current user, without administrator rights. The user's data
; lives in another folder (%APPDATA%\com.finanapp\finan_app): neither updating nor
; uninstalling touches it.

#ifndef AppVersion
  #error Pass /DAppVersion=X.Y.Z
#endif
#ifndef RuntimeDir
  #error Pass /DRuntimeDir=<folder with the Visual C++ runtime DLLs>
#endif

[Setup]
; Never change AppId: it is how an update finds the installed version.
AppId={{7E0B6C1B-58F4-4B52-9B0D-2F6C6C0E4A91}
AppName=Finan
AppVersion={#AppVersion}
AppPublisher=Finan
DefaultDirName={localappdata}\Programs\Finan
DisableProgramGroupPage=yes
DisableDirPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\finan_app.exe
OutputDir=..\..\build\installer
OutputBaseFilename=finan-{#AppVersion}-setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
; The app closes itself before an update; this covers a second window.
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "es"; MessagesFile: "compiler:Languages\Spanish.isl"

[InstallDelete]
; Files of the old version that the new one no longer has.
Type: filesandordirs; Name: "{app}\data"
Type: files; Name: "{app}\*.dll"

[Files]
Source: "..\..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs
Source: "{#RuntimeDir}\msvcp140*.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#RuntimeDir}\vcruntime140*.dll"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\Finan"; Filename: "{app}\finan_app.exe"
Name: "{autodesktop}\Finan"; Filename: "{app}\finan_app.exe"

[Run]
; Also after a silent update, so the app comes back by itself.
Filename: "{app}\finan_app.exe"; Flags: nowait
