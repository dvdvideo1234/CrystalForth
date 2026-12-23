# -*- coding: cp1251 -*-
# NVMZ+P и NVMZ+PA: 32 команди (5-битов код), по 1 на клетка; еталонен емулатор (модел „просто“)
#
# Клетка 16 бита. Четна = CALL. Нечетна: битове 15..11 = командата, 10..1 = полето (10 бита), бит 0 = белег.
# Полеви команди (полето е в байтове спрямо следващата клетка, -1024..1022):
#   0 (>  преход
#   4 (?  снема върха, преход при 0;  8 (?-  1- без снемане, преход при >= 0 (поле 0 = просто 1-)
#  12 (X  поле 0 = изход, иначе кратък литерал p+1 = 2..1024 (p = поле/2); другите - с LIT
#  16 (EXT n  машинно разширение n: 0 +*  1 -/  (P и още: 2 CMOVE  3 S=  4 (FIND); после -2; -1; 0; 1; (константата и изход)
# 0..15 са както в Г*/NVMZ, освен 14: в P е A! (A@ е (EXT 9), в PA е RDROP (A се пипа с A! A@);
#   и 13: в P е (L (локалните на func:), в PA е XR.
# (L поле = режим (2 бита) : номер (8 бита); режим 0 чете клетка номер i от рамката, 1 я записва, 2 дава адреса й,
#   3 = рамката: номер 0 = затваряне и изход, иначе отваряне с n = номер & 15 параметъра и m = номер >> 4 локални.
# Рамките са в отделен стек от 1K ($5800-$5BFF, расте надолу от $5C00): [стар LP][p1..pn][l1..lm], LP сочи p1.
#  P: 17 <  18 0=  19 C!  20 C@  21 @  22 !  23 2DUP  24 OVER  25 SWAP  26 LIT  27 +  28 -  29 1+  30 RDROP  31 AND
# PA: 17 <  18 0=  19 2DUP  20 OVER  21 SWAP  22 LIT  23 +  24 -  25 1+  26 A!  27 A@  28 @A+  29 !A+  30 C@A+  31 C!A+
#
# +* ( n t брой -- n' t' ): брой стъпки „ако n нечетно: t += A; (пренос:t:n) >> 1“; UM* = A! 0 16 +*
# -/ ( n t брой -- частно остатък ): брой стъпки деление с възстановяване на t:n на A; UM/MOD = A! 16 -/ SWAP
# Тактове (модел „просто“): 1 на клетка + 1 на команда (+1 на стъпка на +* -/) + 1 на достъп до паметта.
M16=0xFFFF
BASE=['(>','+2/','DROP','NAND','(?','XOR','DUP','R>','(?-','!R+','>R','@R+','(X','XR','XA','C@R+','(EXT']
NAMES={'p':BASE[:13]+['(L','A!']+BASE[15:]+['<','0=','C!','C@','@','!','2DUP','OVER','SWAP','LIT','+','-','1+','RDROP','AND'],
       'pa':BASE[:14]+['RDROP']+BASE[15:]+['<','0=','2DUP','OVER','SWAP','LIT','+','-','1+','A!','A@','@A+','!A+','C@A+','C!A+']}
EXTS={'p':['+*','-/','CMOVE','S=','(FIND','-2;','-1;','0;','1;','A@','@A+','!A+','C@A+','C!A+',
            '(FRAME','(UNFRAME;']+['L@%d'%i for i in range(8)]+['L!%d'%i for i in range(8)]+['2@','2!'],'pa':['+*','-/','-2;','-1;','0;','1;']}
