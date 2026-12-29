#!/usr/bin/python3
"""Offline local NAS music controller (via localhost e11panel) and read-only status reader."""
import json,math,os,random,re,socket,struct,subprocess as sp,time,urllib.request
from pathlib import Path

SOCK_PATH=Path('/run/e11studio-nasctl/sock')
PANEL_URL='http://127.0.0.1:18657/api'
CODE_FILE=Path('/vol1/1000/E11-面板访问码.txt')
CARD='rockchipi2s1sou'
VOL_MAX=208
VOL_STEP=16
ZH_DIG='零一二三四五六七八九'
ZH_MAP={'零':0,'〇':0,'一':1,'二':2,'两':2,'三':3,'四':4,'五':5,'六':6,'七':7,'八':8,'九':9}
WEATHER_WORDS=('天气','明天','后天','室外','外面','北京','上海','广州','深圳','杭州','成都','武汉','南京','西安','重庆')
COMPOUND_CUES=('然后','顺便','另外','再帮','先跟','跟我说','给我讲','安慰','鼓励','为什么','怎么回','讲个')
local_opener=urllib.request.build_opener(urllib.request.ProxyHandler({}))
state={'ducked':False,'pending':None}

def int_zh(n):
    n=int(round(n))
    if n<0:return '负'+int_zh(-n)
    if n<10:return ZH_DIG[n]
    if n<20:return '十'+(ZH_DIG[n-10] if n>10 else '')
    if n<100:
        t,u=divmod(n,10)
        return ZH_DIG[t]+'十'+(ZH_DIG[u] if u else '')
    if n<1000:
        h,r=divmod(n,100)
        if r==0:return ZH_DIG[h]+'百'
        if r<10:return ZH_DIG[h]+'百零'+ZH_DIG[r]
        if r<20:return ZH_DIG[h]+'百一'+int_zh(r)
        return ZH_DIG[h]+'百'+int_zh(r)
    if n<10000:
        th,r=divmod(n,1000)
        if r==0:return ZH_DIG[th]+'千'
        if r<100:return ZH_DIG[th]+'千零'+int_zh(r)
        return ZH_DIG[th]+'千'+int_zh(r)
    w,r=divmod(n,10000)
    if r==0:return int_zh(w)+'万'
    if r<1000:return int_zh(w)+'万零'+int_zh(r)
    return int_zh(w)+'万'+int_zh(r)

def float_zh(val,digits=1):
    s=f'{float(val):.{digits}f}'
    ip,fp=s.split('.')
    if set(fp)=={'0'} and digits==1:
        return int_zh(int(ip))
    return int_zh(int(ip))+'点'+''.join(ZH_DIG[int(d)] for d in fp)

def clean_title(filename):
    stem=Path(filename).stem
    stem=re.sub(r'\s*[-_/|]+\s*','，',stem)
    stem=re.sub(r'\d+',lambda m:int_zh(int(m.group(0))) if int(m.group(0))<=9999 else ''.join(ZH_DIG[int(c)] for c in m.group(0)),stem)
    stem=re.sub(r'[^\u3400-\u9fff，、]','',stem)
    stem=re.sub(r'[，、]+','，',stem).strip('，、')
    return stem[:24] if stem else '英文曲目'

def parse_percent(text):
    s=text.replace('百分之','')
    m=re.search(r'(\d{1,3})',s)
    if m:return max(0,min(100,int(m.group(1))))
    m=re.search(r'([零〇一二两三四五六七八九十百]{1,5})',s)
    if not m:return None
    tok=m.group(1)
    if tok=='一百' or tok=='百':return 100
    if '十' in tok:
        left,right=tok.split('十',1)
        tens=ZH_MAP.get(left,1) if left else 1
        ones=ZH_MAP.get(right,0) if right else 0
        return max(0,min(100,tens*10+ones))
    if len(tok)==1 and tok in ZH_MAP:
        return ZH_MAP[tok]
    if len(tok)==2 and all(c in ZH_MAP for c in tok):
        return ZH_MAP[tok[0]]*10+ZH_MAP[tok[1]]
    return None

