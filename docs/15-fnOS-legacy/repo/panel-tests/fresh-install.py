"""Only in a disposable Linux namespace, with empty /vol1/1000 and /run. See DEPLOY.md."""
import sys,time,subprocess,os,json,array,wave
from pathlib import Path
home=Path('/vol1/1000')
run=Path('/run/e11panel')
if not Path('/run/studio-fixture').is_file() or any(home.iterdir()) or Path('/dev/snd').exists():
    raise SystemExit('Requires an empty isolated test namespace')
if Path('/home/admin/e11-talk57/cfg').exists() or Path('/home/admin/e11-wake57/lib').exists():
    raise SystemExit('Refusing to use legacy assets')
run.mkdir()
server=Path.cwd()/'server'
sys.path.insert(0,str(server))
import studio,deploy
assert studio.settings()['cloud'] is False
assert studio.settings().get('api_key') is None
def start_and_wait():
    (run/'setup.json').unlink(missing_ok=True)
    start=time.monotonic()
    app=subprocess.Popen([sys.executable,'-B',str(server/'panel.py')])
    try:
        last=None
        while time.monotonic()-start<480:
            assert app.poll() is None,'panel exited'
            status=deploy.status()
            if status['text']!=last:
                last=status['text']
                print(status,flush=True)
            if status['stage']=='error':raise RuntimeError(last)
            if status['stage']=='ready':break
            time.sleep(1)
        else:raise TimeoutError
        assert all((home/d).is_dir() for d in ['Music','Photos/E11','Videos/E11'])
        assert not (run/'voice.json').exists()
        print('Ready in',round(time.monotonic()-start,1),'s. No listening flag.',flush=True)
    finally:
        app.terminate()
        app.wait(timeout=15)
start_and_wait()
mark=deploy.ACTIVE/'verified.json'
t=mark.stat().st_mtime_ns
start_and_wait()
assert mark.stat().st_mtime_ns==t
print('Warm start reused cache',flush=True)
if (server.parent/'assets').is_dir():
    (deploy.ACTIVE/'model/tokens.txt').write_bytes(b'corrupt')
    start_and_wait()
    assert mark.stat().st_mtime_ns!=t and deploy.valid(deploy.ACTIVE)
    print('Repair verified',flush=True)
(run/'keywords.txt').write_text(studio.keyword('小飞小飞'))
import wakeup
assert wakeup.k.create_stream() is not None
print('KWS initialized',flush=True)
import voice
raw=subprocess.check_output(['ffmpeg','-v','error','-i','reply.wav','-f','s16le','-ar','16000','-ac','1','-'])
audio=[i/32768 for i in array.array('h',raw)]
text=voice.transcribe(voice.asr(),audio)
print('Local TTS to ASR',text,flush=True)
assert text.strip()
import nasctl
assert nasctl.handle_status('运行时间','运行时间')['matched']
print('FRESH-PASS',flush=True)
