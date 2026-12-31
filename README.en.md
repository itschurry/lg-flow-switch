<h1 align="center">lg-flow-switch</h1>

<p align="center">
  <b>Your monitor follows your mouse.</b><br>
  Switches an LG monitor's input automatically when Logi Flow moves you between a Mac and a Windows PC.
</p>

<p align="center">
  <a href="https://github.com/itschurry/lg-flow-switch/tags"><img src="https://img.shields.io/github/v/tag/itschurry/lg-flow-switch?label=version&amp;color=e76c24" alt="Latest version"></a>
  <img src="https://img.shields.io/badge/desktop-macOS%20%7C%20Windows-2ea889" alt="Desktop: macOS and Windows">
  <img src="https://img.shields.io/badge/monitor-LG-2ea889" alt="Monitor: LG">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-2ea889" alt="License: MIT"></a>
</p>

<p align="center">
  <a href="README.md">한국어</a> · <b>English</b>
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#requirements">Requirements</a> ·
  <a href="#install">Install</a> ·
  <a href="#configuration">Configuration</a> ·
  <a href="#troubleshooting">Troubleshooting</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="#security">Security</a>
</p>

[![A Mac and a Windows PC sharing one monitor, with the mouse detected on the Windows side](docs/images/demo.jpg)](https://www.youtube.com/watch?v=fvMw6Ig6auk)

<p align="center"><sub>Click the image for a <a href="https://www.youtube.com/watch?v=fvMw6Ig6auk">33-second video</a>. The video, installers and logs are in Korean.</sub></p>

## Features

- **Mac menu bar** — Register PCs, laptops or consoles, compare input assignments and select a device. The interface is in Korean.
- **Automatic input switching** — The monitor changes to whichever computer the mouse moves to.
- **Back to the Mac on shutdown** — When Windows shuts down or restarts, it first hands the monitor, mouse and keyboard to the Mac.
- **Works with Logi Flow** — Keep Flow turned on. Shared copy and paste still works.
- **Unaffected by mouse sleep** — The screen stays put when the mouse goes to sleep.
- **Starts at login** — Runs in the background on each computer.

## Requirements

Flow switches one monitor between a Mac mini and Windows, with an optional MacBook on the other side of the Mac mini. You can select additional devices manually.

| Item | Requirement |
| --- | --- |
| Mac | Apple Silicon with Xcode Command Line Tools (Swift and Python 3), HDMI 1 by default |
| Windows PC | NVIDIA graphics card, connected to the monitor over DisplayPort |
| Monitor | LG model that supports the LG input switching code (`0xF4`), with DDC/CI turned on |
| Mouse and keyboard | Logitech devices that support Logi Flow and Easy-Switch |
| Network | Windows and the MacBook can each reach the Mac mini on TCP 47110 |

To hand over the mouse and keyboard on shutdown, both must be connected to the Windows PC through a **Logi Bolt receiver**.

Tested with a monitor that macOS reports as "LG HDR 4K", an MX Master 3S and an MX Mechanical Mini. Other monitors may use different input codes.

## Install

Install on the Mac first, then on Windows.

**1. Mac**

```bash
brew install m1ddc
git clone -b develop https://github.com/itschurry/lg-flow-switch.git
cd lg-flow-switch
bash install-mac.sh
```

Move the mouse for five seconds when prompted. Note the Mac address the installer prints (맥 주소). You need it on Windows.

**2. Windows** (PowerShell)

Download and extract the [source ZIP](https://github.com/itschurry/lg-flow-switch/archive/refs/heads/develop.zip), then run this in the extracted folder.

```powershell
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1
```

Enter the Mac address from step 1 when asked. The program is built on your PC with the C# compiler included in Windows.

**3. Optional MacBook**

1. In the Mac mini menu, set the device type to **맥북** for the MacBook input. Use the pencil to change an existing manual laptop (노트북). One MacBook can switch automatically.
2. Arrange Logi Flow as **MacBook ↔ Mac mini ↔ Windows** and check mouse movement in both directions.
3. On the Apple Silicon MacBook, replace the example address with the Mac mini address reachable from the MacBook. If the Mac mini uses both Ethernet and Wi-Fi, each client can use a different address.

```bash
brew install m1ddc
git clone -b develop https://github.com/itschurry/lg-flow-switch.git
cd lg-flow-switch
bash install-mac.sh --macbook 192.168.1.10
```

The MacBook runs without a menu. Check for 맥북 연결됨 and 윈도우 연결됨 in the Mac mini menu. Include `--macbook` and the address when updating the MacBook. Both Macs use the same uninstall command and log path.

**4. Check**

Move the mouse to the other computer and check that the monitor follows. You can test the shutdown handover without turning Windows off.

```powershell
& "$env:LOCALAPPDATA\LgSwitch\LgSwitch.exe" --to-mac
```

**Updating:** Download the new version and run the same install commands again.

<details>
<summary><b>Uninstall</b></summary>

Mac:

```bash
bash install-mac.sh --uninstall
```

Windows:

```powershell
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1 -Uninstall
```

</details>

## Configuration

Click the **display icon** in the Mac menu bar. Keep the `mac/` directory next to the installer when you install or update.

- Select a device to request its input. Use the pencil to edit the name or port. Selecting an occupied input swaps the two assignments.
- Use **+** under 미등록 입력 to register an extra PC, laptop or console. To remove it, click the pencil and choose 등록 해제. The app stores up to five assignments in `~/.local/share/lgswitch/devices.json` and keeps them across reinstalls and uninstall.
- Open **입력 조합** to see all assignments without duplicate input codes. You can lock the Mac to the detected HDMI port and exclude inputs your monitor lacks. Saving does not switch the screen.
- Choosing a manual device pauses Flow switching. Choose the Mac mini, MacBook or Windows PC or press **Control + Option + Command + M** on the Mac to request the Mac input and resume Flow. Windows shutdown handover is independent of the Flow toggle.

The app checks the Mac connection and reads the monitor's selected input when available. 최근 요청 means the last request. Unassigned codes are model-dependent candidates. The Mac cannot check the live signal on every port. Some monitors ignore commands on inactive inputs. Use the monitor's input button if the shortcut has no effect.

**Windows settings** — The defaults are HDMI 1 for the Mac and DP 1 for Windows. If you already use those ports, update only the Mac to add the menu. To sync future Mac port changes, update Windows once. The connected Windows app requests the Mac input code at connection time and receives changes while running. The standalone `--to-mac` test uses the installer's `ToMac` default.

To change the Mac's Easy-Switch number (`MacChannel`, default 1) or Windows display number (`DisplayIndex`, default 0), edit `install-windows.ps1` and rerun it. The mouse and keyboard must use the same Easy-Switch number for the Mac.

Common input codes:

| Port | Decimal | Hex |
| --- | --- | --- |
| DP1 | `208` | `0xD0` |
| DP2 / USB-C | `209` | `0xD1` |
| USB-C / DP3 | `210` | `0xD2` |
| HDMI1 | `144` | `0x90` |
| HDMI2 | `145` | `0x91` |

## Troubleshooting

| Problem | Solution |
| --- | --- |
| Windows cannot connect to the Mac | The Mac's IP address may have changed. Run the Windows installer again and enter the new address. |
| The Windows sign-in screen does not appear after startup | The program starts after you sign in. Change the input with the monitor's buttons, and use Easy-Switch to connect the mouse and keyboard to Windows. |
| The mouse or keyboard stays behind after Windows shuts down | A device that was asleep may miss the command. Select the Mac with its Easy-Switch button. |
| Nothing switches when Windows turns off | The handover cannot run if you hold the power button, lose power or hit a blue screen. |

For anything else, check the logs.

```bash
# Mac
tail -n 20 ~/Library/Logs/lgswitch.log
```

```powershell
# Windows
Get-Content "$env:LOCALAPPDATA\LgSwitch\lgswitch.log" -Encoding UTF8 -Tail 20
```

## How it works

Some LG monitors only accept commands from the input currently on screen, so the computer you are leaving hands the monitor over.

1. The computer the mouse arrives at detects movement.
2. The Mac mini maintains separate Windows and MacBook connections on TCP port `47110`. A client sends `TAKE` when the mouse arrives. On return, the Mac mini contacts only the computer it last handed the display to.
3. The other computer switches the input with a DDC/CI command (LG-specific VCP `0xF4`).

On shutdown, Windows does not wait for a signal. It switches the monitor to the Mac itself, then sends the mouse and keyboard an HID++ command to change their Easy-Switch channel.

```text
install-mac.sh        Mac installer and menu build
mac/Menu.swift        Menu bar interface and input assignments
mac/lgswitch.py       Mac connection, mouse and monitor control
install-windows.ps1   Windows program (C#) and installer
```

## Security

- Connections have no authentication or encryption. Use trusted networks and keep port `47110` closed to the internet.
- A network peer can request a monitor switch, query the Mac input code or displace the current connection. The menu uses local pipes and opens no additional network port.
- Keystrokes and mouse coordinates are never sent.

## Credits

- [m1ddc](https://github.com/waydabber/m1ddc) controls the monitor on the Mac.
- The LG input codes and NVAPI usage are based on [NVapi-write-value-to-monitor](https://github.com/kaleb422/NVapi-write-value-to-monitor).
- This is a personal project and is not affiliated with Logitech, LG or NVIDIA.

Report bugs and suggestions in [Issues](https://github.com/itschurry/lg-flow-switch/issues). Open pull requests against `develop`.

## License

[MIT](LICENSE) © 2026 itschurry