def panel_api(op,value=None,**extra):
    if CODE_FILE.is_symlink() or not CODE_FILE.is_file():
        raise RuntimeError('panel code unavailable')
    code=CODE_FILE.read_text(encoding='utf-8').strip()
    body={'op':op}
    if value is not None:body['value']=value
    body.update(extra)
    req=urllib.request.Request(
        PANEL_URL,
        data=json.dumps(body,ensure_ascii=False).encode('utf-8'),
        headers={'Authorization':'Bearer '+code,'Content-Type':'application/json'},
    )
    with local_opener.open(req,timeout=4) as r:
        return json.loads(r.read(65536).decode('utf-8'))

def amixer_vol(new_raw=None):
    if new_raw is None:
        out=sp.check_output(['amixer','-c',CARD,'cget','name=Playback Volume Left'],timeout=3,text=True)
        return int(re.search(r':\s*values=(\d+)',out)[1])
    v=max(0,min(VOL_MAX,int(new_raw)))
    sp.check_output(['amixer','-c',CARD,'cset','name=Playback Volume Left',str(v)],timeout=3,text=True)
    sp.check_output(['amixer','-c',CARD,'cset','name=Playback Volume Right',str(v)],timeout=3,text=True)
    return v

def get_volume_raw():
    try:
        st=panel_api('state')
        if st.get('volume') is not None:return int(st['volume'])
    except Exception:
        pass
    return amixer_vol()

def set_volume_raw(v):
    v=max(0,min(VOL_MAX,int(v)))
    try:
        panel_api('volume',v)
        return v
    except Exception:
        return amixer_vol(v)

def choose_track(st,files,direction=1):
    if not files:return None
    cur=st.get('track','')
    mode=(st.get('cfg') or {}).get('mode','顺序播放')
    if cur not in files:
        return random.choice(files) if mode=='随机播放' else files[0]
    if mode=='随机播放':
        pool=[x for x in files if x!=cur] or files
        return random.choice(pool)
    idx=(files.index(cur)+direction)%len(files)
    return files[idx]

def find_track(files,kw):
    norm=lambda s:re.sub(r'[^\u3400-\u9fffA-Za-z0-9]','',Path(s).stem).lower()
    k=re.sub(r'[^\u3400-\u9fffA-Za-z0-9]','',kw).lower()
    if not k:return None
    for f in files:
        if k in norm(f):return f
    for f in files:
        nf=norm(f)
        if len(k)>=2 and sum(1 for ch in k if ch in nf)>=max(2,len(k)-1):
            return f
    return None

def cpu_usage_pct():
    def read_stat():
        parts=[int(x) for x in Path('/proc/stat').read_text().splitlines()[0].split()[1:]]
        idle=parts[3]+(parts[4] if len(parts)>4 else 0)
        return sum(parts),idle
    t1,i1=read_stat()
    time.sleep(0.12)
    t2,i2=read_stat()
    dt=t2-t1
    return round(100.0*(1.0-(i2-i1)/dt),1) if dt>0 else 0.0

