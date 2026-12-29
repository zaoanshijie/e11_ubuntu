#!/bin/sh
set -eu
umask 077
cd /home/admin/e11-camera57
shot(){
 /usr/local/sbin/e11-camera jpg > "$1.jpg"
 ffmpeg -loglevel error -y -i "$1.jpg" -vf scale=320:180 "$1-small.jpg"
 chown admin "$1-small.jpg"
}
shot pan0
./pan57 left
sleep 1
shot pan1
./pan57 right
sleep 1
shot pan2
