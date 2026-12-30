# lg-flow-switch

Logi Flow로 마우스가 다른 컴퓨터로 넘어가면 LG 모니터의 입력 소스도 함께 바꿔 주는 작은 도구입니다. 맥 한 대와 윈도우 PC 한 대가 모니터 하나를 같이 쓰는 환경을 위해 만들었습니다.

[소개 영상 보기 (33초)](https://www.youtube.com/watch?v=fvMw6Ig6auk)

- Logi Flow를 켜 둔 채로 사용합니다. 복사·붙여넣기 공유도 그대로 동작합니다.
- 마우스가 절전에 들어가도 화면이 넘어가지 않습니다.
- 윈도우를 종료하거나 재시작하면 꺼지기 전에 화면과 마우스, 키보드를 맥으로 넘깁니다.
- 윈도우 프로그램은 설치할 때 윈도우 기본 C# 컴파일러로 그 PC에서 직접 빌드합니다.

## 동작 방식

일부 LG 모니터는 현재 표시 중인 입력에서 온 명령만 받습니다. 그래서 떠나는 쪽 컴퓨터가 모니터를 넘겨줍니다.

1. 마우스가 도착한 컴퓨터가 움직임을 감지합니다.
2. 같은 네트워크의 상대 컴퓨터에 `TAKE` 신호를 보냅니다.
3. 상대 컴퓨터가 DDC/CI 명령(LG 전용 VCP `0xF4`)으로 입력을 전환합니다.

맥이 TCP 47110 포트에서 기다리고 윈도우가 접속합니다.

윈도우가 종료되거나 재시작될 때는 `TAKE` 신호 없이 윈도우가 직접 모니터를 맥으로 넘기고, Logi Bolt 수신기로 마우스와 키보드의 Easy-Switch 채널도 맥으로 바꿉니다. 전원 버튼을 길게 누르거나 정전·블루스크린으로 꺼지면 넘기지 못합니다. 다시 켰을 때 로그인 화면이 보이지 않으면 모니터 버튼으로 입력을 바꾸고, 마우스와 키보드는 Easy-Switch 버튼으로 윈도우에 연결해 주세요. 꺼질 때 절전 상태였던 장치는 넘어가지 않을 수 있습니다.

## 필요한 것

| 구분 | 조건 |
| --- | --- |
| 맥 | Apple Silicon, [m1ddc](https://github.com/waydabber/m1ddc), 모니터와 USB-C로 연결 |
| 윈도우 | NVIDIA 그래픽카드, 모니터와 DP로 연결 |
| 마우스·키보드 | Easy-Switch를 지원하는 로지텍 제품, 종료할 때 함께 넘기려면 윈도우에 Logi Bolt 수신기로 연결 |
| 모니터 | LG 전용 입력 전환 코드(`0xF4`)를 지원하고 DDC/CI가 켜진 제품 |
| 네트워크 | 두 컴퓨터가 같은 네트워크에 연결 |

맥에서 "LG HDR 4K"로 표시되는 모니터 한 대로만 확인했습니다. 다른 모델은 코드가 다를 수 있습니다.

## 설치

### 1. 맥

```bash
brew install m1ddc
bash install-mac.sh
```

설치가 끝나면 윈도우에서 입력할 맥 주소가 표시됩니다.

### 2. 윈도우

```powershell
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1
```

맥 주소를 물으면 1번에서 표시된 주소를 입력해 주세요. 두 프로그램 모두 로그인할 때 자동으로 실행됩니다.

## 입력 코드 바꾸기

모니터를 다른 단자에 연결했다면 설치하기 전에 아래 값을 고쳐 주세요. 자주 쓰이는 값은 DP1 `208`(0xD0), DP2/USB-C `209`(0xD1), USB-C `210`(0xD2), HDMI1 `144`(0x90), HDMI2 `145`(0x91)입니다.

- 맥에서 윈도우로: `install-mac.sh`의 `TO_WINDOWS`
- 윈도우에서 맥으로: `install-windows.ps1`의 `ToMac`

마우스와 키보드에서 맥이 Easy-Switch 1번이 아니라면 `install-windows.ps1`의 `MacChannel`도 고쳐 주세요. 두 장치 모두 같은 번호여야 합니다.

## 문제가 생기면

```bash
# 맥 기록을 확인합니다
tail -n 20 ~/Library/Logs/lgswitch.log
```

```powershell
# 윈도우 기록을 확인합니다
Get-Content "$env:LOCALAPPDATA\LgSwitch\lgswitch.log" -Encoding UTF8 -Tail 20
```

맥의 IP가 바뀌어 연결되지 않으면 윈도우 설치를 다시 실행하고 새 주소를 입력해 주세요.

윈도우를 끄지 않고 모니터와 마우스, 키보드가 모두 넘어가는지 시험할 수 있습니다.

```powershell
& "$env:LOCALAPPDATA\LgSwitch\LgSwitch.exe" --to-mac
```

## 삭제

```bash
bash install-mac.sh --uninstall
```

```powershell
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1 -Uninstall
```

## 보안 참고

통신에 인증과 암호화가 없습니다. 같은 네트워크의 다른 기기가 할 수 있는 일은 모니터 입력을 바꾸는 것뿐이지만, 신뢰할 수 있는 네트워크에서만 사용해 주세요. 키 입력 내용과 마우스 좌표는 전송하지 않습니다.

## 참고

- LG 입력 전환 코드와 NVAPI 사용 방식은 [NVapi-write-value-to-monitor](https://github.com/kaleb422/NVapi-write-value-to-monitor)를 참고했습니다.
- Logitech, LG, NVIDIA와 관련 없는 개인 프로젝트입니다.

## 라이선스

[MIT](LICENSE)