def collect_metrics():
    mounts=['/']
    for p in sorted(Path('/').glob('vol[0-9]*'),key=lambda x:x.name):
        if p.is_dir() and os.path.ismount(p):
            mounts.append(str(p))
    vols=[]
    for m in mounts:
        st=os.statvfs(m)
        total_b=st.f_blocks*st.f_frsize
        used_b=(st.f_blocks-st.f_bfree)*st.f_frsize
        avail_b=st.f_bavail*st.f_frsize
        denom=used_b+avail_b
        use_pct=math.ceil(used_b*100/denom) if denom else 0
        vols.append({
            'mount':m,
            'total_gib':round(total_b/2**30,1),
            'used_gib':round(used_b/2**30,1),
            'avail_gib':round(avail_b/2**30,1),
            'use_pct':use_pct,
        })
    load_parts=Path('/proc/loadavg').read_text().split()[:3]
    loadavg=[round(float(x),2) for x in load_parts]
    meminfo={}
    for line in Path('/proc/meminfo').read_text().splitlines():
        if ':' in line:
            k,val=line.split(':',1)
            meminfo[k.strip()]=int(val.strip().split()[0])
    mt=meminfo.get('MemTotal',0)
    ma=meminfo.get('MemAvailable',0)
    mu=max(0,mt-ma)
    st_tot=meminfo.get('SwapTotal',0)
    st_free=meminfo.get('SwapFree',0)
    mem={
        'total_mib':mt//1024,
        'used_mib':mu//1024,
        'avail_mib':ma//1024,
        'use_pct':round(mu*100/mt) if mt else 0,
        'swap_total_mib':st_tot//1024,
        'swap_used_mib':max(0,st_tot-st_free)//1024,
    }
    try:
        temp_c=round(int(Path('/sys/class/thermal/thermal_zone0/temp').read_text().strip())/1000.0,1)
    except Exception:
        temp_c=None
    uptime_s=int(float(Path('/proc/uptime').read_text().split()[0]))
    ver_p=Path('/usr/trim/etc/version')
    fnos_ver=ver_p.read_text().strip() if ver_p.is_file() else ''
    units=['e11panel-runtime','e11-gc2083','e11-rtsp','e11-onvif']
    svcs={}
    try:
        out=sp.run(['systemctl','is-active',*units],capture_output=True,text=True,timeout=3)
        svcs=dict(zip(units,out.stdout.splitlines()))
    except Exception:
        pass
    panel_info=None
    try:
        pst=panel_api('state')
        files=panel_api('list',(pst.get('cfg') or {}).get('music','Music')).get('files',[])
        vraw=pst.get('volume')
        panel_info={
            'playing':bool(pst.get('playing')),
            'paused':bool(pst.get('paused')),
            'track':pst.get('track',''),
            'volume_raw':vraw,
            'volume_pct':round(vraw/2.08) if vraw is not None else None,
            'mode':(pst.get('cfg') or {}).get('mode',''),
            'track_count':len(files),
        }
    except Exception:
        pass
    return {
        'volumes':vols,
        'loadavg':loadavg,
        'cores':os.cpu_count() or 1,
        'cpu_pct':cpu_usage_pct(),
        'mem':mem,
        'temp_c':temp_c,
        'uptime_s':uptime_s,
        'fnos_version':fnos_ver,
        'kernel':os.uname().release,
        'services':svcs,
        'panel':panel_info,
    }

def handle_volume(text,clean):
    was_ducked=bool(state['ducked'])
    if clean in ('静音','关闭声音','声音静音') or '静音' in clean:
        state['pending']=('volume',0)
        return {'matched':True,'kind':'music_vol','reply':'已静音。','has_commit':True,'end_session':was_ducked}
    if any(w in clean for w in ('最大音量','音量最大','音量调到最大','声音调到最大','声音最大')):
        v=set_volume_raw(VOL_MAX)
        return {'matched':True,'kind':'music_vol','reply':f'音量已调到百分之{int_zh(round(v/2.08))}。','has_commit':False,'end_session':was_ducked}
    if any(w in clean for w in ('最低音量','最小音量','音量最小','音量调到最小','声音调到最小')):
        v=set_volume_raw(32)
        return {'matched':True,'kind':'music_vol','reply':f'音量已调到百分之{int_zh(round(v/2.08))}。','has_commit':False,'end_session':was_ducked}
    if any(w in clean for w in ('音量多少','当前音量','现在音量','音量是多少')):
        v=get_volume_raw()
        return {'matched':True,'kind':'music_vol','reply':f'当前音量百分之{int_zh(round(v/2.08))}。','has_commit':False,'end_session':was_ducked}
    if any(w in clean for w in ('调到','设为','设成','改成','定到','百分之')):
        pct=parse_percent(text)
        if pct is not None:
            v=set_volume_raw(round(pct*2.08))
            return {'matched':True,'kind':'music_vol','reply':f'音量已调到百分之{int_zh(round(v/2.08))}。','has_commit':False,'end_session':was_ducked}
    if any(w in clean for w in ('大一点','调大','加大','调高','高一点','大点声','增大','提高','响一点','大声')):
        cur=get_volume_raw()
        v=set_volume_raw(cur+VOL_STEP)
        return {'matched':True,'kind':'music_vol','reply':f'音量已调到百分之{int_zh(round(v/2.08))}。','has_commit':False,'end_session':was_ducked}
    if any(w in clean for w in ('小一点','调小','减小','调低','低一点','小点声','降低','轻一点','小声')):
        cur=get_volume_raw()
        v=set_volume_raw(cur-VOL_STEP)
        return {'matched':True,'kind':'music_vol','reply':f'音量已调到百分之{int_zh(round(v/2.08))}。','has_commit':False,'end_session':was_ducked}
    return None

