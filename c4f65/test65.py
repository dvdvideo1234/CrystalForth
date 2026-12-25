# -*- coding: cp1251 -*-
# test65.py - проверки на c4f65; очакваните изходи са взети от c4f (CFTH03.COM + MACRO2.CF на 8086), където има такъв
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import run65
DIG='0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'+bytes(range(192,256)).decode('cp1251')+'&*'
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
   ('$3000 4 66 BSCAN . $3000 3 0 BSCAN .','-1 0  ok'),
   # примитивите от 22.12.2026 (очакваните изходи са по описанието им, не са мерени на c4f)
   (': T18 1 PUSH 2 PUSH 3 PUSH K J I RDROP RDROP RDROP . . . ; T18','3 2 1  ok'),
   (': T19 2 FOR 2 FOR 1 FOR K . J . I . NEXT RDROP NEXT RDROP NEXT RDROP ; T19','1 1 0 1 0 0 0 1 0 0 0 0  ok'),
   ('7 0 C! : T20 5 ;CONT DUP . 1- DUP 0= IF DROP RDROP THEN ; T20 0 0 C! 77 .','5 4 3 2 1 77  ok'),
   (': HK 7 . ;\n: T21 (#>R HK IF 1 . EXIT THEN 2 . ; 0 T21 1 T21 6 .',' ok\n2 7 1 7 6  ok'),
   ('171 B>NN . . 5 B>NN . . $1F0 B>NN . .','10 11 0 5 15 0  ok'),
   ('1 256+ . -1 256+ . 511 256+ .','257 255 767  ok'),
   ('0 256- . $1234 256- H. 256 1- . 0 1- . 256 2- . 1 2- .','-256 1134 255 -1 254 -1  ok'),
   ('5 3 < . 3 5 < . -5 3 < . 3 3 < . 3 3 = . 3 259 = . 3 5 - . 255 1+ 1 + . $F0F $FF AND .','0 -1 -1 0 -1 0 -2 257 15  ok'),
   ('-32768 1 < . 32767 -1 < . 1 -32768 < . -1 32767 < . -32768 32767 < . 32767 -32768 < . 1 -32768 > . -32768 1 > .','-1 0 0 -1 -1 0 -1 0  ok'),
   ('5 S2/ . -5 S2/ . -4 S2/ . -32768 S2/ . -1 S2/ . 0 S2/ .','2 -3 -2 -16384 -1 0  ok'),
   ('11 22 SP@ @ . . . 1 2 SP@ 1 AND . . .','22 22 11 0 2 1  ok'),
   (': T26 1 2 SP@ 3 SP@ NIP - . . . ; T26','4 2 1  ok'),
   ('1 2 3 SP@ SP! . . 9 .','3 2 9  ok'),
   # >DIG: : ; < = > ? @ не са цифри
   ('5: .\n12; .\n3< .\n3= .\n3> .\n3? .\n$1@ .\n16#: .\n9 $1F 16#AF . . .','5:?\n12;?\n3<?\n3=?\n3>?\n3??\n$1@?\n16#:?\n175 31 9  ok'),
   # цифрите са от таблицата DIGS: 0-9 A-Z a-z А-Я а-я, основите са до 128, ~ е 128
   ('36#Z . 62#z . $FF . 2#101 . -$10 .\n61#z\n16#G\n10#A\n$ff','35 61 255 5 -16  ok\n61#z?\n16#G?\n10#A?\n$ff?'),
   ('~3** U. ~1* . -~10 . 128#1& . ~7 . : Z 128 AT NBASE SAVE! U. ; 65535 Z 255 Z 16384 Z 10 .\n127#*\n2*3\n~+','65535 255 -128 254 7 3** 1* 100 10  ok\n127#*?\n2*3?\n~+?'),
   # точка в числото = двойно ( мл ст )
   ('1. . . 100000. . U. -1. . . -65536. . . $12345678. H. H. 12.34 . . 4294967295. . . 5 . ~3**1. U. U. -$8000.0000 U. U. .5 . .','0 1 1 34464 -1 -1 -1 0 1234 5678 0 1234 -1 -1 5 127 65409 32768 0 0 5  ok'),
   (': X 100000. ; X . U. : Y -2. 7 ; Y . . . 1.2.3','1 34464 7 -1 -2 1.2.3?'),
   # EVAL пази BLK LTIB ETIB в локалния стек (10 байта на ниво), в R стои една клетка
   (': E $4000 SWAP OVER C! CSTR EVAL ; BLK . $26 @ RP@ . . RP@ $26 @ H. .\nBLK .','-1 254 -1034 FBF6 254  ok\n-1  ok'),
   # стекът с данни е кръгов: вземането от празен стек не разваля нищо
   ('DROP\n5 .\nDROP DROP DROP SWAP -ROT 2DROP\n: E DROP DROP DROP ; E 6 .\n1 2 . . 7 .',' ok\n5  ok\n ok\n6  ok\n2 1 7  ok'),
   # ( ... ) и func: са в ядрото
   ('INCLUDE C.F',' ok\n1 2 3 ABC DEF 5 49 55'),
   ('INCLUDE DIG.F',' ok\n'+DIG+'\n'+' '.join(map(str,range(128)))+' 15875 4GF -93'),
   # ехото: Enter се извежда като интервал, резултатът и ok са на същия ред
   ("' EMIT TO ECHO\n2 3 + .\n: SQ\nDUP *\n;\n7 SQ .",' ok\n2 3 + . 5  ok\n: SQ DUP * ;  ok\n7 SQ . 49  ok'),
   # локални променливи (local.f)
   ('INCLUDE LOCAL.F\n( a b | c ) func: T30 a b + TO c c c a * b - return\n2 3 T30 . 7 .',' ok\n ok\n7 7  ok'),
   ('INCLUDE LOCAL.F\n( n -- sum ) func: T31 n 0= IF 77 EXIT THEN n 1- T31 n + return\n3 T31 . $26 @ H. ( n ) func: D n IF n 1- D 1+ ELSE 0 THEN return 50 D .',' ok\n ok\n83 FBF6 50  ok'),
   ('INCLUDE LOCAL.F\nINCLUDE L16.F\n1 2 3 4 5 6 7 8 T32 42 .',' ok\n ok\n101 1 2 7 8 0 30 777 77 42  ok'),
   ('INCLUDE LOCAL.F\n( | b ) func: T33 10 LALLOT TO b 65 b C! 66 b 1+ C! b 2 TYPE AT b b - . return\nT33 $26 @ H.\n( a ) func: BIG 700 LALLOT DROP a BIG return\n1 BIG\n$26 @ H.',' ok\n ok\nAB10 FBF6  ok\n ok\nls?\nFBF6  ok'),
   ('INCLUDE LOCAL.F\n( A B ) func: T34 LOCALS/ : G A B - ; 0 VALUE Q /LOCALS G TO Q Q . return\n7 3 T34 G',' ok\n ok\n4 G?'),
   ('INCLUDE LOCAL.F\n( a b c d e f g h | i j k l m n o q r ) func: T35\n5 .',' ok\nr?\n5  ok'),
   # OF ( x y -- x | )  CASE ;OF ;CASE, и вложено
   (': K CASE 3 OF 30 ;OF 0 OF 50 ;OF $1203 OF 77 ;OF 1+ ;CASE ;\n3 K . 0 K . $1203 K . $1103 K . 5 K .\n: L 3 OF 1 ELSE 4 OF 2 ELSE DROP 9 THEN THEN ; 3 L . 4 L . 5 L .\n: N CASE 1 OF CASE 2 OF 12 ;OF DROP 10 ;CASE ;OF NIP ;CASE ; 2 1 N . 3 1 N . 8 7 N .',' ok\n30 50 77 4356 6  ok\n1 2 9  ok\n12 10 7  ok'),
   # DO LOOP +LOOP LEAVE IDO, вложени и с FOR; границата се минава нагоре и надолу
   (': A 5 0 DO IDO . LOOP ; A : B 0 10 DO IDO . -3 +LOOP ; B : C 10 0 DO IDO . 4 +LOOP ; C\n: D 10 0 DO IDO 7 = IF LEAVE THEN IDO 3 = IF LEAVE THEN IDO . LOOP 99 . ; D\n: E 3 0 DO 2 0 DO IDO . IDO 1 = IF LEAVE THEN LOOP 77 . IDO 1 = IF LEAVE THEN LOOP 5 . ; E\n: F 3 FOR I . 2 0 DO IDO . LOOP NEXT RDROP ; F RP@ .\n: G 32770 32766 DO IDO U. LOOP ; G : H1 2 -2 DO IDO . LOOP ; H1 : L 32767 -32767 DO IDO . 30000 +LOOP ; L','0 1 2 3 4 10 7 4 1 0 4 8  ok\n0 1 2 99  ok\n0 1 77 0 1 77 5  ok\n2 0 1 1 0 1 0 0 1 254  ok\n32766 32767 32768 32769 -2 -1 0 1 -32767 -2767 27233  ok')]
