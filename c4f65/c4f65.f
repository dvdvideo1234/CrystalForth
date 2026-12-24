\ c4f65.f - направен от c4f65.src със src2f.py; промените се правят в c4f65.src

\ c4f65.src  --  ядрото на c4f (CrystalForth, 8086) на 6502 / W65C02

\ моделът е като в c4f: пряка нишка; клетка с нечетен xt = машинен код на адрес xt-1,
\ с четен xt = нишка (вложено извикване).  Примитивите започват на четен адрес (align).
\ регистри (нулевата страница):  tos = TOP (върхът на стека с данни), w = W, wa = WA, ar = AR (A)
\ IP = ip+1 : ipy -- ip (младшият байт) е винаги 0, ipy е отместването;  в примитивите Y = ipy при влизане
\ R стекът: нулевата страница $80..$FF, кръгов, расте надолу; указателят е в rsx (връх = 0,x / 1,x)
\ стекът с данни: апаратният стек на 6502 ($0100-$01FF); при PUSH първо старшият байт, после младшият
\ (tsx / inx -> NOS = $100,x / $101,x);  при влизане в примитив C = 1 (от нечетния xt)
\ вход и изход: BIOS на host.py (JSR $F000 EMIT, $F004 KEY, $F008 INCLUDE, $F00C BACCEPT)
\ името на всеки примитив в речника е в коментара „=: ИМЕ“ (оттам го чете xc65.py)

$02 =L tos
$04 =L rsx               \ save pointer to R-стек stack
$05 =L ip                \ ip.lo :=0
$07 =L ipy               \ ipy = ip.offset  / PC = (IP.HI:iny)
$08 =L ch
$0A =L w
$0C =L wa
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
L: p_ldexec  P: @EXEC    \ ; @
  _ldat JSR,

ALIGN2
L: p_exec  P: EXEC
  TSX,
  dodrop JSR,
  TXS,
  ch LDX,
  ch LSR,                \ C = нечетен xt
  ipy LDY,
  nx_1 JMP,

ALIGN2
L: p_crldp  P: C@R+
  rsx LDX,
L: _cldp
  ldat JSR,
L: wpush0a               \ TOP = 0:A
  TAY,
L: wpush0y               \ TOP = 0:Y
  0 # LDA,
L: wpush                 \ стария TOP -> стека, TOP = A:Y (A = старши)
  TAX,
L: wpushxy
  tos 1 + LDA,
  PHA,
  tos LDA,
  PHA,
L: topstor
  tos STY,
  tos 1 + STX,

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

ALIGN2
L: p_2drop  P: 2DROP
  PLA,
  PLA,

ALIGN2
L: p_drop  P: DROP
L: pdrop                 \ TOP = снетия NOS
  PLA,
  tos STA,
  PLA,
  tos 1 + STA,
  next JMP,

ALIGN2
L: p_nip  P: NIP
L: pnip
  PLA,
  PLA,
  next JMP,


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
  TAX,
  tos 1 + LDA,
  PHA,
  tos LDA,
  PHA,
  tos STY,
  tos 1 + STX,

