"""Idle until the administrator starts this session. No persisted start flag."""
import json, os, signal, subprocess, sys, time
from pathlib import Path
from studio import RUN, unit

role=sys.argv[1]
folder=unit(role)
flag=RUN/'voice.json'
script={'wake':'wakeup','nasctl':'nasctl','localvoice':'talk','qwen':'bridge'}[role]
marker=folder/({'wake':'ready','nasctl':'sock','localvoice':'notify','qwen':'api'}[role])
child=None
failed=False

def cleanup():
    global child
    if child:
        try:
            os.killpg(child.pid,signal.SIGTERM)
            child.wait(timeout=3)
        except subprocess.TimeoutExpired:
            os.killpg(child.pid,signal.SIGKILL)
            child.wait()
        except ProcessLookupError:pass
        child=None
    for name in (marker,folder/'busy',folder/'running'):
        name.unlink(missing_ok=True)

if role=='qwen':
    import cloud,threading
    threading.Thread(target=cloud.serve,daemon=True).start()

def stop(*_):raise SystemExit
signal.signal(signal.SIGTERM,stop)
try:
    cleanup()
    while True:
        (folder/'alive').touch()
        try:cfg=json.loads(flag.read_text())
        except FileNotFoundError:cfg=None
        if not cfg:
            if child:cleanup()
            (folder/'error').unlink(missing_ok=True)
            failed=False
        elif child:
            if child.poll() is not None or (not marker.exists() and time.monotonic()-started>140):
                cleanup()
                (folder/'error').touch()
                failed=True
        elif not failed and (role!='qwen' or cfg['cloud']):
            if role=='wake' and not all((unit(r)/name).exists() for r,name in
                [('localvoice','notify'),('nasctl','sock')]+([('qwen','api')] if cfg['cloud'] else [])):
                time.sleep(.5)
                continue
            env=dict(os.environ,THRESH={'low':'0.18','high':'0.06','normal':'0.10'}[cfg['sensitivity']],
                     E11_SPEECH='1' if cfg.get('tts_enabled') else '0',E11_CLOUD='1' if cfg['cloud'] else '0',E11_TURNS=str(cfg['turns']),E11_WORD=cfg['word'])
            (folder/'running').touch()
            started=time.monotonic()
            child=subprocess.Popen([sys.executable,'-Bu',str(Path(__file__).with_name(script+'.py')),'--live'],
                                   env=env,start_new_session=True)
        time.sleep(.75)
finally:
    cleanup()
    (folder/'alive').unlink(missing_ok=True)
