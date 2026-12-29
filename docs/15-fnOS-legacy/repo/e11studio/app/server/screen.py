"""E11 VT front end. Only switches away from the primary console on explicit request."""
import ctypes as C, fcntl, json, math, mmap, os, signal, socket, struct, time, array, unicodedata
from pathlib import Path
from contextlib import suppress
ROOT=Path('/run/e11studio-screen')
FB=Path('/sys/class/graphics/fb0')
ACTIVE=Path('/sys/class/tty/tty0/active')
LABEL={'idle':'待机','listen':'正在聆听','think':'思考中','speak':'正在回答'}
KDSETMODE,VT_ACTIVATE,VT_WAITACTIVE=0x4b3a,0x5606,0x5607

class Painter:
    def __init__(self):
        lib=C.CDLL('libcairo.so.2')
        P,D,I,S=C.c_void_p,C.c_double,C.c_int,C.c_char_p
        def fn(name,result,*args):
            f=getattr(lib,'cairo_'+name)
            f.restype=result;f.argtypes=args
            return f
        self.buf=C.create_string_buffer(720*1280*4)
        self.surface=fn('image_surface_create_for_data',P,P,I,I,I,I)(self.buf,1,720,1280,2880)
        self.ctx=fn('create',P,P)(self.surface)
        self.flush=fn('surface_flush',None,P)
        for name,args in [('set_source_rgb',[D]*3),('paint',[]),('translate',[D,D]),('rotate',[D]),
          ('arc',[D]*5),('fill',[]),('rectangle',[D]*4),('move_to',[D,D]),('line_to',[D,D]),
          ('set_line_cap',[I]),('set_line_width',[D]),('stroke',[]),('select_font_face',[S,I,I]),
          ('set_font_size',[D]),('show_text',[S]),('text_extents',[S,P])]:
            f=fn(name,None,P,*args)
            setattr(self,name,lambda *a,f=f:f(self.ctx,*a))
        self.setup(fn,P,D,I)
        self.translate(0,1280);self.rotate(-math.pi/2);self.set_line_cap(1)
    def color(self,r,g,b):self.set_source_rgb(r/255,g/255,b/255)
    def line(self,x,y,x2,y2,w):
        self.set_line_width(w);self.move_to(x,y);self.line_to(x2,y2);self.stroke()
    def text(self,text,y,size):
        # Use the system's Chinese fallback and Latin font without external assets.
        groups=[]
        for ch in text:
            font=b'DejaVu Sans' if ord(ch)<128 else b'Droid Sans Fallback'
            if groups and groups[-1][0]==font:groups[-1][1]+=ch
            else:groups.append([font,ch])
        def measure(pt):
            self.set_font_size(pt)
            w=0
            for font,word in groups:
                ext=(C.c_double*6)()
                self.select_font_face(font,0,0);self.text_extents(word.encode(),ext);w+=ext[4]
            return w
        width=measure(size)
        if width>1160:width=measure(size*1160/width)
        self.move_to((1280-width)/2,y)
        for font,word in groups:
            self.select_font_face(font,0,0);self.show_text(word.encode())
    def setup(self,fn,P,D,I):
        for name,args in [('set_source_rgba',[D]*4),('save',[]),('identity_matrix',[]),('restore',[]),('scale',[D,D]),
                          ('curve_to',[D]*6),('close_path',[]),('new_path',[]),('clip',[]),
                          ('set_source',[P]),('fill_preserve',[])]:
            f=fn(name,None,P,*args)
            setattr(self,name,lambda *a,f=f:f(self.ctx,*a))
        self.linear=fn('pattern_create_linear',P,D,D,D,D)
        self.radial=fn('pattern_create_radial',P,D,D,D,D,D,D)
        self.stop=fn('pattern_add_color_stop_rgba',None,P,D,D,D,D,D)
        self.destroy=fn('pattern_destroy',None,P)
        self.dirty=fn('surface_mark_dirty',None,P)
        self.facebuf=C.create_string_buffer(720*720*4)
        self.facesurf=fn('image_surface_create_for_data',P,P,I,I,I,I)(self.facebuf,0,720,720,2880)
        self.facectx=fn('create',P,P)(self.facesurf)
        self.surface_at=fn('set_source_surface',None,P,P,D,D)
        self.back=None
        self.last=None
    def tint(self,c,a=1):
        self.set_source_rgba(*(x/255 for x in c),a)
    def gradient(self,pat,*colors):
        for i,c in enumerate(colors):
            self.stop(pat,i/(len(colors)-1),*(x/255 for x in c[:3]),c[3] if len(c)==4 else 1.)
        self.set_source(pat);self.destroy(pat)
    def dot(self,x,y,r,c=None,a=1):
        if c:self.tint(c,a)
        self.arc(x,y,r,0,math.tau);self.fill()
    def glow(self,x,y,rx,ry,c,a):
        self.save();self.translate(x,y);self.scale(rx,ry)
        self.gradient(self.radial(0,0,0,0,0,1),(*c,a),(*c,a*.36),(*c,0))
        self.dot(0,0,1);self.restore()
    def pill(self,x,y,w,h,r):
        self.new_path()
        for i,(xx,yy) in enumerate(((x+w-r,y+r),(x+w-r,y+h-r),(x+r,y+h-r),(x+r,y+r))):
            self.arc(xx,yy,r,(i-1)*math.pi/2,i*math.pi/2)
        self.close_path()
    def star(self,x,y,r,c,a=1,turn=0):
        self.save();self.translate(x,y);self.rotate(turn);self.scale(r,r)
        self.tint(c,a);self.move_to(0,-1)
        for _ in range(4):
            self.curve_to(.14,-.26,.26,-.14,1,0);self.rotate(math.pi/2)
        self.fill();self.restore()
    def curve(self,c,w,x,y,*pts):
        self.tint(c);self.move_to(x,y);self.curve_to(*pts);self.set_line_width(w);self.stroke()
    def sky(self,mode,stage,accent):
        # Cache the expensive full-screen gradients, keep the moving elements small.
        key=mode,stage
        self.flush(self.surface)
        if self.last==key:
            C.memmove(self.buf,self.back,len(self.buf));self.dirty(self.surface);return
        self.gradient(self.linear(0,0,260,720),(6,10,28),(12,19,46),(5,9,25));self.paint()
        self.glow(255,150,650,560,(43,134,208),.17)
        self.glow(1050,580,660,560,(117,58,218),.21)
        if mode!='captions':
            self.head_layer(mode,accent,stage)
            self.glow(640,323,465,365,accent,.18)
            self.save();self.translate(640,350 if mode=='face' else 315)
            self.rotate(-.226);self.scale(1,.245)
            self.tint((142,183,255),.23);self.arc(0,0,496,0,math.tau);self.set_line_width(2.6);self.stroke()
            self.restore()
            for i in range(54):
                x=47+i*391%1186;y=45+i*i*17%581
                if abs(x-640)<317 or (mode=='both' and y>502):continue
                self.dot(x,y,.8+(i%4)*.4,(175,204,255),.18+i%3*.14)
        self.flush(self.surface);self.back=self.buf.raw;self.last=key
    def head_layer(self,mode,accent,stage):
        # Draw static glass, ears and glows once per state. Blit with an integer offset.
        self.flush(self.facesurf)
        C.memset(self.facebuf,0,len(self.facebuf))
        self.dirty(self.facesurf)
        main,self.ctx=self.ctx,self.facectx
        self.save();self.set_line_cap(1)
        self.translate(360,360);self.rotate(-math.pi/2)
        self.pose(mode,stage)
        self.shell(accent,1.3,stage)
        for sign in [-1,1]:self.glow(sign*102,-8,85,98,accent,.28)
        self.restore();self.ctx=main
        self.flush(self.facesurf)
    def pose(self,mode,stage):
        z=1.16 if mode=='face' else 1.
        self.scale(z,z)
        self.rotate({'idle':.04,'think':-.14,'listen':.075,'speak':-.02}[stage])
    def shell(self,accent,t,stage):
        mint=(133,255,247);lilac=(174,156,255);pearl=(247,254,255)
        # Angled translucent fins and matching earpieces sit behind the visor.
        for side in [-1,1]:
            self.save();self.scale(side,1);self.translate(163,-114)
            self.rotate(.08*math.sin(t*2+side)+(.16 if stage=='listen' else 0))
            self.move_to(-77,-4);self.curve_to(-68,-30,36,-112,61,-103)
            self.curve_to(86,-94,82,-2,71,57);self.close_path()
            self.gradient(self.linear(37,-99,0,6),pearl,accent,(79,81,174));self.fill()
            self.move_to(-30,-9);self.curve_to(-17,-35,42,-83,51,-75)
            self.curve_to(62,-64,60,-17,52,21);self.close_path()
            self.gradient(self.linear(50,-75,5,3),(100,97,228),(33,50,128));self.fill()
            self.curve((243,197,255),6,12,-35,24,-47,35,-55,42,-58)
            self.restore()
            self.save();self.scale(side,1)
            self.pill(224,-68,65,142,32)
            self.gradient(self.linear(240,-62,286,63),(126,211,255),(67,76,174),(157,123,242));self.fill()
            self.tint(accent);self.line(279,-27,279,32,7)
            self.restore()
        self.pill(-265,-160,530,325,148)
        self.gradient(self.linear(-192,-164,109,166),pearl,(144,233,255),(80,119,229),(153,134,255))
        self.fill_preserve();self.tint(pearl,.62);self.set_line_width(2);self.stroke()
        self.pill(-255,-146,510,302,140)
        self.gradient(self.linear(0,-149,25,152),(93,147,233),(22,36,90),(59,55,131));self.fill()
        self.pill(-246,-136,492,279,131)
        self.gradient(self.linear(-120,-136,10,147),(27,53,95),(10,22,52),(6,10,32),(20,29,74))
        self.fill_preserve();self.tint(accent,.62);self.set_line_width(2);self.stroke()
        self.curve((199,246,255),3,-217,-96,-176,-153,-117,-151,-46,-151)
        self.curve((186,167,255),3,103,153,168,151,211,123,224,100)
        self.star(0,-110,13,accent,.98)
        self.star(15,-121,4,pearl,.85)
        for side in (-1,1):
            x=side*157
            self.glow(x,59,52,25,(255,103,167),.37)
            for i in (-1,0,1):
                self.tint((255,158,192),.92);self.line(x+i*13-2,63,x+i*13+2,54,4)
    def eye(self,side,stage,t,accent):
        sin=math.sin
        blink=min(1,abs((t+.25)%4.78-4.26)/.139)
        if 7.60<t%15<7.94:blink=min(blink,abs(t%15-7.77)/.15)
        dx=9*math.tanh(2.4*sin(t*.77))*sin(.93*t)
        dy=3*sin(t*1.38)
        if stage=='think':dx,dy=17,-13
        if stage=='listen':dx,dy=0,-3
        x,y=side*102+dx,-9+dy
        smile=stage=='speak' and t%4.9>3.94 or stage=='idle' and 8.25<t%16<9.48
        wink=stage=='idle' and side==1 and 12.05<t%16<12.74
        if smile or wink:
            self.curve(accent,14,x-35,y+7,x-21,y-27,x+21,y-27,x+35,y+7)
            return
        self.save();self.translate(x,y);self.scale(1,max(.085,blink)*(1.15 if stage=='listen' else 1))
        self.pill(-37,-54,74,108,36)
        self.gradient(self.linear(-9,-55,7,54),(238,255,255),accent,(67,146,255));self.fill()
        self.pill(-25,-42,50,78,25)
        self.gradient(self.linear(0,-42,0,37),(15,37,84),(21,70,132),(73,191,223));self.fill()
        self.dot(-9,-23,11,(255,255,255))
        self.star(11,3,10,(233,255,255),.98,t*.26)
        self.dot(-7,24,4,(188,255,254),.86)
        self.restore()
        if stage in ('listen','think'):
            h=-89+6*side if stage=='think' else -86
            self.curve(accent,6,x-22,h+6,x-12,h-4,x+12,h-4,x+22,h+6)
    def mascot(self,mode,stage,t,accent,levels):
        sin,cos=math.sin,math.cos
        cy=378 if mode=='face' else 300
        # A tiny moon shares the same tilted orbit as the background ring.
        angle=t*.29+.48
        dx,dy=496*cos(angle),121*sin(angle)
        ox=640+dx*.974+dy*.224;oy=cy-24+dy*.974-dx*.224
        self.glow(ox,oy,41,41,accent,.34)
        self.dot(ox,oy,8,accent);self.dot(ox-2,oy-2,3,(255,255,255))
        for i,(x,y,r) in enumerate([(224,220,15),(1008,139,23),(1080,422,12),(294,425,7),(185,271,5)]):
            y+=cy-300
            self.star(x,y,r*(1+.18*sin(t*2+i)),accent if i%2==0 else (255,216,161),.84,.20*sin(t+i))
        y=cy+round(8*sin(1.83*t))
        self.save();self.identity_matrix()
        self.surface_at(self.ctx,self.facesurf,y-360,280);self.paint()
        self.restore()
        self.save();self.translate(640,y);self.pose(mode,stage)
        for side in (-1,1):self.eye(side,stage,t,accent)
        if stage=='think':
            self.curve(accent,7,-18,55,-8,48,10,48,19,55)
            for i in range(3):
                self.dot(270+32*i,-138-20*i-8*sin(t*4-i),8+i*2,accent,.7+.29*sin(t*4-i))
        elif stage=='speak':
            idx=int(max(0,t-.07)*12)
            volume=levels[idx]/9 if idx<len(levels) else (0 if levels else .5+.45*sin(t*11))
            h=10+42*volume
            self.pill(-29,42,58,h,min(27,h/2))
            self.gradient(self.linear(0,41,0,42+h),(255,219,212),(252,116,169));self.fill()
        elif stage=='listen':
            self.dot(0,60,14,accent);self.dot(0,60,8,(9,22,48))
            for i in range(3):
                for side in [-1,1]:
                    h=16+(10+8*sin(t*5-i))*(3-i)
                    self.tint(accent,.92-i*.2);self.line(side*(317+i*21),-h/2,side*(317+i*21),h/2,8)
        else:
            self.curve(accent,9,-32,47,-24,78,24,78,32,47)
        self.restore()
    def render(self,mode,stage,words,t,levels=()):
        accent={'idle':(100,244,233),'speak':(255,188,137),'think':(199,164,255),'listen':(114,213,255)}[stage]
        self.sky(mode,stage,accent)
        if mode!='captions':self.mascot(mode,stage,t,accent,levels)
        if mode!='face':
            both=mode=='both'
            if stage=='idle':
                self.tint((233,244,255));self.text(time.strftime('%H:%M'),603 if both else 389,76 if both else 163)
                self.tint((147,177,213));self.text(time.strftime('%m / %d')+'    '+('周一','周二','周三','周四','周五','周六','周日')[time.localtime().tm_wday],655 if both else 477,28 if both else 42)
                for side in (-1,1):
                    self.star(640+side*(159 if both else 316),574 if both else 332,9,accent)
            else:
                y=55 if both else 145
                self.tint(accent);self.text(LABEL[stage],y,28 if both else 36)
                self.tint(accent,.45)
                for side in (-1,1):self.line(640+side*86,y-10,640+side*115,y-10,2)
                self.tint((242,248,255))
                if words:
                    size,count,n=(48,22,2) if both else (64,17,4)
                    lines=[]
                    while words:
                        end=min(count,len(words))
                        if len(words)>count and len(words)<=count*2:
                            middle=len(words)//2
                            natural=[i+1 for i,c in enumerate(words[:count]) if c in '，。；！？、,.?! ' and i+1>=len(words)-count]
                            end=min(natural,key=lambda i:abs(i-middle)) if natural else (len(words)+1)//2
                        if end<len(words) and words[end] in '，。；！？、,.?!':end+=1
                        lines.append(words[:end].strip());words=words[end:]
                    pages=math.ceil(len(lines)/n)
                    period=max(1.4,len(levels)/12/pages) if levels else 3.0
                    page=min(pages-1,int(t/period)) if levels else int(t/period)%pages
                    block=lines[page*n:page*n+n]
                    for i,line in enumerate(block):self.text(line,(604 if both else 389)+(i-(len(block)-1)/2)*size*1.28,size)
                    if pages>1:
                        for i in range(pages):self.dot(640+(i-(pages-1)/2)*18,684 if both else 624,4,accent,1 if i==page else .25)
                else:
                    for i in range(3):self.dot(612+i*28,(586 if both else 370)+6*math.sin(5*t-i),6,accent)
        self.flush(self.surface)
        return self.buf


