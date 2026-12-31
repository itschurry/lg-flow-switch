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

- **맥 메뉴 막대** — PC·노트북·콘솔을 등록하고, 입력 조합을 비교하거나 원하는 장치로 전환합니다.
- **모니터 자동 전환** — 마우스가 도착한 컴퓨터의 화면으로 모니터 입력을 바꿉니다.
- **윈도우를 끄면 맥으로** — 윈도우를 종료하거나 재시작하면 꺼지기 전에 모니터, 마우스, 키보드를 모두 맥으로 넘깁니다.
- **Logi Flow 그대로** — Flow를 켜 둔 채로 사용합니다. 복사·붙여넣기 공유도 그대로 동작합니다.
- **절전에도 그대로** — 마우스가 절전에 들어가도 화면이 넘어가지 않습니다.
- **자동 실행** — 설치한 컴퓨터에 로그인하면 백그라운드에서 실행됩니다.

## 필요한 것

모니터 한 대에서 맥 미니와 윈도우 PC 사이를 자동 전환합니다. 맥북을 추가하면 **맥북 ↔ 맥 미니 ↔ 윈도우** 순서로 이동할 수 있습니다. 다른 장치는 메뉴에서 직접 선택합니다.

| 구분 | 조건 |
| --- | --- |
| 맥 | Apple Silicon, Xcode 명령줄 도구(Swift·Python 3), 기본 입력 HDMI 1 |
| 윈도우 | NVIDIA 그래픽카드, 모니터와 DP로 연결 |
| 모니터 | LG 전용 입력 전환 코드(`0xF4`)를 지원하고 DDC/CI가 켜진 제품 |
| 마우스·키보드 | Logi Flow와 Easy-Switch를 지원하는 로지텍 제품 |
| 네트워크 | 윈도우와 맥북에서 각각 맥 미니의 TCP 47110에 접속 가능 |

윈도우를 끌 때 마우스와 키보드까지 넘기려면 두 장치가 윈도우에 **Logi Bolt 수신기**로 연결되어 있어야 합니다.

맥에서 "LG HDR 4K"로 표시되는 모니터, MX Master 3S, MX Mechanical Mini로 확인했습니다. 다른 모니터는 입력 코드가 다를 수 있습니다.

## 설치

맥에 먼저 설치하고, 그다음 윈도우에 설치합니다.

**1. 맥**

```bash
brew install m1ddc
git clone -b develop https://github.com/itschurry/lg-flow-switch.git
cd lg-flow-switch
bash install-mac.sh
```

안내가 나오면 5초 동안 마우스를 움직여 주세요. 화면에 표시되는 맥 주소는 윈도우에서 사용합니다.

**2. 윈도우** (PowerShell)