def handle_music(text,clean,strict=False):
    if any(w in clean for w in ('视频','录像','拍照','照片')):
        return None
    if ('音量' in clean or '声音' in clean or clean in ('静音','大点声','小点声','轻一点')) and not any(w in clean for w in ('什么声音','声音是什么')):
        res=handle_volume(text,clean)
        if res:return res
    was_ducked=bool(state['ducked'])
    if clean in ('暂停','暂停播放','暂停音乐','音乐暂停','先停一下','暂停一下'):
        try:
            st=panel_api('state')
            state['ducked']=False
            state['pending']=None
            if st.get('playing') and not st.get('paused'):
                panel_api('toggle')
            return {'matched':True,'kind':'music_pause','reply':'已暂停播放。','has_commit':False,'end_session':True}
        except Exception:
            return {'matched':True,'kind':'music_err','reply':'音乐面板暂时不可用。','has_commit':False,'end_session':True}
    if clean in ('停止播放','停止音乐','关闭音乐','关掉音乐','别唱了','别放了','不放了','关音乐'):
        try:
            state['ducked']=False
            state['pending']=None
            panel_api('stop')
            return {'matched':True,'kind':'music_stop','reply':'已停止播放音乐。','has_commit':False,'end_session':True}
        except Exception:
            return {'matched':True,'kind':'music_err','reply':'音乐面板暂时不可用。','has_commit':False,'end_session':True}
    for mname in ('随机播放','单曲循环','列表循环','顺序播放'):
        if mname in clean:
            try:
                panel_api('mode',mname)
                return {'matched':True,'kind':'music_mode','reply':f'已切换为{mname}。','has_commit':False,'end_session':was_ducked}
            except Exception:
                return {'matched':True,'kind':'music_err','reply':'切换播放模式失败。','has_commit':False,'end_session':was_ducked}
    if any(w in clean for w in ('什么歌','哪首歌','几首歌','有哪些歌','歌单','曲库','正在放什么','放的什么')):
        try:
            st=panel_api('state')
            files=panel_api('list',(st.get('cfg') or {}).get('music','Music')).get('files',[])
            if st.get('playing') and st.get('track'):
                reply=f'当前播放{clean_title(st["track"])}，音乐目录共有{int_zh(len(files))}首歌。'
            else:
                reply=f'当前没有播放音乐，音乐目录共有{int_zh(len(files))}首歌。'
            return {'matched':True,'kind':'music_info','reply':reply,'has_commit':False,'end_session':was_ducked}
        except Exception:
            return {'matched':True,'kind':'music_err','reply':'暂时读不到音乐列表。','has_commit':False,'end_session':was_ducked}
    if clean in ('下一首','下一曲','切歌','换一首','换首歌','下一首歌','切下一首') or clean in ('上一首','上一曲','前一首','上一首歌'):
        direction=-1 if any(w in clean for w in ('上一','前一')) else 1
        try:
            st=panel_api('state')
            files=panel_api('list',(st.get('cfg') or {}).get('music','Music')).get('files',[])
            chosen=choose_track(st,files,direction)
            if not chosen:
                return {'matched':True,'kind':'music_empty','reply':'音乐目录里还没有歌曲。','has_commit':False,'end_session':True}
            state['ducked']=False
            state['pending']=('play',chosen)
            label='上一首' if direction==-1 else '下一首'
            return {'matched':True,'kind':'music_skip','reply':f'好的，{label}，{clean_title(chosen)}。','has_commit':True,'end_session':True}
        except Exception:
            return {'matched':True,'kind':'music_err','reply':'切歌失败，请检查音乐面板。','has_commit':False,'end_session':True}
    if clean in ('继续播放','恢复播放','接着放','继续放','恢复音乐','继续音乐'):
        try:
            st=panel_api('state')
            if st.get('playing') and st.get('paused'):
                state['ducked']=False
                state['pending']=('toggle',None)
                return {'matched':True,'kind':'music_resume','reply':f'继续播放，{clean_title(st.get("track",""))}。','has_commit':True,'end_session':True}
        except Exception:
            pass
    play_prefixes=('播放','放一首','放首','来一首','来首','我想听','帮我放','放歌','听歌')
    is_generic_play=clean in ('播放音乐','放音乐','放首歌','放歌','来首歌','开始播放','播放本地音乐','放点音乐','放点歌','继续播放','恢复播放')
    kw=''
    if not is_generic_play:
        if strict and not re.match(r'^(请|帮我|小飞|麻烦|现在|马上)?(播放|放一首|放首|来一首|来首|我想听|帮我放|放歌|听歌)',clean):
            return None
        for pfx in play_prefixes:
            if pfx in clean:
                idx=clean.find(pfx)+len(pfx)
                tail=clean[idx:]
                tail=re.sub(r'^(一首|首|一下|点|本地)?','',tail)
                tail=re.sub(r'(的歌|歌曲|音乐)$','',tail)
                kw=tail
                break
        else:
            return None
        if not kw and not any(w in clean for w in ('音乐','歌','曲')):
            return None
    try:
        st=panel_api('state')
        files=panel_api('list',(st.get('cfg') or {}).get('music','Music')).get('files',[])
        if not files:
            return {'matched':True,'kind':'music_empty','reply':'音乐目录里还没有可播放的歌曲。','has_commit':False,'end_session':True}
        if kw:
            chosen=find_track(files,kw)
            if not chosen:
                return {'matched':True,'kind':'music_notfound','reply':f'音乐目录没有找到这首歌，目前共有{int_zh(len(files))}首歌。','has_commit':False,'end_session':was_ducked}
        else:
            cur=st.get('track','')
            chosen=cur if cur in files else choose_track(st,files,1)
        state['ducked']=False
        state['pending']=('play',chosen)
        return {'matched':True,'kind':'music_play','reply':f'好的，播放{clean_title(chosen)}。','has_commit':True,'end_session':True}
    except Exception:
        return {'matched':True,'kind':'music_err','reply':'音乐面板暂时不可用。','has_commit':False,'end_session':True}

