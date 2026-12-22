#!/usr/bin/env python3
"""接收 E11 U-Boot 通过 UDP 组播发出的日志（固定 239.255.77.77:47777）。

用法:
    python3 recv.py                 # 输出到标准输出
    python3 recv.py --out uboot.log # 同时追加写入文件
    python3 recv.py --timeout 30    # 30 秒无数据后退出

Linux / Windows 均可运行；只依赖 Python 标准库。
"""
import argparse
import socket
import struct
import sys
import time

MCAST_GROUP = "239.255.77.77"
MCAST_PORT = 47777


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", help="把收到的日志字节追加写入该文件")
    ap.add_argument("--timeout", type=float, default=0, help="无数据超时秒数，0 表示一直等待")
    args = ap.parse_args()

    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    if hasattr(socket, "SO_REUSEPORT"):
        try:
            sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEPORT, 1)
        except OSError:
            pass
    sock.bind(("", MCAST_PORT))
    mreq = struct.pack("4s4s", socket.inet_aton(MCAST_GROUP), socket.inet_aton("0.0.0.0"))
    sock.setsockopt(socket.IPPROTO_IP, socket.IP_ADD_MEMBERSHIP, mreq)
    if args.timeout:
        sock.settimeout(args.timeout)

    out = open(args.out, "ab") if args.out else None
    print(f"[recv] joined {MCAST_GROUP}:{MCAST_PORT}", file=sys.stderr, flush=True)
    try:
        while True:
            try:
                data, addr = sock.recvfrom(2048)
            except socket.timeout:
                print("[recv] timeout", file=sys.stderr)
                break
            sys.stdout.buffer.write(data)
            sys.stdout.buffer.flush()
            if out:
                out.write(data)
                out.flush()
    except KeyboardInterrupt:
        pass
    finally:
        if out:
            out.close()
        sock.close()


if __name__ == "__main__":
    main()
