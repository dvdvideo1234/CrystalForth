# -*- coding: cp1251 -*-
# Queens и Hanoi с func: на NVMZ+P: варианти 1 (Forth), 3 ((EXT), 5 ((L) срещу думите със стека (BQ, BH)
#   py benchfunc.py            -> модела;   py benchfunc.py 6502 / 86
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import p16c
build=lambda *t,fv: p16c.build(*t,var='p',fv=fv); run=p16c.run; unit='клетки'
if '6502' in sys.argv:
    import run6502; build=lambda *t,fv: run6502.compile16(*t,z='p',fv=fv); run=run6502.run; unit='тактове на 6502'
if '86' in sys.argv:
    import run86; build=lambda *t,fv: run86.compile86(*t,z='p',fv=fv); run=run86.run; unit='тактове на 8086'
R=lambda f: open(os.path.join(HERE,f),encoding='cp1251').read()
for fv in (1,3,5):
    t=[R('kernelp.f'),R('bench16.f'),R('libp.f')]+([R('func1.f')] if fv==1 else [])+[R('benchf.f')]
    c=build(*t,fv=fv)
    for nm,w,exp in (('Queens','BQ',92),('Queens func:','BQF',92),('Hanoi','BH',16383),('Hanoi func:','BHF',16383)):
        if fv>1 and w in ('BQ','BH'): continue
        g=run(c,w); v=g.m[0x5FF0]|g.m[0x5FF1]<<8
        n=g.cells if unit=='клетки' else g.cycles
        print('вариант %d  %-13s %s %6d  %s %11d'%(fv,nm,'OK ' if v==exp else 'ГРЕШКА',v,unit,n) if w[-1]=='F' else '           %-13s %s %6d  %s %11d'%(nm,'OK ' if v==exp else 'ГРЕШКА',v,unit,n))
