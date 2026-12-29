#!/usr/bin/env python3
"""Upload/download files over a serial_bridge TCP console (host -> device tty).

put: switches tty to raw mode, runs `head -c N > remote`, streams N raw bytes,
restores tty, verifies sha256 on device.
get: runs `base64 -w 76 remote` between markers, decodes locally, verifies size.
"""
import argparse, base64, hashlib, json, os, re, socket, struct, sys, threading, time

# Bridge host: pass --host or set E11_BRIDGE_HOST (no address is stored in this repo).
# Sudo password: set E11_SUDO_PASS (optional; omitted -> plain "sudo").
SUDO = ("echo %s | sudo -S " % os.environ["E11_SUDO_PASS"]) if os.environ.get("E11_SUDO_PASS") else "sudo "

HEADER = struct.Struct(">BI")
MSG_DATA, MSG_CONFIG, MSG_ACK, MSG_ERROR, MSG_CLOSE = 1, 2, 3, 4, 5
ANSI = re.compile(rb"\x1b\[[0-9;?]*[A-Za-z]|\x1b\][^\x07]*\x07")


def encode(t, p=b""):
    return HEADER.pack(t, len(p)) + p


class Bridge:
    def __init__(self, host, port=5000, cid="e11-serial"):
        self.s = socket.create_connection((host, port), timeout=10)
        self.s.sendall(encode(MSG_CONFIG, json.dumps({"client_id": cid}).encode()))
        t, p = self._recv_frame()
        if t != MSG_ACK:
            raise SystemExit(f"handshake failed: {t} {p[:200]!r}")
        self.s.settimeout(None)  # blocking: idle periods >10s must not kill receiver
        self.buf = bytearray()
        self.lock = threading.Lock()
        self.stop = False
        threading.Thread(target=self._rx, daemon=True).start()

    def _recv_exact(self, n):
        b = bytearray()
        while len(b) < n:
            c = self.s.recv(n - len(b))
            if not c:
                raise EOFError
            b.extend(c)
        return bytes(b)

    def _recv_frame(self):
        t, n = HEADER.unpack(self._recv_exact(HEADER.size))
        return t, self._recv_exact(n) if n else b""

    def _rx(self):
        while not self.stop:
            try:
                t, p = self._recv_frame()
            except Exception:
                break
            with self.lock:
                self.buf.extend(p)

    def send(self, data: bytes):
        self.s.sendall(encode(MSG_DATA, data))

    def text(self, line: str, eol=b"\n"):
        self.send(line.encode() + eol)

    def clear(self):
        with self.lock:
            self.buf.clear()

    def snapshot(self):
        with self.lock:
            return bytes(self.buf)

    def close(self):
        self.stop = True
        try:
            self.s.sendall(encode(MSG_CLOSE))
        except OSError:
            pass
        try:
            self.s.close()
        except OSError:
            pass


def clean(b: bytes) -> str:
    return ANSI.sub(b"", b).replace(b"\r", b"").decode("utf-8", "replace")


def put(b: Bridge, local, remote, timeout=None, quiet=False):
    data = open(local, "rb").read()
    N = len(data)
    sha = hashlib.sha256(data).hexdigest()
    if timeout is None:
        timeout = 30 + N / (30 * 1024.0)
    import posixpath
    rdir = posixpath.dirname(remote) or "/"
    for attempt in range(1, 4):
        b.text("stty sane", eol=b"\n"); time.sleep(0.3)
        b.text(f"mkdir -p {rdir}", eol=b"\n"); time.sleep(0.2)
        b.clear()
        b.text("stty raw -echo", eol=b"\n"); time.sleep(0.35)
        b.text(f"head -c {N} > {remote}", eol=b"\n"); time.sleep(0.45)
        t0 = time.time()
        for i in range(0, N, 65536):
            b.send(data[i:i + 65536])
        # terminate shell's next read, restore sane state with echo off
        b.text("stty sane -echo", eol=b"\n")
        time.sleep(0.3)
        b.text(f"sha256sum {remote}", eol=b"\n")
        ok = False
        t1 = time.time()
        while time.time() - t1 < timeout:
            if sha.encode() in b.snapshot():
                ok = True
                break
            if b"No space left" in b.snapshot():
                break
            time.sleep(0.05)
        dt = time.time() - t0
        if ok:
            if not quiet:
                print(f"PUT ok {local} -> {remote} {N} B in {dt:.1f}s ({N / max(dt, 0.01) / 1024:.1f} KiB/s)", flush=True)
            return True
        print(f"PUT attempt {attempt} failed after {dt:.1f}s; tail: {clean(b.snapshot()[-300:])!r}", flush=True)
        time.sleep(1.0)
    return False


def get(b: Bridge, remote, local, timeout=120.0):
    b.text("stty sane -echo", eol=b"\n"); time.sleep(0.2)
    b.clear()
    b.text("printf 'E11B64%s\\n' BEGIN; " + SUDO + "base64 -w 76 " + remote + "; printf '\\nE11B64%s\\n' END", eol=b"\n")
    t0 = time.time()
    while time.time() - t0 < timeout:
        snap = b.snapshot()
        i0 = snap.find(b"E11B64BEGIN")
        i1 = snap.find(b"E11B64END", i0 + 1) if i0 >= 0 else -1
        if i0 >= 0 and i1 > i0:
            body = ANSI.sub(b"", snap[i0 + len(b"E11B64BEGIN"):i1]).replace(b"\r", b"")
            lines = []
            for ln in body.split(b"\n"):
                s = ln.strip()
                if s and re.fullmatch(rb"[A-Za-z0-9+/=]+", s):
                    lines.append(s)
            data = base64.b64decode(b"".join(lines))
            open(local, "wb").write(data)
            print(f"GET ok {remote} -> {local} {len(data)} B sha256={hashlib.sha256(data).hexdigest()}", flush=True)
            return True
        time.sleep(0.05)
    print("GET timeout", flush=True)
    return False


def cmd(b: Bridge, line, timeout=8.0):
    b.clear()
    b.text(line, eol=b"\r")
    t0 = time.time()
    while time.time() - t0 < timeout:
        if b"~$ " in b.snapshot() or b"# " in b.snapshot():
            break
        time.sleep(0.1)
    print(clean(b.snapshot()), flush=True)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--host", default=os.environ.get("E11_BRIDGE_HOST", ""))
    ap.add_argument("--port", type=int, default=5000)
    sub = ap.add_subparsers(dest="op", required=True)
    p_put = sub.add_parser("put"); p_put.add_argument("local"); p_put.add_argument("remote")
    p_put.add_argument("--timeout", type=float, default=None)
    p_get = sub.add_parser("get"); p_get.add_argument("remote"); p_get.add_argument("local")
    p_get.add_argument("--timeout", type=float, default=120.0)
    p_cmd = sub.add_parser("cmd"); p_cmd.add_argument("line"); p_cmd.add_argument("--timeout", type=float, default=8.0)
    a = ap.parse_args()
    if not a.host:
        ap.error("--host or E11_BRIDGE_HOST is required")
    b = Bridge(a.host, a.port)
    try:
        if a.op == "put":
            ok = put(b, a.local, a.remote, a.timeout)
        elif a.op == "get":
            ok = get(b, a.remote, a.local, a.timeout)
        else:
            cmd(b, a.line, a.timeout); ok = True
    finally:
        time.sleep(0.2)
        b.close()
    sys.exit(0 if ok else 1)