class Console:
    def __init__(self):
        self.fd=None;self.fb=None;self.vt=None;self.mode='console';self.painter=None
        self.update('idle','')
    def update(self,stage,text,levels=''):
        self.levels=tuple(int(x) for x in levels[:380] if x in '0123456789') if isinstance(levels,str) else ()
        self.stage=stage;self.text=''.join(c for c in text[:180] if not unicodedata.category(c).startswith('C'))
        self.when=time.monotonic()
    def restore(self):
        self.mode='console'
        if self.fd is not None:
            with suppress(OSError):fcntl.ioctl(self.fd,KDSETMODE,0)
            if ACTIVE.read_text().strip()==f'tty{self.vt}':
                fcntl.ioctl(self.fd,VT_ACTIVATE,1);fcntl.ioctl(self.fd,VT_WAITACTIVE,1)
            os.close(self.fd);self.fd=None
        if self.fb is not None:self.fb.close();self.fb=None
        self.update('idle','')
    def choose(self,mode):
        if mode=='console':self.restore();return
        if mode not in ('both','captions','face'):raise ValueError()
        if self.mode=='console':
            if ACTIVE.read_text().strip()!='tty1':raise ValueError()
            if [(FB/k).read_text().strip() for k in ('name','virtual_size','bits_per_pixel','stride')]!=['rockchipdrmfb','720,1280','32','2880']:raise ValueError()
            if not self.painter:self.painter=Painter()
            with open('/dev/tty0','rb+',buffering=0) as t:
                q=array.array('i',[0])
                fcntl.ioctl(t,0x5600,q)
                self.vt=q[0]
            if not 2<=self.vt<=63:raise ValueError()
            with open('/dev/fb0','rb+',buffering=0) as f:self.fb=mmap.mmap(f.fileno(),2880*1280)
            self.fd=os.open('/dev/tty%d'%self.vt,os.O_RDWR|os.O_NOCTTY)
            fcntl.ioctl(self.fd,KDSETMODE,1)
            fcntl.ioctl(self.fd,VT_ACTIVATE,self.vt);fcntl.ioctl(self.fd,VT_WAITACTIVE,self.vt)
        self.mode=mode
        self.draw()
    def draw(self):
        if self.mode=='console':return
        if ACTIVE.read_text().strip()!=f'tty{self.vt}':self.restore();return
        elapsed=time.monotonic()-self.when
        if self.stage!='idle' and elapsed>35:self.update('idle','');elapsed=0
        self.fb[:]=self.painter.render(self.mode,self.stage,self.text,elapsed,self.levels)
    def request(self,obj):
        if obj.get('mode') is not None:self.choose(obj['mode'])
        if self.mode!='console' and obj.get('stage') in LABEL:
            self.update(obj['stage'],obj.get('text','') if self.mode!='face' else '',obj.get('levels',''))
        return {'mode':self.mode,'stage':self.stage}

def main():
    path=ROOT/'control'
    path.unlink(missing_ok=True)
    panel=Console()
    def stop(*_):raise SystemExit
    signal.signal(signal.SIGTERM,stop)
    try:
        with socket.socket(socket.AF_UNIX,socket.SOCK_SEQPACKET) as server:
            server.bind(str(path));os.chown(path,1000,-1);os.chmod(path,0o600);server.listen(6)
            while True:
                server.settimeout(None if panel.mode=='console' else .4 if panel.mode=='captions' else .077 if panel.stage!='idle' else .115)
                try:client,_=server.accept()
                except socket.timeout:panel.draw();continue
                with client:
                    client.settimeout(.4)
                    if struct.unpack('3i',client.getsockopt(socket.SOL_SOCKET,socket.SO_PEERCRED,12))[1]!=1000:continue
                    try:reply=panel.request(json.loads(client.recv(3000)))
                    except Exception as exc:
                        print('display:',type(exc).__name__,flush=True)
                        panel.restore();reply={'error':True}
                    with suppress(OSError):client.send(json.dumps(reply).encode())
    finally:panel.restore()
if __name__=='__main__':main()

