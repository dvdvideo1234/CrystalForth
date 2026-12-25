# -*- coding: cp1251 -*-
# mkfloat.py - float.src -> floatc.f:  py mkfloat.py
#   кодът е шестнайсетичен текст, който тръгва от всеки четен адрес: сглобява се за два адреса и местата, където се различават,
#   са абсолютните адреси (RX). Имената на думите са от коментарите „=: ИМЕ“, както в c4f65.src
import os,re
HERE=os.path.dirname(os.path.abspath(__file__))
import asm6502
def build(src):
    A,B=0x2000,0x3154; src=src.replace('\r\n','\n'); asm=lambda o:asm6502.assemble(src.replace('org  $2000','org  $%04X'%o))
    _,a,sa=asm(A); _,b,sb=asm(B); assert len(a)==len(b); rel=[]; i=0
    while i<len(a):
        if a[i]!=b[i]:
            # старшият байт се различава винаги, младшият - също (B-A = $1154)
            v,w=a[i]|a[i+1]<<8,b[i]|b[i+1]<<8; assert (w-v)&0xFFFF==B-A,hex(i); rel.append(i); i+=2
        else: i+=1
    code=bytearray(a)
    for i in rel: v=(code[i]|code[i+1]<<8)-A; code[i],code[i+1]=v&255,v>>8
    names=[(n,sa[l.lower()]-A) for l,n in re.findall(r'^(p_\w+):\s*;\s*=:\s*(\S+)',src,re.M)]
    assert all(o%2==0 for _,o in names)
    return bytes(code),rel,names
def text(code,rel,names):
    o=['\\ floatc.f - направен от float.src с mkfloat.py; промените се правят в float.src','\\ код: %d байта'%len(code)]
    h=code.hex().upper(); o+=['HX '+h[i:i+120] for i in range(0,len(h),120)]
    h=''.join('%04X'%r for r in rel); o+=['RX '+h[i:i+120] for i in range(0,len(h),120)]
    return '\n'.join(o+['%d FP: %s'%(a,n) for n,a in names])+'\n'
if __name__=='__main__':
    c,r,n=build(open(os.path.join(HERE,'float.src'),encoding='cp1251').read())
    open(os.path.join(HERE,'floatc.f'),'wb').write(text(c,r,n).replace('\n','\r\n').encode('cp1251')); print('%d байта, %d адреса, %d думи'%(len(c),len(r),len(n)))
