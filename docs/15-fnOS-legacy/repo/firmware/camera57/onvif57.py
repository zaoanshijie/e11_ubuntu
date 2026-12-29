#!/usr/bin/python3
from http.server import BaseHTTPRequestHandler,ThreadingHTTPServer
from xml.etree import ElementTree as ET
import datetime,subprocess,threading,time,math,os
from pathlib import Path
# 监听与对外通告地址可配置；默认值与试验机完全一致（仅本地）
# 要接局域网 EasyNVR 时：
#   ONVIF_HOST=0.0.0.0 ONVIF_ADVERTISE=<本机IP>:18089 ONVIF_RTSP=rtsp://<本机IP>:8554/e11
LISTEN_HOST=os.environ.get('ONVIF_HOST','127.0.0.1')
LISTEN_PORT=int(os.environ.get('ONVIF_PORT','18089'))
ADVERTISE=os.environ.get('ONVIF_ADVERTISE','%s:%d'%(LISTEN_HOST,LISTEN_PORT))
RTSP_URL=os.environ.get('ONVIF_RTSP','rtsp://127.0.0.1:8554/e11')
base='http://%s/onvif/'%ADVERTISE
ns={'tds':'device','trt':'media','tptz':'ptz'}
schema='http://www.onvif.org/ver10/'
uri=lambda p: ('http://www.onvif.org/ver20/' if p=='tptz' else schema)+ns[p]+'/wsdl'
addr=lambda p:base+ns[p]+'_service'
space=schema+'tptz/PanTiltSpaces/VelocityGenericSpace'
ranges=f'<tt:ContinuousPanTiltVelocitySpace><tt:URI>{space}</tt:URI><tt:XRange><tt:Min>-1</tt:Min><tt:Max>1</tt:Max></tt:XRange><tt:YRange><tt:Min>0</tt:Min><tt:Max>0</tt:Max></tt:YRange></tt:ContinuousPanTiltVelocitySpace>'
ptz=f'<tt:Name>Horizontal</tt:Name><tt:UseCount>1</tt:UseCount><tt:NodeToken>pan</tt:NodeToken><tt:DefaultContinuousPanTiltVelocitySpace>{space}</tt:DefaultContinuousPanTiltVelocitySpace><tt:DefaultPTZTimeout>PT1S</tt:DefaultPTZTimeout>'
video='<tt:Name>E11</tt:Name><tt:UseCount>1</tt:UseCount><tt:Encoding>H264</tt:Encoding><tt:Resolution><tt:Width>960</tt:Width><tt:Height>540</tt:Height></tt:Resolution><tt:Quality>5</tt:Quality><tt:RateControl><tt:FrameRateLimit>15</tt:FrameRateLimit><tt:EncodingInterval>1</tt:EncodingInterval><tt:BitrateLimit>1500</tt:BitrateLimit></tt:RateControl><tt:H264><tt:GovLength>15</tt:GovLength><tt:H264Profile>Baseline</tt:H264Profile></tt:H264><tt:SessionTimeout>PT60S</tt:SessionTimeout>'
profile=f'<tt:Name>E11</tt:Name><tt:VideoSourceConfiguration token="src"><tt:Name>E11</tt:Name><tt:UseCount>1</tt:UseCount><tt:SourceToken>sensor</tt:SourceToken><tt:Bounds x="0" y="0" width="960" height="540"/></tt:VideoSourceConfiguration><tt:VideoEncoderConfiguration token="enc">{video}</tt:VideoEncoderConfiguration><tt:PTZConfiguration token="ptz">{ptz}</tt:PTZConfiguration>'
guard=threading.Lock()
active=False
last=0
state=Path('/var/lib/e11-pan/offset')
def step(delta):
 global active
 try:
  direction='right' if delta>0 else 'left'
  if Path('/etc/e11-pan-reverse').exists():direction='left' if delta>0 else 'right'
  pos=int(state.read_text()) if state.exists() else 0
  if abs(pos+delta)>24:
   print('software travel limit',pos,flush=True)
   return
  result=subprocess.run(['/usr/local/sbin/e11-pan',direction],capture_output=True,timeout=3,check=True)
  tmp=state.with_suffix('.tmp')
  tmp.write_text(str(pos+delta))
  tmp.replace(state)
  print('pan',delta,direction,pos+delta,result.stdout.decode().strip(),flush=True)
 finally:
  with guard:active=False
