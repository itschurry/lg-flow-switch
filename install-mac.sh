#!/bin/bash
# LG 모니터 자동 전환(맥용)을 설치합니다. 지울 때는 뒤에 --uninstall을 붙여 주세요.
set -euo pipefail
DIR="$HOME/.local/share/lgswitch"
PLIST="$HOME/Library/LaunchAgents/local.lgswitch.plist"
LOG="$HOME/Library/Logs/lgswitch.log"
DOMAIN="gui/$(id -u)"

launchctl bootout "$DOMAIN/local.lgswitch" 2>/dev/null || true
if [ "${1:-}" = "--uninstall" ]; then
  rm -f "$PLIST" "$DIR/lgswitch.py"
  echo "삭제했습니다."
  exit 0
fi

[ -x /opt/homebrew/bin/m1ddc ] || { echo "m1ddc가 없습니다. brew install m1ddc를 먼저 실행해 주세요."; exit 1; }
PY="$(xcrun -f python3 2>/dev/null || command -v python3)"

mkdir -p "$DIR" "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
cat > "$DIR/lgswitch.py" <<'PYEOF'
#!/usr/bin/env python3
"""Logi Flow를 따라 LG 모니터 입력을 바꿔 주는 맥용 프로그램입니다.

동작 방식은 다음과 같습니다.
- 마우스 입력이 이 맥에 들어오기 시작하면 윈도우에 "TAKE"를 보냅니다.
- 윈도우가 "TAKE"를 보내오면 m1ddc로 모니터를 윈도우(DP)로 넘깁니다.
마우스 이동 여부만 확인하며, 키 입력이나 좌표는 읽거나 보내지 않습니다.
"""
import ctypes
import socket
import subprocess
import sys
import threading
import time

PORT = 47110
M1DDC = "/opt/homebrew/bin/m1ddc"
TO_WINDOWS = "208"      # DP로 전환하는 LG 전용 코드입니다
POLL = 0.025            # 마우스 확인 간격(초)입니다
HITS = 4                # 이 횟수만큼 움직임이 잡혀야 도착으로 봅니다
WINDOW = 0.5            # 위 횟수를 세는 시간(초)입니다
RESEND = 10.0           # 이만큼 쉬었다가 다시 움직이면 신호를 한 번 더 보냅니다
HOLDOFF = 1.5           # 화면을 넘긴 직후 움직임을 무시하는 시간(초)입니다

_cg = ctypes.CDLL("/System/Library/Frameworks/ApplicationServices.framework/ApplicationServices")


class _Point(ctypes.Structure):
    _fields_ = [("x", ctypes.c_double), ("y", ctypes.c_double)]


_since = _cg.CGEventSourceSecondsSinceLastEventType
_since.restype = ctypes.c_double
_since.argtypes = [ctypes.c_int32, ctypes.c_uint32]
_cg.CGEventCreate.restype = ctypes.c_void_p
_cg.CGEventCreate.argtypes = [ctypes.c_void_p]
_cg.CGEventGetLocation.restype = _Point
_cg.CGEventGetLocation.argtypes = [ctypes.c_void_p]
_cg.CFRelease.restype = None
_cg.CFRelease.argtypes = [ctypes.c_void_p]

MOUSE_EVENTS = (5, 6, 7, 22)    # 이동, 왼쪽 끌기, 오른쪽 끌기, 스크롤입니다
_last_pos = None


def signals():
    """지금 마우스가 움직이고 있다고 알려 준 신호의 이름을 돌려줍니다."""
    global _last_pos
    found = []
    for name, state in (("하드웨어", 1), ("세션", 0)):
        if min(_since(state, e) for e in MOUSE_EVENTS) < POLL * 1.5:
            found.append(name)
    event = _cg.CGEventCreate(None)
    if event:
        p = _cg.CGEventGetLocation(event)
        _cg.CFRelease(event)
        pos = (p.x, p.y)
        if _last_pos is not None and pos != _last_pos:
            found.append("커서")
        _last_pos = pos
    return found


def log(msg):
    print(time.strftime("%m-%d %H:%M:%S"), msg, flush=True)


