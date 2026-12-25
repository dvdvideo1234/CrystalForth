# -*- coding: cp1251 -*-
# xc65.py - кроскомпилатор за c4f65: k65.f (Forth в стила на c4f) -> образ за c4f65.src
#   клетките са xt (нечетен = примитив, адресът на кода + 1; четен = нишка), речникът е като в c4f:
#   вход [xt][брояч][дължина][име], расте надолу от VT0; думите за компилиране са с „`“ в края на името.
#   Езикът на k65.f:  : ИМЕ ... ;   (: ИМЕ` ... ; - макрос: изпълнява се при компилиране; изрично ИМЕ` в дефиниция го компилира)
#     m: ИМЕ текст ;  - текстов макрос ИМЕ`: текстът се компилира наново при всяко използване
#     IF ELSE THEN CASE OF ;OF ;CASE BEGIN UNTIL AGAIN WHILE REPEAT FOR NEXT EXIT RECURSE  ['] ИМЕ  ." текст"  TO ИМЕ
#     n CONST ИМЕ   VARIABLE ИМЕ   n VALUE ИМЕ   \ ...   ( ... )
#     n QUAN ИМЕ    n POINT ИМЕ    xt VECTOR ИМЕ   ' ИМЕ   TO ИМЕ   AT ИМЕ   n ,   n C,   M: ИМЕ` текст ;
#     ( p1 .. | l1 .. -- ) func: ИМЕ ... return   (без LOCALS/)
#     CALL ... THEN (клетка с адрес: вика кода след THEN)   AHEAD   IF? (не маха)   -IF (< 0, не маха)
#     ,<  спира компилирането без (X    >,  продължава го;   : в дефиниция = преливане в следващата дума
import os, re, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import asm6502
VT0=0xEFF0                                     # върхът на речника (под BIOS-а на $F000)
def load_vm(path=os.path.join(HERE,'c4f65.src')):
    src=open(path,encoding='cp1251').read()
    org,code,sym=asm6502.assemble(src)
    prims={n:sym[l.lower()]+(l[0].lower()=='p')          # p_ = машинен код (xt = адрес+1), n_ = нишка (xt = адрес)
           for l,n in re.findall(r'^([pn]_\w+):\s*;\s*=:\s*(\S+)',src,re.M)}
    return org,code,sym,prims
