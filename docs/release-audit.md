# RC8 构建、调试与发布检查

## 现场记录的范围

[按时间记录](verification-20270101.md)涵盖引导只读核验、冷启换盘、eMMC 单次往返、网络与音频临时配置，末节链接 USB 速率、相机、云台操作和异常。各分册保留测试命令、影响范围、回退方式与结论。这里记录发布操作。地址、账号、同机备份、校验守卫、私有固件、原始日志和实际网络参数仅存现场。未向公共镜像安装调试登录密钥。

## 本轮操作

1. 对比 main 的 RC7 提交与实验分支，核查未提交的 Wi-Fi 构建、USB 检查、devfreq 统计修复和退出清理。核对旧构建树，发现 OpenSSH 安装时会生成主机密钥。修正打包流程以删除主机公私钥。首启由 e11-ssh-hostkeys.service 执行 ssh-keygen -A，ssh.service 依赖该单元。锁定 root 密码，保留普通 e11 实验用户。每台设备使用干净镜像首次启动。不要克隆已经启动的系统。
2. 在构建机新目录复制已配置内核的独立副本，用固定版本 Ubuntu Base 和 apt 缓存构建，使用临时镜像源，打包前恢复系统源。非交互 sudo 未继承凭据时停止，改在有终端的会话从头执行。未调整宿主权限策略。基线与正式构建参数见 [Wi-Fi](port/wifi.md) 与同标签 build.yml。CI 通过 Git 获取固定目录树，归档 GPL 源码。实验模块与 DTB 通过 build-extras.sh 打包到 lab，不进入自动加载索引。
3. 在 Linux 上运行 tools/test_system_mac.py、tools/dev/test-storage.py、scripts/test-pan-{calibration,detection,policy,resume}.py，检查 shell 语法。Windows 运行 scripts/test-pan-panel.py 并检查写盘脚本语法。禁止将 test-pan-guards.py 或 test-pan-optical.py 当离线测试。写盘工具增加压缩包旁文件、长度、扇区、换盘复核和分块写入保护。发布阶段不操作实盘。
4. 检查跟踪文件及 ZIP 清单。运行 python3 tools/dev/check-public.py，检查开发文档、工作流及脚本中的内网地址和私钥标志。以 tar --zstd -tf out/ubuntu-rootfs.tar.zst 管道传入同一脚本的 --inventory，发现主机密钥、登录材料、本机绑定或额外网络连接时停止。公开构建不使用现场增补包。
5. 在无实盘的工作区运行 CI=1 python3 tools/dev/check-usb-wifi.py out .work/image/kernel。解压普通文件并检查 GPT、两个 ext4、UUID、启动脚本 CRC、Image 密实程度、内核、DTB、initramfs、fstab、数据初始化屏蔽、无线模块及实验文件。用 debugfs 检查 /etc/ssh、用户目录、连接配置和首次启动服务。现场 SSH 仅用于构建和调试，不作为镜像输入。
6. 提交开发分支后快进合入 main。按提交核对 build 五项作业；全绿后推送 usb-v0.1.8-rc8。usb-release.yml 只接收相同提交的成功 main 构建，校验原版 RC6 和 zstd 摘要，按 scripts/package-usb.sh 清单创建预发布，逐件核对 GitHub 摘要。保留原有标签。仅清理已合并且停用的测试分支，任何独立提交另行核对。

## 下一步

[旧机整盘回读、三次冷启和一次热启](E11-RC8.md)之后，才进入新机原厂基线、可恢复备份和显示验证。CI 日志从该提交的 Actions 查阅。不得用编译成功替代实机验证。
