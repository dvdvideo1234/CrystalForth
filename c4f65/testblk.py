# -*- coding: cp1251 -*-
# testblk.py - проверки на block.f (блокове от файл) върху c4f65:  py testblk.py
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import run65
K1="1024 ' BLKLEN 2+ ! 64 ' C/L 2+ ! "                            # T: 16 x 64;  T2: 16 x 32, както е в ядрото
A=bytes(range(256))*8+b'xyz'                       # 2 пълни блока и 3 байта
T=[('USING A.BLK\n#BLKS .\n$3000 1 RBLK $3005 C@ . $33FF C@ .\n$3000 2 RBLK $3002 C@ . $3003 C@ .',' ok\n3  ok\n5 255  ok\n122 0  ok'),
   ('USING NO.BLK\n5 .','няма такъв файл\n5  ok'),
   ('#BLKS .\n5 .','грешка при файла с блокове\n5  ok'),
   ('USING A.BLK\n7 BLOCK\n$3000 9 WBLK\n1 BLOCK 5 + C@ .',' ok\nняма блок 7 \nняма блок 9 \n5  ok'),
   # позиция, четене на парче
   ('USING A.BLK\n5 0 FSEEK $3000 2 FREAD . $3000 C@ . $3001 C@ . FTELL . . FSIZE . .',' ok\n2 5 6 0 7 0 2051  ok'),
   # непълният блок се допълва
   ('USING A.BLK\n2 BLKS+ FSIZE . .\n$3000 2 RBLK $3001 C@ . $33FF C@ . 4 BLOCK 1023 + C@ .',' ok\n0 5120  ok\n121 0 32  ok'),
   # 7 блока през 4 буфера
   ('7 NEWFILE N.BLK\n: W 7 BEGIN DUP WHILE 1- DUP DUP BLOCK ! UPDATE REPEAT DROP ; W FLUSH\n: R 7 BEGIN DUP WHILE 1- DUP BLOCK @ . REPEAT DROP ; R\n0 6 COPY FLUSH R',' ok\n ok\n6 5 4 3 2 1 0  ok\n0 5 4 3 2 1 0  ok'),
   ('7 NEWFILE N.BLK\n5 BLOCK DROP 5 5 BLOCK ! UPDATE FLUSH $4000 4 2 BLOAD $4400 @ .\n77 $4400 ! $4400 6 1 BSAVE 6 BLOCK @ .',' ok\n5  ok\n77  ok'),
   ('3 NEWFILE A.BLK\n6 .','вече го има\n6  ok'),
   # LOAD, вложен LOAD, THRU
   ('3 NEWFILE N.BLK\n1 TO SCR 0 P : SQ DUP * ;\n1 P 5 SQ . \\ коментар до края на реда\n15 P ." a" 2 LOAD ." b"\n2 TO SCR 3 P 99 .\n1 LOAD 7 .',' ok\n ok\n ok\n ok\n ok\n25 a99 b7  ok'),
   ('3 NEWFILE N.BLK\n0 WIPE 0 P 1 LOAD 11 .\n1 WIPE 0 P 2 LOAD 22 .\n2 WIPE 0 P 33 .\n0 2 THRU',' ok\n ok\n ok\n ok\n33 22 11 33 22 33  ok'),
   ('2 NEWFILE N.BLK\n1 WIPE 0 P 1 LOAD\n1 LOAD\n5 .\n1 WIPE 0 P NOWORD\n1 LOAD\n1 WIPE 0 P 44 .\n1 LOAD',' ok\n ok\nLOAD: много нива\n5  ok\n ok\nNOWORD?\n ok\n44  ok'),
   # блокът се чете направо от буфера: ( и дефиниции през няколко реда, \ до края на реда, дума в последната колона
   ('USING S.SCR\n0 LOAD 7 .',' ok\n1 2 3 4 5 6 7  ok'),
   # 9 нива с 4 буфера: след връщане редът продължава, където е спрял;  BLK е номерът на блока
   ('USING S.SCR\n1 LOAD BLK .',' ok\n1 2 3 4 5 6 7 8 9 9 8 7 6 5 4 3 2 1 -1  ok'),
   ('INCLUDE LOCAL.F\nUSING S.SCR\n10 LOAD\n11 LOAD\n5 .',' ok\n ok\n7 12  ok\nняма ) до края на блока\n5  ok'),
   # INCLUDE и блоковете не си пречат
   ('USING A.BLK\nINCLUDE T.F\n5 SQ . 1 BLOCK 5 + C@ .',' ok\n ok\n25 5  ok')]