def reply(op,q):
 global active,last
 if op=='GetDeviceInformation':return '<tds:Manufacturer>AIUniBOX</tds:Manufacturer><tds:Model>E11</tds:Model><tds:FirmwareVersion>1.0</tds:FirmwareVersion><tds:SerialNumber>E11-57</tds:SerialNumber><tds:HardwareId>GC2083</tds:HardwareId>'
 if op=='GetSystemDateAndTime':
  n=datetime.datetime.now(datetime.timezone.utc)
  return f'<tds:SystemDateAndTime><tt:DateTimeType>Manual</tt:DateTimeType><tt:DaylightSavings>false</tt:DaylightSavings><tt:UTCDateTime><tt:Time><tt:Hour>{n.hour}</tt:Hour><tt:Minute>{n.minute}</tt:Minute><tt:Second>{n.second}</tt:Second></tt:Time><tt:Date><tt:Year>{n.year}</tt:Year><tt:Month>{n.month}</tt:Month><tt:Day>{n.day}</tt:Day></tt:Date></tt:UTCDateTime></tds:SystemDateAndTime>'
 if op=='GetServices':return ''.join(f'<tds:Service><tds:Namespace>{uri(k)}</tds:Namespace><tds:XAddr>{addr(k)}</tds:XAddr><tds:Version><tt:Major>2</tt:Major><tt:Minor>0</tt:Minor></tds:Version></tds:Service>' for k in ns)
 if op=='GetCapabilities':return f'<tds:Capabilities><tt:Device><tt:XAddr>{addr("tds")}</tt:XAddr></tt:Device><tt:Media><tt:XAddr>{addr("trt")}</tt:XAddr><tt:StreamingCapabilities><tt:RTP_RTSP_TCP>true</tt:RTP_RTSP_TCP></tt:StreamingCapabilities></tt:Media><tt:PTZ><tt:XAddr>{addr("tptz")}</tt:XAddr></tt:PTZ></tds:Capabilities>'
 if op in ('GetProfiles','GetProfile'):
  tag=op[3:]
  return f'<trt:{tag} token="e11" fixed="true">{profile}</trt:{tag}>'
 if op=='GetStreamUri':return f'<trt:MediaUri><tt:Uri>{RTSP_URL}</tt:Uri><tt:InvalidAfterConnect>false</tt:InvalidAfterConnect><tt:InvalidAfterReboot>false</tt:InvalidAfterReboot><tt:Timeout>PT60S</tt:Timeout></trt:MediaUri>'
 if op=='GetVideoSources':return '<trt:VideoSources token="sensor"><tt:Framerate>15</tt:Framerate><tt:Resolution><tt:Width>960</tt:Width><tt:Height>540</tt:Height></tt:Resolution></trt:VideoSources>'
 if op in ('GetNodes','GetNode'):
  tag='PTZ'+op[3:]
  return f'<tptz:{tag} token="pan"><tt:Name>Horizontal</tt:Name><tt:SupportedPTZSpaces>{ranges}</tt:SupportedPTZSpaces><tt:MaximumNumberOfPresets>0</tt:MaximumNumberOfPresets><tt:HomeSupported>false</tt:HomeSupported></tptz:{tag}>'
 if op in ('GetConfigurations','GetConfiguration'):return f'<tptz:PTZConfiguration token="ptz">{ptz}</tptz:PTZConfiguration>'
 if op=='GetConfigurationOptions':return f'<tptz:PTZConfigurationOptions><tt:Spaces>{ranges}</tt:Spaces></tptz:PTZConfigurationOptions>'
 if op in ('ContinuousMove','RelativeMove'):
  v=q.find('.//{*}PanTilt')
  if v is None:return ''
  x,y=float(v.get('x','0')),float(v.get('y','0'))
  print('vector',x,y,flush=True)
  if not math.isfinite(x) or abs(x)<.001 or y!=0:return ''
  with guard:
   if not active and time.monotonic()-last>=.9:
    active=True
    last=time.monotonic()
    threading.Thread(target=step,args=(1 if x>0 else -1,),daemon=True).start()
  return ''
 if op=='GetStatus':
  status='MOVING' if active else 'IDLE'
  return f'<tptz:PTZStatus><tt:MoveStatus><tt:PanTilt>{status}</tt:PanTilt></tt:MoveStatus><tt:UtcTime>{time.strftime("%Y-%m-%dT%H:%M:%SZ",time.gmtime())}</tt:UtcTime></tptz:PTZStatus>'
 return ''
class Handler(BaseHTTPRequestHandler):
 def log_message(self,*args):pass
 def do_POST(self):
  try:
   self.connection.settimeout(4)
   size=int(self.headers['Content-Length'])
   if not 0<size<=65536 or not self.path.startswith('/onvif/'):raise ValueError()
   data=self.rfile.read(size)
   if b'<!' in data:raise ValueError()
   q=ET.fromstring(data).find('{*}Body')[0]
   u,op=q.tag[1:].split('}')
   p=next(k for k in ns if uri(k)==u)
   if op!='GetSystemDateAndTime':print(op,flush=True)
   out=reply(op,q)
   attrs=' '.join(f'xmlns:{k}="{uri(k)}"' for k in ns)
   b=f'<?xml version="1.0" encoding="UTF-8"?><s:Envelope xmlns:s="http://www.w3.org/2003/05/soap-envelope" xmlns:tt="{schema}schema" {attrs}><s:Body><{p}:{op}Response>{out}</{p}:{op}Response></s:Body></s:Envelope>'.encode()
  except Exception as e:
   print(type(e).__name__,flush=True)
   self.send_error(400)
   return
  self.send_response(200)
  self.send_header('Content-Type','application/soap+xml; charset=utf-8')
  self.send_header('Content-Length',str(len(b)))
  self.end_headers()
  self.wfile.write(b)
if __name__=='__main__':ThreadingHTTPServer((LISTEN_HOST,LISTEN_PORT),Handler).serve_forever()
