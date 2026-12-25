\ c4f65.f - направен от c4f65.src със src2f.py; промените се правят в c4f65.src

\ c4f65.src  --  ядрото на c4f (CrystalForth, 8086) на 6502 / W65C02

\ моделът е като в c4f: пряка нишка; клетка с нечетен xt = машинен код на адрес xt-1,
\ с четен xt = нишка (вложено извикване).  Примитивите започват на четен адрес (align).
\ целият стек с данни е в $0100; c4f65t е вариантът с TOP в нулевата страница
\ нулева страница:  len = временен връх (думата го сваля от стека, резултатът се връща с pha), w = W, wa = WA, ar = AR (A)
\ IP = ip+1 : ipy -- ip (младшият байт) е винаги 0, ipy е отместването;  в примитивите Y = ipy при влизане
\ R стекът: нулевата страница $80..$FF, кръгов, расте надолу; указателят е в rsx (връх = 0,x / 1,x)
\ стекът с данни: апаратният стек на 6502 ($0100-$01FF); при PUSH първо старшият байт, после младшият
\ (tsx / inx -> TOP = $100,x / $101,x; след още inx / inx - NOS), така е кръгов;  при влизане в примитив C = 1 (от нечетния xt)
\ вход и изход: BIOS на host.py (JSR $F000 EMIT, $F004 KEY, $F008 INCLUDE, $F00C BACCEPT)
\ името на всеки примитив в речника е в коментара „=: ИМЕ“ (оттам го чете xc65.py)

$02 =L len               \ временен връх; брой при (CMOVE MPUSH S=
$04 =L rsx               \ save pointer to R-стек stack
$05 =L ip                \ ip.lo :=0
$07 =L ipy               \ ipy = ip.offset  / PC = (IP.HI:iny)
$08 =L ch
$0A =L w
$0C =L dn                \ стъпка на брояча в речника: 2 = брои, 0 = не (stat.f)
$0E =L ar
$10 =L t1
$12 =L t2
$14 =L t3
$16 =L t4
$24 =L lp                \ рамката на func: adr(old_lp) - 256 ($18-$23 са на BIOS-а на Neo6502)
$26 =L ls                \ локалният стек: последният зает байт, расте надолу
$FC =L lstop             \ от $FC00 надолу
$F6 =L lsbot             \ до $F600

$80 =L ds0               \ празният R стек (rsx)


$0300 ORG
L: cold                  \ студен старт: стековете, после нишката от quitv
  CLD,
  0 # LDY,
  ip STY,
  dn STY,                \ броенето е изключено
  p_abort JMP,           \ ABORT: стекът с данни, после QUIT: R стекът
L: quitv 0 ,             \ нишката на QUIT (пише я xc65.py)


\ вътрешният цикъл


ALIGN2
L: p_retcode  P: (;F>    \ - след  него - fall-thru  валиден машинен код за примитив
  w STY,                 \ w = ip+1:ipy = кодът след (;F>
  ip 1 + LDA,
  w 1 + STA,
  rpop JSR,              \ новият pc = адреса за връщане (a:y)
  ip 1 + STA,
  ipy STY,
  jmpa JMP,              \ c не е променен (=1, както при вход в примитив)

ALIGN2
L: n_ldexec  N: @EXEC    \ ; @
p_ld 1 + , p_retcode 1 + ,

ALIGN2
L: p_exec  P: EXEC
  PLA,
  TAX,
  A LSR,                 \ C = битът на xt
  PLA,                   \ Y = ipy още от входа
  nx_1 JMP,

ALIGN2
L: p_ld  P: @
  CLC,

ALIGN2
L: p_cld  P: C@
  PLA,
  len STA,
  PLA,
  len 1 + STA,
  0 # LDY,
  len )Y LDA,
  wpush0a BCS,
  TAX,
  INY,
  len )Y LDA,

L: wpushax               \ нов връх = A:X (A = старши): @ pushlen и имената на func:
  PHA,
  TXA,
  PHA,
  next JMP,

ALIGN2
L: p_caldp  P: C@A+
  ar # LDX,
  _cldp BNE,

ALIGN2
L: p_crldp  P: C@R+
  rsx LDX,
L: _cldp
  ldat JSR,
L: wpush0a               \ нов връх = 0:A
  TAY,
L: wpush0y               \ нов връх = 0:Y
  0 # LDA,
L: wpush                 \ нов връх = A:Y (A = старши)
  PHA,
  TYA,
  PHA,

L: next
  ipy LDY,
L: getw
  ip )Y LDA,
  TAX,
  A LSR,
  INY,
  ip )Y LDA,
  INY,
  nx_1 BNE,
  ip 1 + INC,
L: nx_1
  nest BCC,
  DEX,                   \ нечетен xt -> машинният код е на xt-1
  ipy STY,
  w 1 + STA,
  w STX,
L: jmpa
  w () JMP,

L: nest                  \ четен xt -> нишка: R <- ip, ip = w
  ipy STX,
  PHA,
  pcpush JSR,
  PLA,
  ip 1 + STA,
  next JMP,

L: pushlen               \ нов връх = len
  len LDX,
  len 1 + LDA,
  wpushax JMP,

ALIGN2
L: p_2drop  P: 2DROP
  PLA,
  PLA,

ALIGN2
L: p_drop  P: DROP
  PLA,
  PLA,
  getw JMP,

ALIGN2
L: p_nip  P: NIP
  PLA,
  TAY,
  PLA,
  TAX,
  PLA,
  PLA,
  TXA,
  wpush JMP,


\ 1 главните


ALIGN2
L: p_xcont  P: ;CONT     \ (зацикля до ; / ;CONT - лява скоба  ; - дясна скоба)
  ipy LDA,               \ - безкраен цикъл
  2 # SBC,
  TAY,
  ip 1 + LDA,
  0 # SBC,
  rpush JSR,
  next JMP,

ALIGN2
L: p_popx  P: POP;
  rpop JSR,              \ A:Y = върхът на R
  PHA,
  TYA,
  PHA,

