# -*- coding: cp1251 -*-
# NVMZ86: Z86.asm (nasm) + образ от g16c.py, пуснати в Unicorn (8086, 16 бита)
#   брои инструкциите и приблизителните тактове на 8086 (по таблиците на Intel, без опашката за извличане)
import os, sys, subprocess
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from unicorn import Uc, UC_ARCH_X86, UC_MODE_16, UC_HOOK_BLOCK, UC_HOOK_INSN
from unicorn.x86_const import *
from capstone import Cs, CS_ARCH_X86, CS_MODE_16
from g16c import build
class Halt(Exception): pass
def assemble(name):
    src=os.path.join(HERE,name+'.asm'); out=os.path.join(HERE,name+'.com')
    import shutil
    if not os.path.exists(out) or (os.path.getmtime(out)<os.path.getmtime(src) and shutil.which('nasm')):
        subprocess.run(['nasm','-f','bin','-o',out,src],check=True)   # без nasm се ползва готовият .com
    vm=open(out,'rb').read()
    va=0x102 if vm[0]==0xEB else 0x103
    if va&1: va+=1
    w=lambda a: vm[a-0x100]|vm[a-0x100+1]<<8
    return vm,[w(va+2*i) for i in range(5)]      # EMIT . HALT forth entry
VMS={'z':assemble('Z86'),'l':assemble('Z86L'),'l2':assemble('Z86L2'),'p':assemble('Z86P'),'pa':assemble('Z86PA')}
def compile86(*texts,**kw):
    z=kw.pop('z',None)
    if z in ('p','pa'):                 # NVMZ+P / NVMZ+PA (p16c.py)
        import p16c; vm,(e,d,h,f,en)=VMS[z]
        c=p16c.build(*texts,var=z,fv=kw.get('fv',5),org=f,nat={'EMIT':e,'.':d,'HALT':h}); c.vm=z; return c
    z='l2' if z=='r' else z if z in ('l','l2') else 'z'   # r: на 8086 R стекът и без това е вграден
    vm,(e,d,h,f,en)=VMS[z]
    return build(*texts,org=f,nat={'EMIT':e,'.':d,'HALT':h},z=z if z!='z' else True)
# ---- тактове на 8086 по инструкция
CS=Cs(CS_ARCH_X86,CS_MODE_16)
def ea(op):
    s=op.replace(' ','')
    if '[bp]' in s or 'bp+' in s or '+bx]' in s or 'bx+' in s: return 9
    if s.startswith('['): return 5 if s in ('[bx]','[si]','[di]') else 6
    return 9
def cost(ins):
    m=ins.mnemonic; o=ins.op_str; mem='[' in o
    a=o.split(',')
    if m=='lodsw': return 12
    if m in ('jz','je','jnz','jne','jns','js','jge','jl','jb','jae','jc','jnc','jbe','ja','jle','jg','loop','jcxz'): return None   # loop 17/5, jcxz 18/6: приблизително като jcc
    if m=='lodsb': return 12
    if m in ('stosb','stosw'): return 11
    if m=='cmpsb': return 22
    if m=='cld': return 2
    if m=='lea': return 2+ea(o)            # 16 при преход, 4 иначе
    if m=='jmp': return 18+ea(o) if mem else (11 if o in ('dx','bx','ax') else 15)
    if m=='test': return 4
    if m=='mov':
        if not mem: return 4 if a[1].strip().startswith('0x') or a[1].strip().isdigit() else 2
        return (9 if '[' in a[0] else 8)+ea(a[0] if '[' in a[0] else a[1]) if not ('word' in a[0] and '0x' in a[1]) else 10+ea(a[0])
    if m in ('shl','shr','sar','rcr','rcl','ror','rol'):
        if len(a)>1 and a[1].strip()=='1': return 2
        return 8+4*(4 if 'ax' in a[0] else 3)       # с CL: CL = 4 (полето) или 3 (командата)
    if m in ('and','or','xor','add','sub','adc','sbb','cmp'):
        if mem: return 17+ea(a[0])
        return 4 if (a[1].strip().startswith('0x') or a[1].strip().isdigit()) else 3
    if m in ('not','neg'): return 3
    if m=='push': return 16+ea(o) if mem else 11
    if m=='pop': return 17+ea(o) if mem else 8
    if m in ('inc','dec'): return 15+ea(o) if mem else 3
    if m=='xchg': return 17+ea(o) if mem else 4
    if m=='out': return 14
    raise Exception('няма такт за: %s %s'%(m,o))
def run(c,word,maxinsn=600_000_000):
    mu=Uc(UC_ARCH_X86,UC_MODE_16); mu.mem_map(0,0x10000)
    from g16c import ZL, ZL2
    VM,(_,_,_,_,ENTRY)=VMS[getattr(c,'vm',None) or ('l2' if isinstance(c,ZL2) else 'l' if isinstance(c,ZL) else 'z')]
    mu.mem_write(0,bytes(c.m)); mu.mem_write(0x100,VM)
    e=c.words[word.upper()]; mu.mem_write(ENTRY,bytes([e&255,e>>8]))
    for r in (UC_X86_REG_CS,UC_X86_REG_DS,UC_X86_REG_ES,UC_X86_REG_SS): mu.reg_write(r,0)
    mu.reg_write(UC_X86_REG_SP,0); mu.reg_write(UC_X86_REG_DI,0)
    out=[]; st={'halt':False}
    def hout(uc,port,size,value,ud):
        if port==0xE0: out.append(chr(value&255))
        elif port==0xE2: out.append('%d '%(value-65536 if value>=32768 else value))
        elif port==0xE4: st['halt']=True; uc.emu_stop()
    mu.hook_add(UC_HOOK_INSN,hout,None,1,0,UC_X86_INS_OUT)
    blocks={}; cnt={}
    def binfo(addr,size):
        code=bytes(mu.mem_read(addr,size)); ins=list(CS.disasm(code,addr))
        base=sum(cost(i) or 0 for i in ins); last=ins[-1]
        jcc=cost(last) is None
        return (base,len(ins),jcc,last.address+last.size)
    prev=[None]
    def hb(uc,addr,size,ud):
        k=(addr,size); cnt[k]=cnt.get(k,0)+1
        p=prev[0]
        if p is not None and p[2]: taken[0]+=1 if addr!=p[3] else 0; ntaken[0]+=0 if addr!=p[3] else 1
        b=blocks.get(k)
        if b is None: b=blocks[k]=binfo(addr,size)
        prev[0]=b
    taken=[0]; ntaken=[0]
    mu.hook_add(UC_HOOK_BLOCK,hb)
    mu.emu_start(0x100,0x10000,count=maxinsn)
    if not st['halt']: raise Exception('спря без HALT')
    class R: pass
    r=R(); r.text=''.join(out)
    r.steps=sum(blocks[k][1]*n for k,n in cnt.items())
    r.cycles=sum(blocks[k][0]*n for k,n in cnt.items())+16*taken[0]+4*ntaken[0]
    sp=mu.reg_read(UC_X86_REG_SP); d=((0x10000-sp)&0xFFFF)//2
    m=mu.mem_read(0,0x10000); r.m=m
    r.ds=[m[(sp+2*i)&0xFFFF]|m[(sp+2*i+1)&0xFFFF]<<8 for i in range(d)][::-1]
    return r
