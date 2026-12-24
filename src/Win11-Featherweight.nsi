; Windows 11 Featherweight - shrink a small-storage Windows 11 in place
; Built by Omotoso Omotayo Olawande - github.com/ola1de
Unicode True
SetCompressor /SOLID lzma
RequestExecutionLevel admin

!include "MUI2.nsh"
!include "x64.nsh"

Name "Windows 11 Featherweight"
BrandingText "Built by Omotoso Omotayo Olawande - github.com/ola1de"
OutFile "Win11-Featherweight-OneClick-24Dec2026.exe"
InstallDir "$PROGRAMFILES64\Win11 Featherweight"
VIProductVersion "1.0.0.0"
VIAddVersionKey "ProductName" "Windows 11 Featherweight"
VIAddVersionKey "CompanyName" "Omotoso Omotayo Olawande"
VIAddVersionKey "FileDescription" "Shrink Windows 11 in place for small-storage PCs - analyze, safe shrink, deep shrink"
VIAddVersionKey "FileVersion" "1.0.0.0"
VIAddVersionKey "LegalCopyright" "Omotoso Omotayo Olawande"

Var PowerShell
Var EngineExit

!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TITLE "Make Windows 11 featherweight - without reinstalling"
!define MUI_WELCOMEPAGE_TEXT "For your 16GB Dell. A black window opens and lets you choose:$\r$\n$\r$\n1. Analyze only - changes nothing, writes a report to your Desktop.$\r$\n2. Safe shrink (recommended) - reserved storage off, CompactOS compression, component cleanup, bloat apps and services removed, pagefile capped.$\r$\n3. Deep shrink - safe shrink plus OneDrive/new Outlook, Windows.old and search index removal. You must type DEEP to confirm.$\r$\n$\r$\nYour files, programs, Defender, Edge, Store, Windows Update and the audio drivers are never touched. Plug in the charger for choices 2 and 3 - cleanup and compression take a while on this CPU. Do not close the black window.$\r$\n$\r$\nBuilt by Omotoso Omotayo Olawande - github.com/ola1de$\r$\nFor Coffee (BTC): bc1qylg5s8eta989ltn6ggyvrqfk0ptjztv3h5q3ty"
!define MUI_FINISHPAGE_TITLE "Check the black window and your Desktop log"
!define MUI_FINISHPAGE_TEXT "The result and the exact MB freed are in the black window and in Desktop\Win11-Featherweight-Log.txt.$\r$\n$\r$\nRestart when it asks - the pagefile cap and some removals only finish after the restart. Then tell Muse your new free space.$\r$\n$\r$\nBuilt by Omotoso Omotayo Olawande - github.com/ola1de"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_LANGUAGE "English"

Function .onInit
  SetShellVarContext all
  SetRegView 64
  StrCpy $PowerShell "$WINDIR\System32\WindowsPowerShell\v1.0\powershell.exe"
  IfFileExists "$WINDIR\Sysnative\WindowsPowerShell\v1.0\powershell.exe" 0 +2
    StrCpy $PowerShell "$WINDIR\Sysnative\WindowsPowerShell\v1.0\powershell.exe"
FunctionEnd

Section "Featherweight" SecMain
  SetOutPath "$INSTDIR"
  File "Featherweight.ps1"
  File "README.txt"
  CreateShortcut "$DESKTOP\Windows 11 Featherweight.lnk" "$INSTDIR\Win11-Featherweight.exe" "" "$INSTDIR\Win11-Featherweight.exe"
  ClearErrors
  CopyFiles /SILENT "$EXEPATH" "$INSTDIR\Win11-Featherweight.exe"
  ClearErrors
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\Win11Featherweight" "DisplayName" "Windows 11 Featherweight"
  WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\Win11Featherweight" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\Win11Featherweight" "Publisher" "Omotoso Omotayo Olawande"
  WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\Win11Featherweight" "DisplayVersion" "1.0"
  DetailPrint "Opening the Featherweight window - choose 1, 2 or 3 there..."
  ExecWait '"$PowerShell" -NoProfile -ExecutionPolicy Bypass -File "$INSTDIR\Featherweight.ps1" -Mode Menu' $EngineExit
  DetailPrint "Featherweight finished with code $EngineExit. Log: Desktop\Win11-Featherweight-Log.txt"
SectionEnd

Section "Uninstall"
  SetShellVarContext all
  SetRegView 64
  Delete "$DESKTOP\Windows 11 Featherweight.lnk"
  DeleteRegKey HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\Win11Featherweight"
  RMDir /r "$INSTDIR"
SectionEnd