ALIGN2
L: p_ret  P: (X
L: pret                  \ ip = снетия връх на R
  rpop JSR,
  ip 1 + STA,
  getw JMP,

ALIGN2
L: p_ifq  P: (IF?        \ не маха върха
  TSX,
  INX,
  $100 ,X LDA,
  $101 ,X ORA,
  _if BCS,

ALIGN2
L: p_if  P: (IF
  PLA,
  len STA,
  PLA,
  len ORA,
L: _if
  pskip BNE,             \ не е 0 -> прескача адреса

ALIGN2
L: p_jump  P: (JUMP
L: pjump                 \ ip = [ip]
  ipy LDY,
  ip )Y LDA,
  ipy STA,
  INY,
  ip )Y LDA,
  ip 1 + STA,
L: _none2
  next JMP,

ALIGN2
L: p_ifm  P: (IF-
  TSX,
  INX,
  $100 ,X LDA,
  ifm_1 BNE,
  $101 ,X DEC,
L: ifm_1
  $100 ,X DEC,

ALIGN2
L: p_mif  P: (-IF
  TSX,
  INX,
  $101 ,X LDA,
  pjump BPL,
  pskip BMI,

ALIGN2
L: p_of  P: (OF          \ ( x y -- x | )  равни: маха ги и продължава;  иначе маха само y и скача
  PLA,
  len STA,
  PLA,
  len 1 + STA,
  TSX,
  INX,
  $100 ,X LDA,
  len CMP,
  pjump BNE,
  $101 ,X LDA,
  len 1 + CMP,
  pjump BNE,
  sq_1 BEQ,

ALIGN2
L: p_skipq  P: ?SKIP     \ TOP <> 0 -> нищо;  0 -> DROP и прескача
  TSX,
  INX,
  $100 ,X LDA,
  $101 ,X ORA,
  sq_1 BEQ,
  getw JMP,
L: sq_1
  PLA,
  PLA,

ALIGN2
L: p_skip  P: SKIP
L: pskip                 \ прескача клетката след командата
  ipy LDY,
  INY,
  INY,
  ps_1 BNE,
  ip 1 + INC,
L: ps_1
  getw JMP,

ALIGN2
L: p_next  P: (NEXT      \ броячът (върхът на R) -1; >= 0 -> скача  decr
  rsx LDX,
  decr JSR,
  1 ,X LDA,
  pskip BMI,
  pjump JMP,

ALIGN2
L: p_qdup  P: ?DUP
  TSX,
  INX,
  $100 ,X LDA,
  $101 ,X ORA,
  _none2 BEQ,

ALIGN2
L: p_dup  P: DUP
  TSX,
  INX,
  $101 ,X LDA,
  PHA,
  $100 ,X LDA,
  PHA,
  getw JMP,

ALIGN2
L: p_dz2  P: (D#2
  rsx LDX,
  inrz JSR,
  inrz JSR,

ALIGN2
L: p_dz1  P: (D#1
  rsx LDX,
  inrz JSR,
  inrz JSR,

ALIGN2
L: p_dz0  P: (D#0
L: p_pop  P: POP
  rpop JSR,
  wpush JMP,

ALIGN2
L: p_push  P: PUSH
  PLA,
  TAY,
  PLA,
  rpush JSR,
  next JMP,

ALIGN2
L: p_k  P: K             \ 256-6
  rsx LDX,               \ J с една клетка по-надолу
  INX,
  INX,
  _j0 BMI,
  128 # LDX,
  _j0 BNE,

ALIGN2
L: p_j  P: J
  rsx LDX,
L: _j0
  INX,
  INX,
  _j BMI,
  128 # LDX,
L: _j
  0 ,X LDY,
  1 ,X LDA,
  wpush JMP,

ALIGN2
L: p_i  P: I
  rsx LDX,
  _j BMI,

ALIGN2
L: p_rldp  P: @R+
  rsx LDX,
L: _ldp
  ldd JSR,
  wpush JMP,

ALIGN2
L: p_aldp  P: @A+
  ar # LDX,
  _ldp BNE,

ALIGN2
L: p_rstp  P: !R+
  rsx LDX,
L: _stp
  PLA,
  stat JSR,
  PLA,
  stat JSR,
  getw JMP,

ALIGN2
L: p_astp  P: !A+
  ar # LDX,
  _stp BNE,

ALIGN2
L: p_xa  P: XA
  rsx LDX,
  ar LDY,
  0 ,X LDA,
  ar STA,
  0 ,X STY,
  ar 1 + LDY,
  1 ,X LDA,
  ar 1 + STA,
  1 ,X STY,
  next JMP,

ALIGN2
L: n_astr  N: ("SKIP     \ ;"
p_j 1 + , p_retcode 1 + ,
  PLA,
  len STA,
  PLA,
  len 1 + STA,
  len # LDX,
  ldat JSR,
  SEC,
  len ADC,
  254 # AND,
  len STA,
  xr_1 BCC,
  1 ,X INC,
  xr_1 BCS,

ALIGN2
L: p_xr  P: XR
  PLA,
  len STA,
  PLA,
  len 1 + STA,
L: xr_1                  \ len <-> върхът на R, старият става връх
  rsx LDX,
  1 ,X LDA,
  PHA,
  0 ,X LDA,
  PHA,
  len LDA,
  0 ,X STA,
  len 1 + LDA,
  1 ,X STA,
  next JMP,

ALIGN2
L: p_plavg  P: +2/       \ ( a b -- a+b среда )
  PLA,
  len STA,
  PLA,
  len 1 + STA,
  CLC,
  TSX,
  INX,
  len LDA,
  $100 ,X ADC,
  $100 ,X STA,
  TAY,
  len 1 + LDA,
  $101 ,X ADC,
  $101 ,X STA,
  A ROR,
  PHA,
  TYA,
  A ROR,
  PHA,
  next JMP,

L: sd_lp                 \ divide loop
  $100 ,X ASL,           \ NXT_LO
  $101 ,X ROL,           \ NXT_HI
  len ROL,               \ TOP_LO
  len 1 + ROL,           \ TOP_HI    (C = bit shifted out)
  sd_sub BCS,
  len 1 + LDA,
  ar 1 + CMP,
  sd_next BCC,           \ TOP < AREG
  sd_sub BNE,
  len LDA,
  ar CMP,
  sd_next BCC,
L: sd_sub
  SEC,
  len LDA,
  ar SBC,
  len STA,
  len 1 + LDA,
  ar 1 + SBC,
  len 1 + STA,
  $100 ,X INC,           \ quotient bit
L: sd_next
  DEY,
  sd_lp BNE,
  pushlen JMP,

ALIGN2
L: p_sdiv  P: -/
  CLC,
ALIGN2                   \ adding a nop
L: p_pmul  P: +*         \ ( u 0 n -- ud ) A = множителят;  -/ ( ud n -- частно остатък ) A = делителят
  PLA,
  31 # AND,
  TAY,
  PLA,
  PLA,
  len STA,
  PLA,
  len 1 + STA,
  TYA,                   \ C не се променя
  _done BEQ,             \ count 0 = no-op
  TSX,
  INX,                   \ $100,x = NXT_LO  $101,x = NXT_HI
  sd_lp BCC,             \ to divide

L: pm_lp
  $100 ,X LDA,
  A LSR,                 \ C = multiplier bit 0
  pm_shift BCC,
  CLC,
  len LDA,
  ar ADC,
  len STA,
  len 1 + LDA,
  ar 1 + ADC,
  len 1 + STA,
L: pm_shift
  len 1 + ROR,           \ 32-bit TOP:NXT shifted right, carry in at len
  len ROR,
  $101 ,X ROR,
  $100 ,X ROR,
  DEY,
  pm_lp BNE,
L: _done
  pushlen JMP,

ALIGN2
L: p_nand  P: NAND
  PLA,
  len STA,
  PLA,
  len 1 + STA,
  PLA,
  len AND,
  $FF # EOR,
  TAY,
  PLA,
  len 1 + AND,
  $FF # EOR,
  wpush JMP,

ALIGN2
L: p_ploop  P: (+LOOP    \ ( n -- )  R: ( граница+$8000 брояч-граница-$8000 );  край при препълване, нагоре или надолу
  rsx LDX,
  CLC,
  PLA,
  0 ,X ADC,
  0 ,X STA,
  PLA,
  1 ,X ADC,
  lp_s JMP,

ALIGN2
L: p_loop  P: (LOOP      \ +1
  rsx LDX,
  0 ,X INC,
  lp_j BNE,
  1 ,X LDA,
  0 # ADC,               \ C = 1 от входа
L: lp_s
  1 ,X STA,
  lp_j BVC,
  rpop JSR,              \ край: маха двете клетки
  rpop JSR,
  pskip JMP,
L: lp_j
  pjump JMP,


\ 2 математика


ALIGN2
L: p_hwb  P: HW>B
  PLA,
  PLA,
  wpush0a JMP,

ALIGN2
L: p_wbb  P: W>BB
  PLA,
  TAY,
  PLA,
  TAX,
  0 # LDA,
  PHA,
  TYA,
  PHA,
  TXA,
  wpush0a JMP,

ALIGN2
L: p_bnn  P: B>NN
  PLA,
  TAY,
  PLA,
  0 # LDA,
  PHA,
  TYA,
  15 # AND,
  PHA,
  TYA,
  A LSR,
  A LSR,
  A LSR,
  A LSR,
  wpush0a JMP,

ALIGN2
L: p_hl  P: ><
  PLA,
  TAX,
  PLA,
  TAY,
  TXA,
  wpush JMP,

ALIGN2
L: p_2m  P: 2-
  CLC,
ALIGN2
L: p_1m  P: 1-
  TSX,                   \ C = 1 при влизане
  INX,
  $100 ,X LDA,
  1 # SBC,
  $100 ,X STA,
  m2_1 BCS,

ALIGN2
L: p_256m  P: 256-
  TSX,                   \ при пряко извикване X не е S
  INX,
  $101 ,X DEC,
L: m2_1
  getw JMP,

ALIGN2
L: p_2mul  P: 2*
  TSX,
  INX,
  $100 ,X ASL,
  $101 ,X ROL,
  getw JMP,

ALIGN2
L: p_zero  P: 0&
  TSX,
  INX,
  0 # LDA,
  $100 ,X STA,
  $101 ,X STA,
  getw JMP,

ALIGN2
L: p_4p  P: 4+
  3 # LDA,
  _plus BNE,

ALIGN2
L: p_2p  P: 2+
  1 # LDA,
L: _plus                 \ carry = 1
  TSX,
  INX,
  $100 ,X ADC,
  $100 ,X STA,
  p2_1 BCC,

ALIGN2
L: p_256p  P: 256+
  TSX,
  INX,
  $101 ,X INC,
L: p2_1
  getw JMP,


ALIGN2
L: p_2div  P: S2/        \ signed
  TSX,
  INX,
  $101 ,X LDA,
  128 # CMP,
$24 C,

ALIGN2
L: p_u2div  P: U2/       \ това е предишното 2/
  CLC,
  TSX,
  INX,
  $101 ,X ROR,
  $100 ,X ROR,
  getw JMP,

ALIGN2
L: p_d2div  P: D2/
  TSX,
  INX,
  $101 ,X LSR,
  $100 ,X ROR,
  INX,
  INX,
  $101 ,X ROR,
  $100 ,X ROR,
  getw JMP,

ALIGN2
L: p_d2mul  P: D2*
  TSX,
  INX,
  INX,
  INX,
  $100 ,X ASL,
  $101 ,X ROL,
  DEX,
  DEX,
  $100 ,X ROL,
  $101 ,X ROL,
  getw JMP,

ALIGN2
L: p_neg  P: NEG
  TSX,                   \ C = 1 при влизане
  INX,
  0 # LDA,
  $100 ,X SBC,
  $100 ,X STA,
  0 # LDA,
  $101 ,X SBC,
  $101 ,X STA,
  getw JMP,

ALIGN2
L: p_not  P: NOT
  TSX,
  INX,
  $100 ,X LDA,
  $FF # EOR,
  $100 ,X STA,
  $101 ,X LDA,
  $FF # EOR,
  $101 ,X STA,
  getw JMP,

ALIGN2
L: p_neq  P: <>
L: p_xor  P: XOR
  PLA,
  len STA,
  PLA,
  len 1 + STA,
  PLA,
  len EOR,
  TAY,
  PLA,
  len 1 + EOR,
  wpush JMP,

ALIGN2
L: p_add  P: +
  PLA,
  len STA,
  PLA,
  len 1 + STA,
  CLC,
  PLA,
  len ADC,
  TAY,
  PLA,
  len 1 + ADC,
  wpush JMP,

ALIGN2
L: p_and  P: AND
  PLA,
  len STA,
  PLA,
  len 1 + STA,
  PLA,
  len AND,
  TAY,
  PLA,
  len 1 + AND,
  wpush JMP,

ALIGN2
L: p_sub  P: -
  TSX,
  do_sub JSR,
  TXS,
  ch LDY,
  wpush JMP,

L: do_sub                \ от 65TOKEN: ( a b ) X = S -> A:ch = a - b, C и V от старшия байт; txs след него маха a и b
  TXA,
  TAY,
  INX,
  INX,
  SEC,
  do_sub1 JSR,
  ch STA,
L: do_sub1
  INX,
  INY,
  $100 ,X LDA,
  $100 ,Y SBC,
  RTS,


\ 3 регистрите


ALIGN2
L: p_ast  P: A!
  PLA,
  ar STA,
  PLA,
  ar 1 + STA,
  getw JMP,

ALIGN2
L: p_ald  P: A@
  ar # LDX,
  _j JMP,

ALIGN2
L: p_rpld  P: RP@
  rsx # LDX,
  _j JMP,

ALIGN2
L: p_rst  P: RP!
  PLA,
  126 # AND,
  128 # ORA,
  rsx STA,
  PLA,
  getw JMP,

ALIGN2
L: p_spld  P: SP@        \ адресът на върха преди SP@ ($0100 при празен стек, кръгов)
  TSX,
  INX,
  TXA,
  TAY,
  1 # LDA,
  wpush JMP,

ALIGN2
L: p_dst  P: SP!         \ SP@ SP! не променя стека
  PLA,
  254 # AND,
  TAX,
  DEX,
  TXS,
  getw JMP,


\ 4 стекът


ALIGN2
L: p_over  P: OVER
  TSX,
  INX,
  INX,
  INX,
  $101 ,X LDA,
  PHA,
  $100 ,X LDA,
  PHA,
  getw JMP,

ALIGN2
L: p_rdrop  P: RDROP
  rpop JSR,
L: _none
  next JMP,

ALIGN2
L: p_rot  P: ROT         \ ( a b c -- b c a )
  TSX,
  TXA,
  TAY,
  _swap JSR,             \ a c b
  TSX,
  TXA,
  TAY,
  _mrot JSR,             \ b c a
  next JMP,

ALIGN2
L: p_mrot  P: -ROT       \ ( a b c -- c a b )
  TSX,
  TXA,
  TAY,
  _mrot JSR,             \ c b a

ALIGN2
L: p_swap  P: SWAP
  TSX,
  TXA,
  TAY,
  _swap JSR,
  next JMP,


\ 5 управление


ALIGN2
L: p_zeqx  P: 0=;
  TSX,
  INX,
  $100 ,X LDA,
  $101 ,X ORA,
  _none BNE,             \ пропада в p_dropx  при top=0

ALIGN2
L: p_dropx  P: DROP;
  PLA,
  PLA,
  pret JMP,

ALIGN2
L: p_1px  P: 1+;
  TSX,
  INX,
  $100 ,X INC,
  px_1 BNE,
  $101 ,X INC,
L: px_1
  pret JMP,


ALIGN2
L: n_execute  N: EXECUTE \ на адрес тос се изпълнява нишка
p_asm 1 + ,

ALIGN2
L: p_pushx  P: PUSH;     \ IP = TOP
  PLA,
  TAY,
  PLA,
  ip 1 + STA,
  getw JMP,

ALIGN2
L: p_asm  P: 4TH>        \ машинният код след командата
  w STY,
  ip 1 + LDA,
  w 1 + STA,
  w () JMP,

ALIGN2
L: p_rdropx  P: RDROP;
  rpop JSR,
  pret JMP,

ALIGN2
L: p_nop  P: NOP
  getw JMP,

ALIGN2
L: p_ex  P: EX           \ IP <-> върхът на R
  rsx LDX,
  0 ,X LDA,
  0 ,X STY,
  TAY,
  1 ,X LDA,
  PHA,
  ip 1 + LDA,
  1 ,X STA,
  PLA,
  ip 1 + STA,
  getw JMP,

ALIGN2
L: p_for  P: (FOR        \ ( n -- ) R: n; скача на NEXT
  PLA,
  TAY,
  PLA,
  rpush JSR,
  pjump JMP,


\ 6 логика


ALIGN2
L: p_0less  P: 0<
  PLA,
  PLA,
  A ASL,
L: carry_f               \ C = 1 -> връх = -1, иначе 0
  0 # LDA,
  0 # SBC,
  $FF # EOR,
  TAY,
  wpush JMP,

ALIGN2
L: p_less  P: <          \ ( a b -- f ) със знак, вярно и при препълване
  TSX,
  do_sub JSR,
  TXS,
  le_1 BVC,              \ txs не пипа флаговете
  $80 # EOR,             \ препълване: знакът е обърнат
L: le_1
  A ASL,
  carry_f JMP,

ALIGN2
L: p_equ  P: =
  TSX,
  do_sub JSR,
  TXS,
  ch ORA,
  1 # CMP,               \ C = 1, ако не е 0
  carry_nf JMP,

ALIGN2
L: p_uless  P: U<
  PLA,
  len STA,
  PLA,
  len 1 + STA,
  PLA,
  len CMP,
  PLA,
  len 1 + SBC,
L: carry_nf
  0 # LDA,
  0 # SBC,               \ C = 0 (по-малко) -> $FF
  TAY,
  wpush JMP,

ALIGN2
L: p_zeq  P: 0=
  PLA,
  len STA,
  PLA,
  len ORA,
  1 # CMP,               \ C = 1, ако не е 0
  carry_nf JMP,


\ 7 паметта


L: pop3                  \ връх -> len, b -> t2, a -> t1  (за (CMOVE, MPUSH и S=)
  TSX,
  getmthd JSR,
  nipay JSR,
  len STY,
  len 1 + STA,
  nipay JSR,
  t2 STY,
  t2 1 + STA,
  nipay JSR,
  t1 STY,
  t1 1 + STA,
  TXS,
  len 1 + LDX,           \ брой страници (за dec / bne)
  0 # LDY,
  jmpa JMP,

ALIGN2
L: p_cmove  P: (CMOVE    \ ( от към n -- )
  pop3 JSR,
  TXA,
  len ORA,
  cm_end BEQ,
  len LDA,
  cm_lpz2 BEQ,           \ y = 0
L: cm_lpz
  t1 # LDX,
  ldat JSR,
  t2 # LDX,
  stat JSR,
  len DEC,
  cm_lpz BNE,
L: cm_lpz2
  len 1 + LDX,
  cm_end BEQ,
L: cm_lp
  t1 )Y LDA,
  t2 )Y STA,
  INY,
  cm_lp BNE,
  t1 1 + INC,
  t2 1 + INC,
  DEX,
  cm_lp BNE,
L: cm_end
  mp_end JMP,

ALIGN2
L: p_seq  P: S=          \ ( a1 a2 n -- n' | 0 )  n' = оставащите байтове от първата разлика
  pop3 JSR,
  TXA,
  len ORA,
  sq_end BEQ,
  len LDA,
  sq_lpz2 BEQ,           \ y = 0
L: sq_lpz
  t1 )Y LDA,
  t2 )Y CMP,
  sq_end BNE,
  t1 # LDX,
  inrz JSR,
  t2 # LDX,
  inrz JSR,
  len DEC,
  sq_lpz BNE,
L: sq_lpz2
  len 1 + LDX,
  sq_end BEQ,
L: sq_lp
  t1 )Y LDA,
  t2 )Y CMP,
  sq_no BNE,
  INY,
  sq_lp BNE,
  t1 1 + INC,
  t2 1 + INC,
  len 1 + DEC,
  sq_lp BNE,
L: sq_end
  pushlen JMP,
L: sq_no
  TYA,
  sq_end BEQ,
  len 1 + DEC,           \ n' = 256*страници - y
  255 # EOR,
  TAY,
  INY,
  len STY,
  sq_end BNE,

ALIGN2
L: p_mpush  P: MPUSH     \ ( от към n -- към-n ): копира n байта под „към“
  pop3 JSR,
  TXA,
  len ORA,
  mp_end BEQ,
  TXA,
  CLC,
  t1 1 + ADC,
  t1 1 + STA,            \ t1 = от + 256*страници
  len LDY,
  mp_pg BEQ,
  INX,
  SEC,
  t2 LDA,
  len SBC,
  t2 STA,
  mp_2 BCS,
  t2 1 + DEC,
  mp_2 BCC,

L: mp_pg
  t1 1 + DEC,
  t2 1 + DEC,
L: mp_2
  DEY,
  t1 )Y LDA,
  t2 )Y STA,
  TYA,
  mp_2 BNE,
  DEX,
  mp_pg BNE,
L: mp_end                \ връх = t2
  t2 LDY,
  t2 1 + LDA,
  wpush JMP,

ALIGN2
L: p_psto  P: +!
  PLA,
  len STA,
  PLA,
  len 1 + STA,
  CLC,
  0 # LDY,
  PLA,
  len )Y ADC,
  len )Y STA,
  INY,
  PLA,
  len )Y ADC,
  len )Y STA,
  next JMP,

ALIGN2
L: n_swapst  N: swap!    \ ( адрес w -- ) и излиза
p_swap 1 + , p_retcode 1 + ,

ALIGN2
L: p_st  P: !
  CLC,

ALIGN2
L: p_cst  P: C!
  PLA,
  len STA,
  PLA,
  len 1 + STA,
  0 # LDY,
  PLA,
  len )Y STA,
  PLA,
  _cst BCS,
  INY,
  len )Y STA,
L: _cst
  next JMP,



ALIGN2
L: p_castp  P: C!A+
  ar # LDX,
  _crstp BNE,

ALIGN2
L: p_crstp  P: C!R+
  rsx LDX,
L: _crstp
  PLA,
  stat JSR,
  PLA,
  getw JMP,

ALIGN2
L: p_popstx  P: POP!;    \ [снетия връх на R] = TOP, DROP, излиза
  rpop JSR,
  t1 1 + STA,
  t1 STY,
  0 # LDY,
  PLA,
  t1 )Y STA,
  INY,
  PLA,
  t1 )Y STA,
  pret JMP,


