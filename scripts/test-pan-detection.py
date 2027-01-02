"""Offline checks for the optical guard. No hardware access."""
import runpy
from pathlib import Path
from unittest.mock import MagicMock

module = runpy.run_path(str(Path(__file__).with_name("test-pan-optical.py")))
classify = module["classify"]
cases = [
    ("left4", (-90, .960, .554), [-84, -84, -90, -90, -92, -90], "moved"),
    ("right4", (80, .968, .430), [72, 78, 78, 80, 82, 80], "moved"),
    ("right4", (124, .362, .247), [164, 8, 84, 58, 98, 92], "uncertain"),
    ("left4", (0, .976, .976), [0, 0, 2, 0, 0, -2], "no-motion"),
    ("right4", (-84, .96, .40), [-84] * 6, "opposite"),
    ("left4", (-24, .96, .40), [-24] * 6, "uncertain"),
    ("left4", (0, 0, 0), [0] * 6, "uncertain"),
]
for direction, result, bands, expected in cases:
    assert classify(direction, result, bands) == expected

observed = module["observed_jog"]
env = observed.__globals__
env["profiles"] = env["capture"] = MagicMock()
for failure in ("no-motion", "short-frame", "drift"):
    env["PAN"] = MagicMock()
    env["jog"] = MagicMock()
    env["measure"] = MagicMock()
    if failure == "short-frame":
        env["jog"].side_effect = RuntimeError("short frame")
    elif failure == "drift":
        env["measure"].side_effect = [cases[0][1:3], cases[0][1:3]]
    else:
        env["measure"].return_value = cases[3][1:3]
    try:
        observed(None, None, "left4")
    except (RuntimeError, SystemExit):
        pass
    else:
        raise AssertionError(failure)
    env["jog"].assert_called_once()
    env["PAN"].__truediv__.assert_called_once_with("stop")
    (env["PAN"] / "stop").write_text.assert_called_once_with("stop")
print("PASS: seven motion classifications and three stop paths")
