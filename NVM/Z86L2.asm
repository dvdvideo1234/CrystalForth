; Z86L2.asm  --  NVMZ + кратки литерали (стойността направо в полето) за 8086: командите на Г*, по 1 на клетка (най-старшият нибъл)
;   (X: поле 0 = изход, иначе кратък литерал -1022..1024 (p = поле/2, бит 10 обърнат, +1; по-големите с (LIT); (? с поле 0 = машинен код след клетката
;
;   регистри: SI = pc, SP = стекът с данни (стекът на 8086), BP = R стек (расте надолу), DI = регистърът A
;   един сегмент от 64K (CS = DS = SS = ES); nasm -f bin
;
;   команди: 0 (>  1 +2/  2 DROP  3 NAND  4 (?  5 XOR  6 DUP  7 R>
;            8 (?- 9 !R+ 10 >R  11 @R+  12 (X  13 XR  14 XA  15 C@R+
        cpu 8086
        org 100h
start:  jmp init
        align 2
vectors:                        ; за домакина: адресите на услугите и на образа
        dw  emit_w, dot_w, halt_w, forth, entry
entry:  dw  0                   ; думата за пускане

tbl:    dw  n_jmp, n_p2div, n_drop, n_nand, n_if, n_xor, n_dup, n_pop
        dw  n_ifm, n_rstp, n_push, n_rldp, n_ret, n_xr, n_xa, n_crlp

init:   mov  bp,0F000h          ; R стекът
        sub  bp,2
        mov  word [bp],halt_w   ; връщане към HALT
        mov  si,[entry]
next:   lodsw                   ; AX = клетката, SI = pc + 2
        test al,1
        jz   n_call
        mov  bl,ah              ; командата = най-старшият нибъл
        mov  cl,3
        shr  bl,cl
        and  bl,1Eh
        xor  bh,bh
        jmp  [tbl+bx]
n_call: sub  bp,2               ; четна клетка = CALL
        mov  [bp],si
        mov  si,ax
        jmp  next

field:                          ; AX = отместването (12 бита със знак) -> pc
        mov  cl,4
        shl  ax,cl
        sar  ax,cl
        and  al,0FEh
        add  si,ax
        jmp  next

n_jmp:  test ax,0FFEh           ; (>  поле 0 = край на клетката
        jz   next
        jmp  field
n_if:   pop  bx                 ; (?  снема върха; преход при 0; поле 0 = машинен код
        test ax,0FFEh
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
n_ret:  test ax,0FFEh           ; (X  поле 0 = изход
        jnz  n_lit
        mov  si,[bp]
        add  bp,2
        jmp  next
n_lit:  shl  ax,1                 ; кратък литерал: p = поле/2, бит 10 обърнат, със знак
        shl  ax,1
        shl  ax,1
        shl  ax,1
        xor  ah,80h
        sar  ax,1
        sar  ax,1
        sar  ax,1
        sar  ax,1
        sar  ax,1
        inc  ax
        push ax
        jmp  next
n_xr:   pop  bx                 ; XR
        xchg bx,[bp]
        push bx
        jmp  next
n_xa:   xchg di,[bp]            ; XA
        jmp  next
n_crlp: mov  bx,[bp]            ; C@R+
        mov  dl,[bx]
        xor  dh,dh
        push dx
        inc  word [bp]
        jmp  next

; услуги на домакина (портове: E0 EMIT, E2 ., E4 HALT)
        align 2
emit_w: dw   4001h              ; (? с поле 0
        mov  ax,bx
        out  0E0h,ax
        jmp  next
        align 2
dot_w:  dw   4001h
        mov  ax,bx
        out  0E2h,ax
        jmp  next
        align 2
halt_w: dw   6001h              ; DUP
        dw   4001h              ; (?
        out  0E4h,ax
        jmp  next
        align 2
forth:
