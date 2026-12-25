\ k65.f - ядрото на c4f65 над примитивите от c4f65.src (в стила на c4f: PRIMS2, MEMORY2 ...)
\ компилира се с xc65.py; думите с „`“ в края се изпълняват при компилиране (IF` ;` ...)

\ ---- литерали и аритметика (както в PRIMS2.CF)
: (## @R+ @R+ ;
: 1+ 1+;
: OR NOT SWAP NOT NAND ;
: > SWAP < ;
: 0<>` ;
: TUCK DUP -ROT ;
: 2DUP OVER OVER ;
: 2DROP DROP DROP;
: ?DUP DUP IF DUP THEN ; \ .src
: * A! 0 16 +* DROP ;
: U/MOD A! 0 16 -/ SWAP ;

\ ---- константите и стойностите на ядрото
$0200 CONST TIB   \ [MAX:1][LEN:1][DATA: до 254]; LEN DATA е броен низ
128 CONST MSB
$EFF0 CONST FIRST
0 CONST 0
-1 CONST -1
254 CONST TIB#
59 CONST SEMI
1 CONST 1
: ODD 1 AND ;


: |H CALL EX (V!; THEN ,<
0 CONST H
0 VALUE HOFS  \ OFFSET FOR CROSSCOMPILING
: HERE H HOFS + ;
: |T CALL EX (V!; THEN ,<
0 CONST T
' T VECTOR vT       \ речникът за интерпретиране и за преходите; в яйцето - старият
0 POINT FOUND
0 VALUE ETIB
512 CONST BLKLEN  \ блок: 16 реда по C/L знака; за 16 x 64, преди INCLUDE BLOCK.F :
32 CONST C/L      \   1024 ' BLKLEN 2+ !  64 ' C/L 2+ !
0 VALUE BLK       \ -1 = текстов вход, иначе номерът на блока, който се интерпретира
' DROP VECTOR vBLK \ ( номер -- край на блока в паметта ), слага го block.f
: |LTIB CALL EX (V!; THEN ,<
0 CONST LTIB

\ (V!; THEN и CONST

\ 0 VALUE LASTX
0 VALUE KBD
: `SETBASE POP @
: BASE! 2- W>BB DROP 2+ SKIP ,<
10 QUAN NBASE
: DEC `SETBASE ,< 10 ,
: HEX `SETBASE ,< 16 ,
: BIN `SETBASE ,<  2 ,
\ 0 VALUE NSIGN
0 VALUE NACC      \ числото, младшата клетка
0 VALUE NHI       \ старшата
0 VALUE DBL       \ <> 0: в числото има точка - двойно ( мл ст )
' BE VECTOR EMIT
' BK VECTOR KEY


\ ---- паметта (както в MEMORY2.CF)

: , |H
: !+ PUSH !R+ POP ;
: C, |H
: C!+ PUSH C!R+ POP ;
: ALLOT |H + ;
: SAVE! ( W ADR -- ) \ ВЪЗВРЪЩА ПРЕДИШНАТА СТОЙНОСТ [ADR]
 A! @!A XA PUSH A@ EXECUTE POP POP!; ,<    \ сменя A; остатъкът на викащата дума се изпълнява с W в ADR

\ ---- вход и изход
: CR 10 EMIT ;
: ;SPC EX
: SPACE 32 EMIT ;
: (." ("SKIP 
: CTYPE CSTR
: TYPE FOR CSTR EMIT NEXT RDROP DROP ;
: ID. ;SPC CTYPE ;
: . ;SPC -IF 45 EMIT NEG THEN SKIP
: U. ;SPC
: `U. NBASE U/MOD ?SKIP RECURSE 
: DIG. DIGS + C@ EMIT ;
: H. 16 AT NBASE SAVE! U. ;

\ ---- грешки
: H2 H 2+ ;
: ERROR? ("SKIP SWAP IF 
: ERR H2 CTYPE CTYPE CR ABORT 
: ;DROP EX THEN DROP; ,<

: ;NZ? EX
: NZ? 0=
: Z?  ERROR? ,< 1 C, $3F C, >, ;

\ ---- разбор на входа
: UMIN 2DUP U< IF DROP ELSE NIP THEN ;
: PARSE BLK 1+ IF BLK vBLK TO ETIB THEN ETIB |LTIB (PARS ;   \ буферът може да се е преместил

: TOKEN? ;NZ?
: TOKEN 32 AHEAD 
: WORD? ;NZ? THEN  CALL ( -- ADR LEN )
: DUPC@ DUP C@  EXIT  THEN 
: WORD PARSE 250 UMIN H2 
: S! ( ОТ ДЪЛЖИНА КЪМ -- КЪМ )
  PUSH I C! I CSTR (CMOVE 96 swap! POP ;
' DROP VECTOR ECHO  \ ' EMIT TO ECHO включва ехото
( buf | max a p c   \ буфер [MAX][LEN][DATA]; a = началото на DATA, p = къде отива следващият знак
  -- низ )             \ buf+1 : [LEN][DATA]
func: KEYLINE
  buf C@ TO max  buf 2+ TO a  a TO p
  BEGIN BK TO c  c 10 = c 13 = OR 0= WHILE
    c 8 = c 127 = OR IF                    \ BS или DEL
      a p U< IF p 1- TO p  8 ECHO 32 ECHO 8 ECHO THEN
    ELSE
      c 32 < IF 32 TO c THEN               \ ^A ^D ^X TAB ... -> интервал
      p a max + U< IF c ECHO  c p C!  p 1+ TO p THEN
    THEN
  REPEAT  32 ECHO                          \ Enter: ехото е интервал, резултатът е на същия ред
  p a - buf 1+ C!  buf 1+ return
' 0 VECTOR ACCEPT
: ACPT ( BUF -- STR )  DUP (BACC 1+ IF 0 TO KBD 1+ EXIT THEN
  -1 TO KBD ['] KEYLINE TO ACCEPT KEYLINE ;
' ACPT TO ACCEPT
\ : QUERY ACCEPT DUP TO LTIB TIB + TO ETIB ;

\ ---- речникът
: WFIND T WFND ;
: NOOP ;
: MEM>T |T SWAP MPUSH ;
: =H HERE
: =:  \ ENTRY
   TOKEN?  DUPC@ 1+ MEM>T  0 CALL THEN     \ >T два пъти: 0, xt
: >T |T 2- DUP PUSH ! POP ;


\ ---- числата: 123 -45 $1F
: LITERAL ['] (# , , ;
: DNEG ( мл ст -- мл ст ) NOT SWAP NEG SWAP OVER 0= IF 1+ THEN ;
: >ACCUM ( цифра основа -- ) A! NACC SWAP 16 +* NHI SWAP 16 +* DROP TO NHI TO NACC ;   \ 32 бита
: >DIG ( знак -- цифра | -1 ) DIGS NBASE 128 UMIN ROT BSCAN ;   \ само сред първите NBASE цифри
( str | p n neg c   \ p сочи следващия знак, n са останалите
  -- число )         \ двойното е ( мл ст ), DBL <> 0
func: >NUM
  str 1+ TO p  str C@ TO n  0 TO NACC 0 TO NHI 0 TO DBL  10 AT NBASE SAVE!
  p C@ 45 = IF -1 TO neg  p 1+ TO p  n 1- TO n THEN
  BEGIN n WHILE
    p C@ TO c  p 1+ TO p  n 1- TO n
    c 36 OF HEX ELSE                                          \ $ 16
      37 OF BIN ELSE                                          \ % 2
     126 OF 128 BASE! ELSE DROP                                 \ ~ 128
    c 46  = DBL 0= AND IF -1 TO DBL ELSE                      \ . двойно число, една, на кое да е място
    c 35  = n AND IF NACC BASE! 0 TO NACC ELSE            \ 16#FF
    c 39  = c 94 = OR n AND IF BIN                        \ 'A знак, ^A управляващ знак
      p C@  c 94 = IF 31 AND THEN  256 >ACCUM  p 1+ TO p  n 1- TO n ELSE
    c >DIG DUP 1+ 0= Z?  NBASE >ACCUM
    THEN THEN THEN THEN THEN THEN
  REPEAT
  NACC  DBL IF NHI THEN  neg IF DBL IF DNEG ELSE NEG THEN THEN return
: >NUMC >NUM DBL IF SWAP LITERAL THEN LITERAL ;


\ ---- компилаторът
: @, @ , ;
: OPER (WARY >NUM @EXEC >NUMC @, 
: (MAC POP
: EVAL" CSTR ( ADR -- )
: EVAL ( ADR LEN -- ) -1
: EVALB ( ADR LEN BLK -- )  BLK LTIB ETIB (PAR ,< 250 C, 250 C, >,   \ 3 параметъра: пазят се в локалния стек
  TO BLK DUP TO LTIB + TO ETIB 
  BEGIN TOKEN    WHILE FOUND OPER @EXEC
  REPEAT  DROP LQ1 TO BLK LQ2 TO LTIB LQ3 TO ETIB ;
\ ---- преходи и методи: изпълнени, компилират примитива (само в режим на компилиране)
M: :IF (IF;
M: :IF? (IF?;
M: :-IF (-IF;
M: :JUMP (JUMP;
M: :FOR (FOR;
M: :NEXT (NEXT;
M: :X (X;
M: :# (#;
M: :V1 (V1;
M: :V3 (V3;
M: :EXEC EXEC;
M?: | :CON (@;|
M?: | :SETV (V!;|
M?: | :SETP (.!;|

M: :MAC (MAC;
M: TWICE` CALL THEN ;
M: :." (.";

: EXIT` :X ;
: :` =H ;
: : =H 
: >, TO FOUND \ COMPILING
  vT FNDC ?SKIP EXIT  T FNDN 2+ ;
: ;` EXIT` 
: ,<` TO FOUND \ INTERPRETTING
: FIND vT FND ;

: STATE ['] FOUND 2+ @ ['] FIND <> ;   \ <> 0 при компилиране
: ,| >, EX ,<` ;                       \ останалото от думата - в режим на компилиране
: COLD ,<`  DEC  -1 TO BLK  \ ИНТЕРПРЕТ
  TIB# TIB C!
  BEGIN TIB ACCEPT EVAL"  KBD IF STATE 0= IF ."  ok" CR THEN THEN AGAIN ;

: CHAR TOKEN? 1+ C@ ;
: ", ( ЗНАК -- ) PARSE 250 UMIN H S! CSTR + TO H     \ текстът до ЗНАК -> броен низ в H
: ALIGN HERE ODD IF 0 C, THEN ;
: M?: CHAR AHEAD 
: M: SEMI THEN ,| =H :MAC ", ;                      \ ИМЕ текст ; -> [(MAC][брой][текст]
: QUAN   ,| :V3
: VALUE  ,| :SETV
: CONST  ,| =H :CON , ;
: POINT  ,| :SETP
: DEFER  ,| =H :JUMP , ;               \ само за нишки (четен xt)
: VECTOR ,| :SETV =H :# , :EXEC :X ;
: CREATE ,| =H :V1 ;
: VARIABLE CREATE 0 , ;
: ' TOKEN? T FND NZ? @ ;
: AT ' HOFS - 2- 2- EXEC ;
: TO ' HOFS - 2- EXEC ;
: TO` ' 2- , ;
: AT` ' 2- 2- , ;

: \
: \`
: SKIPL BLK 1+ IF LTIB 1+ C/L NEG AND ELSE 0 THEN TO LTIB ;   \ до края на реда; в блок - на C/L знака
: ." 34 PARSE TYPE ;
: INCLUDE TOKEN? (INCL IF ." няма такъв файл" CR EXIT THEN ['] ACPT TO ACCEPT ;

: AHEAD` :JUMP
: CALL`  H 0 , ;
: IF` :IF CALL` ;
: IF?` :IF? CALL` ;
: OF` ['] (OF , CALL` ;      \ ( x y -- x | )  x y OF равни ELSE различни, x остава THEN
: -IF` :-IF CALL` ;
: CASE` 0 ;                        \ x CASE  y OF .. ;OF  z OF .. ;OF  .. DROP ;CASE    ;CASE не маха x
: ;OF`
: ELSE` AHEAD` SWAP 
: THEN` HERE swap! ;
: ;CASE` BEGIN ?DUP WHILE THEN` REPEAT ;
: BEGIN` HERE ;
: UNTIL` :IF , ;
: AGAIN` :JUMP , ;
: WHILE` :IF CALL` SWAP ;
: REPEAT` :JUMP , THEN` ;
: FOR` :FOR CALL` HERE ;
: NEXT` SWAP THEN` :NEXT , ;
\ ---- граница начало DO ... LOOP    ... n +LOOP    IDO е броячът (I J K са за FOR);  LEAVE излиза веднага
\   в R: ( граница+$8000 брояч-граница-$8000 ), затова LOOP само прибавя 1 и гледа за препълване
: (DO POP ROT $8000 + DUP PUSH ROT SWAP - PUSH PUSH; ,<
: IDO J K + ;                          \ I е адресът за връщане; $8000 се унищожават
0 VALUE `LV                            \ веригата на LEAVE: всяка клетка сочи предишната, 0 = край
: DO` ['] (DO , `LV 0 TO `LV HERE ;
: LEAVE` ['] RDROP DUP , , :JUMP H `LV , TO `LV ;
: +LOOP` ['] (+LOOP 
: `LP , , HERE `LV BEGIN ?DUP WHILE A! DUP @!A REPEAT DROP TO `LV ;
: LOOP` ['] (LOOP `LP ;
: RECURSE` T @ , ;
: [']` ' LITERAL ;
: [` ,<` ;
: ."` :." 34 ", ;

\ ---- локални променливи: рамка в локалния стек ($FC00 надолу до $F600), имената са 16-те LQUAN на ядрото (LQ1 + 8k)
\   ( p1 .. pn | l1 .. lm -- ... ) func: ИМЕ  LOCALS/ : G .. ; /LOCALS  ... return     общо до 16 имена
\   име чете, TO име записва, AT име дава адреса (до края на функцията);  n LALLOT ( -- адрес ) в рамката до края
\   ( ... ) EVAL}  изпълнява коментара;  SHOW} го показва
0 VALUE `OLDT
0 VALUE `#N
0 VALUE `#P
0 VALUE `LVL
0 VALUE `PAD^
0 VALUE `PAD>
: `ENTRY ( XT ИМЕ -- ) DUP C@ 1+ MEM>T 0 >T >T ;
\ при компилиране най-новата дума не се търси (вижте >,): `COVER слага над имената служебен вход за същия xt
CREATE `DUM 1 C, 1 C,
: `COVER ( XT -- ) `DUM `ENTRY ;
: `REFILL. DROP
: REFILL BLK 1+ IF ." няма ) до края на блока" CR ABORT THEN TIB ACCEPT CSTR DUP TO LTIB + TO ETIB ;
\ ---- ( : думите на ниво 1 отиват в PAD и остават след скобата
: `REM H 324 + DUP TO `PAD^ TO `PAD> 1 TO `LVL
   BEGIN `LVL WHILE  SKIP BEGIN `REFILL. TOKEN UNTIL @     \ низ от 1 знак като число: [1][знак]
   CASE
     $2801 OF `LVL 1+ TO `LVL ;OF                       \ (
     $2901 OF `LVL 1- TO `LVL ;OF                       \ )
     $5C01 OF SKIPL ;OF                                 \ \
     DROP `LVL 1 = IF H2 CSTR PUSH `PAD> POP (CMOVE 32 OVER C! 1+ TO `PAD> THEN
   ;CASE
   REPEAT ;
: COMMENT} `PAD^ `PAD> OVER - ;
: SHOW} COMMENT} TYPE ;
: EVAL} COMMENT} EVAL ;
\ ---- имената на func: от същия текст, разбрани с TOKEN
: `PNAMES 0 TO `#N -1 TO `#P ETIB PUSH LTIB PUSH BLK PUSH -1 TO BLK
   COMMENT} DUP TO LTIB + TO ETIB
   BEGIN TOKEN WHILE
     DUP @ $7C01 OF DROP `#N TO `#P ELSE DROP             \ |
     DUP 1+ @ $2D2D = IF DROP 0 TO LTIB ELSE              \ --
     `#N 15 > Z? `#N 8 * ['] LQ1 + SWAP `ENTRY `#N 1+ TO `#N
     THEN THEN
   REPEAT DROP
   POP TO BLK POP TO LTIB POP TO ETIB `PAD^ TO `PAD>
   `#P 0< IF `#N TO `#P THEN ;
: func: =H T TO `OLDT T @ PUSH `PNAMES
   `#N IF ['] (PAR , `#P 2* NEG C, `#N 2* NEG C, THEN POP `COVER >, ;
: return` :X `OLDT TO T ,<` ;
\ ---- LOCALS/ ... /LOCALS : вложени думи и стойности, видими само до return
: LOCALS/` :JUMP H 0 , `OLDT T @ ,<` ;
: /LOCALS `COVER TO `OLDT H SWAP ! >, ;
: ( `REM ;
: (` `REM ;