ALIGN2
L: p_ret  P: (X
L: pret                  \ ip = снетия връх на R
  rpop JSR,
  ip 1 + STA,
  getw JMP,

ALIGN2
L: p_ifq  P: (IF?
  tos 1 + LDA,
  ch STA,
  tos LDA,
  _if BCS,

ALIGN2
L: p_if  P: (IF
  TSX,
  dodrop JSR,
  TXS,
L: _if
  ch ORA,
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
  tos LDA,
  ifm_1 BNE,
  tos 1 + DEC,
L: ifm_1
  tos DEC,
L: p_mif  P: (-IF
  tos 1 + LDA,
  pjump BPL,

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
  tos 1 + LDA,
  tos ORA,
  _none2 BEQ,
ALIGN2
L: p_dup  P: DUP
  tos LDY,
  tos 1 + LDA,
  wpush JMP,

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
  tos 1 + LDA,
  tos LDY,
  rpush JSR,
  pdrop JMP,

ALIGN2
L: p_k  P: K             \ 256-6
  rsx LDX,
  251 # CPX,
  _other_k BCS,
  5 # LDY,
  rsx )Y LDA,
  TAX,
  DEY,
  rsx )Y LDA,
  TAY,
  wpushxy JMP,

L: _other_k
  INX,
  INX,
  _k BMI,
  128 # LDX,
L: _k
  _j0 BCS,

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
  tos LDA,
  stat JSR,
  tos 1 + LDA,
  stat JSR,
  pdrop JMP,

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
  tos # LDX,
  ldat JSR,
  SEC,
  tos ADC,
  254 # AND,
  tos STA,
  as_1 BCC,
  1 ,X INC,
L: as_1

ALIGN2
L: p_xr  P: XR
  rsx LDX,
  tos LDY,
  0 ,X LDA,
  tos STA,
  0 ,X STY,
  tos 1 + LDY,
  1 ,X LDA,
  tos 1 + STA,
  1 ,X STY,
  next JMP,

ALIGN2
L: p_plavg  P: +2/
  CLC,
  TSX,
  INX,
  tos LDA,
  $100 ,X ADC,
  $100 ,X STA,
  tos STA,
  tos 1 + LDA,
  $101 ,X ADC,
  $101 ,X STA,
  A ROR,
  tos 1 + STA,
  tos ROR,
  next JMP,

L: sd_lp                 \ divide loop
  $100 ,X ASL,           \ NXT_LO
  $101 ,X ROL,           \ NXT_HI
  tos ROL,               \ TOP_LO
  tos 1 + ROL,           \ TOP_HI    (C = bit shifted out)
  sd_sub BCS,
  tos 1 + LDA,
  ar 1 + CMP,
  sd_next BCC,           \ TOP < AREG
  sd_sub BNE,
  tos LDA,
  ar CMP,
  sd_next BCC,
L: sd_sub
  SEC,
  tos LDA,
  ar SBC,
  tos STA,
  tos 1 + LDA,
  ar 1 + SBC,
  tos 1 + STA,
  $100 ,X INC,           \ quotient bit
L: sd_next
  DEY,
  sd_lp BNE,
  next JMP,

ALIGN2
L: p_sdiv  P: -/
  CLC,
ALIGN2                   \ adding a nop
L: p_pmul  P: +*         \ ( u 0 n -- ud ) A = множителят;  -/ ( ud n -- частно остатък ) A = делителят
  tos LDA,
  31 # AND,
  TAY,
  PLA,
  tos STA,
  PLA,
  tos 1 + STA,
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
  tos LDA,
  ar ADC,
  tos STA,
  tos 1 + LDA,
  ar 1 + ADC,
  tos 1 + STA,
L: pm_shift
  tos 1 + ROR,           \ 32-bit TOP:NXT shifted right, carry in at tos
  tos ROR,
  $101 ,X ROR,
  $100 ,X ROR,
  DEY,
  pm_lp BNE,
L: _done
  next JMP,

ALIGN2
L: p_nand  P: NAND
  PLA,
  tos AND,
  $FF # EOR,
  tos STA,
  PLA,
  tos 1 + AND,
  $FF # EOR,
  tos 1 + STA,
  getw JMP,


\ 2 математика


ALIGN2
L: p_hwb  P: HW>B
  tos 1 + LDY,
  0 # LDX,
  topstor JMP,

ALIGN2
L: p_wbb  P: W>BB
  0 # LDX,
  tos 1 + LDA,
  tos 1 + STX,
  wpush0a JMP,

ALIGN2
L: p_bnn  P: B>NN
  0 # LDY,
  tos 1 + STY,
  tos LDA,
  TAY,
  15 # AND,
  tos STA,
  TYA,
  A LSR,
  A LSR,
  A LSR,
  A LSR,
  wpush0a JMP,

ALIGN2
L: p_hl  P: ><
  tos 1 + LDY,
  tos LDX,
  topstor JMP,

ALIGN2
L: p_2m  P: 2-
  dect JSR,

ALIGN2
L: p_1m  P: 1-
  dect JSR,
  getw JMP,

ALIGN2
L: p_2mul  P: 2*
  tos ASL,
  tos 1 + ROL,
  getw JMP,

ALIGN2
L: p_zero  P: 0&
  0 # LDA,
  tos STA,
  tos 1 + STA,
  getw JMP,

ALIGN2
L: p_4p  P: 4+
  3 # LDA,
  _plus BNE,

ALIGN2
L: p_2p  P: 2+
  1 # LDA,
L: _plus                 \ carry = 1
  tos ADC,
  tos STA,
  p2_1 BCC,
L: p_256p  P: 256+
  tos 1 + INC,
L: p2_1
  getw JMP,


ALIGN2
L: p_2div  P: S2/        \ signed
  tos 1 + LDA,
  128 # CMP,
  NOP,
$24 C,

ALIGN2
L: p_u2div  P: U2/       \ това е предишното 2/
  CLC,
  tos 1 + ROR,
  tos ROR,
  getw JMP,

ALIGN2
L: p_d2div  P: D2/
  tos 1 + LSR,
  tos ROR,
  TSX,
  INX,
  $101 ,X ROR,
  $100 ,X ROR,
  getw JMP,

ALIGN2
L: p_d2mul  P: D2*
  TSX,
  INX,
  $100 ,X ASL,
  $101 ,X ROL,
  tos ROL,
  tos 1 + ROL,
  getw JMP,

ALIGN2
L: p_neg  P: NEG
  dect JSR,              \ -x = NOT (x-1)
ALIGN2
L: p_not  P: NOT
  255 # LDA,
  PHA,
  PHA,
L: p_neq  P: <>
L: p_xor  P: XOR
  PLA,
  tos EOR,
  tos STA,
  PLA,
  tos 1 + EOR,
  tos 1 + STA,
  next JMP,


\ 3 регистрите


ALIGN2
L: p_ast  P: A!
  tos LDA,
  ar STA,
  tos 1 + LDA,
  ar 1 + STA,
  pdrop JMP,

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
  tos LDA,
  126 # AND,
  128 # ORA,
  rsx STA,
  pdrop JMP,

ALIGN2
L: p_spld  P: SP@        \ адресът на NOS ($0100 при празен стек, кръгов)
  TSX,
  INX,
  TXA,
  TAY,
  1 # LDA,
  wpush JMP,

ALIGN2
L: p_dst  P: SP!
  tos LDA,
  254 # AND,
  TAX,
  DEX,
  TXS,
  pdrop JMP,


\ 4 стекът


ALIGN2
L: p_over  P: OVER
  TSX,
  INX,
  $100 ,X LDY,
  $101 ,X LDA,
  wpush JMP,

ALIGN2
L: p_rdrop  P: RDROP
  rpop JSR,
  next JMP,

ALIGN2
L: p_mrot  P: -ROT
  TSX,
  _mrot JSR,

ALIGN2
L: p_swap  P: SWAP
  TSX,
  _swap JSR,
L: _none
  next JMP,


\ 5 управление


ALIGN2
L: p_zeqx  P: 0=;
  tos LDA,
  tos 1 + ORA,
  _none BNE,             \ пропада в p_dropx  при top=0

ALIGN2
L: p_dropx  P: DROP;
  PLA,
  tos STA,
  PLA,
  tos 1 + STA,
  pret JMP,

ALIGN2
L: p_1px  P: 1+;
  tos INC,
  px_1 BNE,
  tos 1 + INC,
L: px_1
  pret JMP,


ALIGN2
L: p_pushx  P: PUSH;     \ IP = TOP
  tos 1 + LDA,
  ip 1 + STA,
  tos LDY,
  PLA,
  tos STA,
  PLA,
  tos 1 + STA,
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
L: calnxt
  PLA,
  TAY,
  PLA,
  retay JSR,
L: p_nop  P: NOP
  next JMP,
L: retay
  PHA,
  TYA,
  PHA,
  RTS,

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
  tos LDY,
  tos 1 + LDA,
  rpush JSR,
  PLA,
  tos STA,
  PLA,
  tos 1 + STA,
  pjump JMP,

ALIGN2
L: p_skipq  P: ?SKIP     \ TOP <> 0 -> нищо;  0 -> DROP и прескача
  tos LDA,
  tos 1 + ORA,
  sq_1 BEQ,
  getw JMP,
L: sq_1
  PLA,
  tos STA,
  PLA,
  tos 1 + STA,
  pskip JMP,


\ 6 логика


ALIGN2
L: p_0less  P: 0<
  tos 1 + LDA,
  A ASL,
L: carry_f               \ C = 1 -> TOP = -1, иначе 0
  0 # LDA,
  0 # SBC,
  $FF # EOR,
  tos STA,
  tos 1 + STA,
  next JMP,

ALIGN2
L: p_uless  P: U<
  PLA,
  tos CMP,
  PLA,
  tos 1 + SBC,
L: carry_nf
  0 # LDA,
  0 # SBC,               \ C = 0 (по-малко) -> $FF
  tos STA,
  tos 1 + STA,
  next JMP,

ALIGN2
L: p_zeq  P: 0=
  tos LDA,
  tos 1 + ORA,
  1 # CMP,               \ C = 1, ако не е 0
  carry_nf JMP,


\ 7 паметта


L: pop3                  \ tos -> cnt, b -> t2, a -> t1  (за CMOVE и S=)
  TSX,
  getmthd JSR,
  nipay JSR,
  t2 STY,
  t2 1 + STA,
  nipay JSR,
  t1 STY,
  t1 1 + STA,
  TXS,
  tos 1 + LDX,           \ брой страници (за dec / bne)
  0 # LDY,
  jmpa JMP,

ALIGN2
L: p_cmove  P: (CMOVE    \ ( от към n -- )
  pop3 JSR,
  TXA,
  tos ORA,
  cm_end BEQ,
  tos LDA,
  cm_lpz2 BEQ,           \ y = 0
L: cm_lpz
  t1 # LDX,
  ldat JSR,
  t2 # LDX,
  stat JSR,
  tos DEC,
  cm_lpz BNE,
L: cm_lpz2
  tos 1 + LDX,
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
  tos ORA,
  sq_end BEQ,
  tos LDA,
  sq_lpz2 BEQ,           \ y = 0
L: sq_lpz
  t1 )Y LDA,
  t2 )Y CMP,
  sq_end BNE,
  t1 # LDX,
  inrz JSR,
  t2 # LDX,
  inrz JSR,
  tos DEC,
  sq_lpz BNE,
L: sq_lpz2
  tos 1 + LDX,
  sq_end BEQ,
L: sq_lp
  t1 )Y LDA,
  t2 )Y CMP,
  sq_no BNE,
  INY,
  sq_lp BNE,
  t1 1 + INC,
  t2 1 + INC,
  tos 1 + DEC,
  sq_lp BNE,
