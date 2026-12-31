<h1 align="center">lg-flow-switch</h1>

<p align="center">
  <b>마우스가 넘어가면 모니터도 따라갑니다.</b><br>
  Logi Flow로 맥과 윈도우를 오갈 때 LG 모니터의 입력을 자동으로 바꿔 줍니다.
</p>

<p align="center">
  <a href="https://github.com/itschurry/lg-flow-switch/tags"><img src="https://img.shields.io/github/v/tag/itschurry/lg-flow-switch?label=version&amp;color=e76c24" alt="최신 버전"></a>
  <img src="https://img.shields.io/badge/desktop-macOS%20%7C%20Windows-2ea889" alt="데스크톱: macOS, Windows">
  <img src="https://img.shields.io/badge/monitor-LG-2ea889" alt="모니터: LG">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-2ea889" alt="라이선스: MIT"></a>
</p>

<p align="center">
  <b>한국어</b> · <a href="README.en.md">English</a>
</p>

<p align="center">
  <a href="#핵심-기능">핵심 기능</a> ·
  <a href="#필요한-것">필요한 것</a> ·
  <a href="#설치">설치</a> ·
  <a href="#설정-바꾸기">설정 바꾸기</a> ·
  <a href="#문제-해결">문제 해결</a> ·
  <a href="#동작-방식">동작 방식</a> ·
  <a href="#보안">보안</a>
</p>

