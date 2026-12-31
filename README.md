<h1 align="center">LG Flow Switch</h1>

<p align="center">
  마우스가 넘어가면 LG 모니터도 따라갑니다.<br>
  Logi Flow로 맥북, 맥 미니, 윈도우 PC를 오가며 모니터 한 대를 함께 씁니다.
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-2ea889" alt="MIT 라이선스"></a>
  <img src="https://img.shields.io/badge/desktop-macOS%20%7C%20Windows-2ea889" alt="macOS와 Windows 지원">
  <img src="https://img.shields.io/badge/monitor-LG-2ea889" alt="LG 모니터">
  <a href="https://github.com/itschurry/lg-flow-switch/tags"><img src="https://img.shields.io/github/v/tag/itschurry/lg-flow-switch?label=release&amp;color=e76c24" alt="최근 릴리스"></a>
</p>

<p align="center">
  <b>한국어</b> · <a href="README.en.md">English</a>
</p>

<p align="center">
  <a href="#핵심-기능">핵심 기능</a> ·
  <a href="#설치">설치</a> ·
  <a href="#시작하기">시작하기</a> ·
  <a href="#메뉴와-단축키">메뉴와 단축키</a> ·
  <a href="#문제-해결">문제 해결</a> ·
  <a href="#보안">보안</a> ·
  <a href="#개발">개발</a>
</p>

![맥 미니 메뉴의 세 장치와 HDMI 1을 고정한 입력 조합 두 가지](docs/images/menu.png)

<p align="center"><sub>예시 데이터를 넣은 macOS 메뉴와 입력 조합 화면 · <a href="https://www.youtube.com/watch?v=fvMw6Ig6auk">맥과 윈도우 전환 영상 보기 (33초)</a></sub></p>

## 핵심 기능

- **마우스를 따라 입력을 바꿉니다.** Logi Flow에서 **맥북 ↔ 맥 미니 ↔ 윈도우 PC** 순서로 배치하면 마우스가 도착한 컴퓨터의 화면이 보입니다. 맥 미니와 윈도우 두 대만 연결해도 됩니다.
- **Logi Flow를 그대로 씁니다.** 마우스·키보드 이동과 복사·붙여넣기는 Flow가 담당합니다. 맥 미니로 돌아온 뒤 마우스를 한동안 멈췄다가 다시 움직여도 같은 입력을 재요청하지 않습니다.
- **맥 미니에서 장치를 관리합니다.** 최대 5대를 등록하고, 입력이 겹치지 않는 조합을 비교합니다. 콘솔처럼 Flow를 쓰지 않는 장치도 메뉴에서 선택할 수 있습니다.
- **윈도우를 끄면 맥 미니로 돌아옵니다.** 종료하거나 재시작하기 전에 모니터를 넘깁니다. Logi Bolt 수신기에 연결한 마우스와 키보드도 함께 전환할 수 있습니다.

### 기기별 지원

| 기기 | 모니터 연결 예시 | 동작 |
| --- | --- | --- |
| 맥 미니 | HDMI 1 | 메뉴 막대에서 장치와 입력을 관리하고 두 컴퓨터의 연결을 받습니다. |
| 윈도우 PC | DP 1 | 맥 미니와 자동 전환하고 종료 시 맥 미니로 넘깁니다. |
| 맥북 1대 (선택) | USB-C / DP 2 | 맥 미니와 자동 전환합니다. 메뉴 없이 백그라운드에서 실행됩니다. |
| 그 밖의 PC·노트북·콘솔 | 남는 단자 | 맥 미니 메뉴에서 수동으로 전환합니다. 별도 설치는 필요 없습니다. |

macOS에 LG HDR 4K로 표시되는 모니터, MX Master 3S, MX Mechanical Mini로 확인했습니다. 맥북은 덮개를 닫은 상태에서도 전환됐고, 재부팅 후 로그인하면 다시 연결됐습니다. 설치 프로그램과 메뉴는 한국어로 표시됩니다.

## 설치

먼저 Logi Flow에서 마우스가 컴퓨터 사이를 오가는지 확인해 주세요.

