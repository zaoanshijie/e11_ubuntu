import urllib.request as u,time,subprocess as sp,xml.etree.ElementTree as E
def call(op,inner='',p='ptz'):
 ns='http://www.onvif.org/ver'+('20' if p=='ptz' else '10')+'/'+p+'/wsdl'
 b=f'<s:Envelope xmlns:s="http://www.w3.org/2003/05/soap-envelope" xmlns:tt="http://www.onvif.org/ver10/schema"><s:Body><{op} xmlns="{ns}">{inner}</{op}></s:Body></s:Envelope>'
 res=u.urlopen(u.Request('http://127.0.0.1:18089/onvif/'+p+'_service',data=b.encode(),headers={'Content-Type':'application/soap+xml'}),timeout=4)
 assert E.fromstring(res.read()).find('{*}Body')[0].tag=='{'+ns+'}'+op+'Response'
for p,ops in [('device','GetSystemDateAndTime GetServices GetCapabilities GetDeviceInformation'),('media','GetProfiles GetStreamUri'),('ptz','GetNodes GetStatus GetConfigurations GetConfigurationOptions')]:
 for op in ops.split():call(op,p=p)
def move(x,y):
 call('ContinuousMove',f'<ProfileToken>e11</ProfileToken><Velocity><tt:PanTilt x="{x}" y="{y}"/></Velocity>')
 call('Stop','<ProfileToken>e11</ProfileToken>')
 time.sleep(1.1)
def frame():
 return sp.check_output('ffmpeg -loglevel error -rtsp_transport tcp -i rtsp://127.0.0.1:8554/e11 -frames:v 1 -s 320x180 -pix_fmt gray -f rawvideo pipe:1'.split(),timeout=12)
def shift(a,b):
 return min((sum(abs(a[i]-b[i+d]) for i in range(0,57600,7) if 28<i%320<292),d) for d in range(-25,26))
move(0,1)
a=frame()
move(-.5,0)
try:b=frame()
finally:move(.5,0)
c=frame()
print('after left, after return',shift(a,b),shift(a,c))
