\ k65.f - ядрото на c4f65 над примитивите от c4f65.src (в стила на c4f: PRIMS2, MEMORY2 ...)
\ компилира се с xc65.py; думите с „`“ в края се изпълняват при компилиране (IF` ;` ...)

\ ---- литерали и аритметика (както в PRIMS2.CF)
: (## @R+ @R+ ;
: - NEG
: + +2/  DROP;
: 1+ 1+;
: AND NAND NOT ;
: OR NOT SWAP NOT NAND ;
: = XOR 0= ;
: < - 0< ;
: > SWAP < ;
: 0<>` ;
: ROT -ROT -ROT ;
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
0 VALUE NACC
' BE VECTOR EMIT
' BK VECTOR KEY


\ ---- паметта (както в MEMORY2.CF)
: ! PUSH POP!;
: C! PUSH C!R+ RDROP;

: , |H
: !+ PUSH !R+ POP ;
: C, |H
: C!+ PUSH C!R+ POP ;
: ALLOT |H + ;
: SAVE! ( W ADR -- ) \ ВЪЗВРЪЩА ПРЕДИШНАТА СТОЙНОСТ [ADR]
 XR I @ PUSH SWAP J !  EXEC POP POP!; ,<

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
: DIG. DUP 10 U< IF 48 ELSE 55 THEN + EMIT ;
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
: PARSE ETIB |LTIB (PARS ;

: TOKEN? ;NZ?
: TOKEN 32 AHEAD 
: WORD? ;NZ? THEN  CALL ( -- ADR LEN )
: DUPC@ DUP C@  EXIT  THEN 
: WORD PARSE 250 UMIN H2 
: S! ( ОТ ДЪЛЖИНА КЪМ -- КЪМ )
  PUSH I C! I CSTR (CMOVE 96 swap! POP ;
' DROP VECTOR ECHO  \ ' EMIT TO ECHO включва ехото
: BS 8 ECHO 32 ECHO 8 ECHO ;
: KEYLINE ( BUF -- STR )  \ STR = BUF+1 : [LEN][DATA]
  DUP C@ SWAP 1+ DUP 1+ ROT OVER + PUSH
  BEGIN BK DUP 10 = OVER 13 = OR 0= WHILE
    DUP 8 = OVER 127 = OR IF         \ BS или DEL
      DROP 2DUP 1- U< IF 1- BS THEN
    ELSE
      DUP 32 < IF DROP 32 THEN       \ ^A ^D ^X TAB ... -> интервал
      OVER I U< IF DUP ECHO OVER C! 1+ ELSE DROP THEN
    THEN
  REPEAT DROP RDROP  32 ECHO         \ Enter: ехото е интервал, резултатът е на същия ред
  OVER - 1- OVER C! ;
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
: B>ACC 256
: >ACCUM NACC  * + TO NACC ;
: |DIGP CALL EX (V!; THEN ,<
0 CONST DIGP
: DIG++ 1- : `DG |DIGP 1+;
: SIGN? DIGP C@ 45 = IF DIG++ EX NEG THEN ;
: >DIG DUP 58 < IF 48 - ELSE 55 - DUP 10 < IF NEG THEN THEN ; \ : ; < = > ? @ не са цифри
: >NUMC CALL LITERAL EXIT THEN 
: >NUM  TO DIGP DIGP C@  0 TO NACC `DG  SIGN?  (#>R Z?  10 AT NBASE SAVE! ;CONT
  IF?  \ PROVERKA ZA 0 I ИЗХОД
        DUP 1 > IF \ АКО БРОЯЧЪТ Е > 1 ТО МОЖЕ ДА СЕ ИЗПЪЛНЯТ 
    DIGP C@ 35 = IF NACC BASE! 0 TO NACC DIG++ EXIT THEN  \ #
    DIGP C@ 39 = IF BIN DIG++ DIGP C@  B>ACC DIG++ EXIT THEN \ '
    DIGP C@ 94 = IF BIN DIG++ DIGP C@ 31 AND B>ACC DIG++ EXIT THEN \ ^
        THEN
    DIGP C@ 36 = IF HEX DIG++ EXIT THEN \ HEX
    DIGP C@ 37 = IF BIN DIG++ EXIT THEN \ BIN   
    DIGP C@ >DIG DUP NBASE U< IF  NBASE >ACCUM DIG++ EXIT THEN 
  THEN
  NACC SWAP 
 RDROP ;


\ ---- компилаторът
: @, @ , ;
: OPER (WARY >NUM @EXEC >NUMC @, 
: (MAC POP
: EVAL" CSTR ( ADR -- )
: EVAL ( ADR LEN -- ) LTIB PUSH ETIB PUSH  DUP TO LTIB + TO ETIB 
  BEGIN TOKEN    WHILE FOUND OPER @EXEC 
  REPEAT  DROP POP TO ETIB POP TO LTIB ;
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
  DUP PUSH vT 4+ CSTR + I ++ FND POP -- ?SKIP EXIT  T 4+ CSTR + FND 2+ ;
: ;` EXIT` 
: ,<` TO FOUND \ INTERPRETTING
: FIND vT FND ;

: STATE ['] FOUND 2+ @ ['] FIND <> ;   \ <> 0 при компилиране
: ,| >, EX ,<` ;                       \ останалото от думата - в режим на компилиране
: OK KBD IF STATE 0= IF ."  ok" CR THEN THEN ;
: COLD ,<`  DEC  \ ИНТЕРПРЕТ
  TIB# TIB C!
  BEGIN TIB ACCEPT EVAL" OK AGAIN ;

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

: ( 41 PARSE 2DROP ;
: \ 0 TO LTIB ;
: \` 0 TO LTIB ;
: ." 34 PARSE TYPE ;
: INCLUDE TOKEN? (INCL IF ." няма такъв файл" CR EXIT THEN ['] ACPT TO ACCEPT ;

: AHEAD` :JUMP
: CALL`  H 0 , ;
: IF` :IF CALL` ;
: IF?` :IF? CALL` ;
: -IF` :-IF CALL` ;
: ELSE` AHEAD` SWAP 
: THEN` HERE swap! ;
: BEGIN` HERE ;
: UNTIL` :IF , ;
: AGAIN` :JUMP , ;
: WHILE` :IF CALL` SWAP ;
: REPEAT` :JUMP , THEN` ;
: FOR` :FOR CALL` HERE ;
: NEXT` SWAP THEN` :NEXT , ;
: RECURSE` T @ , ;
: [']` ' LITERAL ;
: (` 41 PARSE 2DROP ;
: [` ,<` ;
: ."` :." 34 ", ;
