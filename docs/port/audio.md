# ACM8623 扬声器｜低音量播放通过

RC8 更新见[手机配对、断连和扬声器试播记录](../verification-20270101.md)。旧机低音量外放已听到，持续连接与自动路由仍未验收。

**问题与依据**：[功放源码](../../drivers/audio/acm8623.c)、[移植记录](../../drivers/audio/README.md)。仅见声卡不能证明功放输出。注意 SPDIF 与 I2S1 复用、component drvdata 和音量控件 private_value。初始 Driver off，FAULT2=04；静音流不能验音质。

**处理与证据**：fe042be，`AUDIO_ONLY=1 bash scripts/build-lab-drivers.sh` 隔离编译，断电接线后临时加载。48 kHz、S16_LE 双声道，−40 dB、600 Hz，三次各 3 秒、间隔 1 秒。播放时 STATE_RPT=03，用户确认有声无杂音。

**未解决**：FAULT2=04 含义未闭环，不等同无故障；未验冷启、休眠恢复与录音。下一轮比较待机/播放/停流状态、确认保护位与温升；不默认加音量，不随启动自动放音。