ALIGN2
L: p_ldsta  P: @!A
  PLA,
  len STA,
  PLA,
  len 1 + STA,
  1 # LDY,
  ar )Y LDA,
  PHA,
  len 1 + LDA,
  ar )Y STA,
  DEY,
  ar )Y LDA,
  PHA,
  len LDA,
  ar )Y STA,
  next JMP,

ALIGN2
L: p_wstr  P: STR        \ ( a -- a+2 [a] )
  CLC,

ALIGN2
L: p_cstr  P: CSTR       \ ( a -- a+1 c )
  len # LDX,
  PLA,
  0 ,X STA,
  PLA,
  1 ,X STA,
  bwq JSR,
  str_1 BCC,
  TAY,
  0 # LDA,
L: str_1                 \ ( -- len A:Y )
  ch STA,
  1 ,X LDA,
  PHA,
  0 ,X LDA,
  PHA,
  ch LDA,
  wpush JMP,


\ 8 изпълнявани от компилатора  (IP = ip+1:Y сочи клетката след командата)


ALIGN2
L: p_rhook  P: (#>R      \ RHOOK
  _lit JSR,
  rpush JSR,
  next JMP,

ALIGN2
L: p_lit  P: (#          \ литерал
  _lit JSR,
  wpush JMP,

ALIGN2
L: p_var3  P: (V3
  TYA,
  CLC,
  4 # ADC,
  TAY,
  v3_1 BCC,
  ip 1 + INC,
L: v3_1

ALIGN2
L: p_var  P: (V1         \ TOP = IP, излиза
  ip 1 + LDA,
  PHA,
  TYA,
  PHA,
  pret JMP,

ALIGN2
L: p_cons  P: (@;        \ TOP = [IP], излиза  ldd
  INY,
  ip )Y LDA,
  PHA,
  DEY,
  ip )Y LDA,
  PHA,
  pret JMP,

ALIGN2
L: p_postx  P: (|        \ вика нишката с адрес [IP]
  ip )Y LDA,
  TAX,
  INY,
  ip )Y LDA,
  INY,
  po_1 BNE,
  ip 1 + INC,
L: po_1
  nest JMP,

ALIGN2
L: p_setpnt  P: (.!;     \ [IP+2] = снетия връх на R, излиза
  t1 STY,
  ip 1 + LDA,
  t1 1 + STA,
  rpop JSR,
  PHA,
  TYA,
  2 # LDY,
  t1 )Y STA,
  PLA,
  INY,
  t1 )Y STA,
  pret JMP,

ALIGN2
L: p_setvar  P: (V!;     \ [IP+2] = TOP, DROP, излиза dropx
  t1 STY,
  ip 1 + LDA,
  t1 1 + STA,
  2 # LDY,
  PLA,
  t1 )Y STA,
  INY,
  PLA,
  t1 )Y STA,
  pret JMP,

