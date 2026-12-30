#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Surfaceless GLES2 scissor and readback test for E11."""
import ctypes as c
import os
from pathlib import Path

os.environ['EGL_PLATFORM'] = 'surfaceless'
e = c.CDLL('libEGL.so.1')
g = c.CDLL('libGLESv2.so.2')
P, I = c.c_void_p, c.c_int


def irq():
    for line in Path('/proc/interrupts').read_text().splitlines():
        if line.endswith('panfrost-job'):
            return sum(map(int, line.split()[1:5]))  # RK3566: four CPUs
    raise SystemExit('missing Panfrost job IRQ')


def egl(fn, *args, handle=False):
    fn.restype = P if handle else I
    result = fn(*args)
    if not result:
        raise SystemExit(f'{fn.__name__}: {e.eglGetError():#x}')
    return P(result) if handle else result


def attrs(*values):
    return (I * (len(values)+1))(*values, 0x3038)


d = egl(e.eglGetDisplay, None, handle=True)
egl(e.eglInitialize, d, None, None)
conf, count = P(), I()
egl(e.eglChooseConfig, d, attrs(0x3033, 1, 0x3040, 4, 0x3024, 8, 0x3023, 8, 0x3022, 8),
    c.byref(conf), 1, c.byref(count))
if not count.value:
    raise SystemExit('no RGB8 pbuffer')
s = egl(e.eglCreatePbufferSurface, d, conf, attrs(0x3057, 64, 0x3056, 64), handle=True)
ctx = egl(e.eglCreateContext, d, conf, None, attrs(0x3098, 2), handle=True)
egl(e.eglMakeCurrent, d, s, s, ctx)
g.glGetString.restype = c.c_char_p
renderer = g.glGetString(0x1F01).decode()
print(renderer, g.glGetString(0x1F02).decode())
if 'panfrost' not in renderer.lower():
    raise SystemExit('unexpected renderer')
before = irq()
g.glClearColor.argtypes = [c.c_float]*4
g.glEnable(0x0C11)
for x, red in [(0, 1), (32, 0)]:
    g.glScissor(x, 0, 32, 64)
    g.glClearColor(red, 1-red, 0, 1)
    g.glClear(0x4000)
pixels = (c.c_ubyte * (64*64*4))()
g.glReadPixels(0, 0, 64, 64, 0x1908, 0x1401, pixels)
delta = irq()-before
row = bytes([255,0,0,255])*32 + bytes([0,255,0,255])*32
if g.glGetError() or bytes(pixels) != row*64 or delta <= 0:
    raise SystemExit(f'readback/IRQ failure: {delta}')
print(f'4096 pixels OK, job IRQ +{delta}')
egl(e.eglMakeCurrent, d, None, None, None)
egl(e.eglDestroyContext, d, ctx)
egl(e.eglDestroySurface, d, s)
egl(e.eglTerminate, d)
