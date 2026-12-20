# -*- coding: cp1251 -*-
r"""bench_c4f.py - петте теста (Sieve, fib, bubble, Queens, Hanoi) на c4f и на NVMZ86 с една и съща
   таблица за тактовете на 8086 (capstone + цена на инструкция, jcc 16/4, EA по таблицата на Intel).

   py bench_c4f.py          -> c4f: CFTH03.COM + INCLUDE MACRO2.CF, после c4fbench.f, мерено в dosrun (Unicorn)
   py bench_c4f.py nvmz     -> NVMZ86 (z), NVMZ86+L2 (l2), NVMZ86+P (p) и NVMZ86+PA (pa) със същата таблица (през run86.py)

   Папката на c4f: променливата C4F (по подразбиране ..\c4f); образът: C4FCOM (по подразбиране C4F\CF\CFTH03.COM).
   Нужни са unicorn и capstone (pip install unicorn capstone).
"""
import sys, os
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from unicorn import UC_HOOK_BLOCK
from capstone import Cs, CS_ARCH_X86, CS_MODE_16
CS=Cs(CS_ARCH_X86,CS_MODE_16)
def ea(o):
    s=o.replace(' ','')
    i=s.find('['); s=s[i:s.find(']')+1]
    regs=[r for r in ('bx','bp','si','di') if r in s]; disp=any(ch.isdigit() for ch in s.replace('bx','').replace('bp','').replace('si','').replace('di',''))
    if not regs: return 6
    if len(regs)==1: return 9 if (disp or regs==['bp']) else 5
    return 11 if disp else (7 if set(regs) in ({'bp','di'},{'bx','si'}) else 8)
UNK={}
def cost(ins):
    m=ins.mnemonic; o=ins.op_str; mem='[' in o; a=[x.strip() for x in o.split(',')]
    imm=len(a)>1 and (a[1].startswith('0x') or a[1].lstrip('-').isdigit())
    seg=any(x in ('cs','ds','es','ss') for x in a)
    if m.startswith('rep'): return None
    if m in ('lodsb','lodsw'): return 12
    if m in ('stosb','stosw'): return 11
    if m in ('movsb','movsw'): return 18
    if m in ('scasb','scasw'): return 15
    if m in ('cmpsb','cmpsw'): return 22
    if m in ('jo','jno','jb','jae','je','jne','jbe','ja','js','jns','jp','jnp','jl','jge','jle','jg','jz','jnz','jc','jnc'): return 'jcc'
    if m=='jcxz': return 'jcxz'
    if m=='loop': return 'loop'
    if m=='jmp':
        if mem: return 18+ea(o)
        if o.startswith('0x') or o.lstrip('-').isdigit(): return 15
        return 11
    if m=='call':
        if mem: return 21+ea(o)
        if o.startswith('0x'): return 19
        return 16
    if m=='ret': return 20 if o else 16
    if m=='retf': return 25 if o else 26
    if m=='iret': return 24
    if m=='int': return 51
    if m=='mov':
        if seg: return (9+ea(o)) if mem else 2
        if not mem: return 4 if imm else 2
        if '[' in a[0]: return (10 if imm else 9)+ea(o)
        return 8+ea(o)
    if m=='lea': return 2+ea(o)
    if m in ('les','lds'): return 16+ea(o)
    if m in ('xchg',): return 17+ea(o) if mem else (3 if 'ax' in a else 4)
    if m=='push': return 16+ea(o) if mem else (10 if seg else 11)
    if m=='pop': return 17+ea(o) if mem else 8
    if m in ('pushf',): return 10
    if m in ('popf',): return 8
    if m in ('add','sub','and','or','xor','cmp','adc','sbb','test'):
        if not mem: return 4 if imm else 3
        if '[' in a[0]: return ((17 if m not in ('cmp','test') else 10) if imm else (16 if m not in ('cmp','test') else 9))+ea(o)
        return 9+ea(o)
    if m in ('inc','dec'): return 15+ea(o) if mem else (2 if len(a[0])==2 and a[0][1] in 'xpi' else 3)
    if m in ('neg','not'): return 16+ea(o) if mem else 3
    if m in ('shl','shr','sar','sal','rol','ror','rcl','rcr'):
        if len(a)>1 and a[1]=='cl': return (20+ea(o) if mem else 8)+4*4
        return 15+ea(o) if mem else 2
    if m in ('cbw',): return 2
    if m in ('cwd',): return 5
    if m in ('clc','stc','cmc','cld','std','cli','sti'): return 2
    if m in ('lahf','sahf'): return 4
    if m=='nop': return 3
    if m=='xlatb': return 11
    if m=='mul': return 124+(ea(o) if mem else 0)
    if m=='imul': return 134+(ea(o) if mem else 0)
    if m=='div': return 150+(ea(o) if mem else 0)
    if m=='idiv': return 171+(ea(o) if mem else 0)
    if m in ('in','out'): return 10
    if m=='hlt': return 2
    UNK[m]=UNK.get(m,0)+1; return 10