ALIGN2
L: p_pars  P: (PARS      \ ( знак край остатък -- начало дължина остатък' )
  PLA,
  len STA,
  PLA,
  len 1 + STA,
  SEC,
  PLA,
  len SBC,
  t1 STA,
  PLA,
  len 1 + SBC,
  t1 1 + STA,            \ t1 = край - остатък
  PLA,
  ch STA,                \ знакът
  PLA,

  0 # LDY,
  ch LDA,
  32 # CMP,
  pa_tok BNE,
L: pa_sp                 \ интервал: прескача водещите
  len LDA,
  len 1 + ORA,
  pa_tok BEQ,
  t1 )Y LDA,
  32 # CMP,
  pa_tok BNE,
  pa_adv JSR,
  pa_sp JMP,
L: pa_tok
  t1 1 + LDA,            \ начало
  PHA,
  t1 LDA,
  PHA,
L: pa_lp
  len LDA,
  len 1 + ORA,
  pa_end BEQ,
  t1 )Y LDA,
  ch CMP,
  pa_del BEQ,
  pa_adv JSR,
  pa_lp JMP,
L: pa_del                \ разделителят: преминава го в остатъка
  dect JSR,
L: pa_end
  TSX,                   \ $101,x = началото
  INX,
  SEC,
  t1 LDA,
  $100 ,X SBC,
  TAY,
  t1 1 + LDA,
  $101 ,X SBC,
  PHA,                   \ дължина
  TYA,
  PHA,
  pushlen JMP,           \ остатък'

