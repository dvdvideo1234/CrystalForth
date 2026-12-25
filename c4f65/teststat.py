# -*- coding: cp1251 -*-
# teststat.py - проверка на stat.f (броене при компилиране, =USED >USED M?):  py teststat.py
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import run65
D='STAT0 STAT+\n: SQ DUP * ; : CU DUP SQ * ; : Q4 SQ SQ ; : AD 5 + ; : VV [\'] AD EXEC AD ; : UN 7 ;\n: EE DUP IF EXIT THEN ; : E2 EE ; 5 VALUE ZZ : T1 ZZ TO ZZ ZZ ;\n'
O=' ok\n ok\n ok\n'
T=[(D+'0 =USED\n1 =USED\n1 >USED',O+'T1 E2 UN VV Q4 CU  : 6 \n ok\nEE AD  : 2 \n ok\nZZ SQ  : 2 \n ok'),
   (D+'M?',O+'3 4 0 SQ \ndumi: 1 \n ok'.replace('dumi','думи')),
   (D+"SQ SQ ' SQ DROP\n1 >USED",O+' ok\nZZ SQ  : 2 \n ok'),                       # клавиатура и ' не се броят
   (D+'STAT-\n: AF SQ SQ ;\n0 =USED\n3 =USED',O+' ok\n ok\nAF T1 E2 UN VV Q4 CU  : 7 \n ok\nSQ  : 1 \n ok'),
   (D+'STAT0\n: A SQ ;\nALL 1 =USED',O+' ok\n ok\nSQ ;` (X  : 3 \n ok'),
   ('STAT0 STAT+\n: P1 DUP * ; : P2 P1 P1 ;\nSTAT-\nM?',' ok\n ok\n ok\n2 4 2 P1 \nдуми: 1 \n ok')]
if __name__=='__main__':
    bad=0; F={'STAT.F':open(os.path.join(HERE,'stat.f'),encoding='latin1').read()}
    for i,(s,e) in enumerate(T,1):
        g=run65.run('INCLUDE STAT.F\n'+s+'\n',F,200_000_000).text[4:].rstrip(); ok=g==e; bad+=not ok
        print('S%d %s'%(i,'OK' if ok else 'ГРЕШКА %r\n   (очаквано %r)'%(g,e)))
    print('грешки:',bad); sys.exit(bad>0)
