\ dict.f - работа с речника на c4f65 (както HOLD.CF, MEMORY2.CF, ENTRY2.CF и TCOM2.CF в c4f)
\   INCLUDE DICT.F    ядрото не се променя; вход в речника = [xt:2][брояч:2][дължина:1][име], T = най-новият
\   HIDE ИМЕ     слага ` за първи знак: думата вече не се намира, следващият PRUNE маха името
\   PRUNE        маха имената, които започват с `, и тези с xt от HERE нагоре; кодът остава
\   FORGET ИМЕ   маха думата и всички по-нови имена и връща H до нея
\   n GETMEM ( -- адрес )   n байта над речника (той слиза надолу); FREEMEM връща последно заетите
0 VALUE HDICT                                   \ последната зона: [предишната:2][0:2][0:1][-:1][данни]; 0 = няма
0 VALUE FENCE                                   \ под този адрес FORGET отказва
0 VALUE `LO
0 VALUE `HI
0 VALUE `TK
: `NXT ( вход -- следващия ) 4+ CSTR + ;
: `TOP ( -- края на речника ) HDICT DUP IF EXIT THEN DROP FIRST ;
: `IN? ( адрес -- f ) `LO - `HI `LO - U< ;       \ в [`LO,`HI)
: `NAME ( -- вход ) TOKEN? T FND NZ? ;
\ ---- имена
: `DEAD? ( вход -- f ) DUP @ `IN? IF DROP -1 EXIT THEN 5 + C@ 96 = `TK AND ;
\ : `SWEEP на място: по-новите имена се местят нагоре върху излишното, затова не иска свободна памет
: `SWEEP T BEGIN DUP 4+ C@ WHILE
     DUP `DEAD? IF DUP T - SWAP `NXT TUCK SWAP T -ROT MPUSH TO T ELSE `NXT THEN
   REPEAT DROP ;
: PRUNE HERE TO `LO -1 TO `HI -1 TO `TK `SWEEP ;
: HIDE `NAME 5 + 96 SWAP C! ;
: FORGET `NAME DUP @ DUP FENCE U< IF ." FORGET: под FENCE" CR ABORT THEN
   HERE 2DUP U< IF DROP HOFS - TO H ELSE 2DROP THEN `NXT TO T ;       \ код в зона не мести H
\ ---- място над речника
: FREEMEM? ( -- n ) T H U< IF ." H е над речника" CR ABORT THEN      \ 512 остават за WORD и PAD
   T H - DUP 512 U< IF DROP 0 ELSE 512 - THEN ;
: GETMEM ( n -- адрес ) FREEMEM? OVER U< IF ." GETMEM: няма място за " U. CR ABORT THEN
   1+ -2 AND 6 + TO `LO
   T T `LO - `TOP T - (CMOVE  T `LO - TO T                            \ -- новия край на речника
   HDICT OVER ! TO HDICT  0 HDICT 2+ !  0 HDICT 4+ !  HDICT 6 + ;
: FREEMEM HDICT 0= IF EXIT THEN
   HDICT TO `LO  HDICT @ DUP IF DUP ELSE FIRST THEN TO `HI
   H `IN? IF ." FREEMEM: H е в зоната" CR ABORT THEN
   0 TO `TK `SWEEP                                                    \ имената на код от зоната отпадат
   T `HI HDICT T - MPUSH TO T TO HDICT ;
HERE TO FENCE