L: sq_end
  next JMP,
L: sq_no
  TYA,
  sq_end BEQ,
  tos 1 + DEC,           \ n' = 256*страници - y
  255 # EOR,
  TAY,
  INY,
  tos STY,
  sq_end BNE,

ALIGN2
L: p_mpush  P: MPUSH     \ ( от към n -- към-n ): копира n байта под „към“
  pop3 JSR,
  TXA,
  tos ORA,
  mp_end BEQ,
  TXA,
  CLC,
  t1 1 + ADC,
  t1 1 + STA,            \ t1 = от + 256*страници
  tos LDY,
  mp_pg BEQ,
  INX,
  SEC,
  t2 LDA,
  tos SBC,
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
L: mp_end
  t2 LDA,
  tos STA,
  t2 1 + LDA,
  tos 1 + STA,
  next JMP,

ALIGN2
L: p_psto  P: +!
  PLA,
  ch STA,
  PLA,
  TAX,
  ch LDA,

L: pinc
  CLC,
  0 # LDY,
  tos )Y ADC,
  tos )Y STA,
  INY,
  TXA,
  tos )Y ADC,
  tos )Y STA,
  pdrop JMP,

ALIGN2
L: p_inc  P: ++
  1 # LDX,
  TXA,
  DEX,
  pinc BEQ,

