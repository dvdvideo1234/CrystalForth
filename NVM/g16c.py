# -*- coding: cp1251 -*-
# Кроскомпилатор на малко Forth подмножество за Г* (gstar.py)
#   M: име ... ;   макрос: тялото се вмъква на мястото на извикването (команди, литерали, други макроси)
#   : име ... ;    дума (CALL)
#   IF ELSE THEN BEGIN WHILE REPEAT UNTIL AGAIN  FOR ... NEXT (брояч в R: R@ = n-1 .. 0)  RECURSE EXIT
#   VARIABLE име / CONSTANT име / n ALLOT (данни в отделна област)   ( ... ) \ ...   числа: 123 -5 $FF %101 #10 ^A
#   EMIT . HALT са услуги на хоста (CALL към $FFFC $FFFA $FFFE)
import sys, re
from gstar import NAMES, GStar, Halt
OPS={n:i for i,n in enumerate(NAMES)}
FIELD={0,4,8,12}
NAT={'EMIT':0xFFFC,'.':0xFFFA,'HALT':0xFFFE}
class C:
    def __init__(s,org=0x0200,data=0x6000,nat=None):
        s.nat=nat or NAT; s.m=bytearray(65536); s.here=org; s.dhere=data; s.cur=None; s.slot=3; s.cl=0
        s.words={}; s.macros={}; s.pending={}; s.consts={}; s.ctl=[]; s.last=None; s.mode=None; s.mbody=None
    # ---- клетки
    def w(s,a,v): s.m[a]=v&255; s.m[a+1]=(v>>8)&255
    def comma(s,v): s.close(); s.w(s.here,v); s.here+=2
    def open_(s): s.cur=s.here; s.here+=2; s.slot=3; s.cl=0
    def close(s):
        if s.cur is not None: s.w(s.cur,s.cl+1); s.cur=None
    def op(s,o,field=None,k=None):
        """слага команда; за полевите връща (адрес на клетката, k) за по-късно попълване"""
        if s.cur is None: s.open_()
        if s.slot==0 and o&1: s.close(); s.open_()
        if o in FIELD and k is not None and s.slot<k:
            s.close(); s.open_()
        sl=s.slot; s.cl|=o<<(4*sl)
        if o in FIELD:
            if field: s.cl|=field&((1<<(4*sl))-1)
            at=(s.cur,sl); s.close(); return at
        s.slot-=1
        if s.slot<0: s.close()
    def lit(s,v):
        v&=0xFFFF; sv=v-65536 if v>=32768 else v
        f=sv+1 if sv>=0 else sv
        for k in range(1,4):
            if -(1<<(4*k-2))<=f<(1<<(4*k-2)):
                if s.cur is None or s.slot<k: s.close(); s.open_()
                s.op(12,(f<<1)&((1<<(4*s.slot))-1)); return
        s.call(s.words['LIT']); s.comma(v)
    def call(s,xt):
        s.close()
        if s.here&1: s.here+=1
        s.comma(xt)
    def label(s):
        s.close(); return s.here
    def fwd(s,o):                 # преход напред: поле поне 2 нибъла (+-128 байта); попълва се после
        return s.op(o,0,2)
    def resolve(s,at,target):
        cell,k=at; off=target-(cell+2)
        if not -(1<<(4*k-1))<=off<(1<<(4*k-1)): raise Exception('преходът е твърде далеч: %d байта, поле %d нибъла'%(off,k))
        cl=(s.m[cell]|s.m[cell+1]<<8)-1; cl=(cl&~((1<<(4*k))-1))|(off&((1<<(4*k))-1)); s.w(cell,cl+1)
    def back(s,o,target):          # преход назад: в текущата клетка, ако полето стига, иначе в нова
        for attempt in (0,1):
            if s.cur is None or s.slot==0 or attempt: s.close(); s.open_()
            off=target-(s.cur+2)
            if o&1==0 and s.slot>=1 and -(1<<(4*s.slot-1))<=off<(1<<(4*s.slot-1)):
                s.op(o,off&((1<<(4*s.slot))-1)); return
        raise Exception('преходът назад е твърде далеч: %d'%off)
    # ---- текст
    def num(s,t):
        neg=t.startswith('-') and len(t)>1; u=t[1:] if neg else t
        try:
            if u[0]=='$': v=int(u[1:],16)
            elif u[0]=='%': v=int(u[1:],2)
            elif u[0]=='#': v=int(u[1:],10)
            elif u[0]=='^' and len(u)==2: v=ord(u[1])&31
            elif u[0]=="'" and len(u)==3 and u[2]=="'": v=ord(u[1])
            else: v=int(u,10)
        except (ValueError,IndexError): return None
        return -v if neg else v
    def compile(s,text):
        toks=iter(re.findall(r'\S+',re.sub(r'\\[^\n]*','',text)))
        for t in toks: s.token(t,toks)
        s.close()
    def token(s,t,toks):
        T=t.upper()
        if T=='(':
            for x in toks:
                if x.endswith(')'): break
            return
        if s.mode=='M':
            if T==';': s.macros[s.last]=s.mbody; s.mode=None
            else: s.mbody.append(t)
            return
        if T==':':
            s.last=next(toks).upper(); s.close(); s.interp=False
            if s.here&1: s.here+=1
            s.words[s.last]=s.here; s.mode=':'
            for cell in s.pending.pop(s.last,[]): s.patch(cell,s.here)   # (?:ИМЕ напред
            return
        if T==',<': s.close(); s.interp=True; return          # в дефиниция: числата отиват в стека на компилатора
        if s.interp:
            if T==',': s.comma(s.cstack.pop()); return        # , = клетка с числото
            if s.num(t) is not None: s.cstack.append(s.num(t)); return
            raise Exception('след ,< се очакват числа и ,: '+t)
        if T=='M:': s.last=next(toks).upper(); s.mbody=[]; s.mode='M'; return
        if T==';': s.op(12); s.mode=None; return
        if T=='VARIABLE': s.consts[next(toks).upper()]=s.dhere; s.dhere+=2; return
        if T=='CONSTANT': s.consts[next(toks).upper()]=s.pop_const(); return
        if s.mode is None and s.num(t) is not None: s.cstack.append(s.num(t)); return
        s.word(T,toks)
    cstack=[]; interp=False
    def patch(s,cell,target):
        off=target-(cell+2)
        if not -2048<=off<2048: raise Exception('далечен преход')
        cl=(s.m[cell]|s.m[cell+1]<<8)-1; s.w(cell,((cl&0xF000)|(off&0xFFF))+1)
    def pop_const(s): return s.cstack.pop()
    def word(s,T,toks=None):
        if T in OPS:
            o=OPS[T]
            if o in FIELD: raise Exception('%s е полева команда: ползвай IF, FOR, EXIT и т.н.'%T)
            s.op(o); return
        if T=='1-': s.op(8); return                       # (?- с поле 0
        if T in s.macros:
            for x in s.macros[T]: s.word(x.upper())
            return
        if T in s.consts: s.lit(s.consts[T]); return
        if T in s.words: s.call(s.words[T]); return
        if T in s.nat: s.call(s.nat[T]); return
        if T=='EXIT': s.op(12); return
        if T=='RECURSE': s.call(s.words[s.last]); return
        if T=='IF': s.ctl.append(('if',s.fwd(4))); return
        if T=='ELSE':
            k,a=s.ctl.pop(); b=s.fwd(0); s.resolve(a,s.label()); s.ctl.append(('if',b)); return
        if T=='THEN':
            k,a=s.ctl.pop()
            if k=='call': s.w(a,s.label())          # CALL ... THEN: CALL към мястото на THEN
            else: s.resolve(a,s.label())
            return
        if T=='CALL': s.close(); s.ctl.append(('call',s.here)); s.comma(0); return   # CALL с адрес, попълнен от THEN
        if T=='BEGIN': s.ctl.append(('begin',s.label())); return
        if T=='WHILE': s.ctl.insert(len(s.ctl)-1,('if',s.fwd(4))); return
        if T=='REPEAT':
            k,b=s.ctl.pop(); s.back(0,b); k,a=s.ctl.pop(); s.resolve(a,s.label()); return
        if T=='UNTIL': k,b=s.ctl.pop(); s.back(4,b); return
        if T=='AGAIN': k,b=s.ctl.pop(); s.back(0,b); return
        if T=='FOR':                                      # (>:T  L: >R тяло R>  T: (?-:L DROP
            a=s.fwd(0); L=s.label(); s.op(OPS['>R']); s.ctl.append(('for',(a,L))); return
        if T=='NEXT':
            k,(a,L)=s.ctl.pop(); s.op(OPS['R>']); s.resolve(a,s.label()); s.back(8,L); s.op(OPS['DROP']); return
        v=s.num(T)
        if v is not None: s.lit(v); return
        raise Exception('непозната дума: '+T)
