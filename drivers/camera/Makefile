# 摄像头相关模块（GC2083 / rkcif / dw-mipi-csi2rx / camclock / vipower）
# 源码来自旧仓库 6.18.18 内核（fnOS）上的实测版本，尚未在主线 6.18.70 重编验证。
# 注意：主线 6.18 已内置 rkcif 与 dw-mipi-csi2rx，移植前先确认是否需要裁剪重复部分，
#       详见 docs/04-工程移植指南.md §5.4。
obj-m += rockchip-cif.o
rockchip-cif-y := rkcif-capture-dvp.o rkcif-capture-mipi.o rkcif-dev.o rkcif-interface.o rkcif-stream.o
obj-m += dw-mipi-csi2rx.o
obj-m += camclock.o
obj-m += vipower.o
obj-m += e11gc.o

KDIR ?= /lib/modules/$(shell uname -r)/build
PWD  := $(shell pwd)

ccflags-y += -Wno-error

all:
	$(MAKE) -C $(KDIR) M=$(PWD) ARCH=$(ARCH) CROSS_COMPILE=$(CROSS_COMPILE) modules

clean:
	$(MAKE) -C $(KDIR) M=$(PWD) ARCH=$(ARCH) CROSS_COMPILE=$(CROSS_COMPILE) clean
