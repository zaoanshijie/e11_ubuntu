# audio：ACM8623 功放驱动

来源：旧 E11 项目 `firmware/audio-drv/acm8623.c`（按 ACM8625P Datasheet V1.0 第 13 章手写，公开渠道无官方驱动）。

- 设备：`/i2c@fe5c0000/acm8623@0c`，`compatible = "acme,acm8623"`，`pwdn-gpios = GPIO0_17`（高有效，=1 才应答 I2C），`power-gpios = GPIO0_23`。
- 声卡：`simple-audio-card`，CPU DAI = `i2s1_8ch`，`bitclock-master` / `frame-master` 指向 CPU（ACM8623 是纯 I2S 接收端）。
- ALSA 控件：`Playback Volume Left` / `Playback Volume Right`，默认 `0x80`（−40 dB）；音量键守护进程步进 6（3 dB/次）。
- 已知坑：`snd_soc_component_set_drvdata()` 必须调用；`SOC_SINGLE_EXT_TLV` 的 `private_value` 是 `struct soc_mixer_control *`；SPDIF 抢占 `gpio1-4` 会导致 I2S1 无声，需确保 `/spdif@fe460000` 关闭。

主线 6.18.70 状态：**待重编上机**。
