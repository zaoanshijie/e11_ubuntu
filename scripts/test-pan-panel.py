"""Offline window smoke test. No SSH, serial port or motor."""
import runpy
import time
import tkinter as tk
from pathlib import Path
from unittest.mock import patch

code = runpy.run_path(str(Path(__file__).resolve().parents[1] / "tools/windows/pan-panel.py"))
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
    panel.close()
