#!/bin/bash
set -eu
cd /home/admin/e11-talk57
test -S /run/e11-qwen/api
test -S /run/e11-localvoice/notify
python3 -c 'import socket;s=socket.socket(socket.AF_UNIX,socket.SOCK_DGRAM);s.sendto(b"T","/run/e11-localvoice/notify")'
