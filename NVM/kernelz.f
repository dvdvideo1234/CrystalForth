\ ядро за NVMZ (нулевата база): по 1 команда на клетка, литерали само с (LIT, абсолютни преходи в нишката
\ преходите: адресът на целта е в клетката след извикването
: (LIT @R+ ;
: (FOR XR >R
: (JMP @R+ XR DROP ;
: (NEXT R> XR (?-:(FOR DROP @R+ DROP ;
: (IF (?:(JMP @R+ DROP ;
: SKIP @R+ DROP ;
: (IF- (?-:(JMP @R+ DROP ;
M: SWAP >R XR R> ;
M: OVER >R DUP XR R> ;
M: ROT >R >R XR R> XR R> ;
M: + +2/ DROP ;
M: NOT DUP NAND ;
M: INVERT NOT ;
M: AND NAND NOT ;
M: OR NOT >R NOT R> NAND ;
M: R@ R> DUP >R ;
M: RDROP R> DROP ;
M: NIP >R DROP R> ;
M: 2DROP DROP DROP ;
M: 2DUP OVER OVER ;
M: 1+ 1 + ;
M: NEGATE NOT 1+ ;
M: 2* DUP + ;
: U2/ 0 +2/ NIP ;
M: @ >R @R+ R> DROP ;
M: ! >R !R+ R> DROP ;
M: C@ >R C@R+ R> DROP ;
: A@ XA R> DUP >R XA ;
M: A! >R XA R> DROP ;
: - NEGATE + ;
:  CNST @R+ R> DROP ;
M: TWICE CALL THEN ;
: U< SWAP
: U> NOT +2/ NIP
: 0< $8000 AND
: 0<> (?:ZERO 
: MONE  CNST ,< -1 ,
: = XOR 
: 0= (?:MONE 
: ZERO CNST ,< 0 , 

\ : 0= DUP IF DUP XOR EXIT THEN DUP NAND ;
\ M: = XOR 0= ;
: <> XOR 0<> ;
: > SWAP
: < $8000 XOR SWAP $8000 XOR U> ;
: C! DUP >R @ $FF00 AND SWAP $FF AND + R> ! ;
