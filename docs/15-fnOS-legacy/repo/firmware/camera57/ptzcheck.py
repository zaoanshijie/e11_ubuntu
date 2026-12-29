import sqlite3
db=sqlite3.connect('file:/var/apps/easynvr/var/configs/data.db?mode=ro',uri=True)
for r in db.execute("select id,name,protocol,ip,port,ptz_type,ptz,status from channels"):print(r)
for r in db.execute("select id,name,protocol,ip,port,ability,status from devices"):print(str(r)[:300])
for t,col in [('devices','onvif'),('channels','ext')]:
 for row in db.execute("select "+col+" from "+t+" where protocol='ONVIF'"):
  import json
  data=json.loads(row[0] or '{}')
  print(list(data.keys()))
  for k in data:
   if 'ptz' in k.lower() or 'profile' in k.lower():print(k,str(data[k])[:400])
