"""Supervised E11 test only. Keep RAW10 on device and print offsets only."""
import argparse
import os
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

PAN = Path("/sys/bus/spi/devices/spi3.0")


def capture(stream, count):
    for _ in range(count):
        raw = stream.read(1920 * 1080 * 2)
        if len(raw) != 1920 * 1080 * 2:
            raise RuntimeError("Short RG10 frame, check position before retrying")
    return memoryview(raw).cast("H")


def jog(pool, stream, direction):
    pending = pool.submit((PAN / "check").write_text, direction)
    while not pending.done():
        capture(stream, 1)
    pending.result()
    return capture(stream, 14)


def offset(a, b):
    # Use same-colour sites and broad edges to reduce shot noise.
    sites = [y * 1920 + x for y in range(160, 920, 20)
             for x in range(321, 1599, 20)]
    edges = [a[i+48] - a[i-48] for i in sites]
    energy = sum(x*x for x in edges)
    scores = {}
    for dx in range(-256, 257, 2):
        other = [b[i+dx+48] - b[i+dx-48] for i in sites]
        norm = (energy * sum(x*x for x in other)) ** 0.5
        scores[dx] = sum(x*y for x, y in zip(edges, other)) / norm if norm else 0
    best = max(scores, key=scores.get)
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
    cmd = ["timeout", "-k", "2", "20", "v4l2-ctl", "-d", video,
           "--stream-mmap=4", "--stream-to=-"]
    with subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL) as proc:
        try:
            with ThreadPoolExecutor(max_workers=1) as pool:
                baseline = capture(proc.stdout, 12)
                start = capture(proc.stdout, 12)
                if not args.supervised:
                    offset(baseline, start)
                    return
                middle = jog(pool, proc.stdout, "left4")
                end = jog(pool, proc.stdout, "right4")
        finally:
            proc.terminate()
    for label, a, b in [("static", baseline, start), ("left", start, middle), ("right", middle, end),
                        ("return", start, end)]:
        print(label, end=" ")
        offset(a, b)


if __name__ == "__main__":
    main()
