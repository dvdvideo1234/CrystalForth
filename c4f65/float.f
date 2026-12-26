\ float.f - числа с плаваща запетая: мантиса 5 байта, експонента 1 байт (3 клетки на стека)
\   INCLUDE FLOAT.F    иска и FLOATC.F; машинният код е в float.src (виж там формата), прави се с py mkfloat.py
\ ---- зареждане на кода: HX байтове, RX места с адреси в самия код, n FP: ИМЕ примитив на отместване n
0 VALUE FBASE
: `H> ( знак стойност -- стойност ) 16 * SWAP >DIG + ;
( | p ) func: HX TOKEN? 1+ TO p  16 AT NBASE SAVE!
  BEGIN p C@ >DIG 1+ WHILE  p C@ 0 `H> p 1+ C@ SWAP `H> C,  p 2+ TO p REPEAT return
( | p ) func: RX TOKEN? 1+ TO p  16 AT NBASE SAVE!
  BEGIN p C@ >DIG 1+ WHILE  p C@ 0 `H> p 1+ C@ SWAP `H> p 2+ C@ SWAP `H> p 3 + C@ SWAP `H>
    FBASE + DUP @ FBASE + SWAP !  p 4+ TO p REPEAT return
: FP: ( n -- ) FBASE + 1+ =: ;
ALIGN HERE TO FBASE
INCLUDE FLOATC.F
ALIGN
\ ---- връзките с ядрото и грешките
: `FERR ( продължава тук от машинния код ) H2 CTYPE $42 C@
   DUP 1 = IF ."  : препълване" ELSE DUP 2 = IF ."  : деление на 0" ELSE DUP 3 = IF ."  : не се побира" ELSE ."  : грешен аргумент" THEN THEN THEN CR ABORT ;
' NOP 1- FBASE 3 + !
' `FERR DUP 255 AND FBASE 8 + C!  HW>B FBASE 12 + C!
\ ---- останалото
: S>F ( n -- f ) DUP 0< D>F ;
: F>S ( f -- n ) F>D DROP ;
: F0= ( f -- flag ) PUSH 2DROP POP 256 U< ;
: F0< ( f -- flag ) PUSH 2DROP POP DUP 256 U< IF DROP 0 ELSE 128 AND 0= 0= THEN ;
: FNEGATE DUP 256 U< IF EXIT THEN 128 XOR ;
: FABS DUP 256 U< IF EXIT THEN 128 NOT AND ;
: F< FCMP 0< ;
: F> FCMP 1 = ;
: F= FCMP 0= ;
