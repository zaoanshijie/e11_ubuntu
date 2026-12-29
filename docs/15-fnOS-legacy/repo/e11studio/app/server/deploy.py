"""E11 Studio, private user-space provisioning. No pip, shell installer or system changes."""
import fcntl,hashlib,json,os,platform,shutil,subprocess,sys,tarfile,tempfile,time,zipfile
from pathlib import Path

SERVER=Path(__file__).resolve().parent
MEDIA=SERVER.parent/'assets'
DATA=Path('/vol1/1000/.e11-panel')
ACTIVE=DATA/'speech-v1'
STATUS=Path('/run/e11panel/setup.json')
LOCKFILE=Path('/run/e11panel/setup.lock')
ITEMS=json.loads((SERVER/'resources.json').read_text('utf8'))
ENGINE='sherpa_onnx/lib/_sherpa_onnx.cpython-311-aarch64-linux-gnu.so'
REQUIRED=['lib/'+ENGINE,'lib/sherpa_onnx/lib/libonnxruntime.so','lib/sherpa_onnx/__init__.py',
 'model/tokens.txt','asr/model.int8.onnx','asr/tokens.txt','tts/zh_CN-xiao_ya-medium.onnx',
 'tts/tokens.txt','tts/lexicon.txt','tts/date.fst','tts/number.fst','tts/phone.fst','reply.wav']
REQUIRED.extend('model/'+n+'-epoch-12-avg-2-chunk-16-left-64.int8.onnx' for n in ('encoder','decoder','joiner'))
LABEL={'lib':'语音运行库','asr':'中文识别','tts':'中文播报','model':'离线唤醒'}

class SetupError(Exception):pass

def progress(stage,text,percent):
    p=STATUS.with_suffix('.new')
    p.write_text(json.dumps(dict(stage=stage,text=text,percent=percent)),encoding='utf8')
    p.replace(STATUS)

def status():
    try:return json.loads(STATUS.read_text())
    except (OSError,ValueError):return dict(stage='loading',text='正在检查设备',percent=0)

def digest(p):
    with p.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()

def package_id():
    return digest(SERVER/'resources.json')

def valid(path):
    if path.is_symlink():return False
    try:
        record=json.loads((path/'verified.json').read_text())
        if record['id']!=package_id():return False
        files=record['files']
        return all(k in files for k in REQUIRED) and all(
          not Path(k).is_absolute() and '..' not in Path(k).parts and (path/k).is_file()
          and not (path/k).is_symlink() and digest(path/k)==v for k,v in files.items())
    except (OSError,KeyError,ValueError,TypeError,AttributeError):return False

