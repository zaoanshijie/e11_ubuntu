#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Compile the actual sysfs handler against fake I/O on a Linux build host."""
import subprocess
import tempfile
from pathlib import Path

source = (Path(__file__).resolve().parents[1] / "drivers/camera/e11_pan.c").read_text()
handler = source[source.index("static ssize_t check_store("):source.index("static DEVICE_ATTR_WO(check)")]
limit = "\n".join(line for line in source.splitlines() if line.startswith("#define PAN_"))
mock = r"""
#include <assert.h>
#include <errno.h>
#include <stdbool.h>
#include <stdio.h>
#include <string.h>
#include <sys/types.h>
typedef unsigned char u8;
struct device {};
struct device_attribute {};
struct spi_device {};
struct e11_pan { int stopped, offset, low, high; bool marked_left, marked_right;
                 unsigned used; unsigned long next_jog; };
static bool calibration;
static struct e11_pan state;
static unsigned left_limit, right_limit, power, moves;
static unsigned long jiffies;
static int allow_jog = 1, fail;
#define to_spi_device(d) NULL
#define spi_get_drvdata(s) (&state)
#define sysfs_streq(a,b) (!strcmp(a,b))
#define mutex_trylock(l) 1
#define mutex_unlock(l)
#define atomic_read(a) (*(a))
#define spin_lock_irqsave(l,f) ((f)=0)
#define spin_unlock_irqrestore(l,f) ((void)(f))
#define mod_timer(t,j)
#define timer_delete_sync(t)
#define msleep(ms) (jiffies += (ms))
#define msecs_to_jiffies(ms) (ms)
#define time_before(a,b) ((long)((a)-(b)) < 0)
#define gpiod_set_value(g,v) (power++,0)
#define gpiod_set_value_cansleep(g,v) 0
#define ARRAY_SIZE(a) (sizeof(a)/sizeof((a)[0]))
#define pan_read(s,r) ((r)==0 ? 0x81 : (r)==1 ? 0x50 : 0)
#define pan_cut(p) ((p)->stopped=1)
#define dev_info(...)
#define dev_err(...)
static int pan_jog(struct spi_device *s, bool left) { moves++; return fail; }
"""
tests = r"""
static int send(bool left) {
    return check_store(NULL, NULL, left ? "left4" : "right4", 1);
}
static int cal(const char *cmd) {
    jiffies += 1000;
    return check_store(NULL, NULL, cmd, 1);
}
int main(void) {
    unsigned checks=0;
    for (left_limit=0; left_limit<=5; left_limit++)
    for (right_limit=0; right_limit<=5; right_limit++)
    for (unsigned sequence=0; sequence<256; sequence++) {
        int pos=0;
        state=(struct e11_pan){0};
        moves=power=0;
        unsigned accepted=0;
        for (unsigned i=0; i<8; i++) {
            bool left=(sequence>>i)&1;
            int next=pos+(left ? -1 : 1);
            bool ok=accepted<5 && next>=-(int)left_limit && next<=(int)right_limit;
            jiffies+=1000;
            assert(send(left)==(ok ? 1 : -ERANGE));
            if (ok) { accepted++; pos=next; }
            assert(state.offset==pos && state.used==accepted);
            assert(power==accepted && moves==accepted && !state.stopped);
            checks++;
        }
    }
    state=(struct e11_pan){0};
    left_limit=right_limit=2;
    assert(send(true)==1);
    assert(send(false)==-EAGAIN);
    jiffies+=200;
    fail=-EIO;
    assert(send(false)==-EIO);
    assert(state.stopped && state.used==1 && state.offset==-1);
    assert(send(false)==-ECANCELED);
    calibration=true;
    fail=0;
    for (int first=0; first<2; first++) {
        state=(struct e11_pan){0};
        const char *start=first ? "mark-right" : "mark-left";
        const char *end=first ? "mark-left" : "mark-right";
        const char *go=first ? "cal-left4" : "cal-right4";
        const char *back=first ? "cal-right4" : "cal-left4";
        power=0;
        assert(cal("right4")==-EINVAL);
        assert(cal(start)==1 && cal(start)==-ERANGE);
        assert(cal(back)==-ERANGE && cal(end)==-ERANGE && power==0);
        for(int i=0; i<40; i++) assert(cal(go)==1);
        assert(cal(back)==-ERANGE && cal(end)==1);
        assert(cal(go)==-ERANGE);
        for(int i=0; i<39; i++) assert(cal(back)==1);
        assert(cal(back)==-ERANGE && power==79);
        for(int i=0; i<38; i++) assert(cal(go)==1);
        assert(cal(go)==-ERANGE && power==117);
        state.used=PAN_CAL_BUDGET;
        assert(cal(back)==-ERANGE && power==117);
    }
    state=(struct e11_pan){0};
    assert(cal("mark-left")==1);
    for(int i=0; i<PAN_CAL_SPAN; i++) assert(cal("cal-right4")==1);
    assert(cal("cal-right4")==-ERANGE);
    state=(struct e11_pan){.offset=27,.low=-37,.marked_left=true,.used=192};
    assert(cal("cal-left4")==-ERANGE);
    assert(cal("cal-right4")==1 && state.offset==28);
    assert(cal("mark-right")==1 && state.high==28);
    assert(cal("cal-right4")==-ERANGE);
    assert(cal("cal-left4")==1 && state.offset==27);
    puts("PASS: both endpoint orders, margin, span and session cap");
    printf("PASS: %u decisions, cooldown, I/O failure and latch\n", checks);
}
"""
with tempfile.TemporaryDirectory() as tmp:
    binary = Path(tmp) / "test"
    subprocess.run(["cc", "-std=gnu11", "-x", "c", "-", "-o", binary],
                   input="\n".join((mock, limit, handler, tests)), text=True, check=True)
    subprocess.run([binary], check=True)