[소스 ZIP](https://github.com/itschurry/lg-flow-switch/archive/refs/heads/develop.zip)을 받아 압축을 풀고, 그 폴더에서 실행합니다.

```powershell
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1
```

맥 주소를 물으면 1번에서 표시된 주소를 입력해 주세요. 프로그램은 윈도우에 기본으로 들어 있는 C# 컴파일러로 그 PC에서 직접 빌드합니다.

**3. 맥북 추가 (선택)**

1. 맥 미니 메뉴에서 맥북이 연결된 입력을 등록하고 종류를 **맥북**으로 선택합니다. 기존에 **노트북**으로 등록했다면 연필을 눌러 바꿔 주세요. 자동 전환용 맥북은 한 대만 등록할 수 있습니다.
2. Logi Flow에서 맥북을 맥 미니 왼쪽에, 윈도우를 오른쪽에 두고 마우스가 양쪽으로 넘어가는지 확인해 주세요.
3. Apple Silicon 맥북에서 저장소를 받아 아래 명령을 실행합니다. 예시 주소를 맥북에서 접속할 수 있는 **맥 미니의 주소**로 바꿔 주세요. 맥 미니가 유선과 Wi-Fi에 동시에 연결되어 있다면 윈도우와 맥북이 서로 다른 주소를 사용해도 됩니다.

```bash
brew install m1ddc
git clone -b develop https://github.com/itschurry/lg-flow-switch.git
cd lg-flow-switch
bash install-mac.sh --macbook 192.168.1.10
```

맥북에서는 메뉴 없이 실행됩니다. 맥 미니 메뉴에서 **맥북 연결됨**과 **윈도우 연결됨**을 확인해 주세요. 맥북을 업데이트할 때도 `--macbook`과 주소를 지정합니다. 제거 명령과 로그 위치는 두 맥에서 같습니다.

**4. 확인**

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

맥 메뉴 막대에서 **모니터 아이콘**을 눌러 주세요. 설치하거나 업데이트할 때는 설치 파일과 같은 위치에 `mac/` 폴더가 있어야 합니다.

- **등록 장치**에서 장치 이름을 누르면 해당 입력으로 전환을 요청합니다. 연필을 눌러 이름과 단자를 바꿀 수 있습니다. 이미 등록한 단자를 고르면 두 장치의 단자를 맞바꿉니다.
- **미등록 입력**에서 **＋**를 눌러 PC·노트북·콘솔을 추가합니다. 추가 장치를 지우려면 연필을 누르고 **등록 해제**를 선택해 주세요. 최대 5대의 설정을 `~/.local/share/lgswitch/devices.json`에 저장하며 재설치하거나 앱을 제거해도 설정은 남습니다.
- **입력 조합**에서 입력 코드가 겹치지 않는 모든 배치를 확인합니다. 감지한 맥 HDMI 단자를 고정하거나 **계산에 포함할 입력**에서 없는 단자를 제외할 수 있습니다. 조합을 저장할 때 화면은 바뀌지 않습니다.
- 수동 장치(노트북·콘솔 등)를 선택하면 Flow 자동 전환을 잠시 멈춥니다. 맥 미니·맥북·윈도우를 선택하면 다시 켜집니다. 맥에 연결된 키보드에서 **Control + Option + Command + M**을 누르면 맥 입력으로 복귀를 요청합니다. 윈도우 종료 시 맥으로 넘기는 기능은 Flow 설정과 별도로 동작합니다.

맥에 연결한 단자와 모니터가 표시 중인 입력은 다를 수 있습니다. 현재 입력을 읽을 수 없으면 **최근 요청**만 표시합니다. 미등록 입력은 모델별 후보이며 다른 단자에 신호가 들어오는지 맥에서 전부 확인할 수는 없습니다. 모니터가 비활성 단자의 명령을 받지 않아 복귀하지 않으면 모니터 버튼으로 입력을 선택해 주세요.

**윈도우 설정** — 기본값은 맥 HDMI 1, 윈도우 DP 1입니다. 이미 이 조합을 쓰고 있다면 맥만 업데이트해도 메뉴를 쓸 수 있습니다. 나중에 맥 단자를 바꿀 때 설정을 동기화하려면 윈도우도 한 번 업데이트해 주세요. 윈도우 프로그램은 맥에 연결될 때와 설정이 바뀔 때 맥 입력 코드를 받습니다. 별도로 실행하는 `--to-mac` 시험은 설치 파일의 `ToMac` 기본값을 사용합니다.

맥의 Easy-Switch 번호(`MacChannel`, 기본 1)나 윈도우 모니터 번호(`DisplayIndex`, 기본 0)를 바꾸려면 `install-windows.ps1`을 수정한 뒤 다시 실행해 주세요. 마우스와 키보드에서 맥의 Easy-Switch 번호는 같아야 합니다.

자주 쓰이는 입력 코드는 다음과 같습니다.

| 단자 | 10진수 | 16진수 |
| --- | --- | --- |
| DP1 | `208` | `0xD0` |
| DP2 / USB-C | `209` | `0xD1` |
| USB-C / DP3 | `210` | `0xD2` |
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
2. 맥 미니는 TCP `47110`에서 윈도우와 맥북의 연결을 따로 유지합니다. 맥북 또는 윈도우에 마우스가 도착하면 맥 미니에 `TAKE`를 보냅니다. 맥 미니로 돌아오면 직전에 화면을 넘겨받은 컴퓨터에만 복귀를 요청합니다.
3. 상대 컴퓨터가 DDC/CI 명령(LG 전용 VCP `0xF4`)으로 입력을 바꿉니다.

윈도우가 꺼질 때는 신호를 기다리지 않습니다. 윈도우가 직접 모니터를 맥으로 넘기고, 마우스와 키보드에 Easy-Switch 채널을 바꾸는 HID++ 명령을 보냅니다.

```text
install-mac.sh        맥 메뉴 앱 빌드 및 설치 스크립트
mac/Menu.swift        메뉴 막대 화면과 입력 조합 계산
mac/lgswitch.py       맥의 통신·마우스 감지·모니터 제어
install-windows.ps1   윈도우용 프로그램(C#)과 설치 스크립트
```

## 보안

- 통신에 인증과 암호화가 없습니다. 신뢰할 수 있는 네트워크에서만 사용하고 공유기의 `47110` 포트를 외부에 열지 마세요.
- 같은 네트워크의 다른 기기도 전환 요청과 맥 입력 코드 조회를 할 수 있고 기존 연결을 끊을 수 있습니다. 메뉴 앱은 로컬 파이프를 사용하며 네트워크 포트를 추가로 열지 않습니다.
- 키 입력 내용과 마우스 좌표는 전송하지 않습니다.

## 참고

- 맥에서는 [m1ddc](https://github.com/waydabber/m1ddc)로 모니터를 제어합니다.
- LG 입력 전환 코드와 NVAPI 사용 방식은 [NVapi-write-value-to-monitor](https://github.com/kaleb422/NVapi-write-value-to-monitor)를 참고했습니다.
- Logitech, LG, NVIDIA와 관련 없는 개인 프로젝트입니다.

버그와 제안은 [Issues](https://github.com/itschurry/lg-flow-switch/issues)에 남겨 주세요. 코드 변경은 `develop` 브랜치로 Pull Request를 보내 주세요.

## 라이선스

[MIT](LICENSE) © 2026 itschurry
