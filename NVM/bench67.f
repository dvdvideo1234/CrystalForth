\ Тест 6: копиране, сравнение и търсене в речник;  тест 7: число -> текст и текст -> число
\ (същото подмножество на Forth като bench16.f; резултатът е в $5FF0)
\ работни клетки: $320C k, $320E адрес, $3210 брояч; буфери $3100 (цифри), $3300 и $3320 (ключ)
: NLEN ( k -- n ) DUP 32 < IF 3 AND 3 + ELSE DROP 7 THEN ;
: NAMEC ( k j -- c ) DUP 2* + OVER DUP 2* 2* 2* SWAP - + 15 AND SWAP 16 AND + 65 + ;
: MKNAME ( k a -- ) $320E ! $320C ! $320C @ NLEN DUP $320E @ C!
   0 BEGIN 2DUP > WHILE $320C @ OVER NAMEC OVER $320E @ + 1+ C! 1+ REPEAT 2DROP ;
: MKDICT 0 $320A ! 0 BEGIN DUP 32 < WHILE DUP 2* 2* 2* 2* $4800 +
   $320A @ OVER ! DUP $320A ! OVER SWAP 2 + MKNAME 1+ REPEAT DROP ;
: FILLB 0 BEGIN DUP 1024 < WHILE DUP DUP $4000 + C! 1+ REPEAT DROP ;
: BMEM FILLB 4 BEGIN DUP WHILE 1- $4000 $4400 1024 CMOVE REPEAT DROP
   $4000 $4400 1024 S= 0 $47FF C! $4000 $4400 1024 S= + ;
: BFIND 0 $3210 ! 4 BEGIN DUP WHILE 1- 0 BEGIN DUP 40 < WHILE
   DUP $3300 MKNAME $3300 $3320 8 CMOVE $3320 FIND
   OVER 2* 2* 2* 2* $4800 + = IF $3210 @ 1+ $3210 ! THEN 1+ REPEAT DROP REPEAT DROP $3210 @ ;
: BSTR MKDICT BFIND BMEM + $5FF0 ! ;
: N>S ( u -- брой )   \ цифрите отзад напред, последната е в $310F
   0 SWAP BEGIN 10 U/MOD >R 48 + OVER $310F SWAP - C! 1+ R> DUP 0= UNTIL DROP ;
: S>N ( адрес брой -- u ) 0 ROT ROT BEGIN DUP WHILE 1- >R DUP C@ 48 - ROT 10 * + SWAP 1+ R> REPEAT 2DROP ;
: BNUM 0 $3210 ! 0 BEGIN DUP 1000 < WHILE DUP 65 * N>S DUP $3110 OVER - SWAP S>N
   ROT DUP 65 * ROT = IF SWAP $3210 @ + $3210 ! ELSE NIP THEN 1+ REPEAT DROP $3210 @ $5FF0 ! ;