ALIGN2
L: p_dec  P: --
  255 # LDX,
  TXA,
  pinc BNE,

ALIGN2
L: p_crstp  P: C!R+
  rsx LDX,
  tos LDA,
  stat JSR,
  pdrop JMP,

ALIGN2
L: p_popstx  P: POP!;    \ [снетия връх на R] = TOP, DROP, излиза
  rpop JSR,
L: _popstx
  t1 1 + STA,
  t1 STY,
  0 # LDY,
  tos LDA,
  t1 )Y STA,
  INY,
  tos 1 + LDA,
  t1 )Y STA,
  p_dropx JMP,

ALIGN2
L: n_swapst  N: swap!
p_asm 1 + ,
  PLA,
  TAY,
  PLA,
  _popstx JMP,

ALIGN2                   \ _ldat  p_nop
L: p_ld  P: @
\ jsr   CALNXT
  next 1 - HI # LDA,
  PHA,
  next 1 - LO # LDA,
  PHA,
L: _ldat
  0 # LDY,
  tos )Y LDA,
  TAX,
  INY,
  tos )Y LDA,
  tos 1 + STA,
  tos STX,
  RTS,

ALIGN2
L: p_cld  P: C@
  0 # LDY,
  tos )Y LDA,
  tos STA,
  tos 1 + STY,
  next JMP,

