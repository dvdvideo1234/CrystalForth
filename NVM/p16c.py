# -*- coding: cp1251 -*-
# Компилатор за NVMZ+P и NVMZ+PA (gp.py): същият език като g16c.py, плюс
#   относителни разклонения в нишката: IF ELSE THEN BEGIN WHILE REPEAT UNTIL AGAIN са по 1 клетка с поле
#   FOR- ... NEXT-  брояч на стека с данни (тялото не го пипа): (> към (?- в края, n повторения, после DROP
#   +* -/ CMOVE S= (FIND   разширения ((EXT n), според варианта
#   -2; -1; 0; 1;   константата и изход в 1 клетка ((EXT); „0 ;“ и „0 EXIT“ (LIT 0 + изход) се сливат сами, ако там не сочи преход
#   FOR ... NEXT  брояч в R (R@ = n-1 .. 0), относително: (> към (?- в края (не ползва XR)
#   func: ИМЕ ( p1 p2 .. | l1 l2 .. ) ... return   функция с параметри и локални в отделен стек (1K);
#     в тялото име = стойността, TO име = запис; EXIT и ; затварят рамката; return я затваря, излиза и забравя имената.
#     fv (при build): 1 = рамките в Forth (func1.f), 3 = разширения (FRAME (UNFRAME; L@i L!i, 5 = командата (L
import os, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import g16c, gp
class P(g16c.Z):
    def __init__(s,var='p',fv=5,**kw):
        g16c.Z.__init__(s,**kw); s.labels=set(); s.var=var; s.fv=fv; s.locs={}; s.infunc=None; s.skipsemi=False; s.ops={n:i for i,n in enumerate(gp.NAMES[var])}; s.exts={n:i for i,n in enumerate(gp.EXTS[var])}
    lastlit=None
    def cell(s,o,f=0): s.skipsemi=False; s.close(); s.open_(); s.cl=(o<<11)|(f&0x7FF); at=s.cur; s.close(); return at
    def op(s,o,field=None,k=None):
        if o==12 and not field:
            if s.skipsemi: s.skipsemi=False; return None            # ; след return
            if s.infunc: return s.epilogue()
            return s.exit_()
        return s.cell(o,field or 0)
    # ---- func:
    LPADDR=0x60FE                                             # вариант 1: LP в паметта (= $5C00 в началото)
    def ext(s,n): return s.cell(16,s.exts[n]<<1)
    def prologue(s,n,m):
        if n+m==0: return
        if n>15 or m>15: raise Exception('func: до 15 параметъра и 15 локални')
        if s.fv==1: s.lit(n); s.lit(m); s.call(s.words['(FRAME'])
        elif s.fv==3: s.ext('(FRAME'); s.comma(n|m<<8)
        else: s.cell(13,((3<<8)|n|m<<4)<<1)
    def epilogue(s):
        n,m=s.infunc[1:]
        if n+m==0: return s.cell(12)
        if s.fv==1: return s.call(s.words['(UNFRAME;'])
        if s.fv==3: return s.ext('(UNFRAME;')
        return s.cell(13,(3<<8)<<1)
    def local(s,i,store):
        if s.fv==1:
            s.lit(s.LPADDR); s.cell(s.ops['@'])
            if i: s.lit(2*i); s.cell(s.ops['+'])
            s.cell(s.ops['!' if store else '@'])
        elif s.fv==3:
            if i>7: raise Exception('вариант 3: до 8 имена')
            s.ext(('L!%d' if store else 'L@%d')%i)
        else: s.cell(13,(((1 if store else 0)<<8)|i)<<1)
    def exit_(s):                                                 # ; и EXIT: „-2..1 ;“ -> „-2; .. 1;“
        L=s.lastlit; s.close()
        if L and L[0]==s.here-4 and s.here not in s.labels and s.here not in s.words.values():
            n=s.exts['%d;'%L[1]]; s.w(L[0],((16<<11)|(n<<1))+1); s.w(s.here-2,0); s.here-=2; s.lastlit=None; return L[0]
        return s.cell(12)
    def lit(s,v):
        v&=0xFFFF; sv=v-65536 if v>=32768 else v
        if 2<=sv<=1024: s.cell(12,(sv-1)<<1)                    # кратък литерал 2..1024
        else:
            a=s.cell(s.ops['LIT']); s.comma(v)
            if -2<=sv<=1: s.lastlit=(a,sv)                      # пред ; става -2; -1; 0; 1;
    def patch(s,cell,target):
        s.labels.add(target); off=target-(cell+2)
        if not -1024<=off<1024: raise Exception('преходът е твърде далеч: %d байта'%off)
        cl=(s.m[cell]|s.m[cell+1]<<8)-1
        s.w(cell,((cl&0xF800)|(off&0x7FF))+1)
    def fwd(s,o): return s.cell(o)
    def back(s,o,target): a=s.cell(o); s.patch(a,target)
    def word(s,T,toks=None):
        if T in s.locs: s.local(s.locs[T],False); return
        if T=='TO':
            t=next(toks).upper()
            if t not in s.locs: raise Exception('TO: %s не е име от func:'%t)
            s.local(s.locs[t],True); return
        if T=='FUNC:':
            name=next(toks).upper()
            if next(toks)!='(': raise Exception('func: %s ( ... )'%name)
            ps=[]; ls=[]; cur=ps
            for t in toks:
                if t==')': break
                if t=='|': cur=ls; continue
                cur.append(t.upper())
            s.token(':',iter([name]))
            s.locs={nm:i for i,nm in enumerate(ps+ls)}; s.infunc=(name,len(ps),len(ls))
            s.prologue(len(ps),len(ls)); return
        if T=='RETURN':
            if not s.infunc: raise Exception('return без func:')
            s.epilogue(); s.locs={}; s.infunc=None; s.mode=None; s.skipsemi=True; return
        if T=='FOR': a=s.fwd(0); L=s.here; s.labels.add(L); s.cell(s.ops['>R']); s.ctl.append(('for',(a,L))); return
        if T=='NEXT': k,(a,L)=s.ctl.pop(); s.cell(s.ops['R>']); s.patch(a,s.here); s.back(8,L); s.cell(s.ops['DROP']); return
        if T in s.ops:
            o=s.ops[T]
            if o in gp.FIELD: raise Exception('%s е полева команда'%T)
            s.cell(o); return
        if T in g16c.OPS and T not in s.ops: raise Exception('%s няма в този вариант'%T)
        if T in s.exts: s.cell(16,s.exts[T]<<1); return
        if ':' in T[2:] and T.split(':')[0] in ('(?','(?-','(>'):
            o,t=T.split(':',1); a=s.cell(s.ops[o])
            if t in s.words: s.patch(a,s.words[t])
            else: s.pending.setdefault(t,[]).append(a)
            return
        if T=='1-': s.cell(8); return
        if T=='EXIT':
            if s.infunc: s.epilogue()
            else: s.exit_()
            return
        if T=='IF': s.ctl.append(('if',s.fwd(4))); return
        if T=='ELSE': k,a=s.ctl.pop(); b=s.fwd(0); s.patch(a,s.here); s.ctl.append(('if',b)); return
        if T=='THEN':
            k,a=s.ctl.pop(); s.close()
            if k=='call': s.w(a,s.here); s.labels.add(s.here)
            else: s.patch(a,s.here)
            return
        if T=='BEGIN': s.close(); s.labels.add(s.here); s.ctl.append(('begin',s.here)); return
        if T=='UNTIL': k,b=s.ctl.pop(); s.back(4,b); return
        if T=='AGAIN': k,b=s.ctl.pop(); s.back(0,b); return
        if T=='WHILE': s.ctl.insert(len(s.ctl)-1,('if',s.fwd(4))); return
        if T=='REPEAT': k,b=s.ctl.pop(); s.back(0,b); k,a=s.ctl.pop(); s.patch(a,s.here); return
        if T=='FOR-': a=s.fwd(0); s.ctl.append(('for-',(a,s.here))); return
        if T=='NEXT-': k,(a,L)=s.ctl.pop(); s.patch(a,s.here); s.back(8,L); s.cell(s.ops['DROP']); return
        return g16c.Z.word(s,T,toks)