| 구분 | 필요한 환경 |
| --- | --- |
| 모니터 | LG 전용 입력 전환 코드(`0xF4`)를 지원하는 외장 모니터 한 대, DDC/CI 켜짐 |
| 마우스·키보드 | Logi Flow 지원 마우스, 키보드도 함께 전환하려면 Flow와 Easy-Switch를 지원하는 키보드 |
| 맥 미니·맥북 | Apple Silicon, Xcode 명령줄 도구(Swift·Python 3), [Homebrew](https://brew.sh/), [m1ddc](https://github.com/waydabber/m1ddc) |
| 윈도우 PC | 64비트 윈도우 10 이상, NVIDIA 그래픽카드와 드라이버 |
| 네트워크 | 윈도우와 맥북에서 각각 맥 미니의 TCP `47110`에 접속할 수 있는 신뢰할 수 있는 네트워크 |

<details open>
<summary><b>1. 맥 미니</b> · 터미널</summary>

```bash
brew install m1ddc
git clone https://github.com/itschurry/lg-flow-switch.git
cd lg-flow-switch
bash install-mac.sh
```

안내가 나오면 5초 동안 마우스를 움직여 주세요. 메뉴 막대에 모니터 아이콘이 나타납니다. 설치 화면에 표시된 맥 미니의 호스트 이름이나 IP 주소를 다음 단계에서 사용합니다.

**유선과 Wi-Fi를 함께 쓰는 경우** 맥 미니의 두 주소를 각각 사용할 수 있습니다. 예를 들어 윈도우는 유선 주소 `192.168.1.10`으로, 맥북은 Wi-Fi 주소 `192.168.2.10`으로 접속합니다. 맥 미니의 **시스템 설정 → 네트워크**에서 각 연결의 IP 주소를 확인해 주세요.

</details>

<details open>
<summary><b>2. 윈도우 PC</b> · 설치 파일</summary>

[LG-Flow-Switch-Setup-x64.exe](https://github.com/itschurry/lg-flow-switch/releases/latest/download/LG-Flow-Switch-Setup-x64.exe)를 받아 실행하고, 윈도우에서 접속할 수 있는 **맥 미니의 주소**를 입력해 주세요. 관리자 권한은 필요 없으며 로그인할 때 자동으로 실행됩니다. 공인 서명이 없어 SmartScreen 경고가 나오면 **추가 정보 → 실행**을 눌러 주세요.

소스에서 직접 빌드하려면 저장소를 받아 `powershell -ExecutionPolicy Bypass -File .\install-windows.ps1`을 실행합니다.

</details>

<details>
<summary><b>3. 맥북 추가 (선택)</b> · 터미널</summary>

맥 미니 메뉴의 **미등록 입력**에서 맥북을 연결한 단자 옆 **＋**를 누르고 종류를 **맥북**으로 저장해 주세요. 이미 **노트북**으로 등록했다면 연필을 눌러 종류를 바꿉니다. **노트북**은 수동 전환용입니다.

맥북에서 아래 명령을 실행합니다. `192.168.2.10`은 맥북에서 접속할 수 있는 **맥 미니의 주소**로 바꿔 주세요.

```bash
brew install m1ddc
git clone https://github.com/itschurry/lg-flow-switch.git
cd lg-flow-switch
bash install-mac.sh --macbook 192.168.2.10
```

</details>

<details>
<summary><b>업데이트와 제거</b></summary>

맥에서는 저장소 폴더에서 `git pull --ff-only`를 실행한 뒤 해당 기기의 설치 명령을 다시 실행합니다. 맥북에서는 `--macbook`과 맥 미니 주소를 꼭 넣어 주세요. 설치할 때는 `install-mac.sh` 옆에 `mac/` 폴더가 있어야 합니다. 윈도우에서는 새 설치 파일을 받아 실행합니다.

윈도우에서는 **설정 → 앱 → 설치된 앱**에서 제거합니다. 맥에서는 소스 폴더에서 아래 명령을 실행합니다. 맥 미니의 장치 설정은 `~/.local/share/lgswitch/devices.json`에 남습니다.

```bash
# 맥 미니와 맥북에서 각각 실행합니다.
bash install-mac.sh --uninstall
```

```powershell
# 윈도우에서 install-windows.ps1로 설치했을 때만 실행합니다.
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1 -Uninstall
```

</details>

## 시작하기

1. **연결을 확인합니다.** 맥 미니의 모니터 아이콘을 누릅니다. **윈도우 연결됨**을 확인합니다. 맥북을 추가했다면 **맥북 연결됨**도 표시됩니다.
2. **케이블과 입력을 맞춥니다.** 맥 미니의 기본값은 HDMI 1, 윈도우는 DP 1입니다. 다른 단자를 쓴다면 장치 옆 연필을 누르세요. 이미 사용 중인 단자를 선택하면 두 장치의 입력을 맞바꿉니다.
3. **양방향으로 시험합니다.** Logi Flow에서 맥 미니를 가운데 두고 **Flow 자동 전환**을 켭니다. 맥 미니에서 한쪽으로 마우스를 넘겼다가 돌아온 뒤 반대쪽도 확인해 주세요.

<details>
<summary><b>윈도우 종료 시 전환 시험</b></summary>

마우스와 키보드를 모두 윈도우의 Logi Bolt 수신기에 연결하고 두 장치에서 맥 미니의 Easy-Switch 번호를 같게 맞춰 주세요. 아래 명령은 PC를 종료하지 않고 모니터와 입력 장치를 즉시 넘깁니다.

```powershell
& "$env:LOCALAPPDATA\LgSwitch\LgSwitch.exe" --to-mac
```

실행 중인 윈도우 프로그램은 연결할 때와 설정을 저장할 때 맥 미니의 입력 코드를 받습니다. 별도 실행하는 `--to-mac` 시험은 `windows/LgSwitch.cs`의 `ToMac` 값(기본 HDMI 1)을 사용합니다. Easy-Switch 번호(`MacChannel`, 기본 1)나 모니터 번호(`DisplayIndex`, 기본 0)를 바꾸려면 같은 파일을 수정한 뒤 다시 설치합니다.

</details>

## 메뉴와 단축키

| 맥 미니에서 할 일 | 방법 |
| --- | --- |
| 화면 전환 | **등록 장치**에서 장치 이름을 누릅니다. |
| 장치 추가·제거 | **미등록 입력 → ＋**로 추가합니다. 추가한 장치는 **연필 → 등록 해제**로 지웁니다. |
| 입력 조합 비교 | **입력 조합**에서 감지한 맥 입력을 고정하고 **계산에 포함할 입력**에서 없는 단자를 제외합니다. 저장할 때 화면은 바뀌지 않습니다. |
| 자동 전환 일시 정지 | **Flow 자동 전환**을 끄거나 수동 장치를 선택합니다. 맥 미니·맥북·윈도우를 선택하면 다시 켜집니다. |
| 맥 미니로 복귀 | 맥 미니에 연결된 키보드에서 `⌃⌥⌘M`(Control + Option + Command + M)을 누릅니다. |

**미등록 입력**은 모델별 입력 코드 후보입니다. 연결된 모든 신호를 감지한 목록은 아닙니다. 모니터가 현재 입력을 알려 주지 않으면 **최근 요청**으로 마지막 전환 명령을 표시합니다.

<details>
<summary><b>LG 입력 코드</b></summary>

| 단자 | 10진수 | 16진수 |
| --- | --- | --- |
| HDMI 1 | `144` | `0x90` |
| HDMI 2 | `145` | `0x91` |
| DP 1 | `208` | `0xD0` |
| USB-C / DP 2 | `209` | `0xD1` |
| USB-C / DP 3 | `210` | `0xD2` |

</details>

## 문제 해결

| 증상 | 확인할 내용 |
| --- | --- |
| 마우스만 넘어갑니다 | 모니터의 DDC/CI, **Flow 자동 전환**, 장치별 단자를 확인하세요. 맥북의 종류는 **맥북**이어야 합니다. |
| `No route to host`가 표시됩니다 | 로그의 마지막 줄과 현재 연결 상태를 확인하세요. 계속 연결 대기 중이면 해당 기기에서 접속할 수 있는 맥 미니 주소로 다시 설치합니다. |
| 맥북이 잠든 뒤 전환되지 않습니다 | 맥북을 깨우고 로그인한 뒤 Flow 연결을 확인하세요. 입력을 바꿀 때 앱이 맥북을 강제로 재우지는 않습니다. |
| 복귀 단축키가 듣지 않거나 로그인 화면이 안 보입니다 | 모니터 버튼으로 입력을 고르고 마우스·키보드는 Easy-Switch로 연결하세요. 앱은 로그인 후 실행됩니다. |
| 윈도우 종료 시 전환되지 않습니다 | 강제 종료나 정전 시에는 명령을 보낼 수 없습니다. 절전 중인 마우스·키보드는 전환 명령을 놓칠 수 있습니다. |

```bash
# 맥 미니 또는 맥북에서 최근 기록을 확인합니다.
tail -n 20 ~/Library/Logs/lgswitch.log
```

```powershell
# 윈도우에서 최근 기록을 확인합니다.
Get-Content "$env:LOCALAPPDATA\LgSwitch\lgswitch.log" -Encoding UTF8 -Tail 20
```

## 보안

- TCP `47110` 통신에는 인증과 암호화가 없습니다. 신뢰하는 네트워크에서만 사용하고 공유기에서 이 포트를 외부에 열지 마세요.
- 네트워크에 접근할 수 있는 기기는 전환을 요청하거나 맥 미니 입력 코드를 조회하고 기존 연결을 끊을 수 있습니다.
- LG Flow Switch는 키 입력 내용과 마우스 좌표를 전송하지 않습니다. 메뉴와 백그라운드 프로그램은 로컬 파이프로 통신합니다.

## 개발

일부 LG 모니터는 현재 표시 중인 입력에서 보낸 명령만 받습니다. 마우스가 도착한 컴퓨터가 `TAKE`를 보내면 떠나는 컴퓨터가 DDC/CI로 입력을 바꿉니다. 맥 미니는 두 연결을 따로 유지합니다. 마우스가 맥 미니에 돌아오면 직전에 화면을 넘겨받은 컴퓨터에만 복귀를 요청합니다.

맥에서는 [m1ddc](https://github.com/waydabber/m1ddc), 윈도우에서는 NVIDIA NVAPI를 사용합니다. 윈도우 종료 시에는 HID++로 Easy-Switch 채널을 바꿉니다. LG 입력 코드와 NVAPI 사용법은 [NVapi-write-value-to-monitor](https://github.com/kaleb422/NVapi-write-value-to-monitor)를 참고했습니다.

```text
install-mac.sh        맥 미니 메뉴 빌드와 두 맥의 로그인 항목 설치
mac/Menu.swift        메뉴 막대 화면과 입력 조합 계산
mac/lgswitch.py       마우스 감지, 기기 간 통신, 모니터 제어
mac/test_lgswitch.py  입력 설정과 자동 전환 테스트
install-windows.ps1   윈도우 PC에서 직접 빌드해 설치하는 스크립트
windows/LgSwitch.cs   윈도우용 C# 프로그램
windows/setup.nsi     윈도우 설치 프로그램
```

```bash
# 맥의 저장소 최상위 폴더에서 실행합니다.
python3 -B -m unittest discover -s mac -v
xcrun swiftc -typecheck mac/Menu.swift
```

윈도우 설치 파일은 맥의 도커에서 만듭니다. 결과는 `dist/LG-Flow-Switch-Setup-x64.exe`이며, 동작은 실제 윈도우 PC에서 확인합니다.

```bash
colima start
./scripts/build-windows.sh
```

버그와 제안은 [Issues](https://github.com/itschurry/lg-flow-switch/issues)에 남겨 주세요. 코드 변경은 `develop` 브랜치로 Pull Request를 보내 주세요.

## 라이선스

[MIT](LICENSE) © 2026 itschurry

Logitech, LG, NVIDIA와 관련 없는 개인 프로젝트입니다.
