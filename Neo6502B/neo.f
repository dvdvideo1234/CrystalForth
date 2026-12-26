\ neo.f - фърмуерът на Neo6502 от Forth: часовник и бързи дробни числа (само на Neo6502 и neo.exe)
\   INCLUDE FLOAT.F  INCLUDE NEO.F     иска и NEOC.F, прави го py mkneo.py от neo.src
\ ---- съобщения и часовник
: `W BEGIN $FF00 C@ 0= UNTIL ;
: MSG ( функция група -- ) SWAP $FF01 C! $FF00 C! `W ;      \ параметрите са от $FF04, грешката - в $FF02
: TICKS ( -- мл ст ) 1 1 MSG $FF04 @ $FF06 @ ;             \ стотни от секундата от включването
0 VALUE `T0
: T0 TICKS DROP TO `T0 ;                                   \ T0 ... T.  времето между двете, до 655 s
: T. TICKS DROP `T0 - 100 U/MOD `U. 46 EMIT DUP 10 U< IF 48 EMIT THEN `U. ."  s" ;
\ ---- дробните: F*~ F/~ F** FSQRT FSIN FCOS FTAN FATAN FEXP FLN FLOOR - около 7 цифри (F* и F/ имат 12)
FBASE VALUE `FF
ALIGN HERE TO FBASE
INCLUDE NEOC.F
ALIGN
' NOP 1- FBASE 3 + !
`FF 5 + FBASE 6 + !
: DEG 1 
: `ANG $FF04 C! 35 4 MSG ;                                 \ ъглите: градуси (при старт) или радиани
: RAD 0 `ANG ;
: `STR ( буфер функция -- ) SWAP $FF08 ! $28 $FF04 ! 2 $FF06 C! 4 MSG ;
: F. ( f -- ) NF! H 100 + DUP 34 `STR CTYPE SPACE ;
: F# ( -- f ) TOKEN? DUP DUP 1+ C@ 45 = DUP PUSH IF DUP C@ 1- SWAP 1+ TUCK C! THEN    \ F# -1.25   число от входа
   33 `STR $FF02 C@ Z? DROP NF@ POP IF FNEGATE THEN ;
: F#` F# ROT LITERAL SWAP LITERAL LITERAL ;
\ ---- FBENCH: по 1000 пъти
22 S>F 7 S>F F/ CREATE `X 6 ALLOT `X F!
355 S>F 113 S>F F/ CREATE `Y 6 ALLOT `Y F!
: FBENCH
  T0 1000 0 DO `X F@ `Y F@ FDROP FDROP LOOP ." F@ F@ " T. CR
  T0 1000 0 DO `X F@ `Y F@ F+ FDROP LOOP    ." + F+  " T. CR
  T0 1000 0 DO `X F@ `Y F@ F* FDROP LOOP    ." + F*  " T. CR
  T0 1000 0 DO `X F@ `Y F@ F/ FDROP LOOP    ." + F/  " T. CR
  T0 1000 0 DO `X F@ `Y F@ F*~ FDROP LOOP   ." + F*~ " T. CR
  T0 1000 0 DO `X F@ `Y F@ F/~ FDROP LOOP   ." + F/~ " T. CR ;