ALIGN2
L: p_ldsta  P: @!A
  0 # LDY,
  ar )Y LDA,
  PHA,
  tos LDA,
  ar )Y STA,
  PLA,
  tos STA,
  INY,
  ar )Y LDA,
  PHA,
  tos 1 + LDA,
  ar )Y STA,
  PLA,
  tos 1 + STA,
  next JMP,

ALIGN2
L: p_wstr  P: STR        \ ( a -- a+2 [a] )
  tos # LDX,
  ldd JSR,
  wpush JMP,

ALIGN2
L: p_cstr  P: CSTR       \ ( a -- a+1 c )
  tos # LDX,
  ldat JSR,
  wpush0a JMP,


\ 8 примитивите на компилатора  (IP = ip+1:Y сочи клетката след командата)


ALIGN2
L: p_rhook  P: (#>R      \ RHOOK
  _lit JSR,
  rpush JSR,
  next JMP,

ALIGN2
L: p_lit  P: (#          \ литерал
  _lit JSR,
  wpushxy JMP,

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
  tos 1 + LDA,
  PHA,
  tos LDA,
  PHA,
  tos STY,
  ip 1 + LDA,
  tos 1 + STA,
  pret JMP,

ALIGN2
L: p_cons  P: (@;        \ TOP = [IP], излиза  ldd
  tos 1 + LDA,
  PHA,
  tos LDA,
  PHA,
  ip )Y LDA,
  tos STA,
  INY,
  ip )Y LDA,
  tos 1 + STA,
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
  tos LDA,
  t1 )Y STA,
  INY,
  tos 1 + LDA,
  t1 )Y STA,
  p_dropx JMP,

