\ func: вариант 1 - рамките в Forth (без промени в машината); LP е в $60FE (компилаторът го слага = $5C00), стекът е $5800-$5BFF
\ рамка: [стар LP][p1..pn][l1..lm], LP сочи p1; работни клетки $5C02 (2(n+m)) и $5C04 (n)
: (FRAME ( p1..pn n m -- )
   OVER $5C04 ! + 2* $5C02 !
   $60FE @ DUP $5C02 @ - 4 - SWAP OVER ! 2 + $60FE !
   $5C04 @ 2* BEGIN DUP $5C02 @ < WHILE 0 OVER $60FE @ + ! 2 + REPEAT DROP
   $5C04 @ BEGIN DUP WHILE 1- SWAP OVER 2* $60FE @ + ! REPEAT DROP ;
: (UNFRAME; $60FE @ 2 - @ $60FE ! RDROP ;
