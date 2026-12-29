"""Build an E11 Studio FPK on Linux, without copying the working tree or local cfg."""
import argparse,hashlib,io,json,re,shutil,subprocess,tarfile,tempfile,zipfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
APP=ROOT/'e11studio'
files="""manifest ICON.PNG ICON_256.PNG config/resource config/privilege
app/ui/config app/ui/images/icon_256.png app/ui/images/icon_64.png app/bin/aplay app/bin/arecord""".split()
files.extend('cmd/'+n for n in 'main install_init install_callback uninstall_init uninstall_callback upgrade_init upgrade_callback config_init config_callback'.split())
files.extend('app/server/'+n for n in '''audio.conf resources.json deploy.py make_prompt.py index.html trim.js
panel.py studio.py cloud.py display.py screen.py wakeup.py worker.py bridge.py nasctl.py talk.py voice.py PYPINYIN-LICENSE.txt pinyin.json'''.split())
VERSION=re.search(r'(?m)^version\s*=\s*([\d.]+)',(APP/'manifest').read_text('utf8'))[1]

def source():
    screen_hash=hashlib.sha256((APP/'app/server/screen.py').read_bytes()).hexdigest()
    if screen_hash not in (APP/'cmd/main').read_text():raise ValueError('Update screen.py SHA-256 in cmd/main')
    for name in files:
        p=APP/name
        if p.resolve()!=p.absolute():raise ValueError(name)
        data=p.read_bytes()
        if name.endswith('.py'):compile(data,name,'exec')
        if re.search(rb'sk-[\w.-]{12,}|192\.168\.5\.|BEGIN [A-Z ]*PRIVATE KEY',data):raise ValueError(name)
        yield name,data

def source_zip(out):
    with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED) as z:
        for n,b in source():z.writestr('e11studio/'+n,b)
        for f in ['tools/build_studio.py','panel-tests/studio-smoke.py','panel-tests/fresh-install.py','panel-tests/setup-ui.cjs','docs/STUDIO.md','docs/DEPLOY.md','docs/VOICE.md','docs/BASELINE.md','E11-fnOS-USB3.0硬盘兼容与自动重启复现指南.md']:
            z.write(ROOT/f,f)
        z.writestr('README.md',(ROOT/'docs/DEPLOY.md').read_text('utf8').replace('](STUDIO.md)','](docs/STUDIO.md)'))

def build(out,assets=None,sign=False):
    with tempfile.TemporaryDirectory(dir=out.parent) as temp:
        d=Path(temp)
        (d/'wizard').mkdir()
        for name,b in source():
            p=d/name
            p.parent.mkdir(parents=True,exist_ok=True)
            p.write_bytes(b)
            if name.startswith(('app/bin/','cmd/')):
                p.chmod(0o755)
                subprocess.run(['bash','-n',p],check=True)
        if assets:
            dst=d/'app/assets'
            dst.mkdir()
            for item in json.loads((d/'app/server/resources.json').read_text()):
                h=item['sha256']
                with (assets/h).open('rb') as f:
                    if hashlib.file_digest(f,'sha256').hexdigest()!=h:raise ValueError('bad resource '+h)
                shutil.copyfile(assets/h,dst/h)
        # fnOS may unpack as root while the runtime is unprivileged.
        for f in d.rglob('*'):
            name=f.relative_to(d).as_posix()
            f.chmod(0o755 if f.is_dir() or name.startswith(('app/bin/','cmd/')) else 0o644)
        subprocess.run(['fnpack','build']+([] if sign else ['--nosign']),cwd=d,check=True)
        fpk=d/'e11panel.fpk'
        with tarfile.open(fpk) as t:
            assert t.getmember('cmd/main').mode&0o111
            if not sign:
                with t.extractfile('app.tgz') as f:
                    assert hashlib.file_digest(f,'md5').hexdigest().encode() in t.extractfile('manifest').read()
            with tarfile.open(fileobj=t.extractfile('app.tgz'),mode='r|gz') as app:
                expected={f.relative_to(d/'app').as_posix():f for f in (d/'app').rglob('*') if f.is_file()}
                expected.update({f.relative_to(d).as_posix():f for f in (d/'config').glob('*') if f.is_file()})
                for entry in app:
                    assert entry.mode & (0o001 if entry.isdir() else 0o004),entry.name
                    if entry.isdir():continue
                    name=entry.name.removeprefix('./')
                    assert entry.isfile() and name in expected,name
                    origin=expected.pop(name)
                    if name.startswith('bin/'):assert entry.mode&0o111
                    with app.extractfile(entry) as x,origin.open('rb') as y:
                        assert hashlib.file_digest(x,'sha256').digest()==hashlib.file_digest(y,'sha256').digest()
                assert not expected,expected
        fpk.replace(out)

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--offline-assets',type=Path,help='local private directory containing five SHA-256 named archives')
    parser.add_argument('--source',action='store_true')
    parser.add_argument('--sign',action='store_true',help='use fnpack configured developer certificate')
    args=parser.parse_args()
    dist=ROOT/'dist'
    dist.mkdir(exist_ok=True)
    variant='source.zip' if args.source else 'offline-arm.fpk' if args.offline_assets else 'online-arm.fpk'
    out=dist/f'E11-Studio-{VERSION}-{variant}'
    if args.source:source_zip(out)
    else:build(out,args.offline_assets,args.sign)
    with out.open('rb') as f:print(out.name,hashlib.file_digest(f,'sha256').hexdigest())
