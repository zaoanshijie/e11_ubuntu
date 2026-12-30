// SPDX-License-Identifier: GPL-2.0-only
// cc -O3 rgb-lab.c -o rgb-lab; capture 75 frames using grab.h's 2:1 sampling.
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
static uint16_t raw[1080][1920];
static uint8_t rgb[540][960][3];
#include "grab.h"

// One RGB pixel per RGGB cell. Linear output, no ISP or color correction.
static void convert(void)
{
    for (int y = 0; y < 540; y++) {
        const uint16_t *a = raw[2*y], *b = raw[2*y+1];
        for (int x = 0; x < 960; x++) {
            rgb[y][x][0] = a[2*x] >> 2;
            rgb[y][x][1] = (a[2*x+1] + b[2*x]) >> 3;
            rgb[y][x][2] = b[2*x+1] >> 2;
        }
    }
}

int main(int argc, char **argv)
{
    if (argc != 2) return 2;
    if (!strcmp(argv[1], "--selftest")) {
        raw[0][0] = 1023; raw[0][1] = 256; raw[1][0] = 768;
        raw[1079][1919] = 1023;
        convert();
        return memcmp(rgb[0][0], (uint8_t[]){255,128,0}, 3) ||
               memcmp(rgb[539][959], (uint8_t[]){0,0,255}, 3);
    }
    if (isatty(STDOUT_FILENO)) return 2;
    signal(SIGPIPE, SIG_IGN);
    startcam(argv[1]);
    struct timespec t, u;
    clock_gettime(CLOCK_MONOTONIC, &t);
    int n = 0;
    while (n < 75 && grab()) {
        convert();
        if (fwrite(rgb, 1, sizeof rgb, stdout) != sizeof rgb) break;
        n++;
    }
    xio(VIDIOC_STREAMOFF, &type);
    close(fd);
    int err = fflush(stdout);
    clock_gettime(CLOCK_MONOTONIC, &u);
    fprintf(stderr, "RGB frames=%d elapsed=%.3fs\n", n,
            u.tv_sec-t.tv_sec + (u.tv_nsec-t.tv_nsec)*1e-9);
    return err || n != 75;
}
