; Z86P.asm  --  NVMZ+P за 8086: 32 команди (5-битов код), по 1 на клетка, относителни разклонения
;   основа: Z86L2.asm.  клетка: четна = CALL; нечетна: битове 15..11 = командата, 10..1 = полето, бит 0 = белег
;   (> (? (?- : поле = отместване в байтове (-1024..1022); (?- с поле 0 = 1-; (? с поле 0 = машинен код след клетката
;   (X: поле 0 = изход, иначе кратък литерал p+1 = 2..1024 (p = поле/2)
;   (EXT n: 0 +*  1 -/  2 CMOVE  3 S=  4 (FIND  5..8 -2; -1; 0; 1; (константата и изход)  9 A@  10..13 @A+ !A+ C@A+ C!A+
;           14 (FRAME  15 (UNFRAME;  16..23 L@0..7  24..31 L!0..7   (func:, вариант 3)
;           32 2@  33 2!
;   (L (func:, вариант 5): поле = режим:номер (0 чете, 1 записва, 2 адрес, 3 рамката); рамките: стек 1K под $5C00, LP в lpv
;
;   регистри: SI = pc, SP = стекът с данни (стекът на 8086), BP = R стек (расте надолу), DI = регистърът A
;   един сегмент от 64K (CS = DS = SS = ES); nasm -f bin
;
;   команди: 0 (>   1 +2/  2 DROP  3 NAND  4 (?   5 XOR  6 DUP  7 R>
;            8 (?-  9 !R+ 10 >R   11 @R+  12 (X  13 (L  14 A!  15 C@R+
;           16 (EXT 17 <  18 0=   19 C!  20 C@  21 @   22 !   23 2DUP
;           24 OVER 25 SWAP 26 LIT 27 +  28 -   29 1+  30 RDROP 31 AND
        cpu 8086
        org 100h
start:  jmp init
        align 2
vectors:                        ; за домакина: адресите на услугите и на образа
        dw  emit_w, dot_w, halt_w, forth, entry
entry:  dw  0                   ; думата за пускане
lpv:    dw  5C00h               ; LP (func:)

tbl:    dw  n_jmp, n_p2div, n_drop, n_nand, n_if, n_xor, n_dup, n_pop
        dw  n_ifm, n_rstp, n_push, n_rldp, n_ret, n_loc, n_ast, n_crlp
        dw  n_ext, n_lt, n_0eq, n_cst, n_cat, n_at, n_st, n_2dup
        dw  n_over, n_swap, n_litc, n_plus, n_minus, n_1plus, n_rdrop, n_and
xtbl:   dw  x_pmul, x_mdiv, x_cmove, x_seq, x_find, x_m2r, x_m1r, x_z0r, x_p1r, x_aat
        dw  x_atap, x_stap, x_cap, x_csap, x_frame, l_close
        dw  x_lget, x_lget, x_lget, x_lget, x_lget, x_lget, x_lget, x_lget
        dw  x_lset, x_lset, x_lset, x_lset, x_lset, x_lset, x_lset, x_lset
        dw  x_2at, x_2st
ltbl:   dw  l_get, l_set, l_adr, l_frm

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
n_loc:  mov  bl,ah              ; (L  режимът = битове 10..9
        and  bx,6
        jmp  [ltbl+bx]
l_get:  and  ax,0FEh
        add  ax,[lpv]
        mov  bx,ax
        push word [bx]
        jmp  next
l_set:  and  ax,0FEh
        add  ax,[lpv]
        mov  bx,ax
        pop  word [bx]
        jmp  next
l_adr:  and  ax,0FEh
        add  ax,[lpv]
        push ax
        jmp  next
l_frm:  shr  ax,1               ; номерът: 0 = затваряне, иначе n = & 15, m = >> 4
        and  ax,0FFh
        jz   l_close
        mov  dx,ax
        and  dx,15
        shr  ax,1
        shr  ax,1
        shr  ax,1
        shr  ax,1
fr_go:  mov  cx,ax              ; DX = n, AX = m
        add  ax,dx
        shl  ax,1               ; b = 2(n+m)
        mov  bx,[lpv]
        sub  bx,ax
        sub  bx,4               ; основата
        mov  ax,[lpv]
        mov  [bx],ax            ; [основата] = стария LP
        add  bx,2
        mov  [lpv],bx           ; LP = основата + 2
        mov  ax,dx
        shl  ax,1
        add  bx,ax
        jcxz fz_e
fz_1:   mov  word [bx],0        ; локалните = 0
        add  bx,2
        loop fz_1
fz_e:   mov  cx,dx
        jcxz fp_e
        mov  bx,[lpv]
        mov  ax,dx
        shl  ax,1
        add  bx,ax
fp_1:   sub  bx,2               ; параметрите: последният е на върха
        pop  word [bx]
        loop fp_1
fp_e:   jmp  next
l_close: mov bx,[lpv]           ; LP = [LP-2], изход
        mov  bx,[bx-2]
        mov  [lpv],bx
        jmp  n_exit
n_ast:  pop  di                 ; A!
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
n_cst:  pop  bx                 ; C!
        pop  ax
        mov  [bx],al
        jmp  next
n_cat:  pop  bx                 ; C@
        mov  al,[bx]
        xor  ah,ah
        push ax
        jmp  next
n_at:   pop  bx                 ; @
        push word [bx]
        jmp  next
n_st:   pop  bx                 ; !
        pop  word [bx]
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
n_and:  pop  bx
        pop  dx
        and  dx,bx
        push dx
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
x_aat:  push di                 ; A@
        jmp  next
x_atap: push word [di]          ; @A+
        add  di,2
        jmp  next
x_stap: pop  ax                 ; !A+
        stosw
        jmp  next
x_cap:  mov  al,[di]            ; C@A+
        xor  ah,ah
        inc  di
        push ax
        jmp  next
x_csap: pop  ax                 ; C!A+
        stosb
        jmp  next
x_frame: lodsw                  ; (FRAME: n и m в клетката след командата
        mov  dl,al
        xor  dh,dh
        mov  al,ah
        xor  ah,ah
        jmp  fr_go
x_lget: sub  bx,32              ; L@0..7
        add  bx,[lpv]
        push word [bx]
        jmp  next
x_2at:  pop  bx                 ; 2@  ( a -- x1 x2 ): x2 в a, x1 в a+2
        push word [bx+2]
        push word [bx]
        jmp  next
x_2st:  pop  bx                 ; 2!  ( x1 x2 a -- ): x2 -> a, x1 -> a+2
        pop  word [bx]
        pop  word [bx+2]
        jmp  next
x_lset: sub  bx,48              ; L!0..7
        add  bx,[lpv]
        pop  word [bx]
        jmp  next
x_cmove: mov dx,si              ; CMOVE ( от към n -- )
        mov  bx,di
        pop  cx
        pop  di
        pop  si
        jcxz cm_e
cm_1:   lodsb
        stosb
        loop cm_1
cm_e:   mov  si,dx
        mov  di,bx
        jmp  next
x_seq:  mov  dx,si              ; S= ( a1 a2 n -- f )
        mov  bx,di
        pop  cx
        pop  di
        pop  si
        mov  ax,-1
        jcxz sq_e
sq_1:   cmpsb
        jne  sq_n
        loop sq_1
        jmp  sq_e
sq_n:   xor  ax,ax
sq_e:   push ax
        mov  si,dx
        mov  di,bx
        jmp  next
x_find: mov  dx,si              ; (FIND ( ключ вход -- вход|0 ); вход: [връзка][брой][знаци]
        push di
        pop  ax                 ; AX = DI (A), BX = вход
        pop  bx
        pop  di                 ; DI = ключът
        push ax
fd_1:   or   bx,bx
        jz   fd_e
        mov  si,di
        lea  ax,[bx+2]
        xchg ax,di
        mov  cl,[si]
        xor  ch,ch
        inc  cx
fd_2:   cmpsb
        jne  fd_n
        loop fd_2
        mov  di,ax
        jmp  fd_e
fd_n:   mov  di,ax
        mov  bx,[bx]
        jmp  fd_1
fd_e:   pop  di
        push bx
        mov  si,dx
        jmp  next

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
