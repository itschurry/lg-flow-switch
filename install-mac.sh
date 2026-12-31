#!/bin/bash
# LG 모니터 자동 전환(맥용)을 설치합니다. 지울 때는 뒤에 --uninstall을 붙여 주세요.
set -euo pipefail
DIR="$HOME/.local/share/lgswitch"
PLIST="$HOME/Library/LaunchAgents/local.lgswitch.plist"
LOG="$HOME/Library/Logs/lgswitch.log"
DOMAIN="gui/$(id -u)"

SOURCE="$(cd "$(dirname "$0")" && pwd)/mac"
if [ "${1:-}" = "--uninstall" ]; then
  launchctl bootout "$DOMAIN/local.lgswitch" 2>/dev/null || true
  rm -f "$PLIST" "$DIR/lgswitch.py" "$DIR/LG Flow Switch"
  echo "삭제했습니다."
  exit 0
fi

ARGS=""
if [ "${1:-}" = "--macbook" ]; then
  if [ "$#" -ne 2 ] || ! [[ "$2" =~ ^[A-Za-z0-9.-]+$ ]]; then
    echo "맥 미니의 주소를 지정해 주세요. 예) bash install-mac.sh --macbook 192.168.1.10"
    exit 1
  fi
  ARGS="<string>--macbook</string><string>$2</string>"
elif [ "$#" -ne 0 ]; then
  echo "설치 옵션을 확인해 주세요."
  exit 1
fi

[ -x /opt/homebrew/bin/m1ddc ] || { echo "m1ddc가 없습니다. brew install m1ddc를 먼저 실행해 주세요."; exit 1; }
PY="$(xcrun -f python3 2>/dev/null || command -v python3)"

mkdir -p "$DIR" "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
# 빌드가 끝날 때까지 기존 자동 전환을 유지합니다.
if [ -z "$ARGS" ]; then
  xcrun swiftc -O "$SOURCE/Menu.swift" -o "$DIR/LG Flow Switch.new"
fi
"$PY" -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' "$SOURCE/lgswitch.py"
launchctl bootout "$DOMAIN/local.lgswitch" 2>/dev/null || true
if [ -z "$ARGS" ]; then mv "$DIR/LG Flow Switch.new" "$DIR/LG Flow Switch"; fi
install -m 644 "$SOURCE/lgswitch.py" "$DIR/lgswitch.py"
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>local.lgswitch</string>
  <key>ProgramArguments</key><array><string>$PY</string><string>$DIR/lgswitch.py</string>$ARGS</array>
  <key>EnvironmentVariables</key><dict><key>PYTHONIOENCODING</key><string>utf-8</string></dict>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>ProcessType</key><string>Interactive</string>
  <key>StandardOutPath</key><string>$LOG</string>
  <key>StandardErrorPath</key><string>$LOG</string>
</dict></plist>
EOF
sleep 1
launchctl bootstrap "$DOMAIN" "$PLIST"
sleep 2
if [ -n "$ARGS" ]; then
  echo "맥북에 설치했습니다. 맥 미니 메뉴에서 맥북 연결 상태를 확인해 주세요."
  tail -n 3 "$LOG"
  exit 0
fi
echo "설치했습니다. 메뉴 막대의 모니터 아이콘을 눌러 주세요."
echo "윈도우에서 사용할 맥 주소: $(scutil --get LocalHostName).local"
echo "주소로 연결되지 않으면 이 IP를 사용해 주세요: $(ipconfig getifaddr en0 || ipconfig getifaddr en1 || true)"
PYTHONIOENCODING=utf-8 "$PY" "$DIR/lgswitch.py" --check
tail -n 3 "$LOG" || true
