# -*- coding: cp1251 -*-
# Проверки на Г*: аритметика, сравнения, стекове, памет, цикли, литерали
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from g16c import build, run, dis
if '6502' in sys.argv:                       # py test16.py 6502  -> на emu6502
    sys.argv.remove('6502'); import run6502
    build=run6502.compile16; run=run6502.run
Z='z' in sys.argv                            # ... z  -> NVMZ (нулевата база, kernelz.f)
if Z: sys.argv.remove('z')
K=open(os.path.join(HERE,'kernelz.f' if Z else 'kernel16.f'),encoding='cp1251').read()
T=[(': T1 5 3 + . 5 3 - . 3 5 - . 7 2* . -7 U2/ . 100 1- . 0 1+ . ;','8 2 -2 14 32764 99 1 '),
   (': T2 5 3 < . 3 5 < . -1 1 < . 1 -1 < . 5 5 = . 4 5 = . 0 0= . 7 0= . -3 0< . 3 0< . ;','0 -1 -1 0 -1 0 -1 0 -1 0 '),
   (': T3 1 2 SWAP . . 1 2 OVER . . . 1 2 3 ROT . . . 6 3 AND . 6 3 OR . 6 3 XOR . 5 NEGATE . ;','1 2 1 2 1 1 3 2 2 7 5 -5 '),
   (': T4 $1234 $3000 ! $3000 @ . $3000 C@ . $AB $3001 C! $3000 @ . 1000 2000 + . 40000 30000 U< . 30000 40000 U< . ;','4660 52 -21708 3000 0 -1 '),
   (': T5 5 FOR R@ . NEXT 0 FOR 99 . NEXT 1 BEGIN DUP . 2* DUP 100 > UNTIL DROP ;','4 3 2 1 0 1 2 4 8 16 32 64 '),
   (': T6 0 BEGIN DUP 5 < WHILE DUP . 1+ REPEAT DROP 3 IF 11 . ELSE 22 . THEN 0 IF 11 . ELSE 22 . THEN ;','0 1 2 3 4 11 22 '),
   (': T7 77 A! A@ . 12345 . -2 . 62 . 63 . -64 . -65 . 1022 . 1023 . -1024 . -1025 . ;','77 12345 -2 62 63 -64 -65 1022 1023 -1024 -1025 ')]
c=build(K,*[t for t,_ in T],z=Z); bad=0
for i,(t,exp) in enumerate(T):
    w='T%d'%(i+1); g=run(c,w); ok=g.text==exp and g.ds==[]
    bad+=not ok; print(w,'OK' if ok else 'ГРЕШКА',g.text,'' if ok else '(очаквано: %s, стек %s)'%(exp,g.ds))
print('грешки:',bad)
if len(sys.argv)>1: print(dis(c,sys.argv[1]))