def acquire(item,cache,i):
    name=item['sha256']
    path=MEDIA/name
    label=LABEL[item['kind']]
    pct=4+16*i
    if not path.is_file():
        if MEDIA.is_dir():raise SetupError('离线包不完整，请重新安装完整包')
        path=cache/name
        if not path.exists() or digest(path)!=name:
            tmp=cache/(name+'.part')
            if tmp.exists():tmp.unlink()
            progress('loading','正在下载'+label,pct)
            for attempt in range(3):
                args=['/usr/bin/curl','--disable','-fsSL','--proto','=https','--proto-redir','=https',
                      '--max-redirs','6','--connect-timeout','12','--max-time','900','--speed-limit','1024',
                      '--speed-time','40','--max-filesize',str(item['size']),'-o',str(tmp),item['url']]
                with subprocess.Popen(args,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL) as proc:
                    while proc.poll() is None:
                        n=tmp.stat().st_size if tmp.exists() else 0
                        progress('loading',f'正在下载{label} · {n/1048576:.1f} / {item["size"]/1048576:.1f} MB',pct+min(12,12*n//item['size']))
                        time.sleep(1)
                if proc.returncode==0 and tmp.stat().st_size==item['size'] and digest(tmp)==name:
                    tmp.replace(path)
                    break
                if tmp.exists():tmp.unlink()
                time.sleep(1)
            else:raise SetupError(label+'下载或校验失败，请检查网络后重试，也可换用离线包')
    if path.is_symlink() or path.stat().st_size!=item['size'] or digest(path)!=name:
        raise SetupError(label+'校验失败，请重新获取安装包')
    return path

def extract(src,kind,dest):
    target=dest/kind
    target.mkdir(exist_ok=True)
    if kind=='lib':
        with zipfile.ZipFile(src) as z:
            for f in z.infolist():
                if f.is_dir():continue
                rel=Path(f.filename)
                if rel.is_absolute() or '..' in rel.parts:raise SetupError('运行库路径异常')
                out=target/rel
                out.parent.mkdir(parents=True,exist_ok=True)
                with z.open(f) as a,out.open('wb') as b:shutil.copyfileobj(a,b)
    else:
        with tarfile.open(src,'r|bz2',bufsize=262144) as tf:
            for f in tf:
                if not f.isfile():continue
                name=Path(f.name).name
                if kind+'/'+name not in REQUIRED and name not in ('MODEL_CARD','README.md','LICENSE'):continue
                with tf.extractfile(f) as a,(target/name).open('xb') as b:shutil.copyfileobj(a,b)

def install():
    if sys.version_info[:2]!=(3,11) or platform.machine()!='aarch64':
        raise SetupError('本机需要 ARM64 和系统 Python 3.11，请核对 E11 镜像版本')
    if DATA.is_symlink() or ACTIVE.is_symlink():raise SetupError('应用数据目录异常，请检查符号链接')
    DATA.mkdir(mode=0o700,exist_ok=True)
    progress('loading','正在校验本地语音资源',2)
    if not valid(ACTIVE):
        if shutil.disk_usage(DATA).free<512*1024*1024:raise SetupError('请在第一个存储空间预留至少 512 MB')
        if not MEDIA.is_dir() and not Path('/usr/bin/curl').exists():raise SetupError('缺少下载工具，请换用离线包')
        cache=DATA/'.speech-cache'
        if cache.is_symlink():raise SetupError('缓存路径异常')
        cache.mkdir(exist_ok=True,mode=0o700)
        for old in DATA.glob('.speech-build-*'):
            if old.is_dir() and not old.is_symlink():shutil.rmtree(old)
        with tempfile.TemporaryDirectory(prefix='.speech-build-',dir=DATA) as tmp:
            dest=Path(tmp)
            for i,item in enumerate(ITEMS):
                src=acquire(item,cache,i)
                progress('loading','正在安装'+LABEL[item['kind']],16+16*i)
                extract(src,item['kind'],dest)
            progress('loading','正在本机生成「我在，请说」提示音',87)
            subprocess.run([sys.executable,'-IB',str(SERVER/'make_prompt.py')],cwd=dest,
                           check=True,timeout=150,stdout=subprocess.DEVNULL)
            progress('loading','正在验证语音引擎',96)
            files={str(p.relative_to(dest)):digest(p) for p in dest.rglob('*') if p.is_file()}
            (dest/'verified.json').write_text(json.dumps(dict(id=package_id(),files=files)))
            if not valid(dest):raise SetupError('语音文件不完整，请重新准备')
            previous=DATA/'.speech-previous'
            if ACTIVE.exists():
                if previous.exists():shutil.rmtree(previous)
                ACTIVE.rename(previous)
            try:dest.rename(ACTIVE)
            except OSError:
                if previous.exists() and not ACTIVE.exists():previous.rename(ACTIVE)
                raise
        for item in ITEMS:(cache/item['sha256']).unlink(missing_ok=True)
    progress('ready','本地语音已就绪',100)

def main():
    os.umask(0o077)
    with LOCKFILE.open('a') as lock:
        try:fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
        except BlockingIOError:return
        try:install()
        except Exception as ex:
            print('setup failed',type(ex).__name__,flush=True)
            progress('error',str(ex) if isinstance(ex,SetupError) else '本地部署失败，请检查空间和系统版本后重试',0)
            return 1
    return 0

if __name__=='__main__':sys.exit(main())
