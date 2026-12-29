# NPU 打通记录（让飞牛 356x AI 引擎能用）

> 完成时间：2026-12-12，试验机 .57
> 目标：让飞牛的「356x AI 引擎」（相册人脸识别 / 以文搜图走 NPU）能用起来

---

## 一、结论

| 项 | 结果 |
|---|---|
| 内核驱动 `rknpu` | ✅ 绑定成功（`driver = RKNPU`） |
| DRM 节点 | ✅ `card0` + `renderD128` |
| devfreq | ✅ `rknpu_ondemand`，200/300/400/600 MHz |
| efuse leakage | ✅ 读到 `leakage=3` |
| IOMMU | ⚠️ non-iommu mode（飞牛 DTB 没有 `/iommu@fde4b000`） |
| 音频 / 内屏 / 按键 / WiFi | ✅ 全部未受影响 |

```
[drm] Initialized rknpu 0.9.8 for fde40000.npu on minor 0
RKNPU fde40000.npu: bin=0
RKNPU fde40000.npu: leakage=3
RKNPU fde40000.npu: avs=0
```

---

## 二、为什么一开始用不了

飞牛 DTB **缺四个东西**，而且是层层递进的——每补一个就暴露出下一个。

参考：[ophub/fnnas#643](https://github.com/ophub/fnnas/issues/643)

> 飞牛的356x的ai引擎在应用商店上线了，但是很多设备的dtb没有npu数据，有大佬会修复dtb么？

### 起点：`rknpu.ko` 加载了但没设备可绑

```
rknpu    69632  0        ← 模块在，引用计数 0
/dev/rknpu              ✗ 没有
/sys/devices/platform/*npu*  ✗ 没有平台设备
dmesg 里的 NPU          0 行
```

DTB 里只有 `/pinctrl/npu`（引脚组），**没有 `/npu@fde40000` 设备节点**。

---

## 三、四层坑，逐个解决

### 第 1 层：DTB 缺 NPU 节点

原厂 DTB 的定义（地址是 `fde40000`，不是常见的 `fdab0000`）：

```dts
npu: npu@fde40000 {
    compatible = "rockchip,rk3568-rknpu", "rockchip,rknpu";
    reg = <0x0 0xfde40000 0x0 0x10000>;
    interrupts = <0 151 4>;              /* GIC SPI 151, level high */
    clocks = <&scmi 2 &cru 35 &cru 40 &cru 41>;
    clock-names = "scmi_clk", "clk", "aclk", "hclk";
    assigned-clocks = <&cru 35>;
    assigned-clock-rates = <600000000>;
    resets = <&cru 43 &cru 44>;
    reset-names = "srst_a", "srst_h";
    power-domains = <&pmu 6>;            /* RK3568_PD_NPU */
    operating-points-v2 = <&npu_opp_table>;
    iommus = <&iommu@fde4b000>;
    rknpu-supply = <&pmic DCDC_REG4>;
    status = "okay";
};
```

**clock/reset ID 可以直接照抄**——两版 DTB 的 `clock-controller@fdd20000`
compatible 都是 `rockchip,rk3568-cru`，ID 含义一致。

补上之后：

```
RKNPU fde40000.npu: deferred probe timeout, ignoring dependency
RKNPU fde40000.npu: probe with driver RKNPU failed with error -110
```

`-110` = ETIMEDOUT，在等 supplier。

### 第 2 层：power-controller 缺 `power-domain@6`

查 supplier 链接，NPU 在等两个：

```
supplier:platform:firmware:scmi                               ✓ 有驱动
supplier:platform:fdd90000.power-management:power-controller  ← 等这个
```

`rockchip-pm-domain` 驱动其实**在**，但飞牛的 power-controller 只有 8 个子节点：

```
原厂: pd_npu@6 pd_gpu@7 pd_vi@8 pd_vo@9 pd_rga@a pd_vpu@b
      pd_rkvdec@d pd_rkvenc@e pd_pipe@f            ← 9 个，有 @6
飞牛: power-domain@7 @8 @9 @a @b @d @e @f           ← 8 个，缺 @6
```

NPU 的 `power-domains = <&pmu 6>` 指向一个**不存在的 genpd**
→ `dev_pm_domain_attach` 失败 → deferred → 超时。

补上（照抄原厂）：

```dts
pd_npu: power-domain@6 {
    reg = <0x6>;
    clocks = <&cru 39 &cru 37 &cru 38>;   /* 0x27 0x25 0x26 */
    pm_qos = <&qos@fe180000>;
};
```

补上之后驱动跑起来了，但报三个错：

```
error -ENXIO: IRQ npu_irq not found
Failed to get leakage
error -ENODEV: _opp_set_regulators: no regulator (rknpu) found
```

### 第 3 层：驱动要的三个 DT 属性

从 `rknpu.ko` 里抠出的必需名字：

```
npu_irq / npu0_irq / npu1_irq / npu2_irq   ← platform_get_irq_byname
rknpu-supply                               ← _opp_set_regulators
leakage                                    ← nvmem-cell-names
```

对应补三处：

1. **`interrupt-names = "npu_irq"`** —— 驱动按名字取中断，没有就 `-ENXIO`
2. **OPP 表加 `nvmem-cells = <&npu-leakage>` + `nvmem-cell-names = "leakage"`**
   —— 飞牛 efuse 里有 `/efuse@fe38c000/nvmem-layout/npu-leakage@1c`，但**没有 phandle**，要分配
3. **`rknpu-supply`** —— 见下一层

### 第 4 层：`regulator-fixed` 没有 `set_voltage`

第一版我用 `regulator-fixed`（0.85V），结果：

```
RKNPU: failed to set RK356x NPU boot voltage: -22
RKNPU: probe with driver RKNPU failed with error -22
```

`-22` = EINVAL。查 sysfs：

```
/sys/class/regulator/regulator.2
    name = rknpu
    microvolts = 850000
    min_uV / max_uV = 空      ← fixed regulator 不暴露约束
```

**`regulator-fixed` 根本没有 `set_voltage` 操作**，驱动设不了启动电压。

查 mailing list 找到原厂 PMIC 的定义：

```
vdd_npu: DCDC_REG4 {
    regulator-name = "vdd_npu";
    regulator-min-microvolt = <500000>;
    regulator-max-microvolt = <1350000>;
    regulator-init-microvolt = <900000>;    ← 启动电压 0.9V
};
```

> the typical npu regulator on rk356x **defaults to 0.5v, yet needs to be around 0.9v during npu probe**

所以要的是**可调压的范围 regulator**。飞牛 DTB 没有 PMIC regulators 子节点，
但有现成的 **`pwm-regulator`**（`/regulator-vdd-logic`，0.8~1.1V，**有 set_voltage**）。

**解法：新建一个 pwm-regulator 顶替**：

```dts
rknpu-regulator {
    compatible = "pwm-regulator";
    pwms = <&pwm2 0 5000 1>;
    regulator-name = "rknpu";
    regulator-min-microvolt = <500000>;
    regulator-max-microvolt = <1350000>;
    regulator-init-microvolt = <900000>;
    regulator-always-on;
    regulator-boot-on;
    regulator-settling-time-up-us = <250>;
};
```

#### ⚠️ 这里有个陷阱：PWM2 的引脚被音频占着

```
/pwm@fdd70020  status=disabled  pinctrl-0 = <&pwm2m0-pins>
/pinctrl/pwm2/pwm2m0-pins  →  gpio0_17 func=1
```

而 **ACM8623 的 `pwdn-gpios` 正是 `gpio0_17`**（音频靠它上电）。

直接启用 PWM2 会抢走音频的电源控制脚。**所以启用时必须剥掉
`pinctrl-0` / `pinctrl-names`**——让 PWM 控制器只在内部工作，不去 mux 引脚。

脚本里有对应自检：

```
✓ /pwm@fdd70020 已启用（无 status 属性）
✓ /pwm@fdd70020 的 pinctrl 已剥掉（不抢 gpio0_17）
✓ ACM8623 的 pwdn-gpios 未受影响
```

---

## 四、最终状态

```
[drm] Initialized rknpu 0.9.8 for fde40000.npu on minor 0
RKNPU fde40000.npu: bin=0
RKNPU fde40000.npu: leakage=3
RKNPU fde40000.npu: avs=0
devfreq fde40000.npu: Couldn't update frequency transition information.
```

```
/dev/dri/   card0 (RKNPU)  card1 (rockchip-drm)  renderD128

devfreq fde40000.npu:
    governor  = rknpu_ondemand
    cur_freq  = 200000000
    available = 200000000 300000000 400000000 600000000
    min/max   = 200000000 / 600000000
```

**副作用**：NPU 抢了 `card0`，显示自动挪到 `card1`：

```
card0 = RKNPU (fde40000.npu)
card1 = rockchip-drm (display-subsystem)
card1-DSI-1: connected      ← 内屏正常
fbcon rotate = 3            ← 方向正确
```

所以验证脚本里写死 `card0-DSI-1` 的地方要改成 `card1-DSI-1`（或按名字找）。

---

## 五、复现

```sh
# 在 p15 + 音频 + 按键 + 关 spdif 的基础上
py -3.13 dtb_merge_npu.py e11p15_s4_final.dtb e11p15_s5_npu.dtb

# 刷 + 重启
scp e11p15_s5_npu.dtb admin@<IP>:/tmp/
ssh admin@<IP> "sudo sh /tmp/apply_npu.sh"
```

脚本带完整自检（17 项），任何一项不过就中止不写文件。

---

## 六、已知限制

| 项 | 说明 |
|---|---|
| **IOMMU** | non-iommu mode。飞牛 DTB 没有 `/iommu@fde4b000`，驱动自动降级 |
| **电压校准** | OPP 表没做 pvtm/leakage 电压校准（飞牛 efuse 缺 `core-pvtm` / `mbist-vmin`），只用固定电压 |
| **频率上限** | 只给到 600 MHz。原厂有 200~1000 MHz，但更高频需要更高电压，而 pwm-regulator 是"假"的（实际供电靠 PMIC，DT 里只是让驱动以为能调） |
| **devfreq 警告** | `Couldn't update frequency transition information.` —— 不影响使用 |

---

## 七、AI 引擎安装（应用商店没有 rk3566 的包）

> ### ⚠️ 先说最终结论：优先走官方应用商店安装
>
> 下面这套手动安装流程**技术上全部跑通了**——模型能加载、真推理能上 600 MHz、
> 官方 `face_det.bin` 能起 HTTP RPC 服务。**但最后发现联动不生效**：
>
> - 三个 AI 服务（face_det / img2vec / txt2vec）始终没被 ai_manager 拉起来
> - 下载缓存里出现了 **`trim.ai-runtime-nvidia-1.0.0-tpk`** —— 在这台
>   RK3566 的 ARM 盒子上，这只可能是 ai_manager 自己下载的。
>   **它压根没认出 RK NPU，跑去走「自动安装驱动」那条路，抓了个 NVIDIA 的运行时包回来。**
>
> 也就是说手动装只把文件摆到位了，**ai_manager 的硬件识别那一环并没有真的通过**。
> 绕过 wizard，也就绕过了依赖注册、服务注册这一串钩子。
>
> **正解：NPU DTB 打好之后，去应用商店正常安装，让它自己走完
> `AutoInstallEmbeddDriver`。** 下面留作排查参考与备用方案，
> 卸载脚本见 `scripts/ai-runtime/remove_ai_runtime.sh`。

### 商店的情况

`ai_manager` 按 SoC 决定运行时应用名：

```
GetRockchipSoC  读 /proc/device-tree/compatible  ->  rk3566
GetRknnRuntimeAppName                            ->  trim.ai-runtime-rk3566
```

但商店里：

```sh
appcenter-cli install trim.ai-runtime-rk3566   # Application not found
appcenter-cli install trim.ai-runtime-rk3568   # 有，开始下载
```

官方 manifest 明确写了这个包**覆盖 RK3566/RK3568**：

```
display_name="飞牛AI引擎(RK356x)"
desc="在 RK3566/RK3568 芯片设备上运行飞牛 AI 所需的模型和环境，
      安装后，可在相册等应用中启用 NPU 加速。"
os_min_version="1.2.0401"
```

而且 `rknn_session.so` 里就写着 `rk3562` / `rk3566` / `rk3568` 三个目标。
**所以 rk3568 的包对我们这颗芯片是对的，只是商店没单独发 rk3566 的副本。**

### 坑 1：`appcenter-cli install` 卡在安装向导

```
/var/log/trim_app_center/error.log:
  appstore/core/server/web/controller/v1.(*ConfigController).GetWizardConfig
```

包能下完（`/vol1/appcenter-downloads/trim.ai-runtime-rk3568-1.0.1-tpk/`，
是个**目录**：`app.tgz` 2 GB + `cmd/` + `config/` + `manifest`），
但 CLI 处理不了向导，一直等配置，进程不退。

**解法：绕过 CLI，手动装。**

### 坑 2：ai_manager 找的 venv 路径和安装脚本建的不一致

官方 `cmd/install_callback` 干的事：

```sh
APP_BASE_PATH="/var/apps/trim.ai-runtime-rk3568"
cp -f "$APP_BASE_PATH/target/ld_lib/librknnrt.so" /usr/lib/librknnrt.so
python3 -m venv "$APP_BASE_PATH/target/penv"        # ← 建在 target/ 下
find "$APP_BASE_PATH/target/wheels" -name '*.whl' | while read f; do
    "$APP_BASE_PATH/target/penv/bin/python3" -m pip install --no-index \
        --only-binary=:all: --find-links "$APP_BASE_PATH/target/wheels" "$f"
done
```

但 `ai_manager` 二进制里的路径常量是：

```
meta/penv/lib/python3.11/site-packages        ← 它在 meta/ 下找！
/var/apps/trim.ai-runtime-%s/target
```

两边不一致，结果就是手动跑 `face_det.bin` 时：

```
ModuleNotFoundError: No module named 'cv2'
```

**解法：在 meta 下补软链**（不用搬 1.4 GB）：

```sh
for d in penv ld_lib models; do
    ln -sfn /vol1/@appcenter/trim.ai-runtime-rk3566/$d \
            /vol1/@appmeta/trim.ai-runtime-rk3566/$d
done
```

两条路径都能解析：

```
/var/apps/.../meta/penv/lib/python3.11/site-packages    ✓
/var/apps/.../target/penv/lib/python3.11/site-packages  ✓
```

### 坑 3：`install patch ignore: dataVol not set`

ai_manager 起来后什么都不做，只反复打：

```
install all patch...
try install all patch...
install patch ignore: dataVol not set
```

它自己的库 `ai_manager` 只有一张 `kv(id, k, v)` 表，里面只有 `db_version`。
key 名靠猜是猜不中的（`dataVol` / `DataVol` 都不对）。

**解法：开 PostgreSQL 语句日志，直接看它查什么 key。**

```sh
su postgres -c "psql -c \"ALTER SYSTEM SET log_statement='all';\""
su postgres -c "psql -c 'SELECT pg_reload_conf();'"
systemctl restart ai_manager
sleep 20
grep -A2 'from kv' /var/log/postgresql/postgresql-15-main.log | grep DETAIL
```

抓到了：

```
LOG:    execute PGBOUNCER_9: select id, v from kv where k = $1
DETAIL: parameters: $1 = 'db_version'
DETAIL: parameters: $1 = 'setting-data-vol'      ← 真正的 key
```

设上（**值是卷 ID `1`，不是路径 `/vol1`**——试路径无效）：

```sh
su postgres -c "psql -d ai_manager -c \"
  INSERT INTO kv (k,v) VALUES ('setting-data-vol','1')
  ON CONFLICT (k) DO UPDATE SET v='1', updated_at=now();\""
systemctl restart ai_manager
```

设完记得关掉语句日志：

```sh
su postgres -c "psql -c \"ALTER SYSTEM SET log_statement='none';\""
su postgres -c "psql -c 'SELECT pg_reload_conf();'"
```

### 坑 4：手动装的应用，应用中心不知道

文件放好了，ai_manager 还是认不到——它通过 `/rpc/v1/app/installed`
问应用中心「这应用装了吗」，而应用中心查的是自己的库。

**解法：往 `appcenter` 库的 `app` 表插一行。**

⚠️ **两台机器的表结构不一样**：.57 有 `appmeta_disabled` / `signature_trusted` 列，
.45 没有。照抄完整列清单会在另一台上报 `column does not exist`。

**通用写法——复制一个已有应用的行再改字段**，自动适配表结构：

```sql
BEGIN;
CREATE TEMP TABLE _ai_row AS SELECT * FROM app WHERE app_name='mali-driver' LIMIT 1;
UPDATE _ai_row SET
  id = nextval('app_id_seq'),
  app_name = 'trim.ai-runtime-rk3566',
  name = '飞牛AI引擎(RK356x)',
  version = '1.0.1',
  path = '/var/apps/trim.ai-runtime-rk3566',
  status = 'running',
  manual_install = true,
  is_stop = false, is_uninstall = false,
  source = 'official', source_id = NULL,
  disable_authorization_path = true,
  install_volume_id = 1, data_volume_id = 1,
  platform = 'arm',
  created_at = now(), updated_at = now();
INSERT INTO app SELECT * FROM _ai_row;
COMMIT;
```

⚠️ **复制行会把 `i18n_matadata` 一起带过来**，而它优先级高于 `name`，
结果应用列表里显示成 `Mali GPU Driver`。要一起改掉：

```sql
UPDATE app SET i18n_matadata =
  '{"zh-CN":{"DisplayName":"飞牛AI引擎(RK356x)","Desc":"在 RK3566/RK3568 芯片设备上运行飞牛 AI 所需的模型和环境。"}}'
WHERE app_name='trim.ai-runtime-rk3566';
```

注册完：

```
appcenter-cli status trim.ai-runtime-rk3566   ->  running
appcenter-cli check  trim.ai-runtime-rk3566   ->  Installed
```

---

## 八、验证结果

### RKNN 推理真的跑在 NPU 上

```sh
$PY -c "
from rknnlite.api import RKNNLite
import numpy as np, time
r = RKNNLite(verbose=False)
r.load_rknn('.../models/face_det.rk3568.rknn')
r.init_runtime()
x = np.random.randint(0,255,(1,640,640,3),dtype=np.uint8)
..."
```

```
I RKNN: Runtime Information, librknnrt version: 2.3.2
I RKNN: Driver Information, version: 0.9.8          ← 我们打通的那个驱动
I RKNN: Model Information, target platform: rk3568
✓ 输入 (1, 640, 640, 3) 推理成功，10 次平均 399.5 ms/次

NPU 频率：200 MHz → 600 MHz（满频）
  * 600000000: 3252 ms
```

注意 `face_det` 的输入是 **640×640**（1,228,800 字节）。喂 320×320 会报
`param input size(307200) < model input size(1228800)`，那是尺寸不对，不是驱动问题。

另外 **RK3566 上不要传 `core_mask`**：

```
E The core_mask is only supported by ['RK3588', 'RK3576'].
  Please do not set this parameter on other platforms.
```

传了 `init_runtime` 直接返回 -1。

### 官方服务二进制端到端跑通

```sh
cd /usr/trim/lib/ai_manager/com.trim.face_det/cp311
PYTHONPATH="$PWD/lib:/var/apps/trim.ai-runtime-rk3566/meta/penv/lib/python3.11/site-packages" \
./face_det.bin \
  --socket_path /tmp/facedet.sock \
  --model_format RKNN \
  --det_rknn_model .../models/face_det.rk3568.rknn \
  --rec_rknn_model .../models/face_rec.rk3568.rknn \
  --rknn_target rk3568 --rknn_core_mask 0
```

```
face_det I: RKNN pools loaded: workers_per_model=1, core_masks=[0]
            launch_model finish
face_det I: HTTP RPC socket ready at unix:///tmp/facedet.sock
```

**这就是相册实际会拉起来的那个服务，已经能在我们的 NPU 上跑。**

### 模型能不能加载，取决于 CMA

```
CmaTotal: 262144 kB     ← cmdline 里 cma=256M
```

NPU 分配的是**连续物理内存**（`__cma_alloc`），大模型要一整块：

| 模型 | 文件大小 | NPU 申请 | 结果 |
|---|---|---|---|
| face_genderage | 0.7 MB | — | ✓ |
| face_det | 8.4 MB | — | ✓ |
| face_rec | 83.4 MB | 87 MB | ✓ |
| img2vec_medium | 173.9 MB | — | ✓ |
| txt2vec_medium | 340 MB | 356 MB | ✗ 超 CMA |
| img2vec_large | 612 MB | 639 MB | ✗ 超 CMA |
| txt2vec_large | 826 MB | 864 MB | ✗ 超 CMA |

失败时的日志：

```
cma: __cma_alloc: reserved: alloc failed, req-size: 21326 pages, ret: -16
RKNPU fde40000.npu: RKNPU: failed to allocate 87351296 buffer.
E RKNN: failed to malloc npu memory, size: 87347776, flags: 0x2
Exception: RKNN init failed. error code: RKNN_ERR_MODEL_INVALID
```

**这是内存问题，不是驱动问题**，而且**会随运行时间恶化**：

```
.57 跑了一阵后   CmaFree = 130~154 MB   →  4 个模型能加载
.45 跑了 19 小时 CmaFree =    14 MB    →  基本啥都加载不了
.45 又跑了会儿   CmaFree =     2 MB
```

**所以人脸识别全套可用（检测 + 识别 + 年龄性别），以文搜图只有图片侧 medium 可用，
文本向量那个 340 MB 的模型塞不进 256 MB CMA。** 想跑大模型得把 cmdline 的
`cma=256M` 调大（512M+），但 2 GB 总内存下会很紧，得先停掉别的服务。

### 一个反直觉的坑：不要建 `/dev/rknpu`

ai_manager 二进制里有 `/dev/rknpu3`、`IsRknpu3Device` 这些字符串，
很容易以为缺个 `/dev/rknpu` 设备节点，于是：

```sh
ln -s /dev/dri/renderD128 /dev/rknpu     # ✗ 千万别这么做
```

**librknnrt 会优先去找 `/dev/rknpu`**，拿到一个 DRM render 节点后
解析不出 target type，直接段错误：

```
E RKNN: Meet unsupported target type: 0xffffffff
E RKNN: Meet unsupported rknn target type: 0xffffffff
Segmentation fault
```

删掉符号链接立刻恢复。NPU 走 DRM 子系统，只要 `/dev/dri/renderD128` 就够了。

---

## 九、在第二台机器上复现（不用重新下载 2 GB）

两台机器 Python 版本一致（3.11.2）、目录结构一致时，
**已装好的整个目录可以直接搬过去**，省掉下载和 pip 安装。

注意 `/tmp` 是 985 MB 的 tmpfs，**放不下 tar 包**。用 nc 流式传输，零磁盘占用：

```sh
# 发送端（已装好的那台）
nohup sh -c 'tar cf - -C /vol1/@appcenter \
    --exclude="trim.ai-runtime-rk3566/wheels" trim.ai-runtime-rk3566 \
    | nc -l 8899' >/tmp/nc_send.log 2>&1 &

# 接收端
nc -w 900 <发送端IP> 8899 | tar xf - -C /vol1/@appcenter
```

实测 **3.4 GB 用 96 秒**（约 35 MB/s）。

控制文件（cmd/config/manifest/图标，443 KB）单独走 scp：

```sh
# 发送端
tar czf /tmp/ai_ctrl.tar.gz -C /var/apps trim.ai-runtime-rk3566
# 接收端解到 /var/apps/ 即可，软链会自然指向正确位置
tar xzf /tmp/ai_ctrl.tar.gz -C /var/apps
```

然后再做：建 6 个卷目录 → 补 meta 软链 → 拷 librknnrt.so → 注册 app → 重启。

完整脚本见 `firmware/split/`：

| 脚本 | 用途 |
|---|---|
| `manual_install_ai.sh` | 第一台机器从零手动安装 |
| `fix_main_and_test.sh` | 修 `cmd/main` 里的旧路径 + 首次推理测试 |
| `fix_meta_penv.sh` | 补 meta 软链 |
| `trace_ai_sql.sh` / `get_kv_sql.sh` | 抓 `setting-data-vol` 这个 key |
| `set_datavol.sh` | 设数据卷 |
| `register_ai_app.sh` | 注册到应用中心 |
| `send_ai.sh` / `recv_ai.sh` | 两台机器之间搬运 |
| `setup_45_ai.sh` / `reg_45_ai.sh` | 第二台机器的配置与注册 |
| `verify_ai.sh` / `verify_45_full.sh` | 验证 |

---

## 十、待办

1. **走官方应用商店重装 AI 引擎**，然后在相册 UI 里开人脸识别 / 以文搜图实测。
   三个 AI 服务是**按需拉起**的，ai_manager 启动时会先把它们全停掉，
   等相册通过 `SrvController.Call` 调用才启动——光看进程列表是看不到的，必须真去用一次。
2. 确认走的是 NPU：用起来的时候看 `fde40000.npu` 的频率有没有从 200 MHz 升上去。
3. 要跑 large 模型：调大 `cma=`，或者先停掉吃 CMA 的服务（GPU / 视频编码 / 显示）
4. 要跑更高频率：把 PMIC 的 regulators 节点补进 DTB（飞牛 DTB 现在完全没有）

---

## 十一、坑外之坑：USB 外接盘掉线会让一切看起来像装错了

第二台机器（.45）上装完后，AI 引擎突然全部报 `Input/output error`：

```
ls: reading directory '.../target/penv': Input/output error
OSError: [Errno 5] Input/output error
```

**不是安装步骤的问题**，是 `/vol1` 那块 USB 外接盘掉线了：

```
[285.90] usb 1-1: USB disconnect, device number 2      ← 盘掉了
[285.90] I/O error, dev sda
[290.61] [sdb] 250069680 blocks: 128 GB/119 GiB        ← 重新识别，改名 sdb
[295.91] EXT4-fs (dm-1): Remounting filesystem read-only
[450.91] usb 1-1: USB disconnect, device number 3      ← 又掉
```

RAID(md0) 还挂在已经消失的旧 sda 上，所以 dm-1 一直报 I/O 错误，
ext4 自我保护挂成只读（挂载参数里会多出 `emergency_ro`）。

**数据没丢，盘也没坏，是 USB 链路不稳。** E11 这种小盒子 USB 口供电弱，
带 SSD/机械盘容易欠压掉线；而且掉线发生在 NPU 高负载测试之后约 150 秒，
NPU + CPU 满载时整机功耗上升，共用电源的话更容易掉。

教训：

1. **AI 引擎这类运行时尽量装内置 eMMC 的卷**，别装 USB 盘上
2. 看到 `emergency_ro` / 目录 I/O error，先查 `dmesg | grep -i 'usb.*disconnect'`，
   别急着怀疑自己的安装步骤
3. 盘掉线时 `rm -rf` 删不掉东西，卸载会清不干净，等盘恢复再补一刀

诊断脚本：`scripts/diag_usb_disk.sh`（全只读操作）。
