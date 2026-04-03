; Inno Setup Script
[Setup]
AppName=Dorixona Buxgalteriya
AppVersion=1.0
DefaultDirName={pf}\DorixonaApp
DefaultGroupName=DorixonaApp
UninstallDisplayIcon={app}\DorixonaApp.exe
Compression=lzma2
SolidCompression=yes
OutputDir=userdocs:Inno Setup Examples Output

[Files]
; PyInstaller tomonidan yaratilgan .exe faylni bu yerga qo'ying
Source: "dist\DorixonaApp.exe"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\Dorixona Buxgalteriya"; Filename: "{app}\DorixonaApp.exe"
Name: "{commondesktop}\Dorixona Buxgalteriya"; Filename: "{app}\DorixonaApp.exe"

[Run]
Filename: "{app}\DorixonaApp.exe"; Description: "Dasturni ishga tushirish"; Flags: nowait postinstall skipifsilent
