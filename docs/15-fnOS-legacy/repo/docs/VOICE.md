# 在 E11 上复现“小飞小飞”

先做离线唤醒，确认面板音频正常后再选择是否开通单轮问答。下列步骤整理自样机，尚待另一台设备从空目录复测。目录名中的 57 是历史脚本约定，无需修改设备 IP。

## 1. 前提和备份

先按[硬件基线](BASELINE.md)验收。需要 systemd、ALSA 工具、pgrep、curl、bzip2、tar、sha256sum、带 pip 的 ARM64 CPython 3.11 和 admin 用户。目标机以 admin 登录。面板必须运行，结束播放（包括暂停状态）和录像。第一次启用会重启面板运行服务。先备份面板设置和用户数据，记录服务状态。不要在多人可写目录中运行 sudo 脚本，执行前审阅代码。

```bash
uname -r
/usr/bin/python3 -V
systemctl show e11panel-runtime -p User -p ActiveState
sha256sum /vol1/@appcenter/e11panel/server/panel.py
cat /proc/asound/card{0/pcm0p,1/pcm0c}/sub0/status
df -h /home/admin
free -h
```

预期内核 `6.18.18.c1202-trim`，面板为 active、admin，源码 SHA-256 为 `fdef1073868dc787c46a181030cab35e2313314797261a014d112d29f837f807`。两处状态均为 closed，卡 0 为 rockchipi2s1sou，卡 1 为 E11PDM。不一致时停下核对，保留脚本的版本保护。

以下首次安装段落在**目标机**同一 Bash 会话执行。将导出包解压至自己的私有目录，进入含 README.md 的根目录。已有部署请跳至第 5 节，避免覆盖。

```bash
set -eu
umask 077
test "$(id -un)" = admin
W=/home/admin/e11-wake57
T=/home/admin/e11-talk57
test ! -e "$W" && test ! -e "$T" || exit 1
backup=$(mktemp -d /home/admin/e11-before-XXXXXXXX)
systemctl show e11panel-runtime -p User -p ExecStart -p DropInPaths > "$backup/panel-unit.txt"
cp -p /vol1/@appcenter/e11panel/server/panel.py "$backup/"
echo "$backup"
mkdir "$W" "$T"
cp wake57/{wake.py,keywords.txt,audio.conf,panel.conf,pcm-wrapper,start.sh,stop.sh} "$W/"
cp talk57/{wakeup.py,talk.py,voice.py,bridge.py,nasctl.py,prepare.sh,activate.sh,resume.sh,rollback.sh,test.sh} "$T/"
echo "a723c47a02f2d77e50181392689d08269707750891af40c3e4c0d53604f975b5  $W/wake.py" | sha256sum -c -
```

若校验失败，检查是否被 Git 转为 CRLF。备份目录只留本机。脚本不会覆盖面板源码或全局 ALSA 设置。

## 2. 准备运行库与模型

用以下函数下载、核对哈希并去掉归档顶层目录。资源来自 sherpa-onnx 项目。联网下载与语音运行是两个阶段，可在相同架构的机器预先准备资源。模型、库和提示音需自行取得并核对许可，小雅模型卡中的数据集有非商用限制。

```bash
/usr/bin/python3 -m pip install --only-binary=:all: --no-deps --target "$W/lib" sherpa-onnx==2.0.4 sherpa-onnx-core==2.0.4
PYTHONPATH="$W/lib" /usr/bin/python3 -c 'import sherpa_onnx'
fetch_model() {
  dest=$1
  archive="$dest.tar.bz2"
  curl -fL "https://github.com/k2-fsa/sherpa-onnx/releases/download/$2/$3.tar.bz2" -o "$archive"
  echo "$4  $archive" | sha256sum -c -
  mkdir "$dest"
  tar -xjf "$archive" --strip-components=1 -C "$dest"
}
fetch_model "$W/model" kws-models sherpa-onnx-kws-zipformer-wenetspeech-3.3M-2024-01-01 b2f7c89690dc8ce4c6ed6afeab7cd800c36ad1421fb6b6302b4a4b194cf7f35f
```

准备自己有权使用的短提示音“我在，请说”，保存为 `/home/admin/e11-wake57/reply.wav`。有 ffmpeg 时可将自己的录音转换为 48 kHz 双声道 PCM。

```bash
ffmpeg -nostdin -n -i "我的提示音.wav" -ar 48000 -ac 2 -c:a pcm_s16le "$W/reply.wav"
sudo bash "$W/start.sh"
systemctl is-active e11-xiaofei
sudo journalctl -u e11-xiaofei -n 12 --no-pager
```

## 3. 离线验收

看到 ready 后，约一米处说“小飞小飞”三次，间隔五秒。应听到提示音。此时不会回答问题，可到此为止。关键词见 `wake57/keywords.txt`，评分 2.1、阈值 0.10。麦克风持续采集，本地识别，未实现回声消除。音频共享仅通过面板临时 PATH 生效，dsnoop 共享 16 kHz 四通道采集，dmix 共享 48 kHz 双声道播放。直接独占硬件的程序仍可能冲突。

## 4. 可选的云端多轮文本问答

仅在允许发送识别文字时执行。继续使用上面的 Bash 会话。先确认服务商、HTTPS 兼容端点和模型符合你的要求，接口可能计费。语音进程隔离外网，`e11-qwen` 仅支持 `https://` 公共端点（拒绝重定向、内网地址与本地回环），通过 Chat Completions 接口发送系统提示、当前活跃会话内最多 6 轮上下文文本及模型参数。录音不随请求发送。普通问答不写入应用问答日志，服务商对文本的留存另行核对。误唤醒可能把旁人的话识别并发出。每分钟最多 12 次请求，另在服务商侧控制额度。

