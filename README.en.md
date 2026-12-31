<h1 align="center">LG Flow Switch</h1>

<p align="center">
  Your LG monitor follows your mouse.<br>
  Share one display across a MacBook, a Mac mini and a Windows PC with Logi Flow.
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-2ea889" alt="MIT license"></a>
  <img src="https://img.shields.io/badge/desktop-macOS%20%7C%20Windows-2ea889" alt="macOS and Windows">
  <img src="https://img.shields.io/badge/monitor-LG-2ea889" alt="LG monitors">
  <a href="https://github.com/itschurry/lg-flow-switch/tags"><img src="https://img.shields.io/github/v/tag/itschurry/lg-flow-switch?label=release&amp;color=e76c24" alt="Latest release"></a>
</p>

<p align="center">
  <a href="README.md">한국어</a> · <b>English</b>
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#installation">Installation</a> ·
  <a href="#getting-started">Getting started</a> ·
  <a href="#menu-and-shortcuts">Menu and shortcuts</a> ·
  <a href="#troubleshooting">Troubleshooting</a> ·
  <a href="#security">Security</a> ·
  <a href="#development">Development</a>
</p>

![Three devices in the Mac mini menu and two possible input assignments with HDMI 1 locked](docs/images/menu.png)

<p align="center"><sub>The macOS menu and input assignments with sample data · <a href="https://www.youtube.com/watch?v=fvMw6Ig6auk">Watch the Mac and Windows demo (33 seconds)</a></sub></p>

## Features

- **Switch inputs with your mouse.** Arrange Logi Flow as **MacBook ↔ Mac mini ↔ Windows PC**. The display switches to the computer the mouse moves to. You can also use just the Mac mini and Windows PC.
- **Keep using Logi Flow.** Flow handles the mouse, keyboard and shared clipboard. Once you return to the Mac mini, moving the mouse after a pause does not trigger another input switch.
- **Manage devices from the Mac mini.** Register up to five devices and compare input assignments without conflicts. Select a console or other device manually from the menu.
- **Return to the Mac mini when Windows shuts down.** Windows switches the monitor before it shuts down or restarts. It can also hand over a mouse and keyboard connected through a Logi Bolt receiver.

### Device support

| Device | Example input | Role |
| --- | --- | --- |
| Mac mini | HDMI 1 | Hosts the menu and accepts connections from the other two computers. |
| Windows PC | DP 1 | Switches automatically with the Mac mini and hands the display back on shutdown. |
| One MacBook (optional) | USB-C / DP 2 | Switches automatically with the Mac mini. Runs in the background without a menu. |
| Other PC, laptop or console | Spare port | Select it manually in the Mac mini menu. No installation required. |

Tested with a monitor that macOS identifies as LG HDR 4K, an MX Master 3S and an MX Mechanical Mini. The MacBook switched with the lid closed and reconnected after a restart and sign-in. The app and installer prompts are in Korean.

## Installation

These commands use the `develop` branch, which includes the menu and MacBook support. First, check that Logi Flow moves the mouse between computers.