[![맥과 윈도우 PC가 모니터 한 대를 같이 쓰고, 마우스가 윈도우로 넘어간 것을 감지하는 그림](docs/images/demo.jpg)](https://www.youtube.com/watch?v=fvMw6Ig6auk)

<p align="center"><sub>그림을 누르면 <a href="https://www.youtube.com/watch?v=fvMw6Ig6auk">33초 소개 영상</a>이 열립니다.</sub></p>

## 핵심 기능

- **모니터 자동 전환** — 마우스가 도착한 컴퓨터의 화면으로 모니터 입력을 바꿉니다.
- **윈도우를 끄면 맥으로** — 윈도우를 종료하거나 재시작하면 꺼지기 전에 모니터, 마우스, 키보드를 모두 맥으로 넘깁니다.
- **Logi Flow 그대로** — Flow를 켜 둔 채로 사용합니다. 복사·붙여넣기 공유도 그대로 동작합니다.
- **절전에도 그대로** — 마우스가 절전에 들어가도 화면이 넘어가지 않습니다.
- **자동 실행** — 두 컴퓨터 모두 로그인하면 백그라운드에서 실행됩니다.

## 필요한 것

맥 한 대와 윈도우 PC 한 대가 모니터 한 대를 같이 쓰는 환경을 위해 만들었습니다.

| 구분 | 조건 |
| --- | --- |
| 맥 | Apple Silicon, 모니터의 HDMI 1에 연결 |
| 윈도우 | NVIDIA 그래픽카드, 모니터와 DP로 연결 |
| 모니터 | LG 전용 입력 전환 코드(`0xF4`)를 지원하고 DDC/CI가 켜진 제품 |
| 마우스·키보드 | Logi Flow와 Easy-Switch를 지원하는 로지텍 제품 |
| 네트워크 | 두 컴퓨터가 같은 네트워크에 연결 |

윈도우를 끌 때 마우스와 키보드까지 넘기려면 두 장치가 윈도우에 **Logi Bolt 수신기**로 연결되어 있어야 합니다.

맥에서 "LG HDR 4K"로 표시되는 모니터, MX Master 3S, MX Mechanical Mini로 확인했습니다. 다른 모니터는 입력 코드가 다를 수 있습니다.

## 설치

맥에 먼저 설치하고, 그다음 윈도우에 설치합니다.

**1. 맥**

```bash
brew install m1ddc
git clone https://github.com/itschurry/lg-flow-switch.git
cd lg-flow-switch
bash install-mac.sh
```

안내가 나오면 5초 동안 마우스를 움직여 주세요. 화면에 표시되는 맥 주소는 윈도우에서 사용합니다.

**2. 윈도우** (PowerShell)

[소스 ZIP](https://github.com/itschurry/lg-flow-switch/archive/refs/heads/main.zip)을 받아 압축을 풀고, 그 폴더에서 실행합니다.

```powershell
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1
```

맥 주소를 물으면 1번에서 표시된 주소를 입력해 주세요. 프로그램은 윈도우에 기본으로 들어 있는 C# 컴파일러로 그 PC에서 직접 빌드합니다.

**3. 확인**

마우스를 다른 컴퓨터로 넘겨 모니터가 따라오는지 확인합니다. 종료할 때의 전환은 윈도우를 끄지 않고도 시험할 수 있습니다.

```powershell
& "$env:LOCALAPPDATA\LgSwitch\LgSwitch.exe" --to-mac
```

**업데이트:** 새 버전을 받아 같은 설치 명령을 다시 실행하면 됩니다.

<details>
<summary><b>삭제</b></summary>

맥:

```bash
bash install-mac.sh --uninstall
```

윈도우:

```powershell
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1 -Uninstall
```

</details>

## 설정 바꾸기

연결 단자나 Easy-Switch 번호가 다르면 아래 표에서 해당 값을 고친 뒤 그 파일만 다시 실행해 주세요. 맥의 연결 단자를 바꿨다면 윈도우에서 `install-windows.ps1`을 다시 실행합니다.

| 바꿀 것 | 파일 | 이름 | 기본값 |
| --- | --- | --- | --- |
| 윈도우가 연결된 단자 | `install-mac.sh` | `TO_WINDOWS` | `208` (DP1) |
| 맥이 연결된 단자 | `install-windows.ps1` | `ToMac` | `0x90` (HDMI 1) |
| 맥의 Easy-Switch 번호 | `install-windows.ps1` | `MacChannel` | `1` |
| 윈도우에서 전환할 모니터 번호 | `install-windows.ps1` | `DisplayIndex` | `0` |

마우스와 키보드에서 맥의 Easy-Switch 번호는 서로 같아야 합니다.

자주 쓰이는 입력 코드는 다음과 같습니다.

| 단자 | 10진수 | 16진수 |
| --- | --- | --- |
| DP1 | `208` | `0xD0` |
| DP2 / USB-C | `209` | `0xD1` |
| USB-C | `210` | `0xD2` |
| HDMI1 | `144` | `0x90` |
| HDMI2 | `145` | `0x91` |

## 문제 해결

| 증상 | 해결 방법 |
| --- | --- |
| 윈도우가 맥에 연결되지 않습니다 | 맥의 IP가 바뀌었을 수 있습니다. 윈도우 설치를 다시 실행하고 새 주소를 입력해 주세요. |
| 윈도우를 다시 켰는데 로그인 화면이 안 보입니다 | 이 프로그램은 로그인한 뒤에 실행됩니다. 모니터 버튼으로 입력을 바꾸고, 마우스와 키보드는 Easy-Switch 버튼으로 윈도우에 연결해 주세요. |
| 윈도우를 껐는데 마우스나 키보드가 안 넘어옵니다 | 꺼질 때 절전 상태였던 장치는 넘어가지 않을 수 있습니다. Easy-Switch 버튼으로 맥을 선택해 주세요. |
| 윈도우를 껐는데 아무것도 안 넘어옵니다 | 전원 버튼을 길게 누르거나 정전·블루스크린으로 꺼지면 넘기지 못합니다. |

그 밖의 문제는 기록에서 원인을 확인해 주세요.

```bash
# 맥
tail -n 20 ~/Library/Logs/lgswitch.log
```

```powershell
# 윈도우
Get-Content "$env:LOCALAPPDATA\LgSwitch\lgswitch.log" -Encoding UTF8 -Tail 20
```

## 동작 방식

일부 LG 모니터는 현재 표시 중인 입력에서 온 명령만 받습니다. 그래서 떠나는 쪽 컴퓨터가 모니터를 넘겨줍니다.

1. 마우스가 도착한 컴퓨터가 움직임을 감지합니다.
2. 상대 컴퓨터에 `TAKE` 신호를 보냅니다. 맥이 TCP `47110` 포트에서 기다리고 윈도우가 접속합니다.
3. 상대 컴퓨터가 DDC/CI 명령(LG 전용 VCP `0xF4`)으로 입력을 바꿉니다.

윈도우가 꺼질 때는 신호를 기다리지 않습니다. 윈도우가 직접 모니터를 맥으로 넘기고, 마우스와 키보드에 Easy-Switch 채널을 바꾸는 HID++ 명령을 보냅니다.

```text
install-mac.sh        맥용 프로그램(Python)과 설치 스크립트
install-windows.ps1   윈도우용 프로그램(C#)과 설치 스크립트
```

## 보안

- 통신에 인증과 암호화가 없습니다. 신뢰할 수 있는 네트워크에서만 사용하고 공유기의 `47110` 포트를 외부에 열지 마세요.
- 같은 네트워크의 다른 기기가 할 수 있는 일은 모니터 입력을 바꾸는 것뿐입니다.
- 키 입력 내용과 마우스 좌표는 전송하지 않습니다.

## 참고

- 맥에서는 [m1ddc](https://github.com/waydabber/m1ddc)로 모니터를 제어합니다.
- LG 입력 전환 코드와 NVAPI 사용 방식은 [NVapi-write-value-to-monitor](https://github.com/kaleb422/NVapi-write-value-to-monitor)를 참고했습니다.
- Logitech, LG, NVIDIA와 관련 없는 개인 프로젝트입니다.

버그와 제안은 [Issues](https://github.com/itschurry/lg-flow-switch/issues)에 남겨 주세요. 코드 변경은 `develop` 브랜치로 Pull Request를 보내 주세요.

## 라이선스

[MIT](LICENSE) © 2026 itschurry
