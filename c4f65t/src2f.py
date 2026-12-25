# -*- coding: cp1251 -*-
# src2f.py - c4f65.src (обикновен асемблер) -> c4f65.f (за asm65.f)
import os,re,sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import asm6502 as a
def ex(e):
    e=e.strip()
    if e[0] in '<>': return ex(e[1:])+(' LO' if e[0]=='<' else ' HI')
    m=re.fullmatch(r'([\w$?]+)([+-])([\w$]+)',e)
    if m: return '%s %s %s'%(ex(m.group(1)),ex(m.group(3)),m.group(2))
    if e=='*': return 'HERE'
    return e.upper() if e[0]=='$' else e.lower()
def op(o,g):
    O=o.upper()+','
    if o in a.IMP: return O
    if o in a.BR or o=='jsr': return ex(g)+' '+O
    if g.lower() in ('','a'): return 'A '+O
    if g[0]=='#': return ex(g[1:])+' # '+O
    for r,w in ((r'\((.+),\s*x\)','X)'),(r'\((.+)\)\s*,\s*y',')Y'),(r'\((.+)\)','()'),(r'(.+),\s*x',',X'),(r'(.+),\s*y',',Y')):
        m=re.fullmatch(r,g,re.I)
        if m: return ex(m.group(1))+' '+w+' '+O
    return ex(g)+' '+O
def conv(src):
    out=[]; mac=False
    for l in src.replace('\r\n','\n').split('\n'):
        lab,o,g=a.parse_line(l); c=l.split(';',1)[1] if ';' in l else None; s=''
        if mac or o=='macro': mac=o!='endm'; continue
        m=re.match(r'\s*=:\s*(\S+)\s*(.*)',c or '')
        if lab and o!='equ': s='L: '+lab.lower(); 
        if lab and m and lab[0].lower() in 'pn' and lab[1]=='_': s+=('  P: ' if lab[0].lower()=='p' else '  N: ')+m.group(1); c=m.group(2)
        if o=='equ': s=ex(g)+' =L '+lab.lower()
        elif o=='org': s=ex(g)+' ORG'
        elif o in ('align','align2'): s='ALIGN2'
        elif o in ('db','dw'): s=(s+' ' if s else '')+' '.join(ex(x.strip().lstrip('#'))+(' C,' if o=='db' else ' ,') for x in g.split(','))
        elif o: s=(s+'  ' if s else '  ')+op(o,g)
        if c and c.strip(' -='): s=(s.ljust(24)+' ' if s else '')+'\\ '+c.strip()
        out.append(s)
    return '\\ c4f65.f - направен от c4f65.src със src2f.py; промените се правят в c4f65.src\n'+'\n'.join(out).rstrip()+'\n'
if __name__=='__main__':
    t=conv(open(os.path.join(HERE,'c4f65.src'),encoding='cp1251').read())
    open(os.path.join(HERE,'c4f65.f'),'w',encoding='cp1251',newline='').write(t.replace('\n','\r\n'))
