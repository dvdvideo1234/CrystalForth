# -*- coding: cp1251 -*-
# Проверки на func: ( p1 .. | l1 .. ) ... return в NVMZ+P: варианти 1 (Forth), 3 ((EXT), 5 ((L)
#   py testfunc.py            -> модела;   py testfunc.py 6502 / 86   -> на 6502 / 8086
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import p16c
build=lambda *t,fv: p16c.build(*t,var='p',fv=fv); run=p16c.run
if '6502' in sys.argv:
    import run6502; build=lambda *t,fv: run6502.compile16(*t,z='p',fv=fv); run=run6502.run
if '86' in sys.argv:
    import run86; build=lambda *t,fv: run86.compile86(*t,z='p',fv=fv); run=run86.run
R=lambda f: open(os.path.join(HERE,f),encoding='cp1251').read()
SRC='''
func: F3 ( a b c | t ) a b + TO t t c * return ;
func: FACT ( n ) n 2 < IF 1 EXIT THEN n 1- FACT n * return
func: Z ( | x y ) x y + 7 TO y y + return
func: F8 ( a b c d e | f g h ) a b - TO f c d * TO g e f g + + TO h h a + return
func: SUM ( n | s ) BEGIN n WHILE s n + TO s n 1- TO n REPEAT s return
func: G ( x ) x F3?? return
'''.replace('func: G ( x ) x F3?? return\n','func: G ( x | y ) x 1+ x 2 + x 3 + F3 TO y y x - return\n')
T=[(': T1 2 3 4 F3 . 6 FACT . 1 FACT . Z . ;','20 720 1 7 '),
   (': T2 10 3 4 5 6 F8 . 100 SUM . 0 SUM . ;','43 5050 0 '),
   (': T3 1 G . 5 G . 7 FACT 6 FACT - . ;','19 99 4320 '),
   (': T4 5 FOR R@ . NEXT 3 0 FOR 99 . NEXT . ;','4 3 2 1 0 3 ')]
bad=0
for fv in (1,3,5):
    t=[R('kernelp.f'),R('libp.f')]+([R('func1.f')] if fv==1 else [])+[SRC]+[x for x,_ in T]
    c=build(*t,fv=fv)
    for w,(x,exp) in zip(('T1','T2','T3','T4'),T):
        g=run(c,w); ok=g.text==exp and g.ds==[]; bad+=not ok
        print('вариант',fv,w,'OK' if ok else 'ГРЕШКА',g.text,'' if ok else '(очаквано: %s, стек %s)'%(exp,g.ds))
    try: build(*(t+[': U a ;']),fv=fv); print('вариант',fv,'ГРЕШКА: името a се вижда след return'); bad+=1
    except Exception as e: print('вариант',fv,'след return:',e)
print('грешки:',bad)