def fmt_uptime(sec):
    days,rem=divmod(int(sec),86400)
    hours,rem=divmod(rem,3600)
    mins=rem//60
    parts=[]
    if days:parts.append(f'{int_zh(days)}天')
    if hours:parts.append(f'{int_zh(hours)}小时')
    if mins or not parts:parts.append(f'{int_zh(mins)}分钟')
    return ''.join(parts)

def handle_status(text,clean):
    was_ducked=bool(state['ducked'])
    ask_storage=any(w in clean for w in ('存储空间','硬盘容量','磁盘空间','剩余空间','可用空间','容量还剩','硬盘还剩','空间还剩','存储容量','存储池','硬盘空间','多少空间')) or (
        any(w in clean for w in ('存储','硬盘','磁盘','容量')) and any(w in clean for w in ('多少','还剩','查询','看看','状态','情况','多大'))
    )
    ask_load=any(w in clean for w in ('系统负载','当前负载','负载多少','负载情况','负载高不高','处理器占用','处理器使用率','处理器负载')) or (
        'cpu' in text.lower()
    ) or ('负载' in clean and any(w in clean for w in ('多少','怎么样','高吗','查询','看看','现在')))
    ask_mem=any(w in clean for w in ('内存占用','内存使用','剩余内存','可用内存','内存还剩','内存多少','内存情况','运行内存','查内存','查看内存'))
    ask_temp=(
        any(w in clean for w in ('设备温度','芯片温度','主板温度','机器温度','系统温度','核心温度','机身温度'))
        or (('温度' in clean or '发热' in clean or '烫不烫' in clean)
            and any(w in clean for w in ('多少','高不高','设备','机器','系统','现在','主板','芯片'))
            and not any(w in clean for w in WEATHER_WORDS))
    )
    ask_uptime=any(w in clean for w in ('运行时间','开机多久','运行多久','在线时长','开机时间','系统版本','飞牛版本','固件版本','内核版本'))
    ask_summary=any(w in clean for w in ('系统状态','设备状态','机器状态','运行状态','服务状态','硬件状态','飞牛状态','主机状态'))
    if not any((ask_storage,ask_load,ask_mem,ask_temp,ask_uptime,ask_summary)):
        return None
    m=collect_metrics()
    if ask_summary:
        vol_list=[v for v in m['volumes'] if v['mount'].startswith('/vol')]
        avail_sum=round(sum(v['avail_gib'] for v in vol_list),1)
        ok_n=sum(1 for v in m['services'].values() if v=='active')
        tot_n=len(m['services'])
        svc_txt='服务全部正常' if ok_n==tot_n and tot_n else f'{int_zh(ok_n)}项服务正常'
        t_txt=f'温度{float_zh(m["temp_c"],1)}度' if m['temp_c'] is not None else ''
        reply=f'{svc_txt}，负载{float_zh(m["loadavg"][0],2)}，{t_txt}，可用内存{int_zh(m["mem"]["avail_mib"])}兆，存储可用{float_zh(avail_sum,1)}吉。'
        return {'matched':True,'kind':'nas_summary','reply':reply,'has_commit':False,'end_session':was_ducked}
    parts=[]
    if ask_storage:
        vol_list=[v for v in m['volumes'] if v['mount'].startswith('/vol')] or m['volumes']
        for v in vol_list[:2]:
            idx=v['mount'].replace('/vol','')
            label=f'存储卷{int_zh(int(idx))}' if idx.isdigit() else '系统盘'
            parts.append(f'{label}可用{float_zh(v["avail_gib"],1)}吉，共{float_zh(v["total_gib"],1)}吉，已用百分之{int_zh(v["use_pct"])}')
    if ask_load:
        t_txt=f'，温度{float_zh(m["temp_c"],1)}度' if m['temp_c'] is not None and not ask_temp else ''
        parts.append(f'{int_zh(m["cores"])}核一分钟负载{float_zh(m["loadavg"][0],2)}，处理器占用百分之{int_zh(round(m["cpu_pct"]))}{t_txt}')
    if ask_mem:
        mm=m['mem']
        parts.append(f'内存共{int_zh(mm["total_mib"])}兆，可用{int_zh(mm["avail_mib"])}兆，占用百分之{int_zh(mm["use_pct"])}')
    if ask_temp and m['temp_c'] is not None:
        parts.append(f'芯片温度{float_zh(m["temp_c"],1)}度')
    if ask_uptime:
        ver_txt=f'，飞牛版本{m["fnos_version"].replace(".","点")}' if ('版本' in clean and m['fnos_version']) else ''
        ver_txt=re.sub(r'\d+',lambda x:''.join(ZH_DIG[int(c)] for c in x.group(0)),ver_txt)
        parts.append(f'已连续运行{fmt_uptime(m["uptime_s"])}{ver_txt}')
    reply='；'.join(parts)+'。'
    if len(reply)>75:reply=reply[:74].rsplit('；',1)[0]+'。'
    return {'matched':True,'kind':'nas_status','reply':reply,'has_commit':False,'end_session':was_ducked}

