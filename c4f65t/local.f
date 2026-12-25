\ local.f - локални променливи за c4f65: рамка в локалния стек ($FC00 надолу до $F600), имената са 16-те LQUAN на ядрото (LQ1 + 8k)
\   ( p1 .. pn | l1 .. lm -- ... ) func: ИМЕ  LOCALS/ : G .. ; /LOCALS  ... return     общо до 16 имена
\   име чете, TO име записва, AT име дава адреса (до края на функцията);  n LALLOT ( -- адрес ) е буфер до края й
\   ( ... ) EVAL}  изпълнява коментара;  SHOW} го показва
0 VALUE OLDT
0 VALUE #N
0 VALUE #P
0 VALUE LVL#
0 VALUE PAD^
0 VALUE PAD>
: CH? OVER C@ 1 = PUSH OVER 1+ C@ = POP AND ;
: --? DUP C@ 2 = OVER 1+ @ $2D2D = AND ;
: ENTRY ( XT СТР -- ) DUP C@ 1+ MEM>T 0 >T >T ;
\ при компилиране най-горният запис е скрит (думата, която се пише): COVER слага над имената празен със същия xt
CREATE DUM 1 C, 1 C,
: COVER ( XT -- ) DUM ENTRY ;
: REFILL TIB ACCEPT CSTR DUP TO LTIB + TO ETIB ;
\ ---- ( : думите от ниво 1 отиват в PAD с интервал след всяка
: RTOKEN BEGIN TOKEN 0= WHILE DROP REFILL REPEAT ;
: >PAD CSTR PUSH PAD> POP (CMOVE 32 OVER C! 1+ TO PAD> ;
: LVL+ LVL# + TO LVL# ;
: REM( H 324 + DUP TO PAD^ TO PAD> 1 TO LVL# BEGIN LVL# WHILE RTOKEN
   40 CH? IF DROP 1 LVL+ ELSE 41 CH? IF DROP -1 LVL+ ELSE
   92 CH? IF DROP 0 TO LTIB ELSE LVL# 1 = IF >PAD ELSE DROP
   THEN THEN THEN THEN REPEAT ;
: COMMENT} PAD^ PAD> OVER - ;
: SHOW} COMMENT} TYPE ;
: EVAL} COMMENT} EVAL ;
\ ---- имената за func: са същият текст, прочетен с TOKEN
: LNAME #N 15 > Z? #N 8 * ['] LQ1 + SWAP ENTRY #N 1+ TO #N ;
: PNAME 124 CH? IF DROP #N TO #P EXIT THEN
   --? IF DROP 0 TO LTIB EXIT THEN LNAME ;
: PNAMES 0 TO #N -1 TO #P ETIB PUSH LTIB PUSH
   COMMENT} DUP TO LTIB + TO ETIB
   BEGIN TOKEN WHILE PNAME REPEAT DROP
   POP TO LTIB POP TO ETIB PAD^ TO PAD>
   #P 0< IF #N TO #P THEN ;
: func: =H T TO OLDT T @ PUSH PNAMES
   #N IF ['] (PAR , #P 2* NEG C, #N 2* NEG C, THEN POP COVER >, ;
: return` ['] (X , OLDT TO T ,<` ;
\ ---- LOCALS/ ... /LOCALS : вътрешни думи и стойности, забравят се с return
: LOCALS/` ['] (JUMP , H 0 , OLDT T @ ,<` ;
: /LOCALS COVER TO OLDT H SWAP ! >, ;
: ( REM( ;
: (` REM( ;
