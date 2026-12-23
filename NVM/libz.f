\ Библиотека за NVMZ (базата): думите, които тестове 6 и 7 ползват; всичко е в Forth
\ (в P и PA те се сменят с команди или с машинни разширения)
\ работни клетки: $3200 делителят, $3208 ключът при FIND, $320A последният вход на речника
: U/MOD ( u d -- ост частно )   \ деление с възстановяване, 16 стъпки
   $3200 ! 0 SWAP 16 BEGIN DUP WHILE 1- >R
   SWAP 2* OVER 0< IF 1+ THEN SWAP 2*
   OVER $3200 @ U< 0= IF SWAP $3200 @ - SWAP 1+ THEN
   R> REPEAT DROP ;
: * ( a b -- a*b )               \ събиране и изместване по битовете на b
   0 ROT ROT BEGIN DUP WHILE DUP 1 AND IF >R SWAP OVER + SWAP R> THEN
   U2/ SWAP 2* SWAP REPEAT 2DROP ;
: CMOVE ( от към n -- )
   BEGIN DUP WHILE 1- >R OVER C@ OVER C! 1+ SWAP 1+ SWAP R> REPEAT DROP 2DROP ;
: S= ( a1 a2 n -- f )
   BEGIN DUP WHILE 1- >R OVER C@ OVER C@ = 0= IF R> DROP 2DROP 0 EXIT THEN
   1+ SWAP 1+ SWAP R> REPEAT DROP 2DROP -1 ;
: FIND ( брой+име -- вход|0 )   \ вход: [връзка][брой][знаци]
   $3208 ! $320A @ BEGIN DUP WHILE DUP 2 + $3208 @ OVER C@ 1+ S= IF EXIT THEN @ REPEAT ;
