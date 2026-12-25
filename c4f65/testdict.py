# -*- coding: cp1251 -*-
# testdict.py - проверки на dict.f (речникът: HIDE PRUNE FORGET GETMEM FREEMEM) върху c4f65:  py testdict.py
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import run65
ABC=': A 1 ; : B A 1+ ; : C B 1+ ;\n'
T=[(ABC+'HIDE B\nC .\nB',' ok\n ok\n3  ok\nB?'),
   # PRUNE: името пада, кодът работи
   (ABC+': `P 9 ; : D `P C + ;\nHIDE B\nPRUNE D . C . A .\n`P\nB',' ok\n ok\n ok\n12 3 1  ok\n`P?\nB?'),
   (ABC+'PRUNE T PRUNE T = . HERE PRUNE HERE = .',' ok\n-1 -1  ok'),
   # FORGET: по-новите имена и паметта се връщат
   ('HERE T '+ABC+'5 VALUE Q FORGET A T = . HERE = .\nC\n5 .',' ok\n-1 -1  ok\nC?\n5  ok'),
   (ABC+'FORGET C : C 7 ; C . B .',' ok\n7 2  ok'),
   ('FORGET DUP\nFORGET PRUNE\nFORGET NOWORD\nHIDE NOWORD\n3 .','FORGET: под FENCE\nFORGET: под FENCE\nNOWORD?\nNOWORD?\n3  ok'),
   # GETMEM / FREEMEM: вложени, данните остават, T се връща
   ('T 1000 GETMEM 2000 GETMEM OVER U. DUP U. SWAP - .\nHDICT HDICT @ - . FREEMEM FREEMEM FREEMEM T = . HDICT .','60424 58418 -2006  ok\n-2006 -1 0  ok'),
   ('100 GETMEM VALUE Z1 77 Z1 ! 88 Z1 98 + !\n51 GETMEM VALUE Z2 Z2 1 AND . 99 Z2 50 + C!\n: X 5 ; Z1 @ . Z1 98 + @ . Z2 50 + C@ . FREEMEM Z1 @ . Z1 98 + @ . X .',' ok\n0  ok\n77 88 99 77 88 5  ok'),
   ('$FFFF GETMEM\nFREEMEM? DUP GETMEM DROP FREEMEM? . FREEMEM FREEMEM? = .','GETMEM: няма място за 65535 \n0 -1  ok'),
   # код в зоната: работи; PRUNE маха името, но не и ползващата го дума
   ('HERE 200 GETMEM TO H : ZW 42 ; TO H : U1 ZW 1+ ;\nZW . U1 .\nPRUNE U1 .\nZW',' ok\n42 43  ok\n43  ok\nZW?'),
   # FREEMEM: имената на код от зоната отпадат, другите остават
   ('HERE 200 GETMEM TO H : ZW 42 ; : ZV 43 ; TO H : U2 5 ;\nFREEMEM U2 .\nZW',' ok\n5  ok\nZW?'),
   # FORGET на дума от зоната не мести H
   ('HERE 200 GETMEM TO H : ZW 42 ; TO H HERE FORGET ZW HERE = . FREEMEM 6 .','-1 6  ok'),
   ('HERE VALUE H0 200 GETMEM TO H FREEMEM\n1 GETMEM\nH0 TO H FREEMEM HDICT . 7 .','FREEMEM: H е в зоната\nH е над речника\n0 7  ok'),
   # заедно с local.f и block.f
   ('INCLUDE LOCAL.F\nPRUNE 300 GETMEM DROP\n( a b | c -- ) func: F a b + TO c c c * . return\n2 3 F FREEMEM 3 4 F PRUNE 1 1 F',' ok\n ok\n ok\n25 49 4  ok'),
   ('INCLUDE BLOCK.F\nPRUNE 500 GETMEM DROP\n2 NEWFILE N.BLK\n1 WIPE 0 P 6 7 * .\n1 LOAD FREEMEM 1 LOAD',' ok\n ok\n ok\n ok\n42 42  ok'),
   (ABC+'PRUNE\nINCLUDE LOCAL.F\n( a ) func: L1 a return : L2 6 ;\nFORGET L1\nC .\nL2',' ok\n ok\n ok\n ok\n ok\n3  ok\nL2?')]
def files(): return {f.upper():open(os.path.join(HERE,f),encoding='latin1').read() for f in ('dict.f','local.f','block.f')}
def go(src,n=100_000_000): return run65.run('INCLUDE DICT.F\n'+src.encode('cp1251').decode('latin1')+'\n',files(),n)
def words(c,t):
    """[(xt, име)] от адрес t до края на речника"""
    m=c.m; o=[]
    while m[t+4]: n=m[t+4]; o.append((m[t]|m[t+1]<<8,bytes(m[t+5:t+5+n]))); t+=5+n
    return o,t
def top(src):
    c=go(src+'\nT U.'); return words(c,int(c.text.split()[-2]))
if __name__=='__main__':
    bad=0
    for i,(src,exp) in enumerate(T,1):
        got=go(src).text[4:].rstrip(); ok=got==exp; bad+=not ok      # първият " ok" е от INCLUDE
        print('D%-2d %s'%(i,'OK' if ok else 'ГРЕШКА %r\n    (очаквано %r)'%(got,exp)))
    # целият речник, вход по вход
    S='INCLUDE LOCAL.F\n: `A1 1 ; : A2 2 ; : `A3 3 ; : A4 4 ;\nHIDE A2'
    w0,e0=top(S); w1,e1=top(S+'\nPRUNE')
    w2,e2=top(S+'\n3001 GETMEM DROP 77 GETMEM DROP'); w3,e3=top(S+'\n3001 GETMEM DROP 77 GETMEM DROP PRUNE FREEMEM FREEMEM')
    for n,ok in (('PRUNE маха точно имената с `',w1==[x for x in w0 if x[1][:1]!=b'`'] and len(w0)-len(w1)>8 and e1==e0),
                 ('GETMEM мести речника цял',w2==w0 and e0-e2==3002+6+78+6),
                 ('след FREEMEM е на място',w3==w1 and e3==e0)):
        bad+=not ok; print('%-4s %s'%('OK' if ok else 'ГРЕШКА',n))
    print('грешки:',bad); sys.exit(bad>0)
