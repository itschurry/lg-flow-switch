#!/usr/bin/env python3
"""Logi Flow를 따라 LG 모니터 입력을 바꿔 주는 맥용 프로그램입니다.

맥 미니가 윈도우와 맥북의 연결을 따로 관리합니다.
마우스가 도착한 컴퓨터가 전환을 요청하며 키 입력이나 좌표는 보내지 않습니다.
"""
import ctypes
import json
from pathlib import Path
import plistlib
import re
import socket
import subprocess
import sys
import threading
import time

PORT = 47110
M1DDC = "/opt/homebrew/bin/m1ddc"
DIR = Path(__file__).resolve().parent
CONFIG = DIR / "devices.json"
PORTS = (144, 145, 208, 209, 210)
DEFAULTS = [
    {"kind": "mac", "name": "Mac mini", "port": 144},
    {"kind": "windows", "name": "Windows PC", "port": 208},
]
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


def validate(devices):
    if not isinstance(devices, list) or not 2 <= len(devices) <= len(PORTS):
        raise ValueError("장치는 2대부터 5대까지 등록할 수 있습니다.")
    used, names = set(), set()
    for i, device in enumerate(devices):
        kinds = (DEFAULTS[i]["kind"],) if i < 2 else ("pc", "laptop", "macbook", "console", "other")
        if not isinstance(device, dict) or device.get("kind") not in kinds:
            raise ValueError("장치 종류를 확인해 주세요.")
        port, name = device.get("port"), device.get("name")
        if type(port) is not int or port not in PORTS or port in used:
            raise ValueError("지원하는 입력을 장치마다 다르게 지정해 주세요.")
        if (not isinstance(name, str) or not 1 <= len(name.strip()) <= 32
                or not name.isprintable() or name.strip().casefold() in names):
            raise ValueError("장치 이름은 중복 없이 1~32자로 입력해 주세요.")
        used.add(port)
        names.add(name.strip().casefold())
    if sum(d["kind"] == "macbook" for d in devices) > 1:
        raise ValueError("자동 전환용 맥북은 한 대만 등록해 주세요.")
    return devices


def hdmi_port(edid):
    """HDMI 확장 블록에서 모니터와 직접 연결된 경우의 물리 주소를 읽습니다."""
    for start in range(128, len(edid), 128):
        ext = edid[start:start + 128]
        if len(ext) != 128 or sum(ext) % 256 or ext[0] != 2 or not 4 <= ext[2] <= 127:
            continue
        i = 4
        while i < ext[2]:
            tag, size = divmod(ext[i], 32)
            i += 1
            if i + size > ext[2]:
                break
            if tag == 3 and size >= 5 and ext[i:i+3] == bytes.fromhex("030c00"):
                return {b"\x10\x00": 144, b"\x20\x00": 145}.get(ext[i+3:i+5])
            i += size


def output(*args):
    r = subprocess.run(args, capture_output=True, text=True, timeout=5)
    if r.returncode:
        raise ValueError((r.stderr or r.stdout).strip() or "명령 실행에 실패했습니다.")
    return r.stdout.strip()


def display_name():
    entries = re.findall(r"^\[\d+\] (.+) \([^)]+\)", output(M1DDC, "display", "list"), re.M)
    if len(entries) != 1:
        raise ValueError("외장 모니터 한 대를 연결해 주세요. 감지한 수는 %d대입니다." % len(entries))
    return entries[0]


def monitor():
    name = display_name()
    data = output("/usr/sbin/ioreg", "-ar", "-c", "IOPortTransportStateDisplayPort")
    sources = [x for x in plistlib.loads(data.encode())
               if x.get("Active") and x.get("ProductName") == name]
    detected = None
    if len(sources) == 1 and sources[0].get("ParentBuiltInPortTypeDescription") == "HDMI":
        detected = hdmi_port(sources[0].get("EDID", b""))
    return name, detected


def write_input(port):
    if port not in PORTS:
        raise ValueError("지원하지 않는 모니터 입력입니다.")
    display_name()
    return output(M1DDC, "set", "input-alt", str(port))


def arrivals():
    """양쪽 맥에서 같은 기준으로 마우스 도착을 판단합니다."""
    hits, last_move = [], 0.0
    fresh = True
    while True:
        time.sleep(POLL)
        found = signals()
        if not found:
            continue
        now = time.monotonic()
        if now - last_move > RESEND:
            fresh = True
        last_move = now
        hits = [t for t in hits if now - t < WINDOW]
        hits.append(now)
        if len(hits) >= HITS:
            yield hits[0], fresh, found
            fresh = False
            hits = []


def lines(conn):
    """한 줄의 최대 길이를 제한하고 패킷 경계와 무관하게 읽습니다."""
    with conn.makefile("rb") as stream:
        while True:
            line = stream.readline(65)
            if not line or not line.endswith(b"\n"):
                return
            yield line[:-1]


