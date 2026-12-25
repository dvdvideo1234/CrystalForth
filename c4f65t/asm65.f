\ asm65.f - асемблер за 6502: asm6502.frt (VM65), пренесен на c4f65
\   операнд, режим, команда:   $10 # LDA,   $20 ,X LDA,   $30 X) LDA,   $30 )Y LDA,   $1234 () JMP,   A ASL,   етикет BNE,
\   cc IF, ... ELSE, ... THEN,   BEGIN, ... cc UNTIL,   cc WHILE, ... REPEAT,   AGAIN,   (EQ NE CS CC MI PL VS VC, NOT,)
\   CODE име ... C;   нечетен xt;   тук числата са десетични, шестнайсетичните са с $
\ добавено за кроскомпилиране: етикети (L: =L) в отделен речник LP и две минавания (PASS)

: ?ERR IF H2 CTYPE ."  : асемблер" CR ABORT THEN ;
0 VALUE PASS                    \ 0 - само асемблер; 1 и 2 - минавания

\ ---------------- режими и таблици
VARIABLE MODE   VARIABLE OPD   VARIABLE TBL   VARIABLE BAS   VARIABLE IDX

\ индекс: 0 (zp,X)  1 zp  2 #  3 abs  4 (zp),Y  5 zp,X  6 abs,Y  7 abs,X  8 A  9 (ind)  10 zp,Y
\ за всеки клас: отместване от основния код, $FF = няма такъв режим
CREATE T-G1  $00 C, $04 C, $08 C, $0C C, $10 C, $14 C, $18 C, $1C C, $FF C, $FF C, $FF C, $FF C,
CREATE T-STA $00 C, $04 C, $FF C, $0C C, $10 C, $14 C, $18 C, $1C C, $FF C, $FF C, $FF C, $FF C,
CREATE T-SH  $FF C, $04 C, $FF C, $0C C, $FF C, $14 C, $FF C, $1C C, $08 C, $FF C, $FF C, $FF C,
CREATE T-INC $FF C, $04 C, $FF C, $0C C, $FF C, $14 C, $FF C, $1C C, $FF C, $FF C, $FF C, $FF C,
CREATE T-LDX $FF C, $04 C, $00 C, $0C C, $FF C, $FF C, $1C C, $FF C, $FF C, $FF C, $14 C, $FF C,
CREATE T-STX $FF C, $04 C, $FF C, $0C C, $FF C, $FF C, $FF C, $FF C, $FF C, $FF C, $14 C, $FF C,
CREATE T-LDY $FF C, $04 C, $00 C, $0C C, $FF C, $14 C, $FF C, $1C C, $FF C, $FF C, $FF C, $FF C,
CREATE T-STY $FF C, $04 C, $FF C, $0C C, $FF C, $14 C, $FF C, $FF C, $FF C, $FF C, $FF C, $FF C,
CREATE T-CP  $FF C, $04 C, $00 C, $0C C, $FF C, $FF C, $FF C, $FF C, $FF C, $FF C, $FF C, $FF C,
CREATE T-BIT $FF C, $04 C, $FF C, $0C C, $FF C, $FF C, $FF C, $FF C, $FF C, $FF C, $FF C, $FF C,
CREATE T-JMP $FF C, $FF C, $FF C, $0C C, $FF C, $FF C, $FF C, $FF C, $FF C, $2C C, $FF C, $FF C,
CREATE T-JSR $FF C, $FF C, $FF C, $00 C, $FF C, $FF C, $FF C, $FF C, $FF C, $FF C, $FF C, $FF C,

\ режим -> индекс за нулева страница и за пълен адрес
CREATE CAND  1 C, 3 C,  5 C, 7 C,  10 C, 6 C,  2 C, 2 C,  0 C, 0 C,  4 C, 4 C,  8 C, 8 C,  9 C, 9 C,
\ индекс -> байтове на операнда
CREATE SIZES 1 C, 1 C, 1 C, 2 C, 1 C, 1 C, 2 C, 2 C, 0 C, 2 C, 1 C, 0 C,

: ,X   1 MODE ! ;
: ,Y   2 MODE ! ;
: #    3 MODE ! ;
: X)   4 MODE ! ;
: )Y   5 MODE ! ;
: A    0 6 MODE ! ;
: ()   7 MODE ! ;

: T@ ( i -- отм ) TBL @ + C@ ;
: LEGAL? ( i -- f ) T@ 255 = 0= ;
: ZP? ( -- f ) OPD @ 256 U< ;
: RESOLVE ( -- idx )
  MODE @ 2* CAND +
  DUP C@ DUP LEGAL? ZP? AND
  IF NIP ELSE DROP 1+ C@ THEN ;
: OP, ( операнд основа таблица -- )
  TBL ! BAS ! OPD !
  RESOLVE IDX ! 0 MODE !
  IDX @ T@ DUP 255 = ?ERR
  BAS @ + C,
  IDX @ SIZES + C@
  DUP 1 = IF DROP OPD @ C, ELSE 2 = IF OPD @ , THEN THEN ;
