"""Exercise the migration bridge on loopback, without opening a serial port."""
import re
import runpy
import tempfile
from pathlib import Path
from urllib.request import build_opener, ProxyHandler


class FakePort:
    def __init__(self, clear=False):
        self.clear = clear

    def write(self, data):
        line = data.decode()
        assert not any(word in line for word in ("cal-left4", "cal-right4", " > check"))
        assert "sha256sum -c" in line
        if self.clear:
            assert "resume_left" not in line and "calibration=1 &&" in line
        else:
            assert "resume_left=-37" in line
        self.token = re.search("echo OK([0-9a-f]+)", line)[1]
        url = re.search("http://127.0.0.1:[0-9]+/[0-9a-f]+", line)[0]
        with build_opener(ProxyHandler({})).open(url, timeout=3) as resp:
            assert resp.read() == b"test module"

    def readline(self):
        if self.clear:
            return (f"OK{self.token} offset=0 left=0 right=0 low=0 high=0 "
                    "remaining=384 stopped=0\r\n").encode()
        return (f"OK{self.token} offset=27 left=1 right=0 low=-37 high=0 "
                "remaining=192 stopped=0\r\n").encode()


bridge = Path(__file__).resolve().parents[1] / "tools/console/pan_bridge.py"
with tempfile.TemporaryDirectory() as tmp:
    folder = Path(tmp)
    (folder / "lab.ip").write_text("127.0.0.1")
    (folder / "pan11.ko").write_bytes(b"test module")
    resume = runpy.run_path(str(bridge))["resume"]
    resume.__globals__["__file__"] = str(folder / bridge.name)
    old = "offset=27 left=1 right=1 low=-37 high=27 remaining=91 stopped=0"
    _, result = resume(FakePort(), "true", old)
    assert result["offset"] == 27 and result["left"] and not result["right"]
    print("PASS: mock migration, no jog commands")
    _, result = resume(FakePort(True), "true", old, clear=True)
    assert result == dict(offset=0, left=0, right=0, low=0, high=0, remaining=384, stopped=0)
    try:
        resume(None, "true", old.replace("stopped=0", "stopped=1"), clear=True)
    except RuntimeError:
        print("PASS: clear without motion, latched stop preserved")
    else:
        raise AssertionError("stop bypassed")
