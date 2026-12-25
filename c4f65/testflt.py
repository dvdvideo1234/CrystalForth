# -*- coding: cp1251 -*-
# testflt.py - проверки на float.f срещу точни сметки (Fraction), до последния бит:  py testflt.py [брой]
import os, sys, random
from fractions import Fraction as Q
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import run65
F={f.upper():open(os.path.join(HERE,f),encoding='latin1').read() for f in ('float.f','floatc.f')}
def run(s): return run65.run('INCLUDE FLOAT.F\n'+s+'\n',F).text[4:]
def dec(b):
    """6 байта -> точна дроб"""
    if b[5]==0: return Q(0)
    m=int.from_bytes(b[:5],'little'); v=Q(m|1<<39,1<<40)*Q(2)**(b[5]-128); return -v if m>>39 else v
def enc(v):
    """точна дроб -> 6 байта, най-близкото (при равенство по-голямото по модул); None = препълване"""
    if v==0: return bytes(6)
    s=v<0; v=abs(v); e=v.numerator.bit_length()-v.denominator.bit_length()
    while v>=Q(2)**e: e+=1
    while v<Q(2)**(e-1): e-=1
    m=(v*Q(2)**(40-e)*2+1)//2
    if m==1<<40: m>>=1; e+=1
    e+=128
    if e>255: return None
    if e<1: return bytes(6)
    return (int(m)&(1<<39)-1|s<<39).to_bytes(5,'little')+bytes([e])
def cells(b): return '$%X $%X $%X'%tuple(b[i]|b[i+1]<<8 for i in (0,2,4))
def rnd():
    k=random.random()
    if k<.12: return enc(Q(random.randrange(-300,300)))
    if k<.2: return enc(Q(random.choice([-1,1]))*Q(2)**random.randrange(-128,127))
    if k<.3: m=random.choice([0,1,(1<<39)-1,(1<<39)-2,0xFF,0xFF00000000&(1<<39)-1])
    else: m=random.randrange(1<<39)
    e=random.randrange(120,137) if k<.75 else random.randrange(1,256)
    return (m|random.randrange(2)<<39).to_bytes(5,'little')+bytes([e])
def pair():
    a,b=rnd(),rnd()
    if random.random()<.25 and a[5]:                 # близки: изваждането губи цифри
        b=bytearray(a); b[random.randrange(5)]^=random.randrange(256); b[5]=max(1,min(255,b[5]+random.choice([0,0,0,1,-1]))); b=bytes(b)
    return a,b
def check(name,lines,exp):
    """всеки ред дава един ред изход; exp: текст без ok"""
    bad=0
    for i in range(0,len(lines),40):
        o=run('\n'.join(lines[i:i+40])).split('\n'); w=exp[i:i+40]
        for j,e in enumerate(w):
            g=o[j].replace(' ok','').strip() if j<len(o) else '(няма)'
            if g!=e:
                bad+=1
                if bad<4: print('   ',lines[i+j],'->',g,' очаквано',e)
    print('%-8s %5d  %s'%(name,len(lines),'OK' if not bad else 'ГРЕШКИ %d'%bad)); return bad
def out(b): return ' '.join(str(b[i]|b[i+1]<<8) for i in (4,2,0))
def ops(n):
    bad=0
    for w,f in (('F+',lambda a,b:a+b),('F-',lambda a,b:a-b),('F*',lambda a,b:a*b),('F/',lambda a,b:a/b)):
        L=[];E=[]
        for _ in range(n):
            a,b=pair(); L.append('%s %s %s U. U. U.'%(cells(a),cells(b),w))
            if w=='F/' and b[5]==0: E.append('F/ : деление на 0'); continue
            r=enc(f(dec(a),dec(b))); E.append(out(r) if r else w+' : препълване')
        bad+=check(w,L,E)
    L=[];E=[]
    for _ in range(n):
        a,b=pair(); b=a if random.random()<.2 else b; x,y=dec(a),dec(b); t=lambda c:'-1' if c else '0'
        L.append('%s %s FCMP . %s %s F< . %s %s F= . %s F0< . %s F0= .'%(cells(a),cells(b),cells(a),cells(b),cells(a),cells(b),cells(a),cells(a)))
        E.append(' '.join([str((x>y)-(x<y)),t(x<y),t(x==y),t(x<0),t(x==0)]))
    bad+=check('FCMP',L,E); return bad
def ints(n):
    L=[];E=[]
    for _ in range(n):
        v=random.choice([0,1,-1,2**31-1,-2**31,65535,65536,-65536,random.randrange(-2**31,2**31),random.randrange(-70000,70000)])
        L.append('%d. D>F FDUP U. U. U. F>D U. U.'%v); E.append(out(enc(Q(v)))+' %d %d'%(v>>16&65535,v&65535))
    bad=check('D>F F>D',L,E); L=[];E=[]
    for _ in range(n):
        a=rnd(); x=dec(a); v=abs(x).numerator//abs(x).denominator; v=-v if x<0 else v
        L.append('%s F>D U. U.'%cells(a)); E.append('%d %d'%(v>>16&65535,v&65535) if -2**31<=v<2**31 else 'F>D : не се побира')
    return bad+check('F>D',L,E)
def stack():
    a,b=enc(Q(1,3)),enc(Q(-22,7)); A,B=cells(a),cells(b); U=' U. U. U.'; bad=0
    T=[('%s FDUP'%A+U+U,out(a)+' '+out(a)),('%s %s FSWAP'%(A,B)+U+U,out(a)+' '+out(b)),('%s %s FOVER'%(A,B)+U*3,out(a)+' '+out(b)+' '+out(a)),
       ('%s %s FDROP'%(A,B)+U,out(a)),('%s $5001 F! 7 $5007 C! $5001 F@ $5007 C@ .'%A+U,'7 '+out(a)),('%s $5001 F! $5001 C@ . $5006 C@ .'%B,'%d %d'%(b[0],b[5])),
       ('%s FNEGATE'%A+U,out(enc(Q(-1,3)))),('%s FABS'%B+U,out(enc(Q(22,7)))),('0 0 0 FNEGATE'+U,'0 0 0'),('-7 S>F F>S . 5 S>F 2 S>F F/ F>S .','-7 2')]
    return check('стек',[x for x,_ in T],[y for _,y in T])
if __name__=='__main__':
    n=int(sys.argv[1]) if len(sys.argv)>1 else 400; random.seed(1); bad=stack()+ints(n)+ops(n); print('грешки:',bad); sys.exit(bad>0)
