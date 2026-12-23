; Z86PA.asm  --  NVMZ+PA за 8086: 32 команди (5-битов код), по 1 на клетка, относителни разклонения
;   основа: Z86L2.asm.  клетка: четна = CALL; нечетна: битове 15..11 = командата, 10..1 = полето, бит 0 = белег
;   (> (? (?- : поле = отместване в байтове (-1024..1022); (?- с поле 0 = 1-; (? с поле 0 = машинен код след клетката
;   (X: поле 0 = изход, иначе кратък литерал p+1 = 2..1024 (p = поле/2)
;   (EXT n: 0 +*  1 -/  2..5 -2; -1; 0; 1; (константата и изход);  A (DI) е втори адресен регистър
;
;   регистри: SI = pc, SP = стекът с данни (стекът на 8086), BP = R стек (расте надолу), DI = регистърът A
;   един сегмент от 64K (CS = DS = SS = ES); nasm -f bin
;
;   команди: 0 (>   1 +2/  2 DROP  3 NAND  4 (?   5 XOR  6 DUP  7 R>
;            8 (?-  9 !R+ 10 >R   11 @R+  12 (X  13 XR  14 RDROP 15 C@R+
;           16 (EXT 17 <  18 0=   19 2DUP 20 OVER 21 SWAP 22 LIT 23 +
;           24 -   25 1+  26 A!   27 A@  28 @A+ 29 !A+ 30 C@A+ 31 C!A+
        cpu 8086
        org 100h
start:  jmp init
        align 2
vectors:                        ; за домакина: адресите на услугите и на образа
        dw  emit_w, dot_w, halt_w, forth, entry
entry:  dw  0                   ; думата за пускане

tbl:    dw  n_jmp, n_p2div, n_drop, n_nand, n_if, n_xor, n_dup, n_pop
        dw  n_ifm, n_rstp, n_push, n_rldp, n_ret, n_xr, n_rdrop, n_crlp
        dw  n_ext, n_lt, n_0eq, n_2dup, n_over, n_swap, n_litc, n_plus
        dw  n_minus, n_1plus, n_ast, n_aat, n_atap, n_stap, n_cap, n_csap
xtbl:   dw  x_pmul, x_mdiv, x_m2r, x_m1r, x_z0r, x_p1r

init:   cld
        mov  bp,0F000h          ; R стекът
        sub  bp,2
        mov  word [bp],halt_w   ; връщане към HALT
        mov  si,[entry]
next:   lodsw                   ; AX = клетката, SI = pc + 2
        test al,1
        jz   n_call
        mov  bl,ah              ; командата = битове 15..11
        shr  bl,1
        shr  bl,1
        and  bl,3Eh
        xor  bh,bh
        jmp  [tbl+bx]
n_call: sub  bp,2               ; четна клетка = CALL
        mov  [bp],si
        mov  si,ax
        jmp  next

field:                          ; AX = клетката; отместването = битове 10..0 със знак -> pc
        and  ax,07FEh
fl_go:  test ah,4
        jz   fl_pos
        or   ah,0F8h
fl_pos: add  si,ax
        jmp  next

n_jmp:  jmp  field              ; (>  (поле 0 = към следващата клетка)
n_if:   pop  bx                 ; (?  снема върха; преход при 0; поле 0 = машинен код
        test ax,07FEh
        jz   n_code
        or   bx,bx
        jnz  next
        jmp  field
n_code: mov  dx,si              ; машинният код след клетката; новият pc = адреса за връщане
        mov  si,[bp]
        add  bp,2
        jmp  dx                 ; BX = стойността, снета от (?
n_ifm:  mov  bx,sp              ; (?-  1- на върха; преход при >= 0
        dec  word [bx]
        jns  field
        jmp  next
n_p2div: pop bx                 ; +2/
        pop  dx
        add  dx,bx
        push dx
        rcr  dx,1
        push dx
        jmp  next
n_drop: pop  bx
        jmp  next
n_nand: pop  bx
        pop  dx
        and  dx,bx
        not  dx
        push dx
        jmp  next
n_xor:  pop  bx
        pop  dx
        xor  dx,bx
        push dx
        jmp  next
n_dup:  pop  bx
        push bx
        push bx
        jmp  next
n_pop:  push word [bp]          ; R>
        add  bp,2
        jmp  next
n_push: sub  bp,2               ; >R
        pop  word [bp]
        jmp  next
n_rstp: mov  bx,[bp]            ; !R+
        pop  word [bx]
        add  word [bp],2
        jmp  next
n_rldp: mov  bx,[bp]            ; @R+
        push word [bx]
        add  word [bp],2
        jmp  next
n_ret:  and  ax,07FEh           ; (X  поле 0 = изход, иначе кратък литерал p+1 = 2..1024
        jz   n_exit
        shr  ax,1
        inc  ax
        push ax
        jmp  next
n_exit: mov  si,[bp]
        add  bp,2
        jmp  next
n_xr:   pop  bx                 ; XR
        xchg bx,[bp]
        push bx
        jmp  next
n_crlp: mov  bx,[bp]            ; C@R+
        mov  dl,[bx]
        xor  dh,dh
        push dx
        inc  word [bp]
        jmp  next
; ---- 17..31
n_lt:   pop  bx                 ; <  със знак
        pop  dx
        xor  ax,ax
        cmp  dx,bx
        jge  lt_1
        dec  ax
lt_1:   push ax
        jmp  next
n_0eq:  pop  bx                 ; 0=
        cmp  bx,1
        sbb  ax,ax
        push ax
        jmp  next
n_2dup: pop  bx
        pop  dx
        push dx
        push bx
        push dx
        push bx
        jmp  next
n_over: mov  bx,sp
        push word [bx+2]
        jmp  next
n_swap: pop  bx
        pop  dx
        push bx
        push dx
        jmp  next
n_litc: lodsw                   ; LIT: клетката след командата
        push ax
        jmp  next
n_plus: pop  bx
        pop  dx
        add  dx,bx
        push dx
        jmp  next
n_minus: pop bx
        pop  dx
        sub  dx,bx
        push dx
        jmp  next
n_1plus: mov bx,sp
        inc  word [bx]
        jmp  next
n_rdrop: add bp,2
        jmp  next
n_ast:  pop  di                 ; A!
        jmp  next
n_aat:  push di                 ; A@
        jmp  next
n_atap: push word [di]          ; @A+
        add  di,2
        jmp  next
n_stap: pop  ax                 ; !A+
        stosw
        jmp  next
n_cap:  mov  al,[di]            ; C@A+
        xor  ah,ah
        inc  di
        push ax
        jmp  next
n_csap: pop  ax                 ; C!A+
        stosb
        jmp  next
; ---- (EXT n
n_ext:  mov  bl,al
        and  bx,00FEh
        jmp  [xtbl+bx]
x_pmul: pop  cx                 ; +*  ( n t брой -- n' t' ), множимото в DI
        and  cx,31
        pop  dx
        pop  ax
        jcxz pm_e
pm_1:   test al,1
        jz   pm_2
        add  dx,di
pm_2:   rcr  dx,1
        rcr  ax,1
        loop pm_1
pm_e:   push ax
        push dx
        jmp  next
x_mdiv: pop  cx                 ; -/  ( n t брой -- частно остатък ), делителят в DI
        and  cx,31
        pop  dx
        pop  ax
        jcxz md_e
md_1:   shl  ax,1
        rcl  dx,1
        jc   md_s
        cmp  dx,di
        jb   md_2
md_s:   sub  dx,di
        inc  ax
md_2:   loop md_1
md_e:   push ax
        push dx
        jmp  next
x_m2r:  mov  ax,-2              ; -2; -1; 0; 1;  константата и изход
        push ax
        jmp  n_exit
x_m1r:  mov  ax,-1
        push ax
        jmp  n_exit
x_z0r:  xor  ax,ax
        push ax
        jmp  n_exit
x_p1r:  mov  ax,1
        push ax
        jmp  n_exit
; услуги на домакина (портове: E0 EMIT, E2 ., E4 HALT)
        align 2
emit_w: dw   2001h              ; (? с поле 0
        mov  ax,bx
        out  0E0h,ax
        jmp  next
        align 2
dot_w:  dw   2001h
        mov  ax,bx
        out  0E2h,ax
        jmp  next
        align 2
halt_w: dw   3001h              ; DUP
        dw   2001h              ; (?
        out  0E4h,ax
        jmp  next
        align 2
forth:
