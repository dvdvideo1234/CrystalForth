\ Библиотека за NVMZ+P с цикли в Forth: CMOVE S= FIND с два указателя (R и A), A-командите са (EXT
: U/MOD ( u d -- ост частно ) A! 0 16 -/ SWAP ;
: * ( a b -- a*b ) A! 0 16 +* DROP ;
: CMOVE ( от към n -- ) SWAP A! SWAP >R FOR- C@R+ C!A+ NEXT- RDROP ;
: S= ( a1 a2 n -- f ) SWAP A! SWAP >R FOR- C@R+ C@A+ XOR IF DROP RDROP 0 EXIT THEN NEXT- RDROP -1 ;
: FIND ( брой+име -- вход|0 )
   $3208 ! $320A @ BEGIN DUP WHILE DUP 2 + $3208 @ OVER C@ 1+ S= IF EXIT THEN @ REPEAT ;