ALIGN2
L: p_tary  P: (TARY      \ TOP = IP + 10*TOP, излиза
  TSX,
  INX,
  $100 ,X ASL,
  $101 ,X ROL,

ALIGN2
L: p_5ary  P: (5ARY      \ TOP = IP + 5*TOP, излиза
  TSX,                   \ ip += връх, после + 4*връх
  INX,
  CLC,
  $100 ,X LDA,
  ipy ADC,
  ipy STA,
  $101 ,X LDA,
  ip 1 + ADC,
  ip 1 + STA,

ALIGN2
L: p_lary  P: (LARY      \ TOP = IP + 4*TOP, излиза
  TSX,
  INX,
  $100 ,X ASL,
  $101 ,X ROL,

ALIGN2
L: p_wary  P: (WARY      \ TOP = IP + 2*TOP, излиза
  TSX,
  INX,
  $100 ,X ASL,
  $101 ,X ROL,

ALIGN2
L: p_bary  P: (BARY      \ TOP = IP + TOP, излиза
  CLC,
  PLA,
  ipy ADC,
  TAY,
  PLA,
  ip 1 + ADC,
  PHA,
  TYA,
  PHA,
  pret JMP,

ALIGN2
L: p_plsx  P: (@+;
  CLC,
  PLA,
  ip )Y ADC,
  TAX,
  INY,
  PLA,
  ip )Y ADC,
  PHA,
  TXA,
  PHA,
  pret JMP,

ALIGN2
L: p_andx  P: (@&;
  PLA,
  ip )Y AND,
  TAX,
  INY,
  PLA,
  ip )Y AND,
  PHA,
  TXA,
  PHA,
  pret JMP,


\ 9 управляващи


ALIGN2
L: p_abort  P: ABORT     \ празен стек с данни, после QUIT
  $FF # LDX,
  TXS,

ALIGN2
L: p_quit  P: QUIT       \ празен R стек, IP = нишката от quitv
  ds0 # LDX,
  rsx STX,
  0 # LDA,               \ и празен локален стек
  ls STA,
  lstop # LDA,
  ls 1 + STA,
  quitv 1 + LDA,
  ip 1 + STA,
  quitv LDY,
  getw JMP,


\ 16 локални променливи (local.f): рамка в локалния стек, отгоре надолу
\ ret_adr  old_lp  p1 p2 .. pn  l1 l2 .. lm  [LALLOT ...]      lp = adr(old_lp) - 256, k-тото име е на (lp),256-2k
\ в R на мястото на адреса за връщане остава unpar: всички изходи минават през него

ALIGN2
L: unpar p_unpar 1 + ,
L: p_unpar               \ маха рамката: ip = ret_adr, ls = adr(ret_adr) + 2, lp = old_lp
  lp 1 + INC,
  2 # LDY,
  lp )Y LDA,
  ipy STA,
  INY,
  lp )Y LDA,
  ip 1 + STA,
  CLC,
  lp LDA,
  4 # ADC,
  ls STA,
  lp 1 + LDA,
  0 # ADC,
  ls 1 + STA,
  0 # LDY,
  lp )Y LDA,
  TAX,
  INY,
  lp )Y LDA,
  lp 1 + STA,
  lp STX,
  next JMP,

