#!/bin/sh
set -eu
umask 077
cd /home/admin/e11-camera57
export LD_LIBRARY_PATH=/usr/local/lib/e11-gc2083
for g in 1 2 4;do
 echo $g >/sys/module/e11gc/parameters/gain
 echo 675 >/sys/module/e11gc/parameters/exposure
 $LD_LIBRARY_PATH/v4l2-ctl --stream-mmap=4 --stream-skip=6 --stream-count=1 --stream-to=/run/tune57.raw
 ./render </run/tune57.raw | ffmpeg -loglevel error -y -i pipe:0 -q:v 2 tune$g.jpg -vf scale=480:270 tune$g-small.jpg
 chown admin tune$g*.jpg
done
rm /run/tune57.raw
