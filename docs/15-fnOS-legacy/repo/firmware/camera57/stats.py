import array,statistics,hashlib
with open('/tmp/e11sample.raw','rb') as f:
 for i in range(3):
  b=f.read(4147200)
  a=array.array('H',b)
  print(hashlib.sha256(b).hexdigest()[:12],min(a),max(a))
  for j in (0,1,1920,1921):
   v=sorted(a[j::74])
   print([v[int(p*len(v))] for p in (0.01,.1,.5,.9,.99,.999)])