| Component | Requirements |
| --- | --- |
| Monitor | One external LG display with DDC/CI enabled and support for LG input switching via `0xF4` |
| Mouse and keyboard | A Logi Flow mouse and, for keyboard switching, a keyboard that supports Flow and Easy-Switch |
| Mac mini and MacBook | Apple Silicon, Xcode Command Line Tools (Swift and Python 3), [Homebrew](https://brew.sh/) and [m1ddc](https://github.com/waydabber/m1ddc) |
| Windows PC | NVIDIA graphics card and driver, PowerShell |
| Network | A trusted network where Windows and the MacBook can each reach the Mac mini on TCP port `47110` |

<details open>
<summary><b>1. Mac mini</b> · Terminal</summary>

```bash
brew install m1ddc
git clone -b develop https://github.com/itschurry/lg-flow-switch.git
cd lg-flow-switch
bash install-mac.sh
```

Move the mouse for five seconds when prompted. A display icon appears in the menu bar. Note the Mac mini hostname or IP address printed by the installer for the next step.

**Using Ethernet and Wi-Fi together?** Each computer can connect to a different address on the same Mac mini. For example, Windows could use the Ethernet address `192.168.1.10` and the MacBook could use the Wi-Fi address `192.168.2.10`. Check each connection under **System Settings → Network** on the Mac mini.

</details>

<details open>
<summary><b>2. Windows PC</b> · PowerShell</summary>

Extract the [source ZIP](https://github.com/itschurry/lg-flow-switch/archive/refs/heads/develop.zip). Run the following in the folder containing `install-windows.ps1`. Keep the `windows/` folder next to it.

```powershell
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1
```

At the 맥 주소 prompt, enter the **Mac mini hostname or IP address** that Windows can reach. The installer builds the app with the C# compiler included in Windows and registers it to run at sign-in.

</details>

<details>
<summary><b>3. Add a MacBook (optional)</b> · Terminal</summary>

In the Mac mini menu, click **＋** next to the MacBook port under **미등록 입력** (unassigned inputs). Set the type to **맥북** (MacBook) and save. If you previously chose **노트북** (manual laptop), click the pencil to change it.

Run these commands on the MacBook. Replace `192.168.2.10` with the **Mac mini address** reachable from the MacBook.

```bash
brew install m1ddc
git clone -b develop https://github.com/itschurry/lg-flow-switch.git
cd lg-flow-switch
bash install-mac.sh --macbook 192.168.2.10
```

</details>

<details>
<summary><b>Update or uninstall</b></summary>

On each Mac, run `git pull --ff-only` in the repository and rerun the installer for that computer. Include `--macbook` and the Mac mini address on the MacBook. Keep the `mac/` folder alongside `install-mac.sh`. On Windows, download a fresh ZIP and repeat the installation.

To uninstall, run the appropriate command in the source folder on each computer. The Mac mini keeps your device assignments in `~/.local/share/lgswitch/devices.json`.

```bash
# Run on the Mac mini and MacBook separately.
bash install-mac.sh --uninstall
```

```powershell
# Run on Windows.
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1 -Uninstall
```

</details>

## Getting started

1. **Check the connections.** Click the display icon on the Mac mini. Look for **윈도우 연결됨** (Windows connected) and, if applicable, **맥북 연결됨** (MacBook connected).
2. **Match the ports to your cables.** The defaults are HDMI 1 for the Mac mini and DP 1 for Windows. Use the pencil to edit a device. Choosing an occupied input swaps the two assignments.
3. **Try both directions.** Put the Mac mini in the middle in Logi Flow and enable **Flow 자동 전환** (automatic switching). Move the mouse to one side, return to the Mac mini, then try the other side.

<details>
<summary><b>Test the Windows shutdown handover</b></summary>

Connect both the mouse and keyboard to Windows through the Logi Bolt receiver. Use the same Easy-Switch number for the Mac mini on both devices. This command immediately requests the handover of the display, mouse and keyboard without shutting down Windows.

```powershell
& "$env:LOCALAPPDATA\LgSwitch\LgSwitch.exe" --to-mac
```

The running Windows app receives the Mac mini input code on connection and when you save settings. The standalone `--to-mac` test uses `ToMac` in `windows/LgSwitch.cs` (HDMI 1 by default). To change the Easy-Switch number (`MacChannel`, default 1) or monitor index (`DisplayIndex`, default 0), edit the same file and reinstall.

</details>

## Menu and shortcuts

| On the Mac mini | How |
| --- | --- |
| Switch inputs | Click a device name under **등록 장치** (registered devices). |
| Add or remove a device | Use **미등록 입력 → ＋** to add a device. Use the pencil and **등록 해제** to remove a device you added. |
| Compare assignments | Open **입력 조합**, lock the detected Mac input and exclude missing ports under **계산에 포함할 입력**. Saving does not switch the screen. |
| Pause automatic switching | Turn off **Flow 자동 전환** or select a manual device. Selecting the Mac mini, MacBook or Windows PC turns it back on. |
| Return to the Mac mini | Press `⌃⌥⌘M` (Control + Option + Command + M) on a keyboard connected to the Mac mini. |

**미등록 입력** lists possible input codes across monitor models. The Mac cannot detect a live signal on every port. If the monitor does not report the current input, **최근 요청** marks the last requested input.

<details>
<summary><b>LG input codes</b></summary>

| Port | Decimal | Hex |
| --- | --- | --- |
| HDMI 1 | `144` | `0x90` |
| HDMI 2 | `145` | `0x91` |
| DP 1 | `208` | `0xD0` |
| USB-C / DP 2 | `209` | `0xD1` |
| USB-C / DP 3 | `210` | `0xD2` |

</details>

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| The mouse moves but the screen stays put | Check DDC/CI on the monitor, **Flow 자동 전환** in the menu and each port assignment. Set the MacBook type to **맥북**. |
| You see `No route to host` | Check the latest log entry and current connection status. If still disconnected, rerun the affected client's installer with a reachable Mac mini address. |
| Switching stops after the MacBook sleeps | Wake the MacBook, sign in and check Flow. The app does not put the MacBook to sleep when switching inputs. |
| The return shortcut has no effect or you cannot see the sign-in screen | Use the monitor's input button and the Easy-Switch buttons on your mouse and keyboard. The app starts after sign-in. |
| Windows shuts down without handing over | A power loss or forced shutdown can prevent handover. Sleeping peripherals can miss the command. |

```bash
# Check recent entries on either Mac.
tail -n 20 ~/Library/Logs/lgswitch.log
```

```powershell
# Check recent entries on Windows.
Get-Content "$env:LOCALAPPDATA\LgSwitch\lgswitch.log" -Encoding UTF8 -Tail 20
```

## Security

- TCP port `47110` has no authentication or encryption. Use trusted networks and keep this port closed to the internet.
- A network peer can request a switch, query the Mac mini input code or displace an existing connection.
- LG Flow Switch does not transmit keystrokes or mouse coordinates. The menu communicates with the background process through local pipes.

## Development

Some LG monitors only accept commands from the active input. The destination sends `TAKE` and the computer you are leaving changes the input over DDC/CI. The Mac mini keeps the two connections separate and directs a return request to the computer it last handed the display to.

The Macs use [m1ddc](https://github.com/waydabber/m1ddc) and Windows uses NVIDIA NVAPI. Windows sends HID++ commands to change Easy-Switch channels on shutdown. The LG input codes and NVAPI implementation draw on [NVapi-write-value-to-monitor](https://github.com/kaleb422/NVapi-write-value-to-monitor).

```text
install-mac.sh        Menu build and login setup for both Macs
mac/Menu.swift        Menu bar interface and input assignments
mac/lgswitch.py       Mouse detection, connections and monitor control
mac/test_lgswitch.py  Input and switching tests
install-windows.ps1   Builds and installs on the Windows PC
windows/LgSwitch.cs   Windows C# program
windows/setup.nsi     Windows installer
```

```bash
# Run from the repository root on macOS.
python3 -B -m unittest discover -s mac -v
xcrun swiftc -typecheck mac/Menu.swift
```

Build the Windows installer with Docker on macOS. The result is `dist/LG-Flow-Switch-Setup-x64.exe`. Test it on a real Windows PC.

```bash
colima start
./scripts/build-windows.sh
```

Report bugs and suggestions in [Issues](https://github.com/itschurry/lg-flow-switch/issues). Open pull requests against `develop`.

## License

[MIT](LICENSE) © 2026 itschurry

This personal project is independent of Logitech, LG and NVIDIA.