ALIGN2
L: n_pars  N: (PARS      \ ( знак край остатък -- начало дължина остатък' )
p_dup 1 + , p_retcode 1 + ,
  TSX,                   \ $101,x = край, $103,x = знак
  do_sub JSR,
  t1 1 + STA,
  ch LDA,
  t1 STA,                \ t1 = край - остатък
  nipay JSR,
  ch STY,                \ знакът
  TXS,                   \ tos = остатък

  0 # LDY,
  ch LDA,
  32 # CMP,
  pa_tok BNE,
L: pa_sp                 \ интервал: прескача водещите
  tos LDA,
  tos 1 + ORA,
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
  tos LDA,
  tos 1 + ORA,
  pa_end BEQ,
  t1 )Y LDA,
  ch CMP,
  pa_del BEQ,
  pa_adv JSR,
  pa_lp JMP,
L: pa_del                \ разделителят: преминава го в остатъка
  dect JSR,
L: pa_end
  TSX,
  INX,                   \ $100,x = началото
  SEC,
  t1 LDA,
  $100 ,X SBC,
  TAY,
  t1 1 + LDA,
  $101 ,X SBC,
  PHA,                   \ дължина
  TYA,
  PHA,
\ sta   tos+1         ; остатък'
  next JMP,

ALIGN2
L: p_tary  P: (TARY      \ TOP = IP + 10*TOP, излиза
  tos ASL,
  tos 1 + ROL,
L: p_5ary  P: (5ARY      \ TOP = IP + 5*TOP, излиза
  addind JSR,
ALIGN2
L: p_lary  P: (LARY      \ TOP = IP + 4*TOP, излиза
  tos ASL,
  tos 1 + ROL,
L: p_wary  P: (WARY      \ TOP = IP + 2*TOP, излиза
  tos ASL,
  tos 1 + ROL,
L: p_bary  P: (BARY      \ TOP = IP + TOP, излиза
  addind JSR,
  tos STY,
  tos 1 + STA,
  pret JMP,

ALIGN2
L: p_plsx  P: (@+;
  CLC,
  tos LDA,
  ip )Y ADC,
  tos STA,
  INY,
  tos 1 + LDA,
  ip )Y ADC,
  tos 1 + STA,
  pret JMP,

ALIGN2
L: p_andx  P: (@&;
  tos LDA,
  ip )Y AND,
  tos STA,
  INY,
  tos 1 + LDA,
  ip )Y AND,
  tos 1 + STA,
  pret JMP,


\ 9 специалните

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


\ 10 локални променливи (local.f): рамка в локалния стек, отгоре надолу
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
  tos LDA,
  lp )Y STA,
  INY,
  tos 1 + LDA,
  lp )Y STA,
  PLA,
  tos STA,
  PLA,
  tos 1 + STA,
  INY,
  pr_4 BNE,
L: pr_5
  next JMP,

ALIGN2
L: p_lallot  P: LALLOT   \ ( n -- адрес ) n байта в локалния стек, до края на функцията
  ls LDA,                \ C = 1 при влизане
  tos SBC,
  TAY,
  ls 1 + LDA,
  tos 1 + SBC,
  lsful_ BCC,
  lsbot # CMP,
  lsful_ BCC,
  ls STY,
  ls 1 + STA,
  tos STY,
  tos 1 + STA,
  next JMP,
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
  tos 1 + LDA,
  PHA,
  tos LDA,
  PHA,
  lq_ad BCS,
  lp )Y LDA,
  tos STA,
  INY,
  lp )Y LDA,
  tos 1 + STA,
  next JMP,
L: lq_st
  DEY,
  tos LDA,
  lp )Y STA,
  INY,
  tos 1 + LDA,
  lp )Y STA,
  pdrop JMP,
L: lq_ad
  DEY,
  TYA,
  CLC,
  lp ADC,
  tos STA,
  lp 1 + LDA,
  0 # ADC,
  tos 1 + STA,
  next JMP,


\ 11 търсене


ALIGN2
L: p_bscan  P: BSCAN     \ ( адрес n байт -- номер|-1 )
  _scan_ini JSR,
  ldat JSR,
  t3 CMP,
  RTS,

L: _scan_ini
  tos LDA,
  t3 STA,
  tos 1 + LDA,
  t3 1 + STA,
  0 # LDA,
  tos STA,
  tos 1 + STA,
  TSX,
  getmthd JSR,           \ metod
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
  tos INC,
  ws_3 BNE,
  tos 1 + INC,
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
  tos STA,
  tos 1 + STA,
L: bs_ok
  next JMP,


\ 12 вход и изход (BIOS на host.py вместо BIOS / DOS на PC)

ALIGN2
L: p_be  P: BE           \ ( знак -- )
  tos LDY,
  0 # LDA,
  $F000 JSR,
  pdrop JMP,

ALIGN2
L: p_bk  P: BK           \ ( -- знак )
  $F004 JSR,
  wpush0y JMP,

