# E11 Ubuntu 网络 RC5：RTL8822ES 蓝牙实验

适用旧机 USB Ubuntu 24.04、6.18.70、RC4 ethernet0 符号版 DTB。实验预发布，不是完整镜像。未修改默认 DTS、U-Boot、eMMC 或系统自启动。普通重启即不再加载实验配置。不要在新机直接替换启动文件。

## 证据和修改

原厂 Android A/B 内核树均使用 UART1 M0，BT 使能 GPIO2_B7、设备唤醒 GPIO2_C1、主机唤醒 GPIO2_C0。vendor 的 bt_vendor.conf 指向 ttyS1。实验覆盖层补 device-wake-gpios，未启用主机唤醒中断。沿用 scripts/build-bt-lab.sh 的 8822E 补丁和 8822CS H5 匹配回退。

旧机直接测试 115200 8E1，每组发五次 H5 SYNC，RTS 与设备唤醒四种高低组合每组收到 48 字节，含 SYNC_RSP。8N1 的 H4 Reset 和 H5 SYNC 均无返回。说明链路可用，但不能证明之前 RX=0 的唯一原因是唤醒线或校验位。内核原本就请求偶校验。

## 复现（开发环境）

- 从有权使用的原厂 vendor 文件系统取 firmware/rtl8822es_8822cs_fw 与 firmware/rtl8822es_8822cs_config，非 mp 文件。运行 `python3 tools/e11_bt_stage.py /path/to/vendor/firmware bt-test`。只接受本次核验的 81864 和 53 字节文件及对应摘要；缺件、截断、超长、错摘要、已有输出均测试拒绝。仓库与附件不提供原厂固件。
- 使用与目标相同的内核构建目录运行 `KDIR=/path/to/kernel bash scripts/build-bt-lab.sh`。实验模块 btrtl.ko 和 hci_uart.ko 放入 bt-test 根目录，不覆盖系统模块。
- `dtc -@ -I dts -O dtb -o bt.dtbo dts/e11-bt-lab.dtso`，再 `fdtoverlay -i rk3566-e11-ethernet0-rc4.dtb -o bt5.dtb bt.dtbo`。实测合成件 SHA256 为 `39a672419063f84dc2bcc44b7b3b5fd1bcb400ce1d0298554dea7063428cd507`。通过串口仅本次在 RAM 选择该 DTB，沿用 USB 的 Image、uInitrd、根分区和原参数，不保存环境。
- 测试目录必须 root 独占且不可由普通用户改写。仅在已确认没有其他蓝牙驱动占用的测试系统，root 进入 bt-test，执行 `echo "$PWD" > /sys/module/firmware_class/parameters/path`、`modprobe -a bluetooth btbcm btqca crc-ccitt`、`insmod ./btrtl.ko`、`insmod ./hci_uart.ko`。该搜索路径影响整个系统，测试后重启还原。
- 先用 `btmgmt -i 0 info` 确认 powered，再 `bluetoothctl --timeout 10 scan le`。`sudo python3 -I tools/e11_mac_audit.py` 仅对 UART1 板载控制器比较 ID4，不输出原始地址。无控制器时 bluetooth 为 null；地址不可用时 equals_ID4 为 null。

## 旧机验收边界

两次独立热启动均识别 0c/000e/8822，固件版本 0x0352d597，UART RX 均超过 9000 字节。首次启动通过三轮管理层关开；第二次刚加载立即扫描未启动，等 powered 后重新扫描发现 4 个不同 LE 对端。两轮控制器地址行一致，均不等于旧机按背标推算重建的 ID4。未改写地址，不据此推断新机或全部批次，也未证明地址来自蓝牙 eFuse。

仍有 UART DMA 请求失败告警；不宣称已验证冷启动、配对、经典蓝牙音频、休眠唤醒、并发吞吐或长期稳定性。默认系统仍未集成实验模块及固件。
