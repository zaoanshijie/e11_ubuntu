"""Offline manual calibration and angle conversion checks, no hardware."""
from pathlib import Path
import runpy

cal = runpy.run_path(str(Path(__file__).resolve().parents[1] / "tools/e11-pan-calibrate.py"))
Scale, apply = cal["Scale"], cal["apply"]


def reject(fn, *args):
    try:
        fn(*args)
    except ValueError:
        return
    raise AssertionError(args)


for first, last, sign in (("L", "R", 1), ("R", "L", -1)):
    state = dict(offset=0, left=0, right=0, low=0, high=0, stopped=0, remaining=192)
    reject(Scale(state).target, "go 90")
    state = apply(state, first, False)
    reject(apply, state, first.lower(), False)
    reject(apply, state, last, False)
    reject(Scale(state).reference, 30)
    for _ in range(6):
        state = apply(state, last.lower(), False)
    scale = Scale(state)
    scale.reference(30)
    assert scale.pitch == 5
    assert scale.target("center") == 18*sign
    assert scale.target(f"by {10*sign}") == 8*sign
    assert scale.target("go 180" if sign > 0 else "go 0") == 30*sign
    reject(scale.target, "go nan")
    reject(scale.target, "go 181")
    reject(scale.target, first.lower())
    for _ in range(30):
        state = apply(state, last.lower(), False)
    state = apply(state, last, False)
    scale = Scale(state)
    assert scale.full and scale.pitch == 5
    assert scale.target("center") == 18*sign
    assert scale.angle(scale.target("go 65")) == 65
    reject(scale.target, "go 0")
    reject(scale.target, "go 180")
    reject(scale.target, last.lower())
    for _ in range(35):
        state = apply(state, first.lower(), False)
    reject(Scale(state).target, first.lower())
    state["remaining"] = 0
    reject(Scale(state).target, "center")
print("PASS: both anchors, provisional angle, margin, center and budget")

for pos in range(-10, 62):
    s = Scale(dict(offset=pos, left=1, right=1, low=-10, high=61, remaining=192))
    assert s.target("center") == s.target("go 90") == 26
    for goal in range(-9, 61):
        assert s.target(f"go {s.angle(goal)}") == goal
    reject(s.target, "go 0")
    reject(s.target, "go 180")
print("PASS: 71-jog calibration, stable midpoint and all 5040 interior targets")
