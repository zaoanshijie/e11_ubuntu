"""Supervised E11 test only. Keep RAW10 on device and print offsets only."""
import argparse
import os
import subprocess
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

PAN = Path("/sys/bus/spi/devices/spi3.0")


def capture(stream, count, seconds=0):
    deadline = time.monotonic() + seconds
    while count > 0 or time.monotonic() < deadline:
        raw = stream.read(1920 * 1080 * 2)
        if len(raw) != 1920 * 1080 * 2:
            raise RuntimeError("Short RG10 frame, check position before retrying")
        count -= 1
    return memoryview(raw).cast("H")


def jog(pool, stream, direction):
    pending = pool.submit((PAN / "check").write_text, direction)
    while not pending.done():
        capture(stream, 1)
    pending.result()
    return capture(stream, 14)


def profiles(frame):
    # Pool green samples in six horizontal strips to suppress sensor noise.
    result = []
    for y in range(60, 960, 150):
        base = y * 1920 + 1
        cols = [sum(frame[i:i+120*1920:4*1920]) for i in range(base, base+1920, 2)]
        result.append([cols[i+12] - cols[i-12] for i in range(12, len(cols)-12)])
    return result


def offset(a, b, *, detail=False):
    edges = [x for row in a for x in row[136:-136:3]]
    energy = sum(x*x for x in edges)
    scores = {}
    for dx in range(-256, 257, 2):
        start = 136 + dx // 2
        other = [x for row in b for x in row[start:start+len(row)-272:3]]
        norm = (energy * sum(x*x for x in other)) ** 0.5
        scores[dx] = sum(x*y for x, y in zip(edges, other)) / norm if norm else 0
    best = max(scores, key=lambda d: (scores[d], -abs(d)))
    if detail:
        print(best, end=" ")
    else:
        print(f"dx={best} px, correlation zero={scores[0]:.3f} best={scores[best]:.3f}")
    return best, scores[best], scores[0]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--supervised", action="store_true",
                        help="Move four steps each way with an observer present")
    args = parser.parse_args()
    if (PAN / "driver").resolve().name != "e11-pan":
        raise SystemExit("Wrong driver")
    media = os.environ.get("MEDIA", "/dev/media0")
    video = subprocess.check_output(
        ["media-ctl", "-d", media, "-e", "rkcif-mipi0-id0"], text=True).strip()
    fmt = subprocess.check_output(["v4l2-ctl", "-d", video, "--get-fmt-video"], text=True)
    if "RG10" not in fmt or "1920/1080" not in fmt:
        raise SystemExit("Configure 1080p RG10 first")
    cmd = ["timeout", "-k", "2", "40", "v4l2-ctl", "-d", video,
           "--stream-mmap=4", "--stream-to=-"]
    with subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL) as proc:
        try:
            with ThreadPoolExecutor(max_workers=1) as pool:
                baseline = capture(proc.stdout, 12)
                start = capture(proc.stdout, 12, seconds=2)
                if not args.supervised:
                    offset(profiles(baseline), profiles(start))
                    return
                middle = jog(pool, proc.stdout, "left4")
                held = capture(proc.stdout, 12, seconds=3)
                end = jog(pool, proc.stdout, "right4")
        finally:
            proc.terminate()
    baseline, start, middle, held, end = map(profiles, (baseline, start, middle, held, end))
    for label, a, b in [("static", baseline, start), ("left", start, middle),
                        ("hold", middle, held), ("right", held, end),
                        ("return", start, end)]:
        print(label, end=" ")
        offset(a, b)
        print("  strip dx (px):", end=" ")
        for first, second in zip(a, b):
            offset([first], [second], detail=True)
        print()


if __name__ == "__main__":
    main()