```bash
fetch_model "$T/asr" asr-models sherpa-onnx-zipformer-ctc-small-zh-int8-2025-07-16 6a71c0cc442ba85ac1455ca23e4561e2a1ef18e55269a184a649d54e9cd0524c
fetch_model "$T/tts" tts-models vits-piper-zh_CN-xiao_ya-medium-int8 eab027e194e70289233cf12308373611fa4e2e96ef2d97354ef433ab663d831f
```

以下配置段也适用于轮换密钥。请在目标机交互式终端以 admin 运行。输入隐藏，使用临时文件原子替换。配置仍为明文，admin 和 root 可读，禁止提交。每轮请求重新读取配置。

```bash
/usr/bin/python3 -I - <<'PY'
import getpass, json, os, pathlib, tempfile
d = pathlib.Path('/home/admin/e11-talk57/cfg')
d.mkdir(mode=0o700, exist_ok=True)
assert not d.is_symlink() and d.stat().st_uid == os.getuid()
d.chmod(0o700)
key = getpass.getpass('API Key > ').strip()
if not key:
    raise SystemExit('Empty key')
with tempfile.NamedTemporaryFile(mode='w', dir=d, delete=False) as f:
    json.dump(dict(base_url='https://<你的服务商>/v1',
                   model='<模型 ID>', api_key=key), f)
os.replace(f.name, d / 'api.json')
PY
sudo bash /home/admin/e11-talk57/resume.sh
```

预热约 45～60 秒。说“小飞小飞”，提示结束后等半秒，问“中国的首都是哪里”。听到回答后无需再次唤醒，约 10 秒内可直接继续追问（如“那里有什么著名的美食”）；单次会话最多保留 6 轮上下文、最多连续 10 轮。说“再见”“不用了”“结束对话”等退出词，或答完后静音约 10 秒超时，都会自动结束会话并清空上下文。首轮约 4 秒未说话会退出，单轮最长采集约 8.3 秒，停顿约一秒结束。

本地控制与只读状态查询采用**“本地离线直控 + 云端大模型技能兜底”**双层路由，不外发 NAS 文件清单或系统监控数据：
- **本地离线快路径（`e11-nasctl`，仅放行 `127.0.0.1` 回环，断网可用）**：明确短口令直接毫秒级本地执行——音乐支持“播放音乐”“播放〈歌名/歌手〉”“下一首”“上一首”“暂停播放”“继续播放”“停止播放”“随机/单曲循环/列表循环/顺序播放”“音量调到百分之五十”“声音大一点/小一点”“静音”，与 E11 控制面板实时同步；播歌期间喊“小飞小飞”自动暂挂音乐，调音量或查询后自动续播。只读状态支持“查询存储空间”“系统负载多少”“查看内存占用”“设备温度”“运行时间/系统版本”“系统状态”。
- **云端语义技能兜底（联网时 `e11-qwen` 开放 `device_skill` 工具调用）**：当口语晦涩（如“屋里太冷清整点动静”“来点周董的旋律”“太震耳朵收着点”“瞅瞅盘快塞满没”）或长句混合闲聊与设备指令（如“今天真累安慰我一句然后顺便换一首歌”）时，云端返回结构化动作与可选前缀回应，由本机 `e11-nasctl` 本地匹配曲库或读取系统指标执行。断网时若云端不可达，长句会自动回退至本地宽松匹配。摄像头录像收音期间仍自动跳过唤醒。

## 5. 检查、恢复和回滚

在新的 Bash 会话中执行以下诊断，部分服务未启动时 is-active 会返回非零状态。

```bash
systemctl is-active e11-xiaofei e11-nasctl e11-localvoice e11-qwen
systemctl show e11-xiaofei -p ExecStart
sudo journalctl -u e11-xiaofei -u e11-nasctl -u e11-localvoice -u e11-qwen -n 30 --no-pager
```

问答模式应返回四个 active，ExecStart 应指向 `wakeup.py`。离线模式仅需首个 active，并指向 `wake.py`。启动日志中的 local only 只描述唤醒处理，不能单独用来判断是否启用了云端。仅有提示音时检查服务状态、模型目录、配置权限及 HTTP 错误。不要打印密钥。`test.sh` 需要另备 16 kHz 单声道 S16_LE 合成问题 `q1.wav`，会请求真实接口并把合成问答写入日志，默认跳过。

重启后临时服务消失，配置和模型保留。确认面板已启动且音频空闲，恢复问答运行 `sudo bash /home/admin/e11-talk57/resume.sh`，只恢复离线唤醒运行 `sudo bash /home/admin/e11-wake57/start.sh`。二选一。

按需逐行退回。准备阶段失败后也应检查残余服务并执行第一行。第二行会停止唤醒并撤销面板临时音频设置，可能重启面板，请先结束播放和录像。

```bash
sudo bash /home/admin/e11-talk57/rollback.sh
sudo bash /home/admin/e11-wake57/stop.sh
```

仅退出问答后检查离线唤醒，若原服务已退出，按上文手动启动离线版。完全撤销后检查三项均非 active，面板仍可播放和录制带声音的 MP4。磁盘上的密钥文件仍保留，停用时请在服务商处撤销密钥。