FIELD={0,4,8,12,16}
def sx(v,b): return v-(1<<b) if v&(1<<(b-1)) else v
class Halt(Exception): pass
class GP:
    def __init__(s,var,mem=None,natives=None):
        s.var=var; s.names=NAMES[var]; s.m=mem if mem is not None else bytearray(65536); s.ds=[]; s.rs=[]; s.A=0; s.pc=0
        s.LP=0x5C00; s.natives=natives or {}; s.cycles=0; s.cells=0; s.nibs=0; s.mems=0; s.steps=0
        FN={'(>':'o_jmp','(?':'o_if','(?-':'o_ifm','(X':'o_x','(EXT':'o_ext','(L':'o_loc'}
        s.tbl=[getattr(s,FN.get(n) or 'w_'+s.ident(n)) for n in s.names]
    @staticmethod
    def ident(n): return ''.join({'+':'plus','-':'minus','/':'div','<':'lt','=':'eq','!':'st','@':'at','(':'','>':'gt','*':'mul'}.get(ch,ch) for ch in n)
    def rb(s,a): s.mems+=1; return s.m[a&M16]
    def wb(s,a,v): s.mems+=1; s.m[a&M16]=v&255
    def rw(s,a): s.mems+=1; return s.m[a&M16]|s.m[(a+1)&M16]<<8
    def ww(s,a,v): s.mems+=1; s.m[a&M16]=v&255; s.m[(a+1)&M16]=(v>>8)&255
    def step(s):
        if s.pc==0xFFFE: raise Halt()
        s.steps+=1; s.cells+=1
        c=s.m[s.pc]|s.m[(s.pc+1)&M16]<<8; s.pc=(s.pc+2)&M16
        if not c&1:
            if c in s.natives: s.natives[c](s); return
            s.rs.append(s.pc); s.pc=c; return
        s.nibs+=1; s.cl=c-1; s.tbl[c>>11]()
    def field(s): return sx(s.cl&0x7FF,11)
    # полеви
    def o_jmp(s): s.pc=(s.pc+s.field())&M16
    def o_if(s):
        if s.ds.pop()==0: s.pc=(s.pc+s.field())&M16
    def o_ifm(s):
        d=s.ds; d[-1]=(d[-1]-1)&M16
        if d[-1]<0x8000 and s.cl&0x7FF: s.pc=(s.pc+s.field())&M16
    def o_x(s):
        p=(s.cl&0x7FF)>>1
        if p==0: s.pc=s.rs.pop(); return
        s.ds.append(p+1)
    # рамките на func:
    def fr_open(s,n,m):
        b=2*(n+m); base=(s.LP-b-4)&M16                # под стария LP на текущата рамка
        s.ww(base,s.LP); s.LP=(base+2)&M16
        for i in range(m): s.ww(s.LP+2*n+2*i,0)
        for i in reversed(range(n)): s.ww(s.LP+2*i,s.ds.pop())
    def fr_close(s): s.LP=s.rw(s.LP-2); s.pc=s.rs.pop()
    def o_loc(s):
        F=(s.cl&0x7FF)>>1; mode=F>>8; i=F&0xFF
        if mode==0: s.ds.append(s.rw(s.LP+2*i))
        elif mode==1: s.ww(s.LP+2*i,s.ds.pop())
        elif mode==2: s.ds.append((s.LP+2*i)&M16)
        elif i==0: s.fr_close()
        else: s.fr_open(i&15,i>>4)
    def o_ext(s):
        n=EXTS[s.var][(s.cl&0x7FF)>>1]
        if n[:2]=='L@': s.ds.append(s.rw(s.LP+2*int(n[2:]))); return
        if n[:2]=='L!': s.ww(s.LP+2*int(n[2:]),s.ds.pop()); return
        if n=='(FRAME': c=s.rw(s.pc); s.pc=(s.pc+2)&M16; s.fr_open(c&255,c>>8); return
        if n=='(UNFRAME;': s.fr_close(); return
        if n[-1]==';': s.ds.append(int(n[:-1])&M16); s.pc=s.rs.pop(); return     # -2; -1; 0; 1;
        getattr(s,'x_'+s.ident(n))()
    # общите
    def w_plus2div(s): d=s.ds; t=d.pop(); sm=t+d[-1]; d[-1]=sm&M16; d.append(sm>>1)
    def w_DROP(s): s.ds.pop()
    def w_NAND(s): d=s.ds; t=d.pop(); d[-1]=~(d[-1]&t)&M16
    def w_XOR(s): d=s.ds; t=d.pop(); d[-1]^=t
    def w_DUP(s): d=s.ds; d.append(d[-1] if d else 0)
    def w_Rgt(s): s.ds.append(s.rs.pop())
    def w_stRplus(s): r=s.rs; s.ww(r[-1],s.ds.pop()); r[-1]=(r[-1]+2)&M16
    def w_gtR(s): s.rs.append(s.ds.pop())
    def w_atRplus(s): r=s.rs; s.ds.append(s.rw(r[-1])); r[-1]=(r[-1]+2)&M16
    def w_XR(s): d=s.ds; r=s.rs; t=d.pop(); d.append(r[-1]); r[-1]=t
    def w_XA(s): r=s.rs; r[-1],s.A=s.A,r[-1]
    def w_CatRplus(s): r=s.rs; s.ds.append(s.rb(r[-1])); r[-1]=(r[-1]+1)&M16
    def w_RDROP(s): s.rs.pop()
    def w_lt(s): d=s.ds; t=d.pop(); d[-1]=M16 if sx(d[-1],16)<sx(t,16) else 0
    def w_0eq(s): d=s.ds; d[-1]=M16 if d[-1]==0 else 0
    def w_Cst(s): d=s.ds; a=d.pop(); s.wb(a,d.pop())
    def w_Cat(s): d=s.ds; d[-1]=s.rb(d[-1])
    def w_at(s): d=s.ds; d[-1]=s.rw(d[-1])
    def w_st(s): d=s.ds; a=d.pop(); s.ww(a,d.pop())
    def w_2DUP(s): d=s.ds; d+=d[-2:]
    def w_OVER(s): d=s.ds; d.append(d[-2])
    def w_SWAP(s): d=s.ds; d[-1],d[-2]=d[-2],d[-1]
    def w_LIT(s): s.ds.append(s.rw(s.pc)); s.pc=(s.pc+2)&M16
    def w_plus(s): d=s.ds; t=d.pop(); d[-1]=(d[-1]+t)&M16
    def w_minus(s): d=s.ds; t=d.pop(); d[-1]=(d[-1]-t)&M16
    def w_1plus(s): d=s.ds; d[-1]=(d[-1]+1)&M16
    def w_AND(s): d=s.ds; t=d.pop(); d[-1]&=t
    def w_Ast(s): s.A=s.ds.pop()
    def w_Aat(s): s.ds.append(s.A)
    def w_atAplus(s): s.ds.append(s.rw(s.A)); s.A=(s.A+2)&M16
    def w_stAplus(s): s.ww(s.A,s.ds.pop()); s.A=(s.A+2)&M16
    def w_CatAplus(s): s.ds.append(s.rb(s.A)); s.A=(s.A+1)&M16
    def w_CstAplus(s): s.wb(s.A,s.ds.pop()); s.A=(s.A+1)&M16
    # разширения
    def x_plusmul(s):
        d=s.ds; k=d.pop()&31; t=d.pop(); n=d.pop()
        for i in range(k):
            s.nibs+=1
            if n&1: sm=t+s.A; c=sm>>16; t=sm&M16
            else: c=0
            n=(n>>1)|((t&1)<<15); t=(t>>1)|(c<<15)
        d+=[n,t]
    def x_minusdiv(s):
        d=s.ds; k=d.pop()&31; t=d.pop(); n=d.pop()
        for i in range(k):
            s.nibs+=1
            c=t>>15; t=((t<<1)|(n>>15))&M16; n=(n<<1)&M16
            if c or t>=s.A: t=(t-s.A)&M16; n|=1
        d+=[n,t]
    def x_Aat(s): s.ds.append(s.A)
    def x_2at(s): d=s.ds; a=d.pop(); d.append(s.rw(a+2)); d.append(s.rw(a))       # 2@ ( a -- x1 x2 )
    def x_2st(s): d=s.ds; a=d.pop(); s.ww(a,d.pop()); s.ww(a+2,d.pop())             # 2! ( x1 x2 a -- )
    def x_atAplus(s): s.w_atAplus()
    def x_stAplus(s): s.w_stAplus()
    def x_CatAplus(s): s.w_CatAplus()
    def x_CstAplus(s): s.w_CstAplus()
    def x_CMOVE(s):
        d=s.ds; n=d.pop(); b=d.pop(); a=d.pop()
        for i in range(n): s.nibs+=1; s.wb(b+i,s.rb(a+i))
    def x_Seq(s):
        d=s.ds; n=d.pop(); b=d.pop(); a=d.pop(); f=M16
        for i in range(n):
            s.nibs+=1
            if s.rb(a+i)!=s.rb(b+i): f=0; break
        d.append(f)
    def x_FIND(s):                      # ( ключ вход -- вход|0 ): вход [връзка][брой][знаци]
        d=s.ds; e=d.pop(); k=d.pop()
        n=s.rb(k)+1
        while e:
            s.nibs+=1
            for i in range(n):
                if s.rb(e+2+i)!=s.rb(k+i): break
            else: break
            e=s.rw(e)
        d.append(e)
    def run(s,pc,maxsteps=200_000_000):
        s.pc=pc; s.rs.append(0xFFFE)
        try:
            while s.steps<maxsteps: s.step()
            raise Exception('твърде много стъпки')
        except Halt: pass
        s.cycles=s.cells+s.nibs+s.mems
        return s
