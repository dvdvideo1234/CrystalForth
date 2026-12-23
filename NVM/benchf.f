\ Queens и Hanoi с func: (параметри и локални в отделния стек); резултатът е в $5FF0
func: FSAFE ( r c ) c $3000 + C@ 0=  r c + $3010 + C@ 0= AND  r c - 7 + $3020 + C@ 0= AND return
func: FMARK ( r c v ) v c $3000 + C!  v r c + $3010 + C!  v r c - 7 + $3020 + C! return
func: FQUEENS ( r | c ) r 8 = IF $3030 @ 1+ $3030 ! EXIT THEN
   BEGIN c 8 < WHILE r c FSAFE IF r c 1 FMARK r 1+ FQUEENS r c 0 FMARK THEN c 1+ TO c REPEAT return
func: FHANOI ( n ) n IF n 1- FHANOI $3040 @ 1+ $3040 ! n 1- FHANOI THEN return
: BQF 0 $3030 ! 0 FQUEENS $3030 @ $5FF0 ! ;
: BHF 0 $3040 ! 14 FHANOI $3040 @ $5FF0 ! ;
