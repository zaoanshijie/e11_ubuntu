import array,statistics,sys
while True:
 b=sys.stdin.buffer.read(128000)
 if len(b)!=128000: break
 a=array.array('h',b)
 print([round(statistics.pstdev(a[4*4000+j::4]),1) for j in range(4)],flush=True)
