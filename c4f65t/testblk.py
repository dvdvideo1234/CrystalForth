# -*- coding: cp1251 -*-
# testblk.py - проверки на block.f (блокове от файл) върху c4f65:  py testblk.py
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import run65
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
   ('2 NEWFILE N.BLK\n1 WIPE 0 P 1 LOAD\n1 LOAD\n5 .\n1 WIPE 0 P NOWORD\n1 LOAD\n1 WIPE 0 P 44 .\n1 LOAD',' ok\n ok\nLOAD: повече от 4 нива\n5  ok\n ok\nNOWORD?\n ok\n44  ok'),
   # INCLUDE и блоковете не си пречат
   ('USING A.BLK\nINCLUDE T.F\n5 SQ . 1 BLOCK 5 + C@ .',' ok\n ok\n25 5  ok')]
def files(): return {'BLOCK.F':open(os.path.join(HERE,'block.f'),encoding='latin1').read(),'T.F':': SQ DUP * ;\n','A.BLK':A}
if __name__=='__main__':
    bad=0
    for i,(src,exp) in enumerate(T,1):
        got=run65.run('INCLUDE BLOCK.F\n'+src.encode('cp1251').decode('latin1')+'\n',files()).text
        got=got[4:].rstrip(); ok=got==exp; bad+=not ok      # първото " ok" е на INCLUDE
        print('B%-2d %s'%(i,'OK' if ok else 'ГРЕШКА %r\n    (очаквано %r)'%(got,exp)))
    # записът: сменен е само блок 1, останалото е непокътнато
    f=run65.run('INCLUDE BLOCK.F\nUSING A.BLK\n1 BLOCK 65 SWAP C! UPDATE -USE\n',files()).files
    ok=f.get('A.BLK')==A[:1024]+b'A'+A[1025:]; bad+=not ok; print('запис','OK' if ok else 'ГРЕШКА')
    print('грешки:',bad); sys.exit(bad>0)