def dis(c,word=None,a=None,b=None):
    """разасемблира клетките на дума (до следващата) или в [a,b)"""
    if word is not None:
        a=c.words[word.upper()]; nx=[v for v in c.words.values() if v>a]; b=min(nx) if nx else c.here
    L=[]
    for x in range(a,b,2):
        v=c.m[x]|c.m[x+1]<<8
        if v&1:
            cl=v-1; ops=[]
            for k in (3,2,1,0):
                o=(cl>>(4*k))&15; ops.append(NAMES[o])
                if o in FIELD:
                    if k: ops[-1]+=':%d'%(((cl&((1<<(4*k))-1))>>1) if o==12 else (cl&((1<<(4*k))-1))-((1<<(4*k)) if (cl>>(4*k-1))&1 else 0))
                    break
            L.append('%04X %04X  %s'%(x,v,' '.join(ops)))
        else: L.append('%04X %04X  CALL %s'%(x,v,' '.join(k for k,q in c.words.items() if q==v) or NAT_NAME.get(v,'?')))
    return '\n'.join(L)
NAT_NAME={v:k for k,v in NAT.items()}
def natives(out):
    def emit(g): out.append(chr(g.ds.pop()&255))
    def dot(g): v=g.ds.pop(); out.append('%d '%(v-65536 if v>=32768 else v))
    def halt(g): raise Halt()
    return {0xFFFC:emit,0xFFFA:dot,0xFFFE:halt}
