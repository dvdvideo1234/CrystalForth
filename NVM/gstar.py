# -*- coding: cp1251 -*-
# Г* - машина с 16 еднонибълни команди (наследник на NVM65): еталонен емулатор
#
# Клетка 16 бита. Четна клетка = CALL на адреса. Нечетна клетка = 4 нибъла: слот 3 се изпълнява пръв ... слот 0;
# бит 0 е белегът на нибълната клетка, затова в слот 0 може само четна команда.
# Командите 0, 4, 8 и 12 ползват остатъка от клетката (слотовете под тях) като поле и я завършват.
#
#  0 (>    скок с отместване = полето (байтове, спрямо следващата клетка); поле 0 = край на клетката
#  1 +2/   ( a b -- a+b (a+b)>>1 ), преносът е в бит 15 на половината
#  2 DROP  3 NAND  5 XOR  6 DUP  7 R>  10 >R
#  4 (?    снема върха; преход при 0
#  8 (?-   1- на върха на данните, без да го снема; преход при >= 0 (поле 0 = просто 1-)
#  9 !R+   записва клетка на адреса от върха на R; R += 2
# 11 @R+   чете клетка от адреса от върха на R; R += 2
# 12 (X    поле 0: изход; иначе кратък литерал: f>0 -> f-1, f<0 -> f
# 13 XR    размяна на върха на данните с върха на R
# 14 XA    размяна на върха на R с регистъра A
# 15 C@R+  чете байт от адреса от върха на R; R += 1
#
# Тактове (модел „просто“): 1 на извлечена клетка + 1 на изпълнен нибъл + 1 на достъп до паметта.
M16=0xFFFF
NAMES=['(>','+2/','DROP','NAND','(?','XOR','DUP','R>','(?-','!R+','>R','@R+','(X','XR','XA','C@R+']
def sx(v,b): return v-(1<<b) if v&(1<<(b-1)) else v
class Halt(Exception): pass
class GStar:
    def __init__(s,mem=None,natives=None,onenib=False,shortlit=False):
        s.onenib=onenib; s.shortlit=shortlit; s.m=mem if mem is not None else bytearray(65536); s.ds=[]; s.rs=[]; s.A=0; s.pc=0
        s.natives=natives or {}; s.cycles=0; s.cells=0; s.nibs=0; s.mems=0; s.steps=0; s.out=[]
    def rb(s,a): s.mems+=1; return s.m[a&M16]
    def rw(s,a): s.mems+=1; return s.m[a&M16]|s.m[(a+1)&M16]<<8
    def ww(s,a,v): s.mems+=1; s.m[a&M16]=v&255; s.m[(a+1)&M16]=(v>>8)&255
    def branch(s,k,cl):
        if k: s.pc=(s.pc+sx(cl&((1<<(4*k))-1),4*k))&M16
    def step(s):
        if s.pc==0xFFFE: raise Halt()
        s.steps+=1; s.cells+=1
        c=s.m[s.pc]|s.m[(s.pc+1)&M16]<<8; s.pc=(s.pc+2)&M16
        if not c&1:
            if c in s.natives: s.natives[c](s); return
            s.rs.append(s.pc); s.pc=c; return
        cl=c-1; d=s.ds; r=s.rs
        for k in (3,2,1,0):
            op=(cl>>(4*k))&15; s.nibs+=1
            if op==0: s.branch(k,cl); return
            elif op==1: t=d.pop(); sm=t+d[-1]; d[-1]=sm&M16; d.append(sm>>1)
            elif op==2: d.pop()
            elif op==3: t=d.pop(); d[-1]=~(d[-1]&t)&M16
            elif op==4:
                if d.pop()==0: s.branch(k,cl)
                return
            elif op==5: t=d.pop(); d[-1]^=t
            elif op==6: d.append(d[-1] if d else 0)   # на празен стек: каквото има под него
            elif op==7: d.append(r.pop())
            elif op==8:
                d[-1]=(d[-1]-1)&M16
                if d[-1]<0x8000: s.branch(k,cl)
                return
            elif op==9: s.ww(r[-1],d.pop()); r[-1]=(r[-1]+2)&M16
            elif op==10: r.append(d.pop())
            elif op==11: d.append(s.rw(r[-1])); r[-1]=(r[-1]+2)&M16
            elif op==12:
                if s.onenib and not s.shortlit: s.pc=r.pop(); return       # NVMZ: (X е само изход
                f=sx((cl&((1<<(4*k))-1))>>1,4*k-1) if k else 0
                if f==0: s.pc=r.pop(); return
                if s.shortlit==2: f=sx(((cl&0xFFF)>>1)^0x400,11)+1  # бит 10 обърнат, +1: -1022..1024
                elif s.onenib: f=f+1 if f>0 else f+2               # NVMZ+L: -1022..1024
                else: f=f-1 if f>0 else f
                d.append(f&M16); return
            elif op==13: t=d.pop(); d.append(r[-1]); r[-1]=t
            elif op==14: r[-1],s.A=s.A,r[-1]
            elif op==15: d.append(s.rb(r[-1])); r[-1]=(r[-1]+1)&M16
            if s.onenib: return                     # NVMZ: само най-старшият нибъл
    def run(s,pc,maxsteps=100_000_000):
        s.pc=pc; s.rs.append(0xFFFE)            # връщане на $FFFE = край
        try:
            while s.steps<maxsteps: s.step()
            raise Exception('твърде много стъпки')
        except Halt: pass
        s.cycles=s.cells+s.nibs+s.mems
        return s
