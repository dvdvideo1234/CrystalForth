# -*- coding: cp1251 -*-
# Г* на 6502: G16.src + образ от g16c.py, пуснати на emu6502 (fast6502 + споделената библиотека)
#   EMU6502 = папката nvm65 на emu6502 (fast6502.py), EMU6502LIB = библиотеката
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
sys.path.insert(0,os.environ.get('EMU6502') or os.path.join(HERE,'..','..','emu6502','nvm65'))
import asm6502, fast6502
from g16c import build
class Halt(Exception): pass
def load(name):
    o,v,s=asm6502.assemble(open(os.path.join(HERE,name),encoding='cp1251').read()); return o,v,s
VMS={'g':load('G16.src'),'z':load('Z16.src'),'l':load('Z16L.src'),'l2':load('Z16L2.src'),'r':load('Z16R.src'),'p':load('Z16P.src'),'pa':load('Z16PA.src')}
ORG,VM,SYM=VMS['g']
def compile16(*texts,**kw):
    z=kw.get('z')
    if z in ('p','pa'):                # NVMZ+P / NVMZ+PA: 32 команди (p16c.py)
        import p16c; o,v,s=VMS[z]
        c=p16c.build(*texts,var=z,fv=kw.get('fv',5),org=s['forth'],nat={'EMIT':s['emit_w'],'.':s['dot_w'],'HALT':s['halt_w']}); c.vm=z; return c
    o,v,s=VMS[z if z in ('l','l2','r') else 'z' if z else 'g']
    if z=='r': kw['z']='l2'          # образът е като при L2
    c=build(*texts,org=s['forth'],nat={'EMIT':s['emit_w'],'.':s['dot_w'],'HALT':s['halt_w']},**kw)
    c.vm=z if z in ('l','l2','r') else 'z' if z else 'g'; return c
def run(c,word,cmos=True):
    out=[]
    def bios(adr,ay):
        if adr==0xF000: out.append(chr(ay&255)); return ay
        if adr==0xF010: out.append('%d '%(ay-65536 if ay>=32768 else ay)); return ay
        if adr==0xF01E: raise Halt()
        raise Exception('BIOS $%04X'%adr)
    cpu=fast6502.FCPU(bios=bios,cmos=cmos)
    from g16c import Z, ZL, ZL2
    ORG,VM,SYM=VMS[getattr(c,'vm',None) or ('l2' if isinstance(c,ZL2) else 'l' if isinstance(c,ZL) else 'z' if isinstance(c,Z) else 'g')]
    cpu.m[ORG:ORG+len(VM)]=VM
    img=c.m[SYM['forth']:c.here]; cpu.m[SYM['forth']:SYM['forth']+len(img)]=bytes(img)
    for a in range(0x6000,0x6100): cpu.m[a]=c.m[a]
    e=c.words[word.upper()]; cpu.m[SYM['entry']]=e&255; cpu.m[SYM['entry']+1]=e>>8
    cpu.pc=SYM['init']; cpu.run()
    if not isinstance(cpu.err,Halt): raise Exception('спря без HALT: %r, pc=$%04X'%(cpu.err,cpu.pc))
    d=(0xFD-cpu.reg('S'))//2                  # при HALT празният стек дава S=$FD (адресът от JSR $F01E)
    cpu.ds=[cpu.m[0x100+cpu.reg('S')+3+2*i]|cpu.m[0x100+cpu.reg('S')+4+2*i]<<8 for i in range(d)][::-1]
    cpu.text=''.join(out); return cpu