def scr(*r,n=64): return ''.join(x.ljust(n) for x in r).ljust(16*n).encode('cp1251')
S=scr('1 . ( коментар','   през два реда ) 2 . : X','  3 .','  4 . ;','X \\ 99 . това се прескача','5 .'+' '*59+'\\','     6'+' '*57+'\\',' .')
for i in range(1,10): S+=scr('BLK . '+('%d LOAD'%(i+1) if i<9 else ''),'BLK .')
S+=scr('( a b |','  c \\ локална',' ) func: G a b + TO c c .','  a b * . return 3 4 G')+scr('( a b')
S2=scr('1 . ( коментар','   през два реда ) 2 . : X','  3 .','  4 . ;','X \\ 99 . прескача се','5 .'+' '*27+'\\','     6'+' '*25+'\\',' .',n=32)
for i in range(1,10): S2+=scr('BLK . '+('%d LOAD'%(i+1) if i<9 else ''),'BLK .',n=32)
# 512: 16 x 32, 8 буфера
T2=[('BLKLEN . C/L . NBUFS .','512 32 8  ok'),
    ('USING A.BLK\n#BLKS .\n$3000 1 RBLK $3005 C@ . $31FF C@ .\n$3000 4 RBLK $3002 C@ . $3003 C@ . $31FF C@ .\n5 BLOCK',' ok\n5  ok\n5 255  ok\n122 0 0  ok\nняма блок 5'),
    ('USING A.BLK\n2 BLKS+ FSIZE . . 6 BLOCK 511 + C@ .',' ok\n0 3584 32  ok'),
    ('11 NEWFILE N.BLK\n: W 11 BEGIN DUP WHILE 1- DUP DUP BLOCK ! UPDATE REPEAT DROP ; W FLUSH\n: R 11 BEGIN DUP WHILE 1- DUP BLOCK @ . REPEAT DROP ; R',' ok\n ok\n10 9 8 7 6 5 4 3 2 1 0  ok'),
    ('USING S.SCR\n0 LOAD 7 .\n1 LOAD BLK .',' ok\n1 2 3 4 5 6 7  ok\n1 2 3 4 5 6 7 8 9 9 8 7 6 5 4 3 2 1 -1  ok'),
    ('2 NEWFILE N.BLK\n1 WIPE 2 P : SQ DUP * ; \\ do kraia NOWORD\n15 P 5 SQ .\n1 LOAD\n1 LIST',' ok\n ok\n ok\n25  ok\n1 \n'+''.join('%2d  %s\n'%(i,{2:': SQ DUP * ; \\ do kraia NOWORD',15:'5 SQ .'}.get(i,'').ljust(32)) for i in range(16))+' ok'),
    # прозорецът: BIG.BLK е 40 MB, всеки блок започва с номера си / 256 и номера си
    ('USING BIG.BLK\n#BLKS U. 65534 BLOCK DUP @ U. 2+ @ U.\n$2000000. WINDOW #BLKS U. 5 BLOCK DUP @ U. 2+ @ U.\n7 5 BLOCK 4 + ! UPDATE 0. WINDOW 5 BLOCK DUP 2+ @ U. 4 + @ .\n$2000000. WINDOW 5 BLOCK 4 + @ . BLKOFST H. H.',' ok\n65535 65534 0  ok\n16384 5 1  ok\n0 0  ok\n7 200 0  ok'),
    ('USING BIG.BLK\n$2000200. WINDOW #BLKS U. 0 BLOCK @ . 1 BLKS+ #BLKS U.\n$3000000. WINDOW #BLKS .\n0 BLOCK\nUSING A.BLK\n#BLKS . BLKOFST . .',' ok\n16383 1 16384  ok\n0  ok\nняма блок 0 \n ok\n5 0 0  ok'),
    ('USING S.SCR\n512. WINDOW 0 LOAD\n: W 0. WINDOW ;\n0 WIPE 0 P W\n0 LOAD\n5 .',' ok\n0 2 4 6 8 8 6 4 2 0  ok\n ok\n ok\nWINDOW: не от блок\n5  ok'),
    ('2 NEWFILE N1.BLK\n3 NEWFILE N2.BLK\n#BLKS .\nUSING N1.BLK\n#BLKS .',' ok\n ok\n3  ok\n ok\n2  ok'),
    ('1.5 DVALUE Q Q . .\n$12345678. TO Q Q H. H. : S -3. TO Q ; S Q . .','0 15  ok\n1234 5678 -1 -3  ok')]
BIG=b''.join((i&65535).to_bytes(2,'little')+(i>>16).to_bytes(2,'little')+bytes(508) for i in range(81920))
def files(): return {'S.SCR':S,'LOCAL.F':open(os.path.join(HERE,'local.f'),encoding='latin1').read(),'BLOCK.F':open(os.path.join(HERE,'block.f'),encoding='latin1').read(),'T.F':': SQ DUP * ;\n','A.BLK':A}
if __name__=='__main__':
    bad=0
    for i,(src,exp) in enumerate(T,1):
        got=run65.run(K1+'INCLUDE BLOCK.F\n'+src.encode('cp1251').decode('latin1')+'\n',files()).text
        got=got[4:].rstrip(); ok=got==exp; bad+=not ok      # първото " ok" е на INCLUDE
        print('B%-2d %s'%(i,'OK' if ok else 'ГРЕШКА %r\n    (очаквано %r)'%(got,exp)))
    for i,(src,exp) in enumerate(T2,1):
        f=files(); f['S.SCR']=S2; f['BIG.BLK']=BIG
        got=run65.run('INCLUDE BLOCK.F\n'+src.encode('cp1251').decode('latin1')+'\n',f).text
        got=got[4:].rstrip(); ok=got==exp; bad+=not ok
        print('C%-2d %s'%(i,'OK' if ok else 'ГРЕШКА %r\n    (очаквано %r)'%(got,exp)))
    # записът: сменен е само блок 1, останалото е непокътнато
    f=run65.run(K1+'INCLUDE BLOCK.F\nUSING A.BLK\n1 BLOCK 65 SWAP C! UPDATE -USE\n',files()).files
    ok=f.get('A.BLK')==A[:1024]+b'A'+A[1025:]; bad+=not ok; print('запис','OK' if ok else 'ГРЕШКА')
    print('грешки:',bad); sys.exit(bad>0)