def macbook(host):
    # 맥북에서도 마우스를 받고, 맥 미니로 돌아갈 때는 맥북이 직접 화면을 넘깁니다.
    with socket.create_connection((host, PORT), timeout=15) as conn:
        conn.sendall(b"MACBOOK\n")
        log("맥 미니에 연결됐습니다. %s" % host)
        lock = threading.Lock()
        mine = False
        ignore_until = 0.0

        def watch():
            nonlocal mine
            try:
                for start, fresh, _ in arrivals():
                    with lock:
                        if start < ignore_until or (mine and not fresh):
                            continue
                        conn.sendall(b"TAKE\n")
                        mine = True
                        log("마우스가 맥북에 도착해 화면을 요청했습니다.")
            except OSError as e:
                log("맥북 전환 요청에 실패했습니다. %s" % e)

        threading.Thread(target=watch, daemon=True).start()
        for line in lines(conn):
            if line == b"PING":
                with lock:
                    conn.sendall(b"PONG\n")
            elif line.startswith(b"TAKE "):
                with lock:
                    try:
                        result = write_input(int(line[5:]))
                        log("맥 미니 입력을 요청했습니다. %s" % result)
                    except (OSError, ValueError, subprocess.SubprocessError) as e:
                        log("맥 미니 전환에 실패했습니다. %s" % e)
                        conn.sendall(b"ERROR\n")
                    mine = False
                    ignore_until = time.monotonic() + HOLDOFF
        log("맥 미니 연결이 끊겼습니다.")


