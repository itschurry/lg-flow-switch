; LG Flow Switch 윈도우 설치 프로그램입니다. 관리자 권한 없이 지금 사용자에게만 설치합니다. build.sh가 VERSION, STAGE, OUTPUT을 정합니다.
; 설치 위치와 자동 실행 이름은 install-windows.ps1과 같아서 어느 쪽으로든 덮어 설치할 수 있습니다.
Unicode true
!include "MUI2.nsh"
!include "x64.nsh"
!include "WinVer.nsh"
!include "LogicLib.nsh"
!include "nsDialogs.nsh"

!define NAME "LG Flow Switch"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\LgSwitch"
!define RUN "Software\Microsoft\Windows\CurrentVersion\Run"

Name "${NAME}"
OutFile "${OUTPUT}"
InstallDir "$LOCALAPPDATA\LgSwitch"
RequestExecutionLevel user
SetCompressor /SOLID lzma
ManifestSupportedOS all
ManifestDPIAware true
BrandingText "${NAME} ${VERSION}"
VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "${NAME}"
VIAddVersionKey "FileDescription" "${NAME} 설치"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "LegalCopyright" "itschurry"

Var Host
Var HostInput

Page custom HostPage HostPageLeave
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Korean"

!macro CloseApp
  nsExec::Exec 'taskkill /IM LgSwitch.exe /F'
  Pop $0
  Sleep 1000
!macroend

Function .onInit
  ${IfNot} ${RunningX64}
  ${OrIfNot} ${AtLeastWin10}
    MessageBox MB_ICONSTOP "64비트 윈도우 10 이상에서만 설치할 수 있습니다." /SD IDOK
    Abort
  ${EndIf}
  ReadRegStr $Host HKCU "Software\LgSwitch" "MacHost"
FunctionEnd

Function HostPage
  !insertmacro MUI_HEADER_TEXT "맥 주소" "모니터를 함께 쓰는 맥 미니의 주소를 입력해 주세요."
  nsDialogs::Create 1018
  Pop $0
  ${NSD_CreateLabel} 0 0 100% 24u "맥 설치 화면에 나온 호스트 이름이나 IP 주소입니다. 이 PC에서 접속할 수 있는 주소여야 합니다."
  Pop $0
  ${NSD_CreateText} 0 30u 100% 13u "$Host"
  Pop $HostInput
  ${NSD_SetFocus} $HostInput
  nsDialogs::Show
FunctionEnd

; 자동 실행 명령에 그대로 들어가므로 영문자, 숫자, 점, 하이픈만 받습니다.
Function HostPageLeave
  ${NSD_GetText} $HostInput $Host
  StrCpy $1 0
  StrLen $2 $Host
  ${If} $2 == 0
    Goto invalid
  ${EndIf}
  ${While} $1 < $2
    StrCpy $3 $Host 1 $1
    StrCpy $4 0
    ${Do}
      StrCpy $5 "abcdefghijklmnopqrstuvwxyz0123456789.-" 1 $4
      ${If} $5 == ""
        Goto invalid
      ${EndIf}
      ${If} $5 == $3
        ${Break}
      ${EndIf}
      IntOp $4 $4 + 1
    ${Loop}
    IntOp $1 $1 + 1
  ${EndWhile}
  Return
invalid:
  MessageBox MB_ICONEXCLAMATION "맥 주소는 영문자, 숫자, 점, 하이픈만 쓸 수 있습니다."
  Abort
FunctionEnd

Section
  ${If} $Host == ""
    Abort "맥 주소가 없어 설치하지 않았습니다."
  ${EndIf}
  !insertmacro CloseApp
  SetOutPath "$INSTDIR"
  File "${STAGE}/LgSwitch.exe"
  WriteUninstaller "$INSTDIR\uninstall.exe"
  WriteRegStr HKCU "Software\LgSwitch" "MacHost" "$Host"
  WriteRegStr HKCU "${RUN}" "LgSwitch" '"$INSTDIR\LgSwitch.exe" $Host'
  WriteRegStr HKCU "${KEY}" "DisplayName" "${NAME}"
  WriteRegStr HKCU "${KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${KEY}" "Publisher" "itschurry"
  WriteRegStr HKCU "${KEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegDWORD HKCU "${KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${KEY}" "NoRepair" 1
  Exec '"$INSTDIR\LgSwitch.exe" $Host'
SectionEnd

Section "Uninstall"
  !insertmacro CloseApp
  DeleteRegValue HKCU "${RUN}" "LgSwitch"
  Delete "$INSTDIR\LgSwitch.exe"
  Delete "$INSTDIR\LgSwitch.cs"
  Delete "$INSTDIR\lgswitch.log"
  Delete "$INSTDIR\uninstall.exe"
  RMDir "$INSTDIR"
  DeleteRegKey HKCU "Software\LgSwitch"
  DeleteRegKey HKCU "${KEY}"
SectionEnd
