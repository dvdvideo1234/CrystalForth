# -*- coding: cp1251 -*-
# Петте теста за скорост (същият изходник като в Nano-Forth TEMPFO/NVM65/bench/bench.f) на Г*
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from g16c import build, run
on6502='6502' in sys.argv                    # py bench16.py 6502  -> на emu6502 (тактове на 6502)
if on6502:
    import run6502
    build=run6502.compile16; run=run6502.run
if '86' in sys.argv:                         # ... 86  -> NVMZ86 (Z86.asm в Unicorn; само NVMZ)
    sys.argv.remove('86'); import run86
    build=run86.compile86; run=run86.run
    if not {'z','l','l2','r','p','pa'}&set(sys.argv): sys.argv.append('z')
on86='run86' in sys.modules
MODES=('z','l','l2','r','p','pa')                     # z -> NVMZ (база, kernelz.f); l, l2 -> + кратки литерали; r -> l2 + вградени rpush/rpop (6502)
Z=False
for a in MODES:
    if a in sys.argv: Z=True if a=='z' else a
for a in MODES:
    if a in sys.argv: sys.argv.remove(a)
PV=Z if Z in ('p','pa') else None             # p, pa -> 32 команди (p16c.py, gp.py)
if PV and build.__module__=='g16c':
    import p16c; build=lambda *t,**kw: p16c.build(*t,var=PV); run=p16c.run
K=open(os.path.join(HERE,{'p':'kernelp.f','pa':'kernelpa.f'}.get(PV) or ('kernelz.f' if Z else 'kernel16.f')),encoding='cp1251').read()
SRC=open(os.path.join(HERE,'bench16.f'),encoding='cp1251').read()
LIBF=[a[4:] for a in sys.argv if a.startswith('lib=')]           # lib=libp2.f -> друга библиотека (напр. P с цикли в Forth)
LIB=open(os.path.join(HERE,LIBF[0] if LIBF else {'p':'libp.f','pa':'libpa.f'}.get(PV,'libz.f')),encoding='cp1251').read()          # U/MOD * CMOVE S= FIND (за тестове 6 и 7)
SRC67=open(os.path.join(HERE,'bench67.f'),encoding='cp1251').read()
c=build(K,SRC,LIB,SRC67,z=('l2' if Z=='r' and build.__module__=='g16c' else Z))
B=[('Sieve','BSIEVE',1899),('fib(20)','BFIB',6765),('bubble','BBUB',201),('Queens','BQ',92),('Hanoi','BH',16383),
   ('str','BSTR',127),('num','BNUM',4827)]       # 6: CMOVE S= FIND, 7: число <-> текст
ONLY=[a for a in sys.argv[1:] if a.upper() in ('BSIEVE','BFIB','BBUB','BQ','BH','BSTR','BNUM')]
if ONLY: B=[b for b in B if b[1] in [x.upper() for x in ONLY]]
for nm,w,exp in B:
    g=run(c,w); v=g.m[0x5FF0]|g.m[0x5FF1]<<8
    if on86: print('%-8s %s %6d  тактове на 8086 (прибл.) %11d  инструкции %10d'%(nm,'OK ' if v==exp else 'ГРЕШКА',v,g.cycles,g.steps))
    elif on6502: print('%-8s %s %6d  тактове на 6502 %11d  инструкции %10d'%(nm,'OK ' if v==exp else 'ГРЕШКА',v,g.cycles,g.steps))
    else: print('%-8s %s %6d  такта %10d  клетки %9d  нибли %9d  памет %8d'%(nm,'OK ' if v==exp else 'ГРЕШКА',v,g.cycles,g.cells,g.nibs,g.mems))
print('код: %d байта'%(c.here-(min(c.words.values()) if PV else c.words['(LIT' if Z else 'LIT'])))
