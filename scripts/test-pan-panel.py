"""Offline window smoke test. No SSH, serial port or motor."""
import runpy
import time
import tempfile
import tkinter as tk
from pathlib import Path
from unittest.mock import patch

code = runpy.run_path(str(Path(__file__).resolve().parents[1] / "tools/windows/pan-panel.py"))
old = dict(offset=27, left=1, right=1, low=-37, high=27, remaining=91, stopped=0)
partial = code["resume_state"](old)
assert partial["low"] == -37 and partial["offset"] == 27 and not partial["right"]
for bad in (dict(offset=26), dict(stopped=1), dict(low=-36), dict(right=0)):
    try:
        code["resume_state"](dict(old, **bad))
    except ValueError:
        continue
    raise AssertionError(bad)
root = tk.Tk()
root.withdraw()
panel = code["Panel"](root, None, None)


def wait():
    deadline = time.monotonic() + 5
    while panel.busy:
        root.update()
        time.sleep(.01)
        assert time.monotonic() < deadline, panel.note.get()


with patch.object(code["messagebox"], "askyesno", return_value=True), \
     patch.object(code["messagebox"], "showwarning", side_effect=AssertionError):
    wait()
    for key in ["L"] + ["r"] * 4:
        panel.command(key)
        wait()
    panel.ref.insert(0, "60")
    panel.reference()
    panel.command("go 180")
    panel.cancel()
    wait()
    assert panel.scale.pos == 5
    panel.command("go 180")
    wait()
    assert panel.scale.pos == 10
    for key in ("r", "r", "R", "center"):
        panel.command(key)
        wait()
    assert panel.scale.pos == 6 and panel.scale.full
    print(code["report"](panel.scale))
    panel.state = old
    panel.send("resume")
    wait()
    assert panel.state == partial
    for key in ("r", "r", "R"):
        panel.command(key)
        wait()
    assert panel.scale.hi == 29 and panel.scale.target("center") == -4
    print(code["report"](panel.scale))
    with patch.object(code["messagebox"], "askyesno", return_value=False):
        panel.clear()
        assert panel.scale.full and not panel.busy
    panel.deg.insert(0, "80")
    panel.clear()
    wait()
    assert panel.state == code["fresh_state"]()
    assert not panel.ref.get() and not panel.deg.get() and not panel.scale.pitch
    panel.command("R")
    wait()
    assert panel.scale.hi == 0 and panel.scale.lo is None
    with tempfile.TemporaryDirectory() as folder:
        panel.output = Path(folder) / "result.txt"
        (Path(folder) / "e11-pan-span.json").write_text(
            '{"version":1,"span":71,"jog_units":4,"nominal_degrees":180}')
        panel.reuse_span()
        assert panel.scale.pitch == 180 / 71 and panel.scale.pos == 0
        assert panel.scale.target("center") == -36
    panel.clear()
    wait()
    assert panel.state == code["fresh_state"]()
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder) / "result.txt"
        path.write_text("old")
        code["archive_result"](path)
        assert not path.exists() and next(path.parent.glob("result-invalid-*.txt")).read_text() == "old"
    print("PASS: cancel, clear both or one endpoint, re-mark, archive")
    panel.close()