def build(*texts,var='p',fv=5,**kw):
    c=P(var,fv=fv,**kw)
    if fv==1: c.w(c.LPADDR,0x5C00)
    for t in texts: c.compile(t)
    return c
def run(c,word,maxsteps=400_000_000):
    out=[]; g=gp.GP(c.var,bytearray(c.m),g16c.natives(out)); g.run(c.words[word.upper()],maxsteps); g.text=''.join(out); return g
def dis(c,word):
    a=c.words[word.upper()]; nx=[v for v in c.words.values() if v>a]; b=min(nx) if nx else c.here; L=[]
    N=gp.NAMES[c.var]
    skip=False
    for x in range(a,b,2):
        v=c.m[x]|c.m[x+1]<<8
        if skip: L.append('%04X %04X    (%d)'%(x,v,v-65536 if v>=32768 else v)); skip=False; continue
        if v&1:
            o=v>>11; f=(v-1)&0x7FF; t=N[o]
            if o in (0,4,8) and f: t+=':%+d'%gp.sx(f,11)
            if o==12: t='LIT:%d'%((f>>1)+1) if f else 'EXIT'
            if o==16: t=gp.EXTS[c.var][f>>1]
            if t=='(L':
                F=f>>1; md=F>>8; i=F&255
                t=('(L@%d'%i,'(L!%d'%i,'(LAT%d'%i,('(L{%d,%d'%(i&15,i>>4)) if i else '(L};')[md]
            skip=t=='LIT'
            L.append('%04X %04X  %s'%(x,v,t))
        else: L.append('%04X %04X  CALL %s'%(x,v,' '.join(k for k,q in c.words.items() if q==v) or g16c.NAT_NAME.get(v,'?')))
    return '\n'.join(L)
