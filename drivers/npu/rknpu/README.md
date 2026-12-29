# rknpu 0.9.8 out-of-tree kernel module (RK3566 / mainline 6.18)

Rockchip RKNPU driver ported to mainline Linux, packaged here as an out-of-tree
module for the E11 6.18.70 kernel.

## Source and license

- Driver source: [`w568w/rknpu-module`](https://github.com/w568w/rknpu-module) commit `d54da0e`
  (`src/`, `Kbuild`), itself a port of Rockchip's vendor `rknpu` 0.9.8.
- 6.18 compatibility fixes / test harness: [`asovetov/rk3566-rknpu-mainline`](https://github.com/asovetov/rk3566-rknpu-mainline)
  commit `0673621`.
- License: **GPL-2.0** (SPDX headers retained in every source file), consistent
  with the upstream Rockchip driver.

## Local modifications vs. `w568w/rknpu-module@d54da0e`

Only `src/rknpu_devfreq.c` was changed (the change is also kept as a patch in
`docs/prototypes/rknpu/rknpu-6.18.70-window.patch`): set `scaling_min_freq` /
`scaling_max_freq` of the devfreq device from the OPP table (200-800 MHz on E11)
so 6.18's in-tree `simple_ondemand` governor has a valid frequency window. Without
it `devfreq_recommended_opp()` returns `-EINVAL` on every poll and the kernel
logs `dvfs failed with (-22) error`.

Notes:

- `asovetov`'s `0002-iommu-per-device-ops.patch` is **not** needed: 6.18.70's
  `drivers/iommu/rockchip-iommu.c` already keeps `rk_ops` per device
  (`of_device_get_match_data()`), so the NPU MMU can use `compatible = "rockchip,iommu"`
  (v1, 32-bit DTE) alongside VOP2/VEPU's v2 blocks.
- The module has `MODULE_DEVICE_TABLE(of, rknpu_of_match)`; E11 additionally
  loads it explicitly from `/etc/modules-load.d/rknpu.conf`.
- `Kbuild` intentionally builds only the module; E11's NPU device tree lives in
  `dts/rk3566-e11.dts` (no overlay needed).

## Build

The module is built by `scripts/build-kernel.sh` after `make Image modules`
(so `Module.symvers` is present) with an out-of-tree build directory:

```bash
make -C <linux-6.18.70-src> ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- \
     M=$PWD/drivers/npu/rknpu MO=$PWD/.work/kernel/rknpu-build modules
modinfo .work/kernel/rknpu-build/rknpu.ko
# version: 0.9.8 / license: GPL v2 / vermagic: 6.18.70 SMP preempt mod_unload aarch64
```

`MO=` keeps all `.o/.ko/.cmd` artifacts out of the repository tree.