class Switcher:
    def __init__(self):
        self.lock = threading.RLock()
        self.ddc = threading.Lock()
        self.connections = {}
        self.source = None
        self.mine = False
        self.ignore_until = 0.0
        self.menu = None
        self.devices = validate(json.loads(CONFIG.read_text())) if CONFIG.exists() else DEFAULTS
        self.flow = True
        self.addresses = {}
        self.sync = False
        self.last = None
        self.error = ""
        self.display = ""
        self.detected = None
        self.scan_error = ""
        self.active = None
        self.read_error = ""

    def publish(self, reply=""):
        with self.lock:
            if self.menu:
                state = dict(devices=self.devices, flow=self.flow, sync=self.sync,
                             peer=self.addresses.get("windows", ""), book=self.addresses.get("macbook", ""),
                             last=self.last, error=self.error, display=self.display,
                             detected=self.detected, scanError=self.scan_error, reply=reply,
                             active=self.active, readError=self.read_error)
                self.menu.stdin.write(json.dumps(state) + "\n")
                self.menu.stdin.flush()

    def serve(self, srv):
        log("윈도우와 맥북 연결을 기다립니다 (포트 %d)" % PORT)
        while True:
            conn, addr = srv.accept()
            threading.Thread(target=self.read, args=(conn, addr[0]), daemon=True).start()

    def send_port(self):
        self.connections["windows"].sendall(("PORT %d\n" % self.devices[0]["port"]).encode())

    def read(self, conn, address):
        conn.settimeout(15)
        role = None
        try:
            for line in lines(conn):
                with self.lock:
                    if role is None:
                        # 기존 윈도우 프로그램은 첫 줄에 PING 또는 PORT?를 보냅니다.
                        if line not in (b"MACBOOK", b"PING", b"PORT?", b"TAKE"):
                            return
                        role = "macbook" if line == b"MACBOOK" else "windows"
                        old = self.connections.get(role)
                        if old:
                            try:
                                old.shutdown(socket.SHUT_RDWR)
                            except OSError:
                                pass
                        self.connections[role] = conn
                        self.addresses[role] = address
                        if role == "windows":
                            self.sync = False
                        log("%s 연결이 열렸습니다. %s" % (role, address))
                        self.publish()
                        if role == "macbook":
                            threading.Thread(target=self.ping_book, args=(conn,), daemon=True).start()
                            continue
                    if self.connections.get(role) is not conn:
                        return
                    if line == b"PING":
                        conn.sendall(b"PONG\n")
                    elif line == b"PORT?" and role == "windows":
                        self.sync = True
                        self.send_port()
                        self.publish()
                    elif line == b"ERROR" and role == "macbook":
                        self.error = "맥북에서 화면을 넘기지 못했습니다. 맥북의 lgswitch.log를 확인해 주세요."
                        self.last = None
                        log(self.error)
                        self.publish()
                if line == b"TAKE":
                    self.switch(role, conn)
        except OSError as e:
            log("연결 오류가 발생했습니다. %s" % e)
        finally:
            with self.lock:
                if self.connections.get(role) is conn:
                    del self.connections[role]
                    del self.addresses[role]
                    if role == "windows":
                        self.sync = False
                    self.publish()
                    log("%s 연결이 끊겼습니다." % role)
            conn.close()

    def ping_book(self, conn):
        while True:
            with self.lock:
                if self.connections.get("macbook") is not conn:
                    return
                try:
                    conn.sendall(b"PING\n")
                except OSError:
                    return
            time.sleep(5)

    def switch(self, target, sender=None):
        with self.ddc:
            with self.lock:
                if sender:
                    if self.connections.get(target) is not sender or not self.flow:
                        return
                    device = next((d for d in self.devices if d["kind"] == target), None)
                    if not device:
                        self.error = "장치 편집에서 종류를 맥북으로 지정해 주세요."
                        self.publish()
                        return
                    if self.source == target and not self.mine and target == "macbook":
                        return
                else:
                    device = self.devices[target]
                self.ignore_until = float("inf")
                self.error = ""
            try:
                result = write_input(device["port"])
                log("%s 입력을 요청했습니다. %s" % (device["name"], result))
                with self.lock:
                    self.last = device["port"]
                    self.active = None
                    self.source = device["kind"]
                    self.mine = self.source == "mac"
                    if not sender:
                        self.flow = self.source in ("windows", "mac", "macbook")
            except (OSError, subprocess.SubprocessError, ValueError) as e:
                self.error = "입력 전환에 실패했습니다. %s" % e
                log(self.error)
            finally:
                with self.lock:
                    self.ignore_until = time.monotonic() + HOLDOFF
                    self.publish("" if sender else "switch")

    def watch(self):
        for start, fresh, found in arrivals():
            with self.lock:
                if not self.flow or start < self.ignore_until or (self.mine and not fresh):
                    continue
                # 복귀 요청은 화면을 넘겨받았던 컴퓨터 한 대에만 보냅니다.
                role = self.source
                if role is None and len(self.connections) == 1:
                    role = next(iter(self.connections))
                conn = self.connections.get(role)
                if conn is None:
                    continue
                port = self.devices[0]["port"]
                try:
                    conn.sendall(("TAKE %d\n" % port).encode() if role == "macbook" else b"TAKE\n")
                    self.mine = True
                    self.active = None
                    self.source = role
                    self.last = port if role == "macbook" or self.sync or port == 144 else None
                    self.error = ""
                    log("맥 미니로 복귀를 요청했습니다. %s (%s)" % (role, ", ".join(found)))
                    self.publish()
                except OSError as e:
                    log("맥 미니 복귀 요청에 실패했습니다. %s" % e)

    def command(self, request):
        action = request["action"]
        if action == "scan":
            self.active, self.read_error = None, ""
            try:
                with self.ddc:
                    self.display, self.detected = monitor()
                    try:
                        code = int(output(M1DDC, "get", "input"))
                        self.active = {15: "DP 1", 16: "DP 2", 17: "HDMI 1", 18: "HDMI 2", 27: "USB-C"}.get(code)
                        if not self.active:
                            self.read_error = "모니터가 입력 번호 %d을 반환했습니다." % code
                    except (OSError, ValueError, subprocess.SubprocessError) as e:
                        self.read_error = str(e)
                self.scan_error = ""
            except (ValueError, OSError, subprocess.SubprocessError, plistlib.InvalidFileException) as e:
                self.display, self.detected, self.scan_error = "", None, str(e)
        elif action == "switch":
            index = next((i for i, d in enumerate(self.devices) if d["port"] == request["port"]), None)
            if index is None:
                raise ValueError("등록된 장치를 선택해 주세요.")
            return self.switch(index)
        elif action == "flow":
            with self.lock:
                self.flow = not self.flow
                self.mine = False
                self.error = ""
        elif action == "save":
            devices = validate(request["devices"])
            with self.ddc, self.lock:
                temp = CONFIG.with_suffix(".tmp")
                temp.write_text(json.dumps(devices, ensure_ascii=False, indent=2) + "\n")
                temp.replace(CONFIG)
                self.devices = devices
                self.error = ""
                if self.sync:
                    self.send_port()
        else:
            raise ValueError("알 수 없는 명령입니다.")
        self.publish(action)

    def run(self):
        srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        srv.bind(("0.0.0.0", PORT))
        srv.listen(2)
        # 메뉴 앱과는 로컬 파이프로만 통신합니다.
        self.menu = subprocess.Popen([DIR / "LG Flow Switch"], stdin=subprocess.PIPE,
                                     stdout=subprocess.PIPE, text=True, encoding="utf-8")
        self.publish()
        threading.Thread(target=self.watch, daemon=True).start()
        threading.Thread(target=self.serve, args=(srv,), daemon=True).start()
        for line in self.menu.stdout:
            try:
                self.command(json.loads(line))
            except (OSError, ValueError, KeyError) as e:
                self.error = str(e)
                log(self.error)
                self.publish("error")
        sys.exit(self.menu.wait())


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
    if len(sys.argv) == 3 and sys.argv[1] == "--macbook":
        macbook(sys.argv[2])
    else:
        Switcher().run()