ALIGN2
L: p_incl  P: (INCL      \ ( брой+име -- 0 | 1 )
  tos LDY,
  tos 1 + LDA,
  $F008 JSR,
  tos STY,
  tos 1 + STA,
  next JMP,

ALIGN2
L: p_bacc  P: (BACC      \ ( буфер -- дължина | -1 )  буфер = [MAX:1][LEN:1][DATA: до 254]
  tos LDY,
  tos 1 + LDA,
  $F00C JSR,
  tos STY,
  tos 1 + STA,
  next JMP,


\ 15 речникът: вход [xt][брояч][дължина][знаци], расте надолу; край = дължина 0


L: _fnd_ini
  TSX,                   \ $101,x = NOS (X не се променя до края)
  getmthd JSR,           \ metod
  nipay JSR,
  TXS,
  t2 STY,
  t2 1 + STA,            \ t2 = името (целта)
  fd_lp JMP,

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

L: fd_nx
  SEC,
  t1 LDA,
  t1 1 + LDX,
  ch ADC,
  tos STA,
  fd_lpz BCC,
  INX,
L: fd_lpz
  tos 1 + STX,
L: fd_lp
  tos LDA,
  t1 STA,
  tos 1 + LDA,
  t1 1 + STA,            \ t1 = входът
  CLC,
  t1 LDA,
  4 # ADC,
  t1 STA,                \ t3 = [дължина][знаци]
  fd_1 BCC,
  t1 1 + INC,
L: fd_1
  0 # LDY,
  t1 )Y LDA,
  fd_no BEQ,
  ch STA,
  jmpa JSR,              \ call method
  fd_nx BNE,
  add2 JSR,
  tos 1 + LDA,
  PHA,
  tos LDA,
  PHA,
  1 # LDA,
  tos STA,
  0 # LDA,
  tos 1 + STA,
  next JMP,

L: fd_no
  t2 1 + LDA,            \ името / xt обратно в стека
  PHA,
  t2 LDA,
  PHA,
  0 # LDA,
  tos STA,
  tos 1 + STA,
  next JMP,

ALIGN2
L: p_wfnd  P: WFND       \ ( xt речник -- вход 1 | xt 0 )
  _fnd_ini JSR,
  2 # LDY,               \ сравнява 2 байта отзад напред
L: wf_c
  DEY,
  t2 ,Y LDA,             \ xt е в t2 (не е адрес)
  tos )Y CMP,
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

L: rldd
  rsx LDX,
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

L: pa_adv                \ t1++, tos--
  t1 INC,
  dect BNE,
  t1 1 + INC,
L: dect
  tos # LDX,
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

L: dodrop
  tos LDY,
  ch STY,
  tos 1 + LDA,
  PHA,
  INX,
  $100 ,X LDA,
  tos STA,
  INX,
  $100 ,X LDA,
  tos 1 + STA,
  PLA,
  RTS,

L: _mrot
  INX,
  INX,
L: _swap
  INX,
  tos LDA,
  $100 ,X LDY,
  $100 ,X STA,
  tos STY,
  tos 1 + LDA,
  $101 ,X LDY,
  $101 ,X STA,
  tos 1 + STY,
  RTS,

L: pltos                 \ ++ --
  0 # LDY,
L: pltosz
  CLC,
  tos )Y ADC,
  tos )Y STA,
  INY,
  TXA,
  tos )Y ADC,
  tos )Y STA,
  RTS,

L: add2
  2 # LDY,               \ намерен: броячът += 2 (както в c4f)
  TYA,
  0 # LDX,
  pltosz BEQ,

L: addind
  CLC,
  tos LDA,
  ipy ADC,
  TAY,
  ipy STA,
  tos 1 + LDA,
  ip 1 + ADC,
  ip 1 + STA,
  RTS,

L: do_sub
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

L: _lodsw
  ip )Y LDA,
  TAX,
  INY,
  ip )Y LDA,
  INY,
  _ldsw BNE,
  ip 1 + INC,
L: _ldsw
  RTS,

L: _pop_ip
  rpop JSR,
  ip 1 + STA,
  ipy STY,
  RTS,

L: nipay
  INX,
  $100 ,X LDY,
  INX,
  $100 ,X LDA,
  RTS,

L: getmthd
  INX,
  $100 ,X LDY,
  INX,
  $100 ,X LDA,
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
