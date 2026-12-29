"""Interactive / one-shot client for a serial_bridge BridgeServer.

Uses the serial_bridge wire protocol directly over TCP, so it needs no
pySerialMux broker and works on both Windows and Linux/macOS.

Examples:
    python tools/serial_bridge_console.py --host <server-ip>
    python tools/serial_bridge_console.py --host <server-ip> --listen
    python tools/serial_bridge_console.py --host <server-ip> --send "help"
    python tools/serial_bridge_console.py --host <server-ip> --send-hex "410a"
"""
import argparse
import json
import os
import socket
import struct
import sys
import threading
import time

HEADER = struct.Struct(">BI")
MSG_DATA, MSG_CONFIG, MSG_ACK, MSG_ERROR, MSG_CLOSE = 1, 2, 3, 4, 5


def encode(msg_type, payload=b""):
    return HEADER.pack(msg_type, len(payload)) + payload


def recv_exact(sock, n):
    buf = bytearray()
    while len(buf) < n:
        chunk = sock.recv(n - len(buf))
        if not chunk:
            raise EOFError("connection closed")
        buf.extend(chunk)
    return bytes(buf)


def recv_frame(sock):
    msg_type, length = HEADER.unpack(recv_exact(sock, HEADER.size))
    return msg_type, recv_exact(sock, length) if length else b""


def eol_bytes(mode):
    return {"crlf": b"\r\n", "lf": b"\n", "cr": b"\r", "none": b""}[mode]


def main():
    ap = argparse.ArgumentParser(description="Bidirectional console for serial_bridge server")
    ap.add_argument("--host", required=True, help="BridgeServer IP or hostname")
    ap.add_argument("--tcp-port", type=int, default=5000, help="BridgeServer TCP port (default: 5000)")
    ap.add_argument("--client-id", default="", help="Client identifier sent in CONFIG")
    ap.add_argument("--listen", action="store_true", help="Receive only, do not read stdin")
    ap.add_argument("--send", metavar="TEXT", help="Send one text line (UTF-8) then wait for replies")
    ap.add_argument("--send-hex", metavar="HEX", help="Send one hex payload (e.g. 410d0a)")
    ap.add_argument("--eol", choices=["crlf", "lf", "cr", "none"], default="crlf",
                    help="Line ending appended to --send and interactive lines (default: crlf)")
    ap.add_argument("--timeout", type=float, default=2.0,
                    help="Seconds to wait for replies in --send/--send-hex/--listen modes")
    ap.add_argument("--hex", action="store_true", help="Print received bytes in hex")
    ap.add_argument("--timestamp", action="store_true", help="Prefix received chunks with local time")
    ap.add_argument("--log", metavar="FILE", help="Append raw received bytes to FILE")
    args = ap.parse_args()

    if sum(bool(x) for x in (args.listen, args.send is not None, args.send_hex is not None)) > 1:
        ap.error("choose at most one of --listen, --send, --send-hex")

    sock = socket.create_connection((args.host, args.tcp_port), timeout=5)
    cid = args.client_id or f"console-{os.getpid()}"
    sock.sendall(encode(MSG_CONFIG, json.dumps({"client_id": cid}).encode()))
    msg_type, payload = recv_frame(sock)
    if msg_type == MSG_ERROR:
        raise SystemExit(f"server error: {payload.decode(errors='replace')}")
    if msg_type != MSG_ACK:
        raise SystemExit(f"unexpected handshake frame: {msg_type}")
    ack = json.loads(payload)
    print(f"[connected] {args.host}:{args.tcp_port} -> physical port {ack.get('port')} "
          f"@ {ack.get('baud')} baud; client_id={cid}", file=sys.stderr, flush=True)

    stop = threading.Event()
    log_fp = open(args.log, "ab") if args.log else None
    write_lock = threading.Lock()

    def send_data(data):
        with write_lock:
            try:
                sock.sendall(encode(MSG_DATA, data))
            except OSError:
                pass

    def receiver():
        try:
            while not stop.is_set():
                msg_type, payload = recv_frame(sock)
                if msg_type == MSG_DATA:
                    if log_fp:
                        log_fp.write(payload)
                        log_fp.flush()
                    if args.hex:
                        text = payload.hex(" ") + "\n"
                    else:
                        text = payload.decode("utf-8", errors="replace")
                    if args.timestamp:
                        stamp = time.strftime("%H:%M:%S")
                        text = "".join(f"[{stamp}] {line}\n" for line in text.splitlines())
                        if not text:
                            text = f"[{stamp}] \n"
                    sys.stdout.write(text)
                    sys.stdout.flush()
                elif msg_type in (MSG_ERROR, MSG_CLOSE):
                    if msg_type == MSG_ERROR:
                        print(f"\n[server error] {payload.decode(errors='replace')}", file=sys.stderr)
                    break
        except (EOFError, OSError):
            pass
        finally:
            stop.set()
            try:
                sock.close()
            except OSError:
                pass
            if log_fp:
                log_fp.close()

    threading.Thread(target=receiver, daemon=True).start()

    try:
        if args.send_hex is not None:
            send_data(bytes.fromhex(args.send_hex.replace(" ", "")))
            stop.wait(args.timeout)
        elif args.send is not None:
            send_data(args.send.encode("utf-8") + eol_bytes(args.eol))
            stop.wait(args.timeout)
        elif args.listen:
            stop.wait(None if args.timeout <= 0 else args.timeout)
        else:
            print("[interactive] type lines to send; ':hex <bytes>' for raw hex; ':q' to quit",
                  file=sys.stderr, flush=True)
            eol = eol_bytes(args.eol)
            while not stop.is_set():
                try:
                    line = sys.stdin.readline()
                except KeyboardInterrupt:
                    break
                if not line:
                    break
                line = line.rstrip("\r\n")
                if line == ":q":
                    break
                if line.startswith(":hex "):
                    try:
                        send_data(bytes.fromhex(line[5:].replace(" ", "")))
                    except ValueError:
                        print("[local] invalid hex", file=sys.stderr, flush=True)
                elif line.startswith(":eol "):
                    mode = line[5:].strip()
                    if mode in ("crlf", "lf", "cr", "none"):
                        eol = eol_bytes(mode)
                    else:
                        print("[local] eol must be crlf/lf/cr/none", file=sys.stderr, flush=True)
                else:
                    send_data(line.encode("utf-8") + eol)
    except KeyboardInterrupt:
        pass
    finally:
        stop.set()
        try:
            sock.sendall(encode(MSG_CLOSE))
        except OSError:
            pass
        try:
            sock.close()
        except OSError:
            pass
        if log_fp and not log_fp.closed:
            log_fp.close()


if __name__ == "__main__":
    main()
