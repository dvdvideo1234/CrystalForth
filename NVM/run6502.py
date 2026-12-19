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
VMS={'g':load('G16.src'),'z':load('Z16.src')}
ORG,VM,SYM=VMS['g']
def compile16(*texts,**kw):
    o,v,s=VMS['z' if kw.get('z') else 'g']
    return build(*texts,org=s['forth'],nat={'EMIT':s['emit_w'],'.':s['dot_w'],'HALT':s['halt_w']},**kw)
def run(c,word,cmos=True):
    out=[]
    def bios(adr,ay):
        if adr==0xF000: out.append(chr(ay&255)); return ay
        if adr==0xF010: out.append('%d '%(ay-65536 if ay>=32768 else ay)); return ay
        if adr==0xF01E: raise Halt()
        raise Exception('BIOS $%04X'%adr)
    cpu=fast6502.FCPU(bios=bios,cmos=cmos)
    from g16c import Z
    ORG,VM,SYM=VMS['z' if isinstance(c,Z) else 'g']
    cpu.m[ORG:ORG+len(VM)]=VM
    img=c.m[SYM['forth']:c.here]; cpu.m[SYM['forth']:SYM['forth']+len(img)]=bytes(img)
    for a in range(0x6000,0x6100): cpu.m[a]=c.m[a]
    e=c.words[word.upper()]; cpu.m[SYM['entry']]=e&255; cpu.m[SYM['entry']+1]=e>>8
    cpu.pc=SYM['init']; cpu.run()
    if not isinstance(cpu.err,Halt): raise Exception('спря без HALT: %r, pc=$%04X'%(cpu.err,cpu.pc))
    d=(0xFD-cpu.reg('S'))//2                  # при HALT празният стек дава S=$FD (адресът от JSR $F01E)
    cpu.ds=[cpu.m[0x100+cpu.reg('S')+3+2*i]|cpu.m[0x100+cpu.reg('S')+4+2*i]<<8 for i in range(d)][::-1]
    cpu.text=''.join(out); return cpu