def handle_skill(action,arg=''):
    action=str(action or '').strip().lower()
    arg=str(arg or '').strip()
    was_ducked=bool(state['ducked'])
    if action=='play':
        kw=re.sub(r'(的歌|歌曲|音乐)$','',arg).strip()
        if kw in ('音乐','歌','歌曲','随便','任意','本地音乐','来一首','一首'):kw=''
        try:
            st=panel_api('state')
            files=panel_api('list',(st.get('cfg') or {}).get('music','Music')).get('files',[])
            if not files:
                return {'matched':True,'kind':'skill_empty','reply':'音乐目录里还没有可播放的歌曲。','has_commit':False,'end_session':True}
            if kw:
                chosen=find_track(files,kw)
                if not chosen:
                    return {'matched':True,'kind':'skill_notfound','reply':f'音乐目录没有找到相关的歌，目前共有{int_zh(len(files))}首歌。','has_commit':False,'end_session':was_ducked}
            else:
                cur=st.get('track','')
                chosen=cur if cur in files else choose_track(st,files,1)
            state['ducked']=False
            state['pending']=('play',chosen)
            return {'matched':True,'kind':'skill_play','reply':f'好的，播放{clean_title(chosen)}。','has_commit':True,'end_session':True}
        except Exception:
            return {'matched':True,'kind':'skill_err','reply':'音乐面板暂时不可用。','has_commit':False,'end_session':True}
    if action=='pause':
        return handle_music('暂停播放','暂停播放',strict=False)
    if action=='resume':
        try:
            st=panel_api('state')
            if st.get('playing') and st.get('paused'):
                state['ducked']=False
                state['pending']=('toggle',None)
                return {'matched':True,'kind':'skill_resume','reply':f'继续播放，{clean_title(st.get("track",""))}。','has_commit':True,'end_session':True}
        except Exception:
            pass
        return handle_skill('play','')
    if action=='stop':
        return handle_music('停止播放','停止播放',strict=False)
    if action in ('next','prev'):
        cmd='上一首' if action=='prev' else '下一首'
        return handle_music(cmd,cmd,strict=False)
    if action=='mode':
        mname='顺序播放'
        if '随机' in arg or 'random' in arg.lower() or 'shuffle' in arg.lower():mname='随机播放'
        elif '单曲' in arg or 'single' in arg.lower():mname='单曲循环'
        elif '列表' in arg or '循环' in arg or 'loop' in arg.lower():mname='列表循环'
        return handle_music(mname,mname,strict=False)
    if action=='vol_up':
        v=set_volume_raw(get_volume_raw()+VOL_STEP)
        return {'matched':True,'kind':'skill_vol','reply':f'音量已调到百分之{int_zh(round(v/2.08))}。','has_commit':False,'end_session':was_ducked}
    if action=='vol_down':
        v=set_volume_raw(get_volume_raw()-VOL_STEP)
        return {'matched':True,'kind':'skill_vol','reply':f'音量已调到百分之{int_zh(round(v/2.08))}。','has_commit':False,'end_session':was_ducked}
    if action=='vol_set':
        pct=parse_percent(arg)
        if pct is None:pct=50
        v=set_volume_raw(round(pct*2.08))
        return {'matched':True,'kind':'skill_vol','reply':f'音量已调到百分之{int_zh(round(v/2.08))}。','has_commit':False,'end_session':was_ducked}
    if action=='vol_query':
        v=get_volume_raw()
        return {'matched':True,'kind':'skill_vol','reply':f'当前音量百分之{int_zh(round(v/2.08))}。','has_commit':False,'end_session':was_ducked}
    if action=='mute':
        state['pending']=('volume',0)
        return {'matched':True,'kind':'skill_vol','reply':'已静音。','has_commit':True,'end_session':was_ducked}
    if action=='music_info':
        return handle_music('正在放什么歌','正在放什么歌',strict=False)
    if action=='status':
        a=arg.lower()
        smap={'storage':'查询存储空间','disk':'查询存储空间','load':'系统负载多少','cpu':'系统负载多少','memory':'查看内存占用','mem':'查看内存占用','temp':'设备温度','temperature':'设备温度','uptime':'运行时间','version':'系统版本','summary':'系统状态'}
        mapped=smap.get(a,'系统状态')
        res=handle_status(mapped,mapped)
        return res or {'matched':True,'kind':'skill_status','reply':'暂时读取不到系统状态。','has_commit':False,'end_session':was_ducked}
    return {'matched':False}

