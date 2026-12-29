# =====================================================================
#  ACM8623 极简 ASoC codec 驱动 —— 独立编译 Makefile
#
#  目标内核: fnOS 6.18.18.c1202-trim (aarch64)
#  源码: audio-drv/acm8623.c（手写，公开渠道没有官方驱动）
#
#  编译:
#    make ARCH=arm64 KDIR=/lib/modules/$(uname -r)/build -j4
# =====================================================================

obj-m += acm8623.o

# 飞牛内核已确认:
#   CONFIG_SND_SOC=y  CONFIG_SND_SOC_CORE=y  CONFIG_REGMAP_I2C
#   CONFIG_SND_SOC_ROCKCHIP_I2S_TDM=y  CONFIG_SND_SOC_SIMPLE_CARD=y
# 这里不需要额外定义 CONFIG_*。

ccflags-y += -Wno-error
