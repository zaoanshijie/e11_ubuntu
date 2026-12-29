"""Short lived, local-only display messages. A missing screen never blocks speech."""
import json,socket
MODES=('console','face','both','captions')

def send(obj,timeout):
    with socket.socket(socket.AF_UNIX,socket.SOCK_SEQPACKET) as s:
        s.settimeout(timeout)
        s.connect('/run/e11studio-screen/control')
        s.send(json.dumps(obj,ensure_ascii=False).encode())
        return json.loads(s.recv(1024))

def select(mode):
    if mode is not None and mode not in MODES:raise ValueError('请选择有效的屏幕模式')
    try:r=send({'mode':mode},3)
    except (OSError,ValueError):raise ValueError('机身屏幕服务不可用，请检查显示驱动')
    if r.get('error'):raise ValueError('切换失败，请检查控制台、屏幕分辨率和占用情况')
    return r

def event(stage,text='',levels=''):
    try:send(dict(stage=stage,text=text[:180],levels=levels[:380]),.18)
    except Exception:pass

