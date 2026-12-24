# -*- coding: cp1251 -*-
# mkneo.py - C4F65.IMG (от TSAVE) + neobios.src -> c4f65.neo, изпълним файл за Neo6502
#   py mkneo.py [образ.IMG] [изход.neo]     по подразбиране ..\\c4f65\\C4F65.IMG и c4f65.neo
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); C4F=os.path.join(HERE,'..','c4f65'); sys.path.insert(0,C4F)
import asm6502
a=sys.argv[1:]
img=a[0] if a else os.path.join(C4F,'C4F65.IMG'); out=a[1] if len(a)>1 else os.path.join(HERE,'c4f65.neo')
org,code,sym=asm6502.assemble(open(os.path.join(HERE,'neobios.src'),encoding='cp1251').read())
if org+len(code)>0xFC00: raise SystemExit('BIOS-ът стига до ядрото на Neo ($FC00)')
d=open(img,'rb').read(); parts=[]; i=0
while i<len(d):
    ad,n=d[i]|d[i+1]<<8,d[i+2]|d[i+3]<<8; i+=4
    if n==0 or i+n>len(d) or ad+n>org: raise SystemExit('Повреден образ')
    parts.append((ad,d[i:i+n])); i+=n
parts.append((org,code))
r=bytearray(b'\x03NEO\0\0')+sym['start'].to_bytes(2,'little')
for k,(ad,b) in enumerate(parts):              # [0x80 = има още][адрес:2][дължина:2][бележка,0][байтове]
    r+=bytes([0x80 if k<len(parts)-1 else 0])+ad.to_bytes(2,'little')+len(b).to_bytes(2,'little')+b'c4f65\0'+b
    print('$%04X-$%04X'%(ad,ad+len(b)))
open(out,'wb').write(r); print('%s: %d байта, старт $%04X'%(os.path.basename(out),len(r),sym['start']))
