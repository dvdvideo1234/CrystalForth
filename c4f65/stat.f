\ stat.f - колко пъти е ползвана всяка дума и трябва ли да е : или M:  (по =USED >USED от TCOM2.CF и PB5.CF)
\   INCLUDE STAT.F    броят се само търсенията при компилиране; ' TO FIND и редът от клавиатурата не се броят
\   STAT0 ( -- )   нулира броячите;  =USED >USED M? гледат само думите след него
\   STAT+  STAT-   включва и изключва броенето
\   ALL            гледа целия речник
\   n =USED        думите, ползвани точно n пъти  (0 =USED са ненужните)
\   n >USED        думите, ползвани повече от n пъти
\   M?             думите, които като M: дават по-къс код:  пъти  байтове  печалба  ИМЕ
\                  не показва невъзможните: с EXIT по средата, с xt като число (['] ИМЕ), VALUE VECTOR CONST ...
\                  погледни сам:  ^ = предишната дума може да пропада в нея;  R = пипа R стека (EX POP I @R+)
0 VALUE `END                                    \ оттук нататък думите са стари; 0 = гледа всички
: STAT+ 2 $0C C! ;
: STAT- 0 $0C C! ;
: ALL 0 TO `END ;
: `NXT 4+ CSTR + ;
: `MORE? ( вход -- вход f ) DUP `END = OVER 4+ C@ 0= OR 0= ;
: `K 2+ @ U2/ ;                                 \ ( вход -- пъти )
: STAT0 T BEGIN DUP 4+ C@ WHILE 0 OVER 2+ ! `NXT REPEAT DROP T TO `END ;
( n f | e c )  func: `LIST  T TO e
  BEGIN e `MORE? SWAP DROP WHILE
    e `K n  f IF SWAP U< ELSE = THEN IF e 4+ ID. c 1+ TO c THEN
    e `NXT TO e
  REPEAT  ."  : " c . CR return
: =USED 0 `LIST ;
: >USED -1 `LIST ;
\ ---- : или M:   тяло b байта без EXIT, ползвано k пъти:   : = b+2+2k   M: = b*k
( a b x | -- f )  func: `HAS                    \ има ли клетка x в [a,b)
  BEGIN a b U< WHILE a @ x = IF -1 EXIT THEN  a 2+ TO a REPEAT 0 return
( x | a -- f )  func: `ADR?                     \ има ли някъде (# x
  $0300 TO a
  BEGIN a H U< WHILE a @ x = IF a 2- @ ['] (# = IF -1 EXIT THEN THEN  a 1+ TO a REPEAT 0 return
: `VEC? DUP @ ['] (# = SWAP 4+ @ ['] EXEC = AND ;
: `DATA? DUP `VEC? SWAP @ DUP ['] (V1 = OVER ['] (V3 = OR OVER ['] (MAC = OR SWAP ['] (JUMP = OR OR ;
( | e x nx b k g c )  func: M?  T TO e  HERE TO nx
  BEGIN e `MORE? SWAP DROP WHILE
    e @ TO x  e `K TO k
    x 1 AND 0=  x nx U< AND IF
      nx x - 2- TO b
      k b 0 > AND  x b + @ ['] (X = AND  x `DATA? 0= AND IF
        b 2+ k 2* +  b k * - TO g
        g -1 >  x x b + ['] (X `HAS 0= AND  IF x `ADR? 0= IF
          k . b . g . e 4+ ID.
          x 2- @ ['] (X = 0= IF ."  ^" THEN
          x x b + ['] EX `HAS  x x b + ['] POP `HAS OR  x x b + ['] I `HAS OR
          x x b + ['] @R+ `HAS OR IF ."  R" THEN  CR  c 1+ TO c
        THEN THEN
      THEN
      x TO nx
    THEN
    e `NXT TO e
  REPEAT  ." думи: " c . CR return
