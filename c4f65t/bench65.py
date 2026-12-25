# -*- coding: cp1251 -*-
# bench65.py - петте теста от c4fbench.f (същият файл като за c4f на 8086) на c4f65
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import run65
SRC=open(os.path.join(HERE,'c4fbench.f'),encoding='cp1251').read()
T=[('Queens','BQ',92),('Sieve','BSIEVE',1899),('fib(20)','BFIB',6765),('bubble','BBUB',201),('Hanoi','BH',16383)]
base=run65.run(SRC+'\n').cycles
for nm,w,exp in T:
    c=run65.run(SRC+'\n'+w+'\n')
    v=c.m[0x5FF0]|c.m[0x5FF1]<<8
    print('%-8s %s %6d  тактове на 6502 %12d'%(nm,'OK ' if v==exp else 'ГРЕШКА',v,c.cycles-base))
