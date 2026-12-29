import struct,sys
b=open(sys.argv[1],"rb").read()
tokens=b[0x1625100:].split(b'\0',256)
i=0x14b0c00
for n in range(0x1b419):
 name=b''.join(tokens[t] for t in b[i+1:i+1+b[i]]).decode(errors='replace')
 a=struct.unpack_from('<I',b,0x1443900+n*4)[0]
 print(hex(a),name[1:])
 i+=1+b[i]
