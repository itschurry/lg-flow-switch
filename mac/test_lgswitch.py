"""맥에서 실제 입력을 바꾸지 않고 실행하는 테스트입니다."""
import select
import socket
import time
import tempfile
import threading
import unittest
from pathlib import Path
from unittest.mock import patch

import lgswitch as lg


class SwitchTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        config = patch.object(lg, "CONFIG", Path(directory.name) / "devices.json")
        config.start()
        self.addCleanup(config.stop)
        output = patch.object(lg, "output", return_value="[1] LG HDR 4K (uuid)")
        self.output = output.start()
        self.addCleanup(output.stop)
        self.s = lg.Switcher()

    def test_extra_device(self):
        devices = lg.DEFAULTS + [dict(kind="console", name="게임기", port=145)]
        self.s.command(dict(action="save", devices=devices))
        self.assertEqual(lg.Switcher().devices, devices)
        self.output.assert_not_called()
        self.s.command(dict(action="switch", port=145))
        self.output.assert_called_with(lg.M1DDC, "set", "input-alt", "145")
        self.assertFalse(self.s.flow)
        self.s.connections["windows"] = obj = object()
        self.s.switch("windows", obj)
        self.assertEqual(self.s.last, 145)
        self.s.command(dict(action="switch", port=144))
        self.assertTrue(self.s.flow)
        self.s.command(dict(action="save", devices=lg.DEFAULTS))
        self.assertEqual(lg.Switcher().devices, lg.DEFAULTS)

    def test_invalid(self):
        for name, port in [("  ", 145), ("mac MINI", 145), ("게임기", 144), ("게임기", 220)]:
            with self.assertRaises(ValueError):
                self.s.command(dict(action="save", devices=lg.DEFAULTS + [
                    dict(kind="console", name=name, port=port)]))
        with self.assertRaises(ValueError):
            self.s.command(dict(action="switch", port=145))
        self.output.assert_not_called()
        self.assertFalse(lg.CONFIG.exists())

    def test_no_unintended_switch(self):
        self.output.return_value = "[1] LG (a)\n[2] LG (b)"
        self.s.switch(1)
        self.output.assert_called_once_with(lg.M1DDC, "display", "list")
        self.assertIsNone(self.s.last)
        self.assertTrue(self.s.error)

    def test_peer(self):
        conn, peer = socket.socketpair()
        with peer:
            peer.settimeout(2)
            reader = threading.Thread(target=self.s.read, args=(conn, "windows.test"))
            reader.start()
            peer.sendall(b"PING\n")
            self.assertEqual(peer.recv(64), b"PONG\n")
            peer.sendall(b"PORT?\n")
            self.assertEqual(peer.recv(64), b"PORT 144\n")
            self.s.command(dict(action="save", devices=[
                dict(lg.DEFAULTS[0], port=209), dict(lg.DEFAULTS[1], port=145)]))
            self.assertEqual(peer.recv(64), b"PORT 209\n")
            peer.sendall(b"TAKE\nPING\n")
            self.assertEqual(peer.recv(64), b"PONG\n")
            self.output.assert_called_with(lg.M1DDC, "set", "input-alt", "145")
        reader.join(2)
        self.assertNotIn("windows", self.s.connections)

    def test_mouse_return(self):
        conn, peer = socket.socketpair()
        self.s.connections["windows"] = conn
        with conn, peer, patch.object(lg, "signals", side_effect=[["커서"]] * lg.HITS):
            peer.settimeout(1)
            movement = next(lg.arrivals())
            with patch.object(lg, "arrivals", return_value=iter([movement])):
                self.s.watch()
            self.assertEqual(peer.recv(64), b"TAKE\n")
            self.assertEqual(self.s.last, 144)
            self.output.assert_not_called()

    def connect(self, role):
        conn, peer = socket.socketpair()
        peer.settimeout(2)
        reader = threading.Thread(target=self.s.read, args=(conn, role + ".test"))
        reader.start()
        self.addCleanup(reader.join, 2)
        self.addCleanup(peer.close)
        if role == "macbook":
            peer.sendall(b"MACBOOK\n")
            self.assertEqual(peer.recv(64), b"PING\n")
            peer.sendall(b"PONG\n")
        else:
            peer.sendall(b"PING\n")
            self.assertEqual(peer.recv(64), b"PONG\n")
        return peer

    def return_to_mini(self):
        with patch.object(lg, "arrivals", return_value=iter([(self.s.ignore_until + 1, False, ["커서"])])):
            self.s.watch()

    def test_three_computers(self):
        self.s.devices = lg.DEFAULTS + [dict(kind="macbook", name="MacBook", port=209)]
        win = self.connect("windows")
        book = self.connect("macbook")
        for peer, other, port, command in [(book, win, "209", b"TAKE 144\n"),
                                           (win, book, "208", b"TAKE\n"),
                                           (book, win, "209", b"TAKE 144\n")]:
            peer.sendall(b"TAKE\nPING\n")
            self.assertEqual(peer.recv(64), b"PONG\n")
            self.output.assert_called_with(lg.M1DDC, "set", "input-alt", port)
            self.return_to_mini()
            self.assertEqual(peer.recv(64), command)
            self.assertFalse(select.select([other], [], [], 0)[0])
        self.assertEqual(len(self.s.connections), 2)
        self.s.command(dict(action="flow"))
        book.sendall(b"TAKE\nPING\n")
        self.assertEqual(book.recv(64), b"PONG\n")
        self.assertEqual(self.s.last, 144)

    def test_idle_mouse_does_not_switch_again(self):
        self.s.devices = lg.DEFAULTS + [dict(kind="macbook", name="MacBook", port=209)]
        for role, request in (("macbook", b"TAKE 144\n"), ("windows", b"TAKE\n")):
            with self.subTest(role=role):
                peer = self.connect(role)
                peer.sendall(b"TAKE\nPING\n")
                self.assertEqual(peer.recv(64), b"PONG\n")
                # 이전 맥북 프로그램이 쉬었다가 다시 보낸 요청도 무시합니다.
                self.output.reset_mock()
                if role == "macbook":
                    peer.sendall(b"TAKE\nPING\n")
                    self.assertEqual(peer.recv(64), b"PONG\n")
                    self.output.assert_not_called()
                self.return_to_mini()
                self.assertEqual(peer.recv(64), request)
                # 맥 미니에 복귀한 뒤 11초, 1분, 5분 후의 움직임을 재현합니다.
                moves = [(self.s.ignore_until + t, True, ["커서"]) for t in (12, 61, 301)]
                with patch.object(lg, "arrivals", return_value=iter(moves)):
                    self.s.watch()
                self.assertFalse(select.select([peer], [], [], 0)[0])
                self.output.assert_not_called()
                peer.sendall(b"TAKE\nPING\n")
                self.assertEqual(peer.recv(64), b"PONG\n")
                self.output.assert_called_with(lg.M1DDC, "set", "input-alt",
                                               "209" if role == "macbook" else "208")

    def test_book_client(self):
        conn, server = socket.socketpair()
        server.settimeout(2)
        with patch.object(lg.socket, "create_connection", return_value=conn), server, \
                patch.object(lg, "arrivals", return_value=iter([(time.monotonic(), True, [])])):
            worker = threading.Thread(target=lg.macbook, args=("mini.test",))
            worker.start()
            with server.makefile("rb") as stream:
                self.assertEqual(stream.readline(), b"MACBOOK\n")
                self.assertEqual(stream.readline(), b"TAKE\n")
                server.sendall(b"PING\nTAKE 144\nTAKE 999\n")
                self.assertEqual(stream.readline(), b"PONG\n")
                self.assertEqual(stream.readline(), b"ERROR\n")
                self.output.assert_called_with(lg.M1DDC, "set", "input-alt", "144")
            server.shutdown(socket.SHUT_WR)
            worker.join(2)
            self.assertFalse(worker.is_alive())

    def test_macbook_registration(self):
        book = self.connect("macbook")
        book.sendall(b"TAKE\nPING\n")
        self.assertEqual(book.recv(64), b"PONG\n")
        self.output.assert_not_called()
        self.assertTrue(self.s.error)
        with self.assertRaises(ValueError):
            lg.validate(lg.DEFAULTS + [dict(kind="macbook", name="A", port=209),
                                       dict(kind="macbook", name="B", port=210)])

    def test_hdmi(self):
        for address, port in [(0x10, 144), (0x20, 145), (0x21, None)]:
            block = bytearray(128)
            block[:10] = bytes([2, 3, 10, 0, 0x65, 3, 12, 0, address, 0])
            block[-1] = -sum(block) % 256
            self.assertEqual(lg.hdmi_port(bytes(128) + block), port)
            block[-1] ^= 1
            self.assertIsNone(lg.hdmi_port(bytes(128) + block))
