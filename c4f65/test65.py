# -*- coding: cp1251 -*-
# test65.py - проверки на c4f65; очакваните изходи са взети от c4f (CFTH03.COM + MACRO2.CF на 8086), където има такъв
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import run65
T=[('5 U2/ . -5 U2/ . 7 3 +2/ . . 1 2 3 -ROT . . .','2 32765 5 10 2 1 3  ok'),
   ('5 0& . $1234 >< . $1234 HW>B . 6 NOT . 0 0= . 5 0= . -3 0< . 3 5 U< . 5 3 U< .','0 13330 18 -7 -1 0 -1 -1 0  ok'),
   ('1 2 SWAP . . 1 2 OVER . . . 1 2 NIP . 3 0= . -1 0< . $ABCD $FF NAND . 6 5 XOR .','1 2 1 2 1 2 0 -1 -206 3  ok'),
   ('11 22 <> . 4 4 <> . 7 NEG . $1000 4+ . 3 2* . 9 1- . 9 2- . 9 2+ .','29 0 -7 4100 6 8 7 11  ok'),
   (': T1 3 FOR I . NEXT RDROP 99 . ; T1 77 .','2 1 0 99 77  ok'),
   (': T2 IF 1 ELSE 2 THEN . ; 0 T2 5 T2','2 1  ok'),
   (': F DUP 2 < IF EXIT THEN DUP 1- RECURSE SWAP 2 - RECURSE + ; 10 F .','55  ok'),
   ('1 $3000 C! $3000 C@ . 7 $3002 ! $3002 @ .','1 7  ok'),
   (': T4 5 BEGIN 1- DUP 0= UNTIL . ; T4','0  ok'),
   (': T5 0 BEGIN DUP 5 < WHILE DUP . 1+ REPEAT DROP ; T5','0 1 2 3 4  ok'),
   ('100 CONST C1 C1 . VARIABLE V 5 V ! V @ . 3 VALUE W W . 8 TO W W . : T6 W 1+ TO W ; T6 W .','100 5 3 8 9  ok'),
   ('." abc" CR : T7 ." xyz" ; T7','abc\nxyz ok'),
   ('100 7 U/MOD . . 300 45 * . 3 4 5 + * .','14 2 13500 27  ok'),
   ('XYZ 3 .','XYZ?'),
   ('INCLUDE T.F\n5 SQ . 3 CUBE .',' ok\n25 27  ok'),
   ('INCLUDE NONE.F','няма такъв файл\n ok'),
   ('$3000 4 66 BSCAN . $3000 3 0 BSCAN .','-1 0  ok')]
FILES={'T.F':': SQ DUP * ;\n: CUBE DUP SQ * ;\n'}
bad=0
for i,(src,exp) in enumerate(T,1):
    c=run65.run(src+'\n',FILES); got=c.text.rstrip()
    ok=got==exp; bad+=not ok
    print('T%-2d %s %s'%(i,'OK' if ok else 'ГРЕШКА',got.replace('\n',' | ')+('' if ok else '   (очаквано: %s)'%exp.replace('\n',' | '))))
print('грешки:',bad)
