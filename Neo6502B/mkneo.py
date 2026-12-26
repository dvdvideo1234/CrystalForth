# -*- coding: cp1251 -*-
# mkneo.py - C4F65.IMG (от TSAVE) + neobios.src + cyr.txt + kbd.txt -> c4f65.neo, изпълним файл за Neo6502
#   py mkneo.py [образ.IMG] [изход.neo]     по подразбиране ..\\c4f65\\C4F65.IMG и c4f65.neo
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); C4F=os.path.join(HERE,'..','c4f65'); sys.path.insert(0,C4F)
import asm6502, mkfloat
a=sys.argv[1:]
img=a[0] if a else os.path.join(C4F,'C4F65.IMG'); out=a[1] if len(a)>1 else os.path.join(HERE,'c4f65.neo')
org,code,sym=asm6502.assemble(open(os.path.join(HERE,'neobios.src'),encoding='cp1251').read())
def font(f):
    """cyr.txt -> 64 знака (192-255) по 7 байта; точките са в битове 7..3"""
    l=[x.rstrip() for x in open(f,encoding='cp1251') if x.strip() and x[0]!=';']; r=bytearray()
    if len(l)!=64: raise SystemExit('cyr.txt: трябва да има 8 блока по 8 реда')
    for b in range(0,64,8):
        for k in range(8):
            if ord(l[b].split()[k].encode('cp1251'))!=192+b+k: raise SystemExit('cyr.txt: буквите не са по реда на cp1251')
            for x in l[b+1:b+8]:
                g=x.split()[k]
                if len(g)!=5 or set(g)-set('#.'): raise SystemExit('cyr.txt: лош ред: '+x)
                r.append(int(g.replace('#','1').replace('.','0'),2)<<3)
    return bytes(r)
def layout(f):
    """kbd.txt -> {код на превключвателя: 94 байта за знаците 33-126}"""
    l=[x.rstrip('\n') for x in open(f,encoding='cp1251') if x.strip() and x[0]!=';']; r={}; i=0
    while i<len(l):
        if l[i][0]=='[' and l[i][-1]==']' and l[i][1:-1].isdigit(): t=r[int(l[i][1:-1])]=bytearray(range(33,127)); i+=1; continue
        a,b=l[i],l[i+1].encode('cp1251'); i+=2
        if len(a)!=len(b): raise SystemExit('kbd.txt: различна дължина: '+a)
        for x,y in zip(a,b): t[ord(x)-33]=y
    return r
fnt=font(os.path.join(HERE,'cyr.txt'))
kbd=layout(os.path.join(HERE,'kbd.txt')); fnt+=kbd[160]+kbd[161]
if sym['phon']!=sym['font']+448 or sym['bds']!=sym['phon']+94: raise SystemExit('font, phon и bds трябва да са един след друг')
if org+len(code)>sym['font']: raise SystemExit('BIOS-ът стига до шрифта (font)')
if sym['font']+len(fnt)>0xF600: raise SystemExit('буквите и подредбите стигат до локалния стек ($F600)')
d=open(img,'rb').read(); parts=[]; i=0
while i<len(d):
    ad,n=d[i]|d[i+1]<<8,d[i+2]|d[i+3]<<8; i+=4
    if n==0 or i+n>len(d) or ad+n>org: raise SystemExit('Повреден образ')
    parts.append((ad,d[i:i+n])); i+=n
parts+=[(org,code),(sym['font'],fnt)]
r=bytearray(b'\x03NEO\0\0')+sym['start'].to_bytes(2,'little')
for k,(ad,b) in enumerate(parts):              # [0x80 = има още][адрес:2][дължина:2][бележка,0][байтове]
    r+=bytes([0x80 if k<len(parts)-1 else 0])+ad.to_bytes(2,'little')+len(b).to_bytes(2,'little')+b'c4f65\0'+b
    print('$%04X-$%04X'%(ad,ad+len(b)))
open(out,'wb').write(r); print('%s: %d байта, старт $%04X'%(os.path.basename(out),len(r),sym['start']))
c,r,n=mkfloat.build(open(os.path.join(HERE,'neo.src'),encoding='cp1251').read())     # neo.src -> neoc.f, за neo.f
t=mkfloat.text(c,r,n).replace('floatc.f','neoc.f').replace('float.src','neo.src').replace('mkfloat.py','mkneo.py')
open(os.path.join(HERE,'neoc.f'),'wb').write(t.replace('\n','\r\n').encode('cp1251')); print('neoc.f: %d байта, %d думи'%(len(c),len(n)))
