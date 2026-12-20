# -*- coding: cp1251 -*-
# run65.py - c4f65 на emu6502 (fast6502 + BIOS на host.py: EMIT KEY INCLUDE BACCEPT)
#   py run65.py "2 3 + ."             -> изхода;   файлове за INCLUDE: run(text, files={'ИМЕ': текст})
#   EMU6502 = папката nvm65 на emu6502, EMU6502LIB = библиотеката
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
sys.path.insert(0,os.environ.get('EMU6502') or os.path.join(HERE,'..','..','emu6502','nvm65'))
import fast6502, host, xc65
KERNEL=os.path.join(HERE,'k65.f')
_X=None
def kernel():
    global _X
    if _X is None: _X=xc65.build(open(KERNEL,encoding='cp1251').read())
    return _X
def run(text,files=None,maxsteps=2_000_000_000):
    x=kernel(); h=None
    cpu=fast6502.FCPU(bios=lambda a,ay: h.bios(a,ay))
    cpu.m[:]=bytes(x.mem)
    h=host.Host(cpu.m,text,files or {})
    cpu.pc=x.sym['cold']; cpu.run(maxsteps)
    if cpu.err is not None and not isinstance(cpu.err,host.Done): raise cpu.err
    cpu.text=h.out.decode('cp1251','replace'); return cpu
if __name__=='__main__':
    c=run(' '.join(sys.argv[1:]).replace('\\n','\n')+'\n')
    print(c.text); print('тактове:',c.cycles)
