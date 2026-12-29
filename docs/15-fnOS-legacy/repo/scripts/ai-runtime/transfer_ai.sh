#!/bin/sh
# 两台机器之间搬运已装好的 AI 引擎，省掉 2 GB 下载和 pip 安装。
# 前提：两台 Python 版本一致（都是 3.11.x）、目录结构一致。
#
# 关键：/tmp 是 tmpfs（约 985M），放不下 3.4 GB 的 tar 包。
#       所以用 nc 流式传输，零磁盘占用。实测 3.4 GB / 96 秒（约 35 MB/s）。
#
# 用法（都 root）：
#   发送端: sudo sh transfer_ai.sh send
#   接收端: sudo sh transfer_ai.sh recv <发送端IP>
A=${APP_NAME:-trim.ai-runtime-rk3566}
PORT=${PORT:-8899}
VOL=${VOL:-/vol1}
MODE=$1

case "$MODE" in
send)
  echo "=== 待发送内容"
  du -sh $VOL/@appcenter/$A/* 2>/dev/null | sed 's/^/  /'
  pkill -f "nc -l $PORT" 2>/dev/null
  sleep 1
  # wheels 装完就没用了，排除掉少传 139 MB
  nohup sh -c "tar cf - -C $VOL/@appcenter --exclude='$A/wheels' $A | nc -l $PORT" \
    >/tmp/nc_send.log 2>&1 &
  sleep 3
  ss -tlnp 2>/dev/null | grep $PORT | sed 's/^/  监听: /' || echo "  ✗ 没监听上"
  echo
  echo "  控制文件也要传（443 KB，走 scp 即可）："
  tar czf /tmp/ai_ctrl.tar.gz -C /var/apps $A
  chmod 644 /tmp/ai_ctrl.tar.gz
  echo "  ✓ 已打包 /tmp/ai_ctrl.tar.gz"
  echo
  echo "  现在去接收端跑: sudo sh transfer_ai.sh recv <本机IP>"
  echo "  ⚠ nc 只接受一次连接，接收失败要重跑 send"
  ;;
recv)
  SRC=$2
  [ -z "$SRC" ] && { echo "用法: sudo sh transfer_ai.sh recv <发送端IP>"; exit 1; }
  mkdir -p $VOL/@appcenter
  echo "=== 从 $SRC:$PORT 接收（流式，不写临时文件）"
  START=$(date +%s)
  nc -w 900 "$SRC" $PORT | tar xf - -C $VOL/@appcenter
  echo "  tar 退出码: $?   耗时 $(( $(date +%s) - START )) 秒"
  echo
  du -sh $VOL/@appcenter/$A/* 2>/dev/null | sed 's/^/  /'
  echo "  模型: $(ls $VOL/@appcenter/$A/models/ 2>/dev/null | wc -l) 个"
  $VOL/@appcenter/$A/penv/bin/python3 -c "import sys; print('  Python:', sys.version.split()[0])" 2>&1 | head -2
  echo
  echo "  控制文件解到 /var/apps/ 后接着做："
  echo "    tar xzf /tmp/ai_ctrl.tar.gz -C /var/apps"
  echo "    sudo sh fix_paths_and_datavol.sh"
  echo "    sudo sh register_ai_app.sh"
  echo "    重启让 NPU DTB 生效"
  ;;
*)
  echo "用法:"
  echo "  发送端: sudo sh transfer_ai.sh send"
  echo "  接收端: sudo sh transfer_ai.sh recv <发送端IP>"
  ;;
esac
