\ Ядро за NVMZ+PA: команди 16..31 = (EXT < 0= 2DUP OVER SWAP LIT + - 1+ A! A@ @A+ !A+ C@A+ C!A+; 14 = RDROP
\ (FOR (JMP (NEXT остават за FOR ... NEXT (брояч в R); IF, BEGIN и т.н. са относителни (по 1 клетка)
: (FOR XR >R
: (JMP @R+ XR DROP ;
: (NEXT R> XR (?-:(FOR DROP @R+ DROP ;
M: ROT >R SWAP R> SWAP ;
M: NOT DUP NAND ;
M: INVERT NOT ;
M: OR NOT >R NOT R> NAND ;
M: R@ R> DUP >R ;
M: NIP SWAP DROP ;
M: 2DROP DROP DROP ;
M: NEGATE NOT 1+ ;
M: 2* DUP + ;
M: U2/ 0 +2/ NIP ;
M: TWICE CALL THEN ;
M: 0< 0 < ;
M: 0<> 0= 0= ;
M: = XOR 0= ;
M: <> XOR 0<> ;
M: > SWAP < ;
: U< SWAP
: U> NOT +2/ NIP 0 < ;
\ паметта през A (A е временен: @ ! C@ C! го развалят)
M: @ A! @A+ ;
M: ! A! !A+ ;
M: C@ A! C@A+ ;
M: C! A! C!A+ ;
M: AND NAND NOT ;
