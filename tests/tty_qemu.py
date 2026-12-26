"""Drive the Damascus TTY through QEMU's virtual PS/2 keyboard."""
import json
from pathlib import Path
import socket
import subprocess
import sys
import tempfile
import time


def wait_for(check, deadline=15, description="guest output"):
    until = time.monotonic() + deadline
    while time.monotonic() < until:
        if check():
            return
        time.sleep(0.05)
    raise AssertionError(f"Timed out waiting for {description}")


class Guest:
    def __init__(self, connection, serial, screen, debug):
        self.stream = connection.makefile("rwb")
        self.serial = serial
        self.screen = screen
        self.debug = debug
        greeting = json.loads(self.stream.readline())
        assert "QMP" in greeting, greeting
        self.command("qmp_capabilities")

    def command(self, name, **arguments):
        request = {"execute": name, "arguments": arguments}
        self.stream.write(json.dumps(request).encode() + b"\n")
        self.stream.flush()
        while True:
            line = self.stream.readline()
            if not line:
                raise RuntimeError("QEMU closed QMP")
            reply = json.loads(line)
            if "event" not in reply:
                break
        if "error" in reply:
            raise RuntimeError(reply["error"])
        return reply["return"]

    def type(self, text):
        aliases = {" ": "spc", "\n": "ret", "\b": "backspace"}
        for ch in text:
            key = aliases.get(ch, ch.lower())
            codes = ["shift", key] if ch.isupper() else [key]
            self.command("send-key", keys=[{"type": "qcode", "data": code}
                                           for code in codes],
                         **{"hold-time": 35})
            time.sleep(0.09)

    def expect_serial(self, expected, after=0, timeout=15):
        wait_for(lambda: expected in self.serial.read_bytes()[after:],
                 deadline=timeout, description=repr(expected))

    def pixels(self, expectations):
        self.command("screendump", filename=str(self.screen))
        raw = self.screen.read_bytes()
        magic, dimensions, depth, image = raw.split(b"\n", 3)
        assert magic == b"P6" and depth == b"255", raw[:64]
        width, height = map(int, dimensions.split())
        return all(
            x < width and y < height and image[(y * width + x) * 3:(y * width + x) * 3 + 3] == color
            for x, y, color in expectations
        )


def verify(guest):
    foreground = bytes.fromhex("aaaaaa")
    background = bytes.fromhex("000000")
    prompt = b"damascus:~# "
    guest.expect_serial(b"Damascus tty1\r\n\r\n" + prompt, timeout=45)
    wait_for(lambda: guest.pixels([(1, 1, foreground), (7, 1, background),
                                  (96, 32, foreground), (103, 47, foreground)]),
             description="tty1 banner and 8×16 block cursor")
    guest.type("help\n")
    guest.expect_serial(b"help clear echo\r\n" + prompt)
    guest.type("echo Zx\ba\n")
    guest.expect_serial(b"Zx\x08 \x08a\r\nZa\r\n" + prompt)

    after = guest.serial.stat().st_size
    guest.type("echo " + "a" * 76 + "\bZ\n")
    expected_line = b"a" * 74 + b"Z"
    guest.expect_serial(b"\r\n" + expected_line + b"\r\n" + prompt, after=after)

    for _ in range(14):
        guest.type("echo scan\n")
    wait_for(lambda: guest.serial.read_bytes().count(b"\r\nscan\r\n" + prompt) == 14,
             description="fourteen echoed lines")
    # Row zero now starts with a scrolled prompt's lowercase d.
    wait_for(lambda: guest.pixels([(1, 1, background), (5, 1, foreground),
                                   (96, 384, foreground), (103, 399, foreground)]),
             description="scrolled prompt and bottom-row block cursor")

    guest.type("clear\n")
    guest.expect_serial(b"clear\r\n" + prompt)
    wait_for(lambda: guest.pixels([(5, 1, foreground), (96, 0, foreground),
                                  (96, 384, background), (240, 16, background)]),
             description="cleared screen with prompt and cursor")

    after = guest.serial.stat().st_size
    guest.type("panic\n")
    guest.expect_serial(b"PANIC: CPU FAULT\r\n", after=after)
    wait_for(lambda: guest.debug.read_bytes() == b"P",
             description="exception panic marker")
    panic_background = bytes.fromhex("8c1620")
    wait_for(lambda: guest.pixels([(1, 1, foreground), (7, 1, panic_background)]),
             description="panic banner on the framebuffer")
    print("Verified framebuffer glyphs, cursor, scrolling, IRQ keyboard, shell and panic")


def main(output, command):
    output = Path(output).resolve()
    with tempfile.TemporaryDirectory(prefix="damascus-qmp-") as temporary:
        qmp = Path(temporary) / "socket"
        serial = output / "tty-serial.log"
        screen = output / "tty-screen.ppm"
        debug = output / "tty-debug.log"
        for path in (serial, screen, debug):
            path.unlink(missing_ok=True)
        with subprocess.Popen(command + [
            "-display", "none", "-serial", f"file:{serial}",
            "-debugcon", f"file:{debug}", "-qmp", f"unix:{qmp},server=on,wait=off",
        ]) as process:
            try:
                wait_for(qmp.exists, description="QMP socket")
                with socket.socket(socket.AF_UNIX) as connection:
                    connection.settimeout(10)
                    connection.connect(str(qmp))
                    verify(Guest(connection, serial, screen, debug))
            finally:
                if process.poll() is None:
                    process.terminate()
                    try:
                        process.wait(timeout=5)
                    except subprocess.TimeoutExpired:
                        process.kill()
                        process.wait()


if __name__ == "__main__":
    assert sys.argv[2] == "--", "usage: tty_qemu.py OUTPUT_DIR -- QEMU ..."
    main(sys.argv[1], sys.argv[3:])
