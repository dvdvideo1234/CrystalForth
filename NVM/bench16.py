# -*- coding: cp1251 -*-
# Петте теста за скорост (същият изходник като в Nano-Forth TEMPFO/NVM65/bench/bench.f) на Г*
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from g16c import build, run
on6502='6502' in sys.argv                    # py bench16.py 6502  -> на emu6502 (тактове на 6502)
if on6502:
    import run6502
    build=run6502.compile16; run=run6502.run
Z='z' in sys.argv                            # ... z  -> NVMZ (нулевата база, kernelz.f)
if Z: sys.argv.remove('z')
K=open(os.path.join(HERE,'kernelz.f' if Z else 'kernel16.f'),encoding='cp1251').read()
SRC=open(os.path.join(HERE,'bench16.f'),encoding='cp1251').read()
c=build(K,SRC,z=Z)
B=[('Sieve','BSIEVE',1899),('fib(20)','BFIB',6765),('bubble','BBUB',201),('Queens','BQ',92),('Hanoi','BH',16383)]
for nm,w,exp in B:
    g=run(c,w); v=g.m[0x5FF0]|g.m[0x5FF1]<<8
    if on6502: print('%-8s %s %6d  тактове на 6502 %11d  инструкции %10d'%(nm,'OK ' if v==exp else 'ГРЕШКА',v,g.cycles,g.steps))
    else: print('%-8s %s %6d  такта %10d  клетки %9d  нибли %9d  памет %8d'%(nm,'OK ' if v==exp else 'ГРЕШКА',v,g.cycles,g.cells,g.nibs,g.mems))
print('код: %d байта'%(c.here-c.words['(LIT' if Z else 'LIT']))