def handle_req(req):
    op=req.get('op')
    if op=='wake_duck':
        try:
            st=panel_api('state')
            if st.get('playing') and not st.get('paused'):
                panel_api('toggle')
                state['ducked']=True
                return {'ok':True,'ducked':True}
            if st.get('playing') and st.get('paused'):
                return {'ok':True,'ducked':False}
            return {'ok':False,'ducked':False}
        except Exception:
            return {'ok':False,'ducked':False}
    if op=='commit':
        act=state.get('pending')
        state['pending']=None
        if not act:return {'ok':True,'committed':False}
        kind,val=act
        try:
            if kind=='play':panel_api('play',val)
            elif kind=='toggle':panel_api('toggle')
            elif kind=='volume':set_volume_raw(val)
            return {'ok':True,'committed':True}
        except Exception as e:
            print('commit error',type(e).__name__)
            return {'ok':False,'committed':False}
    if op in ('session_end','wake_restore'):
        state['pending']=None
        resumed=False
        if state.get('ducked'):
            state['ducked']=False
            try:
                st=panel_api('state')
                if st.get('playing') and st.get('paused'):
                    panel_api('toggle')
                    resumed=True
            except Exception:
                pass
        return {'ok':True,'resumed':resumed}
    if op=='set_volume_raw':
        v=set_volume_raw(req.get('value',137))
        return {'ok':True,'volume_raw':v,'volume_pct':round(v/2.08)}
    if op=='metrics':
        return {'ok':True,'metrics':collect_metrics()}
    if op=='skill':
        return handle_skill(req.get('action',''),req.get('arg',''))
    if op=='intent':
        text=str(req.get('text','')).strip()
        clean=re.sub(r'[^\u3400-\u9fffA-Za-z0-9]','',text)
        if not clean:return {'matched':False}
        strict=bool(req.get('strict',True))
        if strict and (len(clean)>15 or any(w in clean for w in COMPOUND_CUES)):
            return {'matched':False}
        res=handle_music(text,clean,strict=strict)
        if res:return res
        res=handle_status(text,clean)
        if res:return res
        return {'matched':False}
    return {'ok':False,'error':'unknown op'}

def serve():
    os.umask(0o077)
    SOCK_PATH.parent.mkdir(parents=True,exist_ok=True)
    SOCK_PATH.unlink(missing_ok=True)
    sock=socket.socket(socket.AF_UNIX)
    sock.bind(str(SOCK_PATH))
    sock.listen(8)
    print('ready')
    while True:
        c,_=sock.accept()
        with c:
            c.settimeout(3)
            if struct.unpack('3i',c.getsockopt(socket.SOL_SOCKET,socket.SO_PEERCRED,12))[1]!=os.getuid():
                continue
            try:
                line=c.makefile('rb').readline(2048).decode('utf-8').strip()
                if not line:continue
                req=json.loads(line)
                resp=handle_req(req)
                c.sendall((json.dumps(resp,ensure_ascii=False)+'\n').encode('utf-8'))
            except Exception as e:
                print('nasctl error',type(e).__name__)
if __name__=='__main__':
    serve()
