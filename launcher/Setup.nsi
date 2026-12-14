Target amd64-unicode
RequestExecutionLevel user
!include "MUI2.nsh"
Name "Arena of Ascendants"
OutFile "bin\Arena-Setup-x64.exe"
InstallDir "$LOCALAPPDATA\Programs\AscendantsLauncher"
InstallDirRegKey HKCU "Software\Sircht\AscendantsLauncher" "InstallDir"
SetCompressor zlib
ShowInstDetails show
ShowUninstDetails show
VIProductVersion "1.0.0.0"
VIAddVersionKey "ProductName" "Arena of Ascendants"
VIAddVersionKey "CompanyName" "Sircht"
VIAddVersionKey "LegalCopyright" "Arena of Ascendants 2026"
VIAddVersionKey "FileDescription" "Instalação do launcher"
VIAddVersionKey "FileVersion" "1.0.0"
VIAddVersionKey "ProductVersion" "1.0.0"
!define MUI_ICON "..\assets\logo\icone.ico"
!define MUI_UNICON "..\assets\logo\icone.ico"
!define MUI_ABORTWARNING
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN "$INSTDIR\AscendantsLauncher.exe"
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "PortugueseBR"

Section
  SetShellVarContext current
  SetOutPath "$INSTDIR"
  File "bin\AscendantsLauncher.exe"
  WriteUninstaller "$INSTDIR\Desinstalar-Arena.exe"
  CreateShortcut "$SMPROGRAMS\Arena of Ascendants.lnk" "$INSTDIR\AscendantsLauncher.exe"
  CreateShortcut "$DESKTOP\Arena of Ascendants.lnk" "$INSTDIR\AscendantsLauncher.exe"
  WriteRegStr HKCU "Software\Sircht\AscendantsLauncher" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\AscendantsLauncher" "DisplayName" "Arena of Ascendants Launcher"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\AscendantsLauncher" "DisplayIcon" "$INSTDIR\AscendantsLauncher.exe"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\AscendantsLauncher" "DisplayVersion" "1.0.0"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\AscendantsLauncher" "Publisher" "Sircht"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\AscendantsLauncher" "UninstallString" '"$INSTDIR\Desinstalar-Arena.exe"'
SectionEnd

Section "Uninstall"
  SetShellVarContext current
  StrCpy $0 "--remove-game"
  MessageBox MB_YESNO|MB_ICONQUESTION|MB_DEFBUTTON1 "Manter os saves, contas locais e configurações deste usuário?" /SD IDYES IDYES manter
  StrCpy $0 "--remove-data"
  manter:
  IfFileExists "$INSTDIR\AscendantsLauncher.exe" 0 remover
  ClearErrors
  ExecWait '"$INSTDIR\AscendantsLauncher.exe" $0' $1
  IfErrors ocupado
  StrCmp $1 "0" remover
  ocupado:
  MessageBox MB_OK "Feche o launcher e o jogo. Confira o acesso à pasta e tente novamente." /SD IDOK
  Abort
  remover:
  Delete "$SMPROGRAMS\Arena of Ascendants.lnk"
  Delete "$DESKTOP\Arena of Ascendants.lnk"
  Delete "$INSTDIR\AscendantsLauncher.exe"
  Delete "$INSTDIR\Desinstalar-Arena.exe"
  RMDir "$INSTDIR"
  DeleteRegKey HKCU "Software\Sircht\AscendantsLauncher"
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\AscendantsLauncher"
SectionEnd