: (OP ( операнд -- ) POP DUP @ SWAP 2+ @ OP, ;
: ?REL ( отм -- отм ) DUP 128 + 256 U< 0= PASS 1 <> AND ?ERR ;      \ при първото минаване още не се знае
: REL, ( цел -- ) HERE 1+ - ?REL C, ;
: (BRN ( цел -- ) POP @ C, REL, ;
: (IMP POP @ C, ;

: MNEM ( основа таблица -- ) =H ['] (OP , SWAP , , ;
: IMPL ( код -- ) =H ['] (IMP , , ;
: BRN  ( код -- ) =H ['] (BRN , , ;

$01 T-G1  MNEM ORA,   $21 T-G1  MNEM AND,   $41 T-G1  MNEM EOR,   $61 T-G1  MNEM ADC,
$81 T-STA MNEM STA,   $A1 T-G1  MNEM LDA,   $C1 T-G1  MNEM CMP,   $E1 T-G1  MNEM SBC,
$02 T-SH  MNEM ASL,   $22 T-SH  MNEM ROL,   $42 T-SH  MNEM LSR,   $62 T-SH  MNEM ROR,
$C2 T-INC MNEM DEC,   $E2 T-INC MNEM INC,
$A2 T-LDX MNEM LDX,   $82 T-STX MNEM STX,
$A0 T-LDY MNEM LDY,   $80 T-STY MNEM STY,
$C0 T-CP  MNEM CPY,   $E0 T-CP  MNEM CPX,
$20 T-BIT MNEM BIT,   $40 T-JMP MNEM JMP,   $20 T-JSR MNEM JSR,

$00 IMPL BRK,   $08 IMPL PHP,   $18 IMPL CLC,   $28 IMPL PLP,   $38 IMPL SEC,
$40 IMPL RTI,   $48 IMPL PHA,   $58 IMPL CLI,   $60 IMPL RTS,   $68 IMPL PLA,
$78 IMPL SEI,   $88 IMPL DEY,   $8A IMPL TXA,   $98 IMPL TYA,   $9A IMPL TXS,
$A8 IMPL TAY,   $AA IMPL TAX,   $B8 IMPL CLV,   $BA IMPL TSX,   $C8 IMPL INY,
$CA IMPL DEX,   $D8 IMPL CLD,   $E8 IMPL INX,   $EA IMPL NOP,   $F8 IMPL SED,

$10 BRN BPL,   $30 BRN BMI,   $50 BRN BVC,   $70 BRN BVS,
$90 BRN BCC,   $B0 BRN BCS,   $D0 BRN BNE,   $F0 BRN BEQ,

\ ---------------- условия и структури
$D0 CONST EQ   $F0 CONST NE   $90 CONST CS   $B0 CONST CC
$10 CONST MI   $30 CONST PL   $50 CONST VS   $70 CONST VC
: NOT, $20 XOR ;
: IF, ( cc -- a t ) C, H 0 C, 1 ;
: THEN, ( a t -- ) 1 = IF H OVER - 1- ?REL SWAP C! ELSE HERE SWAP ! THEN ;
: ELSE, ( a t -- a' t' ) $4C C, H 0 , 3 PUSH PUSH THEN, POP POP ;
: BEGIN, ( -- a ) HERE ;
: UNTIL, ( a cc -- ) C, REL, ;
: AGAIN, ( a -- ) $4C C, , ;
: WHILE, ( a cc -- a a' t ) IF, ;
: REPEAT, ( a a' t -- ) PUSH PUSH AGAIN, POP POP THEN, ;

\ ---------------- примитиви и етикети
: ALIGN2 HERE ODD IF NOP, THEN ;                 \ NOP: кодът може да прелива
: CODE ALIGN2 HERE 1+ =: ;
: C; ALIGN2 ;

0 VALUE LP                                       \ речникът на етикетите: [стойност][брояч][дължина][име]
: LCLR ( връх -- ) DUP TO LP 0 SWAP 4+ C! ;
: >L LP 2- DUP TO LP ! ;
: ADDL ( v име -- ) DUPC@ 1+ LP SWAP MPUSH TO LP 0 >L >L ;
: =L ( v -- ) TOKEN? PASS 2 = IF LP FND NZ? @ <> ?ERR EXIT THEN ADDL ;
: L: HERE =L ;
: XT: PASS 1 = IF DROP TOKEN? DROP EXIT THEN =: ;
: P: HERE 1+ XT: ;                               \ примитив: нечетен xt
: N: HERE XT: ;                                  \ нишка: четен xt
: LO 255 AND ;
: HI HW>B ;

\ ASM[ ... ]ASM : първо етикетите, после думите, после числата; неизвестен етикет при първото минаване = $1000
CREATE NUL ' NOOP ,
: DIG? DUP 36 = SWAP 48 - 10 U< OR ;
: ASM[ TO FOUND
  LP FND IF @ NUL 1 EXIT THEN
  vT FND IF 1 EXIT THEN
  DUP 1+ C@ DIG? IF 0 EXIT THEN
  PASS 1 = IF DROP $1000 NUL 1 EXIT THEN 0 ;
: ]ASM ,<` ;