L16='( '+' '.join('p%d'%i for i in range(1,9))+'\n| '+' '.join('l%d'%i for i in range(1,9))+' ) func: T32\n p1 100 + TO l8 l8 . p1 . p2 . p7 . p8 . l1 . AT p1 AT l8 - . 777 AT l1 ! l1 . 77 TO p5 p5 . return\n'
DIGF=': D 0 BEGIN DUP 128 < WHILE DUP DIG. 1+ REPEAT DROP ; D CR\n: Z. 126 AT NBASE SAVE! U. ;\n'+''.join('~%s .\n'%c for c in DIG)+'126#яя . 65535 Z. -126#Я .\n'
CF='1 . ( a ( b\n c ) 99 . \\ d )\n d ) 2 .\n: X 3 ( a ( b )\n 99 ) . ; X\n( ABC ( x ) DEF ) SHOW} ( 2 3 + . ) EVAL}\n( a b   \\ in\n | c -- n ) func: G a b + TO c c c * . return 3 4 G\n( n ) func: F n 2 < IF n ELSE n 1- F n 2 - F + THEN return 10 F .\n'
FILES={'C.F':CF,'DIG.F':DIGF.encode('cp1251').decode('latin1'),'LOCAL.F':open(os.path.join(HERE,'local.f'),encoding='latin1').read(),'L16.F':L16,'T.F':': SQ DUP * ;\n: CUBE DUP SQ * ;\n'}
bad=0
for i,(src,exp) in enumerate(T,1):
    c=run65.run(src+'\n',FILES); got=c.text.rstrip()
    ok=got==exp; bad+=not ok
    print('T%-2d %s %s'%(i,'OK' if ok else 'ГРЕШКА',got.replace('\n',' | ')+('' if ok else '   (очаквано: %s)'%exp.replace('\n',' | '))))
print('грешки:',bad)