L: lsmsg
108 C, 115 C, 63 C, 10 C, 0 C, \ ls?
L: lsful                 \ препълнен локален стек
  0 # LDX,
L: lsf_1
  lsmsg ,X LDA,
  lsf_2 BEQ,
  t1 STX,
  TAY,
  0 # LDA,
  $F000 JSR,
  t1 LDX,
  INX,
  lsf_1 BNE,
L: lsf_2
  p_abort JMP,

ALIGN2
L: p_par  P: (PAR        \ клетка: 256-2p, 256-2(p+l)  ( p1..pn -- ) прави рамката
  ip )Y LDA,
  t1 STA,
  INY,
  ip )Y LDA,
  t2 STA,
  INY,
  pr_1 BNE,
  ip 1 + INC,
L: pr_1
  ipy STY,
  ls LDA,                \ t3 = adr(old_lp) = ls - 4   (C = 1 при влизане)
  4 # SBC,
  t3 STA,
  ls 1 + LDA,
  0 # SBC,
  t3 1 + STA,
  CLC,                   \ ls = t3 - 2(p+l)
  t3 LDA,
  t2 ADC,
  TAX,
  t3 1 + LDA,
  255 # ADC,
  lsbot # CMP,
  lsful BCC,
  ls STX,
  ls 1 + STA,
  0 # LDY,
  lp LDA,
  t3 )Y STA,
  INY,
  lp 1 + LDA,
  t3 )Y STA,
  INY,
  rsx LDX,               \ ret_adr от R в рамката, на мястото му unpar
  0 ,X LDA,
  t3 )Y STA,
  INY,
  1 ,X LDA,
  t3 )Y STA,
  unpar LO # LDA,
  0 ,X STA,
  unpar HI # LDA,
  1 ,X STA,
  t3 LDA,
  lp STA,
  t3 1 + LDY,
  DEY,
  lp 1 + STY,
  t2 LDY,
  0 # LDA,
L: pr_2                  \ локалните = 0
  t1 CPY,
  pr_3 BEQ,
  lp )Y STA,
  INY,
  pr_2 BNE,
L: pr_3
  t1 LDY,
  pr_5 BEQ,
L: pr_4                  \ параметрите от стека, последният е най-долу
  PLA,
  lp )Y STA,
  INY,
  PLA,
  lp )Y STA,
  INY,
  pr_4 BNE,
L: pr_5
  next JMP,

ALIGN2
L: p_lallot  P: LALLOT   \ ( n -- адрес ) n байта в локалния стек, до края на функцията
  PLA,
  len STA,
  PLA,
  len 1 + STA,
  ls LDA,                \ C = 1 при влизане
  len SBC,
  TAY,
  ls 1 + LDA,
  len 1 + SBC,
  lsful_ BCC,
  lsbot # CMP,
  lsful_ BCC,
  ls STY,
  ls 1 + STA,
  wpush JMP,
