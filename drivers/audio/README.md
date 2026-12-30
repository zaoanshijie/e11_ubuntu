# audio：ACM8623 功放驱动

来源：旧 E11 项目 `firmware/audio-drv/acm8623.c`（按 ACM8625P Datasheet V1.0 第 13 章手写，公开渠道无官方驱动）。

- 设备：`/i2c@fe5c0000/acm8623@c`，`compatible = "acme,acm8623"`，`pwdn-gpios = GPIO0_17`（高有效，=1 才应答 I2C），`power-gpios = GPIO0_23`。
- 声卡：`simple-audio-card`，CPU DAI = `i2s1_8ch`，`bitclock-master` / `frame-master` 指向 CPU（ACM8623 是纯 I2S 接收端）。
- ALSA 控件：`Playback Volume Left` / `Playback Volume Right`，默认 `0x80`（−40 dB）；音量键守护进程步进 6（3 dB/次）。
- 已知坑：`snd_soc_component_set_drvdata()` 必须调用；`SOC_SINGLE_EXT_TLV` 的 `private_value` 是 `struct soc_mixer_control *`；SPDIF 抢占 `gpio1-4` 会导致 I2S1 无声，需确保 `/spdif@fe460000` 关闭。

主线 6.18.70 状态：**旧机扬声器基础播放通过（2026-12-30）**。

- 临时加载 `acm8623.ko`，ALSA 设备 `hw:rockchipi2s1sou,0`，播放时状态寄存器 `0x16` 从 `02` 变为 `03`，停止后回到 `02`。
- 左右音量保持 128（−40 dB）。短音可听；长测使用 48 kHz、S16_LE、双声道、600 Hz 正弦，三段各 3 秒、间隔 1 秒，首尾各约 20 ms 渐变。`aplay` 成功，现场确认有声音、无杂音。
- 之前读到 `FAULT2 (0x18) = 04`，原因未定。未覆盖左右声道独立性、其他采样率、长时间稳定性或镜像开机自动加载。
