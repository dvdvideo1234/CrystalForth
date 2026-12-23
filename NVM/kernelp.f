\ Ядро за NVMZ+P: команди 16..31 = (EXT < 0= C! C@ @ ! 2DUP OVER SWAP LIT + - 1+ RDROP AND; 14 = A! (A@ е (EXT)
\ IF, BEGIN, FOR и т.н. са относителни (по 1 клетка); 13 = (L (func:)
M: ROT >R SWAP R> SWAP ;
M: 2DUP OVER OVER ;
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