L: lsful_
  lsful JMP,

\ 16 LQUAN - имената на func:, по 8 байта: [bcs][bcs][jmp lqc][0]; като при QUAN: xt чете, TO = xt-2 записва, AT = xt-4 адрес
\ и трите входа отиват в lqc, а кое име и какво да се прави се вижда от w; k-тото (от 0) е xt на LQ1 + 8k
ALIGN2
L: lq
$B0 C, 2 C, $B0 C, 0 C,
L: p_lq1  P: LQ1
$4C C,
lqc ,
0 C,
$B0 C, 2 C, $B0 C, 0 C,
L: p_lq2  P: LQ2
$4C C,
lqc ,
0 C,
$B0 C, 2 C, $B0 C, 0 C,
L: p_lq3  P: LQ3
$4C C,
lqc ,
0 C,
$B0 C, 2 C, $B0 C, 0 C, $4C C,
lqc ,
0 C,
$B0 C, 2 C, $B0 C, 0 C, $4C C,
lqc ,
0 C,
$B0 C, 2 C, $B0 C, 0 C, $4C C,
lqc ,
0 C,
$B0 C, 2 C, $B0 C, 0 C, $4C C,
lqc ,
0 C,
$B0 C, 2 C, $B0 C, 0 C, $4C C,
lqc ,
0 C,
$B0 C, 2 C, $B0 C, 0 C, $4C C,
lqc ,
0 C,
$B0 C, 2 C, $B0 C, 0 C, $4C C,
lqc ,
0 C,
$B0 C, 2 C, $B0 C, 0 C, $4C C,
lqc ,
0 C,
$B0 C, 2 C, $B0 C, 0 C, $4C C,
lqc ,
0 C,
$B0 C, 2 C, $B0 C, 0 C, $4C C,
lqc ,
0 C,
$B0 C, 2 C, $B0 C, 0 C, $4C C,
lqc ,
0 C,
$B0 C, 2 C, $B0 C, 0 C, $4C C,
lqc ,
0 C,
$B0 C, 2 C, $B0 C, 0 C, $4C C,
lqc ,
0 C,
L: lqc                   \ C = 1 при влизане;  w - lq = 8k+4 чете, 8k+2 записва, 8k адрес
  w LDA,
  lq LO # SBC,
  A LSR,
  A LSR,
  $FF # EOR,
  TAY,                   \ четене: 254-2k, иначе 255-2k
  lq_st BCS,
  A LSR,
  lq_ad BCS,
  lp )Y LDA,
  TAX,
  INY,
  lp )Y LDA,
  wpushax JMP,
L: lq_st
  DEY,
  PLA,
  lp )Y STA,
  INY,
  PLA,
  lp )Y STA,
  next JMP,
L: lq_ad
  DEY,
  TYA,
  CLC,
  lp ADC,
  TAY,
  lp 1 + LDA,
  0 # ADC,
  wpush JMP,


\ 11 търсене


ALIGN2
L: n_digs  N: DIGS       \ ( -- адрес ) цифрите: стойността е номерът на знака, основите са до 128
p_var 1 + ,
$30 C, $31 C, $32 C, $33 C, $34 C, $35 C, $36 C, $37 C, $38 C, $39 C, \ 0-9 = 0-9
$41 C, $42 C, $43 C, $44 C, $45 C, $46 C, $47 C, $48 C, $49 C, $4A C, $4B C, $4C C, $4D C, $4E C, $4F C, $50 C, \ A-Z = 10-35
$51 C, $52 C, $53 C, $54 C, $55 C, $56 C, $57 C, $58 C, $59 C, $5A C,
$61 C, $62 C, $63 C, $64 C, $65 C, $66 C, $67 C, $68 C, $69 C, $6A C, $6B C, $6C C, $6D C, $6E C, $6F C, $70 C, \ a-z = 36-61
$71 C, $72 C, $73 C, $74 C, $75 C, $76 C, $77 C, $78 C, $79 C, $7A C,
$C0 C, $C1 C, $C2 C, $C3 C, $C4 C, $C5 C, $C6 C, $C7 C, $C8 C, $C9 C, $CA C, $CB C, $CC C, $CD C, $CE C, $CF C, \ А-Я (cp1251) = 62-93
$D0 C, $D1 C, $D2 C, $D3 C, $D4 C, $D5 C, $D6 C, $D7 C, $D8 C, $D9 C, $DA C, $DB C, $DC C, $DD C, $DE C, $DF C,
$E0 C, $E1 C, $E2 C, $E3 C, $E4 C, $E5 C, $E6 C, $E7 C, $E8 C, $E9 C, $EA C, $EB C, $EC C, $ED C, $EE C, $EF C, \ а-я = 94-125
$F0 C, $F1 C, $F2 C, $F3 C, $F4 C, $F5 C, $F6 C, $F7 C, $F8 C, $F9 C, $FA C, $FB C, $FC C, $FD C, $FE C, $FF C,
$26 C, $2A C,            \ & * = 126-127

ALIGN2
L: p_bscan  P: BSCAN     \ ( адрес n байт -- номер|-1 )
  _scan_ini JSR,
  ldat JSR,
  t3 CMP,
  RTS,

L: _scan_ini
  TSX,
  getmthd JSR,           \ metod
  nipay JSR,
  t3 STY,
  t3 1 + STA,            \ t3 = търсеното
  0 # LDA,
  len STA,               \ номерът
  len 1 + STA,
  nipay JSR,
  t2 STY,
  t2 1 + STA,            \ t2 = n
  nipay JSR,
  t1 STY,
  t1 1 + STA,            \ t1 = адрес
  TXS,
  t1 # LDX,
  ws_l JMP,

ALIGN2
L: p_wscan  P: WSCAN     \ ( адрес n дума -- номер|-1 )
  _scan_ini JSR,
  ldd JSR,
  t3 CPY,
  _ws1 BNE,
  t3 1 + CMP,
L: _ws1
  RTS,

L: ws_n                  \ t1 вече е преместен от метода
  len INC,
  ws_3 BNE,
  len 1 + INC,
L: ws_3
  t2 LDA,
  ws_4 BNE,
  t2 1 + DEC,
L: ws_4
  t2 DEC,
L: ws_l
  t2 LDA,
  t2 1 + ORA,
  bs_no BEQ,
  jmpa JSR,              \ call method
  ws_n BNE,
  bs_ok BEQ,
L: bs_no
  $FF # LDA,
  len STA,
  len 1 + STA,
L: bs_ok
  pushlen JMP,


\ 12 вход и изход (BIOS на host.py вместо BIOS / DOS на PC)

