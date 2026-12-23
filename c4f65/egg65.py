# -*- coding: cp1251 -*-
# egg65.py - яйцето: ядрото компилира само себе си (egg.f + k65.f), проверка на две поколения
#   кокошка 0 (xc65.py) -> яйце 1 -> кокошка 1 -> яйце 2 -> кокошка 2;  нишките и речникът на 1 и 2 трябва да съвпадат
#   после същото с асемблер (egga.f: asm65.f + c4f65.f + k65.f): и машинният код се сглобява от старото ядро,
#   което записва новото с TSAVE; следващото поколение тръгва от този файл
#   излюпване при egg.f: новият код и речник се вземат от паметта на яйцето и се слагат на местата им; примитивите се копират
import os, re, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import run65, xc65, src2f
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
def hatcha():
    """яйце с асемблер, записано от самото ядро с TSAVE -> образът като байтове"""
    c=run65.run('INCLUDE EGGA.F\nTSAVE K.IMG\n',{f.upper():rd(f) for f in ('egga.f','asm65.f','c4f65.f','k65.f')})
    if 'K.IMG' not in c.files: raise Exception('яйцето не се компилира: '+c.text[-300:])
    b=c.files['K.IMG']; x=run65.Image(b)
    print('  TSAVE: %d байта, %s, тактове %d'%(len(b),' '.join('$%04X-$%04X'%(a,a+n) for a,n in x.parts),c.cycles)); return b
def test():
    """тестовете от test65.py върху текущото ядро"""
    s=open(os.path.join(HERE,'test65.py'),encoding='cp1251').read(); ns={'__file__':__file__}; exec(s[:s.index('bad=0')],ns)
    bad=0
    for i,(src,exp) in enumerate(ns['T'],1):
        got=run65.run(src+'\n',ns['FILES']).text.rstrip()
        if got!=exp: bad+=1; print('  T%d ГРЕШКА %r (очаквано %r)'%(i,got,exp))
    print('  тестове %d, грешки: %d'%(len(ns['T']),bad)); return bad
def pair():
    """egg.f: две поколения -> брой грешки"""
    x=run65.kernel(); bad=0; g=[]
    for k in (1,2):
        print('яйце %d -> кокошка %d'%(k,k)); g.append(hatch()); x.mem=g[-1][0]; bad+=test()
    (m1,h1,t1),(m2,h2,t2)=g; b=x.sym['forth']
    same=m1[b:h1]==m2[b:h2] and words(m1,t1)==words(m2,t2)
    print('поколения 1 и 2:','еднакви' if same else 'РАЗЛИЧНИ'); return bad+(not same)
def paira():
    """egga.f + TSAVE: второто ядро тръгва само от файла на първото -> брой грешки"""
    x=run65.kernel(); bad=0; g=[]
    for k in (1,2):
        print('яйце %d -> кокошка %d'%(k,k)); b=hatcha(); g.append(b); y=run65.Image(b)
        q=x.sym['quitv']; vm=bytearray(y.mem[x.org:x.org+len(x.code)]); vm[q-x.org:q-x.org+2]=x.code[q-x.org:q-x.org+2]
        ok=bytes(vm)==bytes(x.code); bad+=not ok
        print('  машинен код %d байта, спрямо asm6502.py: %s'%(len(vm),'еднакъв' if ok else 'РАЗЛИЧЕН'))
        run65.use(y); bad+=test()
    same=g[0]==g[1]; print('файлове 1 и 2:','еднакви' if same else 'РАЗЛИЧНИ'); return bad+(not same)
if __name__=='__main__':
    bad=0; mem0=bytes(run65.kernel().mem)
    if src2f.conv(open(os.path.join(HERE,'c4f65.src'),encoding='cp1251').read())!=open(os.path.join(HERE,'c4f65.f'),encoding='cp1251').read():
        bad+=1; print('c4f65.f е остарял: пуснете  py src2f.py')
    print('--- яйце от нишки (egg.f)'); bad+=pair()
    run65.kernel().mem=bytearray(mem0)
    print('--- яйце с асемблер (egga.f, TSAVE)'); bad+=paira()
    print('грешки:',bad)
