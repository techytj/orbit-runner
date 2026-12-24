; Built by packaging/build.sh, which passes VERSION, SRC (the files) and OUT.
Unicode true
SetCompressor lzma
!include MUI2.nsh
!include x64.nsh
!define APP "Orbit Runner"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\OrbitRunner"
Name "${APP}"
OutFile "${OUT}"
InstallDir "$PROGRAMFILES64\Orbit Runner"
InstallDirRegKey HKLM "Software\OrbitRunner" "InstallDir"
RequestExecutionLevel admin
VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "${APP}"
VIAddVersionKey "FileDescription" "${APP} setup"
VIAddVersionKey "CompanyName" "TechyTJ"
VIAddVersionKey "LegalCopyright" "MIT licence"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "ProductVersion" "${VERSION}"
!define MUI_ICON "${SRC}/icon.ico"
!define MUI_UNICON "${SRC}/icon.ico"
!define MUI_FINISHPAGE_RUN "$INSTDIR\OrbitRunner.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Play Orbit Runner now"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"
Function .onInit
  ${IfNot} ${RunningX64}
    MessageBox MB_ICONSTOP "Orbit Runner needs 64-bit Windows." /SD IDOK
    Abort
  ${EndIf}
  SetRegView 64
  SetShellVarContext all
FunctionEnd
Function un.onInit
  SetRegView 64
  SetShellVarContext all
FunctionEnd
Section "Orbit Runner" SecMain
  SectionIn RO
  SetOutPath "$INSTDIR"
  File "${SRC}/OrbitRunner.exe"
  File "${SRC}/OrbitRunner.pck"
  File "${SRC}/LICENSE.txt"
  File "${SRC}/FONT-LICENSE.txt"
  File "${SRC}/ENGINE-LICENSES.txt"
  File "${SRC}/README.txt"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateShortcut "$SMPROGRAMS\Orbit Runner.lnk" "$INSTDIR\OrbitRunner.exe"
  WriteRegStr HKLM "Software\OrbitRunner" "InstallDir" "$INSTDIR"
  WriteRegStr HKLM "${KEY}" "DisplayName" "${APP}"
  WriteRegStr HKLM "${KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKLM "${KEY}" "Publisher" "TechyTJ"
  WriteRegStr HKLM "${KEY}" "DisplayIcon" "$INSTDIR\OrbitRunner.exe"
  WriteRegStr HKLM "${KEY}" "URLInfoAbout" "https://github.com/techytj/orbit-runner"
  WriteRegStr HKLM "${KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegStr HKLM "${KEY}" "QuietUninstallString" '"$INSTDIR\Uninstall.exe" /S'
  WriteRegDWORD HKLM "${KEY}" "EstimatedSize" ${KB}
  WriteRegDWORD HKLM "${KEY}" "NoModify" 1
  WriteRegDWORD HKLM "${KEY}" "NoRepair" 1
SectionEnd
Section "Desktop shortcut" SecDesktop
  CreateShortcut "$DESKTOP\Orbit Runner.lnk" "$INSTDIR\OrbitRunner.exe"
SectionEnd
; saves live in %APPDATA% and are left alone
Section "Uninstall"
  Delete "$INSTDIR\OrbitRunner.exe"
  Delete "$INSTDIR\OrbitRunner.pck"
  Delete "$INSTDIR\LICENSE.txt"
  Delete "$INSTDIR\FONT-LICENSE.txt"
  Delete "$INSTDIR\ENGINE-LICENSES.txt"
  Delete "$INSTDIR\README.txt"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\Orbit Runner.lnk"
  Delete "$DESKTOP\Orbit Runner.lnk"
  DeleteRegKey HKLM "${KEY}"
  DeleteRegKey HKLM "Software\OrbitRunner"
SectionEnd
