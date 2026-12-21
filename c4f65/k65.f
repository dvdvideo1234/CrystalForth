\ k65.f - ядрото на c4f65 над примитивите от c4f65.src (в стила на c4f: PRIMS2, MEMORY2 ...)
\ компилира се с xc65.py; думите с „`“ в края се изпълняват при компилиране (IF` ;` ...)

\ ---- литерали и аритметика (както в PRIMS2.CF)
: (## @R+
: (# @R+ ;
: - NEG
: + +2/ DROP;
: 1+ 1+;
: AND NAND NOT ;
: OR NOT SWAP NOT NAND ;
: = XOR 0= ;
: < - 0< ;
: > SWAP < ;
: 0<> 0= 0= ;
: ROT -ROT -ROT ;
: TUCK DUP -ROT ;
: 2DUP OVER OVER ;
: 2DROP DROP DROP;
: ?DUP DUP IF DUP THEN ;
: * A! 0 16 +* DROP ;
: U/MOD A! 0 16 -/ SWAP ;

\ ---- паметта (както в MEMORY2.CF)
: ! PUSH POP!;
: C! PUSH C!R+ RDROP ;
: CMOVE SWAP OVER + MPUSH DROP ;
: CTYPE CSTR
: TYPE FOR CSTR BE NEXT RDROP DROP ;

\ ---- константите и стойностите на ядрото
$0200 CONST TIB
$0290 CONST TBUF
128 CONST MSB
$EFF0 CONST FIRST
0 CONST 0
0 VALUE H
0 VALUE T
0 VALUE STATE
0 VALUE ETIB
0 VALUE LTIB
0 VALUE LASTX
0 VALUE KBD
10 VALUE NBASE
0 VALUE NSIGN
VARIABLE NACC

\ ---- вход и изход
: EMIT BE ;
: CR 10 BE ;
: SPACE 32 BE ;
: (." ("SKIP CTYPE ;
: (U.) 10 U/MOD DUP IF RECURSE ELSE DROP THEN 48 + BE ;
: U. (U.) SPACE ;
: . DUP 0< IF 45 BE NEG THEN U. ;
: HERE H ;
: , H ! H 2+ TO H ;
: C, H C! H 1+ TO H ;
: ALLOT H + TO H ;

\ ---- разбор на входа
: PARSE ETIB LTIB (PARS TO LTIB ;
: TOKEN 32 PARSE DUP TBUF C! TBUF 1+ SWAP CMOVE TBUF ;
: KEYLINE 0 BEGIN BK DUP 10 = OVER 13 = OR 0= WHILE OVER TIB + C! 1+ REPEAT DROP ;
: ACCEPT 80 (BACC DUP 1+ IF 0 TO KBD EXIT THEN DROP -1 TO KBD KEYLINE ;
: QUERY ACCEPT DUP TO LTIB TIB + TO ETIB ;

\ ---- речникът
: FIND T FND DUP IF SWAP @ SWAP THEN ;
: WFIND T WFND ;
: NOOP ;
: |T T EX TO T ;
: |H H EX TO H ;
: |LTIB LTIB EX TO LTIB ;
: MFIND DUP DUP C@ + 1+ 96 SWAP C! DUP ++ FIND DUP 0= IF OVER -- THEN ;
: ENTRY TOKEN
: (ENTRY DUP C@ 1+ T MPUSH 2- 0 OVER ! 2- SWAP OVER ! TO T ;

\ ---- числата: 123 -45 $1F
: >DIG DUP 58 < IF 48 - ELSE 55 - THEN ;
: NUMBER DUP CSTR 10 TO NBASE 0 TO NSIGN 0 NACC !
   OVER C@ 45 = IF -1 TO NSIGN 1- SWAP 1+ SWAP THEN
   OVER C@ 36 = IF 16 TO NBASE 1- SWAP 1+ SWAP THEN
   DUP 0= IF 2DROP 0 EXIT THEN
   FOR CSTR >DIG DUP NBASE U< 0= IF 2DROP RDROP 0 EXIT THEN
      NACC @ NBASE * + NACC ! NEXT RDROP
   DROP NACC @ NSIGN IF NEG THEN NIP -1 ;

\ ---- компилаторът
: LITERAL ['] (# , , ;
: ERR CTYPE 63 BE CR 0 TO STATE ABORT ;
: EVAL BEGIN TOKEN DUP C@ WHILE
     STATE IF MFIND IF EXEC ELSE FIND IF , ELSE NUMBER IF LITERAL ELSE ERR THEN THEN THEN
     ELSE FIND IF EXEC ELSE NUMBER 0= IF ERR THEN THEN THEN
   REPEAT DROP ;
: OK KBD IF STATE 0= IF ."  ok" CR THEN THEN ;
: COLD BEGIN QUERY EVAL OK AGAIN ;

: : H DUP TO LASTX ENTRY -1 TO STATE ;
: CONST H ENTRY ['] (CON , , ;
: VARIABLE H ENTRY ['] (VAR , 0 , ;
: VALUE ['] (SET2 , H ENTRY ['] (CON , , ;
: CREATE H ENTRY ['] (VAR , ;
: ' TOKEN FIND DROP ;
: TO ' 2- EXEC ;
: ( 41 PARSE 2DROP ;
: \ 0 TO LTIB ;
: ." 34 PARSE TYPE ;
: INCLUDE TOKEN (INCL IF ." няма такъв файл" CR THEN ;
: [ 0 TO STATE ;
: ] -1 TO STATE ;

\ ---- текстови макроси:  m: ИМЕ текст ;  -> ИМЕ` = [(MAC][брой][текст][(X]
\      при компилиране ИМЕ изпълнява ИМЕ`, който компилира текста наново (EVAL върху него)
: EVALUATE ETIB PUSH LTIB PUSH DUP TO LTIB + TO ETIB EVAL POP TO LTIB POP TO ETIB ;
: (MAC ("SKIP CSTR EVALUATE ;
: MTOKEN TOKEN DUP DUP C@ + 1+ 96 SWAP C! DUP ++ ;
: SEMI? DUP C@ 1 = OVER 1+ C@ 59 = AND ;
: MBODY BEGIN TOKEN DUP C@ 0= IF DROP EXIT THEN SEMI? IF DROP EXIT THEN
   CSTR H SWAP DUP PUSH CMOVE POP ALLOT 32 C, AGAIN ;
: m: H MTOKEN (ENTRY ['] (MAC , H 0 C, MBODY H OVER - 1- SWAP C! H 1 AND IF 0 C, THEN ['] (X , ;

: ;` ['] (X , 0 TO STATE ;
: EXIT` ['] (X , ;
: IF` ['] (IF , H 0 , ;
: THEN` H SWAP ! ;
: ELSE` ['] (JUMP , H 0 , SWAP H SWAP ! ;
: BEGIN` H ;
: UNTIL` ['] (IF , , ;
: AGAIN` ['] (JUMP , , ;
: WHILE` ['] (IF , H 0 , SWAP ;
: REPEAT` ['] (JUMP , , H SWAP ! ;
: FOR` ['] (FOR , H 0 , H ;
: NEXT` SWAP H SWAP ! ['] (NEXT , , ;
: RECURSE` LASTX , ;
: [']` ' LITERAL ;
: TO` ' 2- , ;
: (` 41 PARSE 2DROP ;
: \` 0 TO LTIB ;
: [` 0 TO STATE ;
: ."` ['] (." , 34 PARSE DUP C, H SWAP DUP PUSH CMOVE POP ALLOT H 1 AND IF 0 C, THEN ;
