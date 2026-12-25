# -*- coding: cp1251 -*-
# run65.py - c4f65 на emu6502 (fast6502 + BIOS на host.py: EMIT KEY INCLUDE BACCEPT)
#   py run65.py "2 3 + ."             -> изхода;   файлове за INCLUDE: run(text, files={'ИМЕ': текст})
#   py run65.py -i C4F65.IMG "2 3 + ."            ядрото е от файл, записан с TSAVE (без asm6502.py и xc65.py)
#   py run65.py "INCLUDE EGGA.F\nTSAVE C4F65.IMG"  записва ядрото; INCLUDE чете *.f от тази папка
#   файловете с блокове (*.BLK, *.SCR) се четат от тази папка двоично; променените се записват пак в нея (виж block.f)
#   EMU6502 = папката nvm65 на emu6502, EMU6502LIB = библиотеката
import os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
sys.path.insert(0,os.environ.get('EMU6502') or os.path.join(HERE,'..','..','emu6502','nvm65'))
import fast6502, host
KERNEL=os.path.join(HERE,'k65.f')
_X=None
def kernel():
    global _X
    if _X is None:
        import xc65
        _X=xc65.build(open(KERNEL,encoding='cp1251').read())
    return _X
class Image:
    """ядро от файл на TSAVE: части [адрес:2][дължина:2][данни]; тръгва от адреса на първата"""
    def __init__(s,b):
        s.mem=bytearray(65536); s.parts=[]; i=0
        while i<len(b):
            a,n=b[i]|b[i+1]<<8,b[i+2]|b[i+3]<<8; i+=4
            if n==0 or i+n>len(b) or a+n>0xF000: raise Exception('повреден образ')
            s.mem[a:a+n]=b[i:i+n]; s.parts.append((a,n)); i+=n
        s.start=s.parts[0][0]
def use(x):
    """следващите run() вървят върху x (Image или xc65.X); None = пак от k65.f"""
    global _X
    _X=x
def run(text,files=None,maxsteps=2_000_000_000):
    x=kernel(); h=None
    cpu=fast6502.FCPU(bios=lambda a,ay: h.bios(a,ay))
    cpu.m[:]=bytes(x.mem)
    h=host.Host(cpu.m,text,files or {})
    cpu.pc=x.start if isinstance(x,Image) else x.sym['cold']; cpu.run(maxsteps)
    if cpu.err is not None and not isinstance(cpu.err,host.Done): raise cpu.err
    cpu.text=h.out.decode('cp1251','replace'); cpu.files={n:bytes(b) for n,b in h.wfiles.items()}; return cpu
if __name__=='__main__':
    a=sys.argv[1:]
    if a[:1]==['-i']: use(Image(open(a[1],'rb').read())); a=a[2:]
    src={f.upper():open(os.path.join(HERE,f),encoding='latin1').read() for f in os.listdir(HERE) if f.lower().endswith('.f')}
    BLK=('.BLK','.SCR')
    src.update({f.upper():open(os.path.join(HERE,f),'rb').read() for f in os.listdir(HERE) if f.upper().endswith(BLK)})
    c=run(' '.join(a).replace('\\n','\n')+'\n',src)
    print(c.text); print('тактове:',c.cycles)
    for n,b in c.files.items():
        n=os.path.basename(n.replace('\\','/'))
        e=os.path.splitext(n)[1].upper()
        if e not in BLK+('.IMG',): print('не е записан (само *.IMG, *.BLK, *.SCR):',n); continue
        open(os.path.join(HERE,n) if e in BLK else n,'wb').write(b); print('записан %s: %d байта'%(n,len(b)))
