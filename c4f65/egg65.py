# -*- coding: cp1251 -*-
# egg65.py - яйцето: ядрото компилира само себе си (egg.f + k65.f), проверка на две поколения
#   кокошка 0 (xc65.py) -> яйце 1 -> кокошка 1 -> яйце 2 -> кокошка 2;  нишките и речникът на 1 и 2 трябва да съвпадат
#   излюпване: новият код и речник се вземат от паметта на яйцето и се слагат на местата им; примитивите се копират
import os, re, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import run65, xc65
def rd(f): return open(os.path.join(HERE,f),encoding='latin1').read()
def equ(name): return int(re.search(r'\$([0-9A-F]+) CONST '+name+r'\b',rd('egg.f')).group(1),16)
EGGH,EGGT=equ('EGGH'),equ('EGGT')
def words(m,t):
    """речникът от вход t нагоре: {име: xt} (по-новата дума закрива по-старата)"""
    o={}
    while m[t+4]:
        n=bytes(m[t+5:t+5+m[t+4]]).decode('cp1251'); o.setdefault(n,m[t]|m[t+1]<<8); t+=5+m[t+4]
    return o
def hatch():
    """текущото ядро компилира яйцето -> (образ на новото ядро, край на нишките, речник)"""
    x=run65.kernel(); vm,base,q=x.org,x.sym['forth'],x.sym['quitv']
    c=run65.run('INCLUDE EGG.F\n',{'EGG.F':rd('egg.f'),'K65.F':rd('k65.f')})
    r=re.search(r'EGG (\d+) (\d+) (\d+)',c.text)
    if not r: raise Exception('яйцето не се компилира: '+c.text[-300:])
    t,here,cold=map(int,r.groups()); n=EGGT-t; m=bytearray(65536)
    m[vm:base]=bytes(c.m[vm:base]); m[base:here]=bytes(c.m[EGGH:EGGH+here-base]); m[xc65.VT0-n:xc65.VT0]=bytes(c.m[t:EGGT])
    m[q],m[q+1]=cold&255,cold>>8
    print('  нишки до $%04X, речник от $%04X, тактове %d'%(here,xc65.VT0-n,c.cycles)); return m,here,xc65.VT0-n
def test():
    """тестовете от test65.py върху текущото ядро"""
    s=open(os.path.join(HERE,'test65.py'),encoding='cp1251').read(); ns={'__file__':__file__}; exec(s[:s.index('bad=0')],ns)
    bad=0
    for i,(src,exp) in enumerate(ns['T'],1):
        got=run65.run(src+'\n',ns['FILES']).text.rstrip()
        if got!=exp: bad+=1; print('  T%d ГРЕШКА %r (очаквано %r)'%(i,got,exp))
    print('  тестове %d, грешки: %d'%(len(ns['T']),bad)); return bad
if __name__=='__main__':
    x=run65.kernel(); bad=0; g=[]
    for k in (1,2):
        print('яйце %d -> кокошка %d'%(k,k)); g.append(hatch()); x.mem=g[-1][0]; bad+=test()
    (m1,h1,t1),(m2,h2,t2)=g; b=x.sym['forth']
    same=m1[b:h1]==m2[b:h2] and words(m1,t1)==words(m2,t2); bad+=not same
    print('поколения 1 и 2:','еднакви' if same else 'РАЗЛИЧНИ'); print('грешки:',bad)