class Z(C):
    """NVMZ (нулевата база): по 1 команда на клетка (в най-старшия нибъл), литерали само с (LIT,
    преходите в нишката са абсолютни: (JMP (IF (IF- (FOR (NEXT + клетка с адреса"""
    def op(s,o,field=None,k=None):
        s.close(); s.open_(); s.cl=o<<12
        if o in FIELD:
            if field: s.cl|=field&0xFFF
            at=(s.cur,3); s.close(); return at
        s.close()
    def lit(s,v): s.call(s.words['(LIT']); s.comma(v&0xFFFF)
    def word(s,T,toks=None):
        if ':' in T[2:] and T.split(':')[0] in ('(?','(?-','(>'):     # (?:ЦЕЛ - полева команда към дума от ядрото
            o,t=T.split(':',1); s.close(); s.open_(); s.cl=OPS[o]<<12; cell=s.cur; s.close()
            if t in s.words: s.patch(cell,s.words[t])
            else: s.pending.setdefault(t,[]).append(cell)        # целта е по-напред
            return
        A=lambda w: s.call(s.words[w])
        def hole(w): A(w); s.close(); a=s.here; s.comma(0); return a
        def put(a,v): s.w(a,v)
        if T=='IF': s.ctl.append(('if',hole('(IF'))); return
        if T=='ELSE': k,a=s.ctl.pop(); b=hole('(JMP'); put(a,s.here); s.ctl.append(('if',b)); return
        if T=='THEN': k,a=s.ctl.pop(); s.close(); put(a,s.here); return
        if T=='BEGIN': s.close(); s.ctl.append(('begin',s.here)); return
        if T=='UNTIL': k,b=s.ctl.pop(); A('(IF'); s.comma(b); return
        if T=='AGAIN': k,b=s.ctl.pop(); A('(JMP'); s.comma(b); return
        if T=='WHILE': s.ctl.insert(len(s.ctl)-1,('if',hole('(IF'))); return
        if T=='REPEAT':
            k,b=s.ctl.pop(); A('(JMP'); s.comma(b); k,a=s.ctl.pop(); put(a,s.here); return
        if T=='FOR': a=hole('(FOR'); s.ctl.append(('for',(a,s.here))); return
        if T=='NEXT': k,(a,L)=s.ctl.pop(); put(a,s.here); A('(NEXT'); s.comma(L); return
        return C.word(s,T,toks)
class ZL(Z):
    """NVMZ + кратки литерали: (X с поле f<>0 = литерал (f>0 -> f+1, f<0 -> f+2), -1022..1024 в една клетка"""
    def lit(s,v):
        v&=0xFFFF; sv=v-65536 if v>=32768 else v; f=sv-1 if sv>=2 else sv-2
        if -1022<=sv<=1024: s.close(); s.open_(); s.cl=(12<<12)|((f<<1)&0xFFF); s.close()
        else: Z.lit(s,v)
class ZL2(Z):
    """NVMZ + кратки литерали, стойността в полето с обърнат бит 10: (X с поле p<>0 -> sx11(p XOR $400),
    т.е. -1023..1023 в една клетка (само -1024 не може - то е полето 0 = изход)"""
    def lit(s,v):
        v&=0xFFFF; sv=v-65536 if v>=32768 else v
        if -1023<=sv<=1023:
            p=(sv&0x7FF)^0x400; s.close(); s.open_(); s.cl=(12<<12)|(p<<1); s.close()
        else: Z.lit(s,v)
def build(*texts,**kw):
    z=kw.pop('z',False)
    c=ZL2(**kw) if z=='l2' else ZL(**kw) if z=='l' else Z(**kw) if z else C(**kw)
    for t in texts: c.compile(t)
    return c
def run(c,word,maxsteps=400_000_000):
    out=[]; g=GStar(bytearray(c.m),natives(out),onenib=isinstance(c,Z),shortlit=2 if isinstance(c,ZL2) else isinstance(c,ZL)); g.run(c.words[word.upper()],maxsteps); g.text=''.join(out); return g