class Switcher:
    def __init__(self):
        self.lock = threading.Lock()
        self.conn = None
        self.mine = False
        self.ignore_until = 0.0

    def serve(self):
        srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        srv.bind(("0.0.0.0", PORT))
        srv.listen(2)
        log("윈도우 연결을 기다립니다 (포트 %d)" % PORT)
        while True:
            conn, addr = srv.accept()
            with self.lock:
                old, self.conn, self.mine = self.conn, conn, False
            if old:
                old.close()
            log("윈도우가 연결됐습니다: %s" % addr[0])
            threading.Thread(target=self.read, args=(conn,), daemon=True).start()

    def read(self, conn):
        conn.settimeout(15)     # 윈도우가 5초마다 PING을 보냅니다
        buf = b""
        try:
            while True:
                data = conn.recv(64)
                if not data:
                    break
                buf = (buf + data)[-256:]
                while b"\n" in buf:
                    line, buf = buf.split(b"\n", 1)
                    if line == b"PING":
                        conn.sendall(b"PONG\n")
                    elif line == b"TAKE":
                        self.give()
        except OSError:
            pass
        with self.lock:
            if self.conn is conn:
                self.conn, self.mine = None, False
                log("윈도우 연결이 끊겼습니다")
        conn.close()

    def give(self):
        with self.lock:
            self.mine = False
            self.ignore_until = time.monotonic() + HOLDOFF
        try:
            r = subprocess.run([M1DDC, "set", "input-alt", TO_WINDOWS],
                               capture_output=True, text=True, timeout=5)
            log("모니터를 윈도우로 넘겼습니다: %s" % (r.stdout + r.stderr).strip())
        except (OSError, subprocess.SubprocessError) as e:
            log("m1ddc 실행에 실패했습니다: %s" % e)

    def watch(self):
        hits, last_move = [], 0.0
        while True:
            time.sleep(POLL)
            found = signals()
            now = time.monotonic()
            if found:
                if now - last_move > RESEND:
                    # 모니터 버튼으로 직접 바꾼 경우에도 상태가 다시 맞춰지도록 합니다
                    self.mine = False
                last_move = now
            if self.mine or self.conn is None or now < self.ignore_until:
                hits = []
                continue
            if found:
                hits.append(now)
            hits = [t for t in hits if now - t < WINDOW]
            if len(hits) < HITS:
                continue
            hits = []
            with self.lock:
                conn = self.conn
                if conn is None or time.monotonic() < self.ignore_until:
                    continue
                try:
                    conn.sendall(b"TAKE\n")
                    self.mine = True
                    log("마우스가 맥에서 움직여 모니터를 요청했습니다 (신호: %s)" % ", ".join(found or ["-"]))
                except OSError:
                    pass


def check():
    print("5초 동안 마우스를 계속 움직여 주세요.", flush=True)
    counts = {"하드웨어": 0, "세션": 0, "커서": 0}
    end = time.monotonic() + 5
    while time.monotonic() < end:
        time.sleep(POLL)
        for name in signals():
            counts[name] += 1
    print("감지 횟수:", ", ".join("%s %d" % kv for kv in counts.items()))
    print("정상입니다." if max(counts.values()) >= HITS else "마우스를 감지하지 못했습니다.")


if __name__ == "__main__":
    if "--check" in sys.argv:
        check()
        sys.exit()
    s = Switcher()
    threading.Thread(target=s.watch, daemon=True).start()
    s.serve()
PYEOF
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>local.lgswitch</string>
  <key>ProgramArguments</key><array><string>$PY</string><string>$DIR/lgswitch.py</string></array>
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
echo "설치했습니다. 윈도우에서 사용할 맥 주소: $(scutil --get LocalHostName).local"
echo "주소로 연결되지 않으면 이 IP를 사용해 주세요: $(ipconfig getifaddr en0 || ipconfig getifaddr en1 || true)"
PYTHONIOENCODING=utf-8 "$PY" "$DIR/lgswitch.py" --check
tail -n 3 "$LOG" || true
