# LG 모니터 자동 전환(윈도우용)을 설치합니다. 지울 때는 -Uninstall을 붙여 주세요.
param([string]$MacHost, [switch]$Uninstall)
$ErrorActionPreference = "Stop"
$dir = "$env:LOCALAPPDATA\LgSwitch"
$exe = "$dir\LgSwitch.exe"
$run = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"

Get-Process LgSwitch -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep 1
if ($Uninstall) {
  Remove-ItemProperty $run -Name LgSwitch -ErrorAction SilentlyContinue
  Remove-Item $exe, "$dir\LgSwitch.cs" -ErrorAction SilentlyContinue
  Write-Host "삭제했습니다."
  return
}
if (-not $MacHost) { $MacHost = Read-Host "맥 주소를 입력해 주세요 (맥 설치 화면에 나온 주소)" }
if ($MacHost -notmatch '^[A-Za-z0-9.\-]+$') { throw "맥 주소가 올바르지 않습니다." }

New-Item -ItemType Directory $dir -Force | Out-Null
# 윈도우에 기본으로 들어 있는 C# 컴파일러로 이 PC에서 직접 빌드합니다.
$csc = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
& $csc /nologo /target:winexe /platform:x64 "/out:$exe" "$PSScriptRoot\windows\LgSwitch.cs"
if ($LASTEXITCODE -ne 0) { throw "빌드에 실패했습니다." }

Set-ItemProperty $run -Name LgSwitch -Value "`"$exe`" $MacHost"
Start-Process $exe -ArgumentList $MacHost
Start-Sleep 5
Write-Host "설치했습니다. 최근 기록:"
Get-Content "$dir\lgswitch.log" -Encoding UTF8 -Tail 3 -ErrorAction SilentlyContinue