ALIGN2
L: p_be  P: BE           \ ( знак -- )
  PLA,
  TAY,
  PLA,
  0 # LDA,
  $F000 JSR,
  next JMP,

ALIGN2
L: p_bk  P: BK           \ ( -- знак )
  $F004 JSR,
  wpush0y JMP,

ALIGN2
L: p_incl  P: (INCL      \ ( брой+име -- 0 | 1 )   BIOS в block.f и egga.f копира тези 10 байта
  PLA,
  TAY,
  PLA,
  $F008 JSR,
  wpush JMP,

ALIGN2
L: p_bacc  P: (BACC      \ ( буфер -- дължина | -1 )  буфер = [MAX:1][LEN:1][DATA: до 254]
  PLA,
  TAY,
  PLA,
  $F00C JSR,
  wpush JMP,


\ 15 речникът: вход [xt][брояч][дължина][знаци], расте надолу; край = дължина 0


L: _fnd_ini              \ C = 0: FNDC FNDN - търсене при компилиране, само то се брои
  dn LDA,
  fi_1 BCC,
  0 # LDA,               \ FND WFND: стъпка 0
L: fi_1
  t3 STA,
  TSX,
  getmthd JSR,           \ metod
  nipay JSR,
  len STY,
  len 1 + STA,           \ len = входът
  nipay JSR,
  TXS,
  t2 STY,
  t2 1 + STA,            \ t2 = името (целта)
  fd_lp JMP,             \ C = 0: най-новата дума се подминава

ALIGN2
L: p_fndc  P: FNDC       \ ( брой+име речник -- вход 1 | брой+име 0 )  търси ИМЕ` без най-новата дума
  CLC,
  _fnd_ini JSR,
  SEC,
  1 # SBC,               \ дължината без `
  t2 )Y CMP,
  fd_r BNE,
  ch LDY,                \ и ` се сравнява: WORD го слага след думата
  fd_c BNE,

ALIGN2
L: p_fndn  P: FNDN       \ ( брой+име речник -- вход 1 | брой+име 0 )  като FND, но без най-новата дума
  CLC,

ALIGN2
L: p_fnd  P: FND         \ ( брой+име речник -- вход 1 | брой+име 0 )
  _fnd_ini JSR,
  t2 )Y CMP,             \ сравнява дължината
  fd_r BNE,              \ Z = 0 -> не е
  TAY,                   \ сравнява дължина байта отзад напред
L: fd_c
  t2 )Y LDA,
  t1 )Y CMP,
  fd_r BNE,              \ Z = 0 -> не е
  DEY,
  fd_c BNE,
L: fd_r
  RTS,

L: fd_nx                 \ стъпка: len += дължината + 5
  ch LDA,
  CLC,
  5 # ADC,
  len ADC,
  len STA,
  fd_n1 BCC,
  len 1 + INC,
L: fd_n1
  SEC,
L: fd_lp                 \ len = входът;  C = 0: само стъпка, без сравняване
  4 # LDY,
  len )Y LDA,
  fd_no BEQ,
  ch STA,
  fd_nx BCC,
  len LDA,
  3 # ADC,               \ C = 1: t1 = len + 4 = [дължина][знаци]
  t1 STA,
  len 1 + LDA,
  0 # ADC,
  t1 1 + STA,
  0 # LDY,
  ch LDA,
  jmpa JSR,              \ call method
  fd_nx BNE,
  2 # LDY,               \ намерен: броячът += стъпката
  t3 LDA,
  CLC,
  len )Y ADC,
  len )Y STA,
  INY,
  0 # LDA,
  len )Y ADC,
  len )Y STA,
  len 1 + LDA,
  PHA,
  len LDA,
  PHA,
  1 # LDA,
  wpush0a JMP,

L: fd_no
  t2 1 + LDA,            \ името / xt обратно в стека
  PHA,
  t2 LDA,
  PHA,
  0 # LDA,
  wpush0a JMP,

ALIGN2
L: p_wfnd  P: WFND       \ ( xt речник -- вход 1 | xt 0 )
  _fnd_ini JSR,
  2 # LDY,               \ сравнява 2 байта отзад напред
L: wf_c
  DEY,
  t2 ,Y LDA,             \ xt е в t2 (не е адрес)
  len )Y CMP,
  wf_e BNE,
  TYA,
  wf_c BNE,
L: wf_e
  RTS,


\ helpers


L: rpop                  \ връща  A:Y
  rsx LDX,
  1 ,X LDA,
  0 ,X LDY,
  INX,
  INX,
  rph2 BMI,
  128 # LDX,
L: rph2
  rsx STX,
  RTS,

L: _mrot                 \ X = Y = S: върхът <-> третата клетка
  INX,
  INX,
L: _swap                 \ върхът <-> втората
  INX,
  INX,
  _sw_b JSR,             \ два байта
L: _sw_b                 \ един байт
  INX,
  INY,
  $100 ,X LDA,
  PHA,
  $100 ,Y LDA,
  $100 ,X STA,
  PLA,
  $100 ,Y STA,
  RTS,

L: bwq
  ldat BCS,
L: ldd
  ldat JSR,
  TAY,
L: ldat
  0 X) LDA,
L: inrz
  0 ,X INC,
  inr2 BNE,
  1 ,X INC,
L: inr2
  RTS,

L: stat
  0 X) STA,              \ store byte indirect
  inrz JMP,

L: pa_adv                \ t1++, len--
  t1 INC,
  dect BNE,
  t1 1 + INC,
L: dect
  len # LDX,
L: decr
  0 ,X LDA,
  _dec BNE,
  1 ,X DEC,
L: _dec
  0 ,X DEC,
  RTS,

L: pcpush
  ip 1 + LDA,
L: rpush                 \ приема  A:Y
  rsx LDX,
  DEX,
  DEX,
  rph1 BMI,
  254 # LDX,
L: rph1
  1 ,X STA,
  0 ,X STY,
  rsx STX,
  RTS,

L: nipay
  INX,
  $100 ,X LDY,
  INX,
  $100 ,X LDA,
  RTS,

L: getmthd
  nipay JSR,
  w 1 + STA,
  INY,
  _incw BNE,
  w 1 + INC,
L: _incw
  w STY,                 \ metod
  RTS,

L: _lit
  ip )Y LDA,
  PHA,
  INY,
  ip )Y LDA,
  TAX,
  INY,
  lit_1 BNE,
  ip 1 + INC,
L: lit_1
  ipy STY,
  PLA,
  TAY,
  TXA,
  RTS,

ALIGN2
L: forth                 \ тук почва образът от xc65.py