class XC:
    def __init__(s,vm=None):
        s.org,s.code,s.sym,s.prims=vm or load_vm()
        s.m=bytearray(65536); s.m[s.org:s.org+len(s.code)]=s.code
        s.here=s.sym['forth']; s.t=VT0-5                    # краят на речника: вход с дължина 0
        s.words=dict(s.prims); s.macros={}; s.mode=None; s.ctl=[]; s.stack=[]; s.last=None; s.values={}; s.saved=None; s.rem=[]
        for n,x in s.prims.items(): s.entry(n,x)
    # ---- памет
    def w(s,a,v): s.m[a]=v&255; s.m[a+1]=(v>>8)&255
    def rw(s,a): return s.m[a]|s.m[a+1]<<8
    def comma(s,v): s.w(s.here,v); s.here+=2
    def entry(s,name,xt):
        b=name.encode('cp1251'); e=s.t-5-len(b)
        s.w(e,xt); s.w(e+2,0); s.m[e+4]=len(b); s.m[e+5:e+5+len(b)]=b; s.t=e
    def define(s,name,xt): s.words[name]=xt; s.entry(name,xt)
    def xt(s,name):
        if name not in s.words: raise Exception('непозната дума: %s'%name)
        return s.words[name]
    def call(s,name): s.comma(s.xt(name))
    def num(s,t):
        try:
            neg=t.startswith('-') and len(t)>1; u=t[1:] if neg else t
            v=int(u[1:],16) if u.startswith('$') else int(u)
            return (-v if neg else v)&0xFFFF
        except ValueError: return None
    # ---- компилиране
    def compile(s,text):
        old=(getattr(s,'text',''),getattr(s,'pos',0))            # вложено: тялото на m: макрос
        s.text=text; s.pos=0
        while True:
            t=s.nexttok()
            if t is None: break
            if t=='\\': s.parse('\n'); continue
            if t=='(': s.comment(); continue
            s.token(t)
        s.text,s.pos=old
    def comment(s):
        """( ... ) : вложени, на няколко реда, с \\ вътре; думите на ниво 1 са за func:"""
        lvl=1; s.rem=[]
        while lvl:
            t=s.nexttok()
            if t is None: raise Exception('незатворена (')
            if t=='(': lvl+=1
            elif t==')': lvl-=1
            elif t=='\\': s.parse('\n')
            elif lvl==1: s.rem.append(t)
    def func(s):
        """( p1 .. | l1 .. -- ) func: ИМЕ ... return : рамка (PAR, имената са LQ1 + 8k (от 0)"""
        name=s.nexttok(); s.define(name,s.here); s.last=s.here; s.mode=':'
        r=s.rem[:s.rem.index('--')] if '--' in s.rem else s.rem
        p=r.index('|') if '|' in r else len(r); n=[x for x in r if x!='|']
        if len(n)>16: raise Exception('повече от 16 имена: '+name)
        s.saved=dict(s.words)
        for i,x in enumerate(n): s.words[x]=s.xt('LQ1')+8*i
        if n: s.call('(PAR'); s.m[s.here]=-2*p&255; s.m[s.here+1]=-2*len(n)&255; s.here+=2
    def textmacro(s,t):
        """M: ИМЕ текст ;   M?: | ИМЕ текст |  (разделителят е избран)  ->  [(MAC][брой][текст]
        ИМЕ` се разгръща и при кроскомпилиране; без ` (:IF ...) остава само дума в образа"""
        ch=s.nexttok()[0] if t=='M?:' else ';'
        name=s.nexttok(); name+='`' if t=='m:' else ''
        body=s.parse(ch); b=body.encode('cp1251')
        if len(b)>250: raise Exception('дълъг макрос: '+name)
        if name.endswith('`'): s.macros[name]=body
        if '(MAC' in s.words:
            s.define(name,s.here); s.call('(MAC')
            s.m[s.here]=len(b); s.m[s.here+1:s.here+1+len(b)]=b; s.here+=1+len(b); s.here+=s.here&1
    def nexttok(s):
        m=re.compile(r'\S+').search(s.text,s.pos)
        if not m: return None
        s.pos=m.end(); return m.group()
    def parse(s,ch):
        """като PARSE в c4f: суровият текст след единия интервал до знака ch"""
        a=s.pos+1; e=s.text.find(ch,a); e=len(s.text) if e<0 else e
        s.pos=e+1; return s.text[a:e]
    MAKERS={'CONST':((),'(@;'),'VALUE':(('(V!;',),'(@;'),'QUAN':(('(V3','(V!;'),'(@;'),
            'POINT':(('(.!;',),'(JUMP'),'VECTOR':(('(V!;',),'(#')}
    MARKS={'IF':'(IF','IF?':'(IF?','OF':'(OF','-IF':'(-IF','AHEAD':'(JUMP','CALL':None}      # код + клетка за THEN
    def token(s,t):
        T=t.upper() if t.upper() in s.words or s.mode else t
        if s.mode is None and t in ('m:','M:','M?:'): s.textmacro(t); return
        if s.mode is None and t=='func:': s.func(); return
        if s.mode and t=='return' and s.saved: s.call('(X'); s.words=s.saved; s.saved=None; s.mode=None; return
        if s.mode and t+'`' in s.macros: s.compile(s.macros[t+'`']); return
        if t==':':
            name=s.nexttok()
            s.define(name,s.here); s.last=s.here; s.mode=':'; return
        if s.mode is None:
            v=s.num(t)
            if v is not None: s.stack.append(v); return
            if t=='VARIABLE': s.define(s.nexttok(),s.here); s.call('(V1'); s.comma(0); return
            if t=='CREATE': s.define(s.nexttok(),s.here); s.call('(V1'); return
            if t in s.MAKERS:                                    # [методи][име:][код][стойност]; TO = xt-2, AT = xt-4
                pre,code=s.MAKERS[t]
                for p in pre: s.call(p)
                n=s.nexttok(); s.define(n,s.here); s.call(code); s.values[n]=s.here; s.comma(s.stack.pop())
                if t=='VECTOR': s.call('EXEC'); s.call('(X')     # (JUMP не стига: xt може да е примитив (нечетен)
                return
            if t=="'": s.stack.append(s.xt(s.nexttok())); return
            if t=='TO': s.w(s.values[s.nexttok()],s.stack.pop()); return
            if t==',': s.comma(s.stack.pop()); return
            if t=='C,': s.m[s.here]=s.stack.pop()&255; s.here+=1; return
            if t=='>,': s.mode=':'; return
            raise Exception('извън дума: %s'%t)
        if t==';': s.call('(X'); s.mode=None; return
        if t==',<': s.mode=None; return
        v=s.num(t)
        if v is not None: s.call('(#'); s.comma(v); return
        if t=="[']": s.call('(#'); s.comma(s.xt(s.nexttok())); return
        if t=='TO': s.comma(s.xt(s.nexttok())-2); return
        if t=='AT': s.comma(s.xt(s.nexttok())-4); return
        if t=='."':
            b=s.parse('"').encode('cp1251'); s.call('(."'); s.m[s.here]=len(b); s.m[s.here+1:s.here+1+len(b)]=b
            s.here+=1+len(b); s.here+=s.here&1; return
        if t in s.MARKS:
            if s.MARKS[t]: s.call(s.MARKS[t])
            s.ctl.append(s.here); s.comma(0); return
        if t=='CASE': s.ctl.append(None); return
        if t==';CASE':
            while True:
                a=s.ctl.pop()
                if a is None: return
                s.w(a,s.here)
        if t in('ELSE',';OF'): s.call('(JUMP'); a=s.ctl.pop(); s.ctl.append(s.here); s.comma(0); s.w(a,s.here); return
        if t=='THEN': s.w(s.ctl.pop(),s.here); return
        if t=='BEGIN': s.ctl.append(s.here); return
        if t=='UNTIL': s.call('(IF'); s.comma(s.ctl.pop()); return
        if t=='AGAIN': s.call('(JUMP'); s.comma(s.ctl.pop()); return
        if t=='WHILE': s.call('(IF'); s.ctl.insert(len(s.ctl)-1,s.here); s.comma(0); return
        if t=='REPEAT': s.call('(JUMP'); s.comma(s.ctl.pop()); s.w(s.ctl.pop(),s.here); return
        if t=='FOR': s.call('(FOR'); s.ctl.append(s.here); s.comma(0); s.ctl.append(s.here); return
        if t=='NEXT': b=s.ctl.pop(); s.w(s.ctl.pop(),s.here); s.call('(NEXT'); s.comma(b); return
        if t=='EXIT': s.call('(X'); return
        if t=='RECURSE': s.comma(s.last); return
        s.call(t)
    def image(s,cold):
        """паметта за 6502: VM-ът, образът (forth..here) и речникът (t..VT0)"""
        if s.ctl or s.stack or s.mode: raise Exception('недовършено: ctl=%s стек=%s режим=%s'%(s.ctl,s.stack,s.mode))
        s.w(s.sym['quitv'],s.xt(cold))
        for n,v in (('H',s.here),('T',s.t)):
            if n in s.values: s.w(s.values[n],v)
        return s.m
def build(*texts,cold='COLD'):
    x=XC()
    for t in texts: x.compile(t)
    x.mem=x.image(cold); return x