class Rec(list):
    """клавишите; при всяко изваждане на Enter се записват броячите"""
    def __init__(s,items,cb): super().__init__(items); s.cb=cb
    def pop(s,*a):
        v=super().pop(*a); s.cb(v); return v

def run_c4f(lines, com, cwd):
    import dosrun
    d=dosrun.DOS(com,'',cwd,maxins=4_000_000_000)
    st={'ins':0,'cyc':0}; blocks={}; prev=[None]
    def hb(mu,addr,size,ud):
        b=blocks.get(addr)
        if b is None or b[3]!=size:
            ins=list(CS.disasm(bytes(mu.mem_read(addr,size)),addr)); base=0
            for i in ins:
                c=cost(i)
                if isinstance(c,int): base+=c
                elif c is None: base+=9                  # rep: само началото
            last=cost(ins[-1]) if ins else 0
            b=blocks[addr]=(base,len(ins),last if isinstance(last,str) else None,size,
                            ins[-1].address+ins[-1].size if ins else addr)
        p=prev[0]
        if p is not None and p[2]:
            st['cyc']+={'jcc':(16,4),'jcxz':(18,6),'loop':(17,5)}[p[2]][0 if addr!=p[4] else 1]
        st['ins']+=b[1]; st['cyc']+=b[0]; prev[0]=b
    d.mu.hook_add(UC_HOOK_BLOCK,hb)
    marks=[]
    d.keys=Rec(list(''.join(l+'\r' for l in lines)),lambda ch: ch=='\r' and marks.append((st['ins'],st['cyc'])))
    out=d.run()
    marks.append((st['ins'],st['cyc']))
    return out,marks

TESTS=['BQ','BSIEVE','BFIB','BBUB','BH']   # Queens пръв: Sieve и bubble оставят данни в $3000...
EXP={'BQ':92,'BSIEVE':1899,'BFIB':6765,'BBUB':201,'BH':16383}

def c4f():
    cwd=os.environ.get('C4F',os.path.join(HERE,'..','c4f'))
    com=os.environ.get('C4FCOM',os.path.join(cwd,'CF','CFTH03.COM'))
    defs=open(os.path.join(HERE,'c4fbench.f'),encoding='cp1251').read().splitlines()
    pre=['INCLUDE MACRO2.CF',': NOP ;']+defs
    seq=['NOP']
    for t in TESTS: seq+=[t,'NOP']
    lines=pre[:]
    for w in seq: lines+=[w,'$5FF0 @ .']
    out,m=run_c4f(lines,com,cwd)
    vals=[int(x.split('.')[-1].split()[0]) for x in out.replace('\r','').split('\n') if x.startswith('>> $5FF0 @ .')]
    k=len(pre); cost_={}
    for i,w in enumerate(seq):
        j=k+2*i; cost_.setdefault(w,[]).append((m[j+1][0]-m[j][0],m[j+1][1]-m[j][1]))
    ni=min(x[0] for x in cost_['NOP']); nc=min(x[1] for x in cost_['NOP'])
    print('празен ред (NOP): %d инструкции, %d такта' % (ni,nc))
    for i,t in enumerate(TESTS):
        v=vals[2*i+1] if 2*i+1<len(vals) else None
        ins,cyc=cost_[t][0]
        print('%-7s %s %6s  инструкции %11d  тактове на 8086 (прибл.) %12d' %
              (t,'OK ' if v==EXP[t] else 'ГРЕШКА',v,ins-ni,cyc-nc))

def nvmz():
    import run86, g16c
    run86.cost=lambda i: (lambda c: None if c=='jcc' else c)(cost(i))
    k=open(os.path.join(HERE,'kernelz.f'),encoding='cp1251').read()
    b=open(os.path.join(HERE,'bench16.f'),encoding='cp1251').read()
    import p16c
    R=lambda f: open(os.path.join(HERE,f),encoding='cp1251').read()
    for mode in (True,'l2','p','pa'):
        for t in TESTS:
            if mode in ('p','pa'): c=run86.compile86(R({'p':'kernelp.f','pa':'kernelpa.f'}[mode]),b,z=mode)
            else: c=run86.compile86(k,b,z=mode)
            r=run86.run(c,t)
            print('%-3s %-7s инструкции %11d  тактове на 8086 (прибл.) %12d' % ('z' if mode is True else mode,t,r.steps,r.cycles))

if __name__=='__main__':
    nvmz() if 'nvmz' in sys.argv else c4f()
