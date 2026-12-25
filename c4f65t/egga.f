\ egga.f - яйце с асемблер: и примитивите, и нишките се компилират от старото ядро
\   INCLUDE EGGA.F   и на следващия ред   TSAVE ИМЕ   записва новото ядро във файл
INCLUDE ASM65.F
$6000 CONST EGGH
$C000 CONST EGGT
$5FF0 CONST LTOP
0 VALUE OLDT
0 VALUE OLDH
0 VALUE QV
0 VALUE EH      0 VALUE ET      0 VALUE EO      \ готовото яйце: край на кода, речник, работен адрес
: EGG T TO OLDT H TO OLDH ['] OLDT TO vT  EGGT 5 - TO T  0 T 4+ C!  LTOP LCLR ;
: STOP 0 TO HOFS OLDH TO H OLDT TO T ['] T TO vT ;
: ORG ( АДРЕС -- ) EGGH TO H  H - TO HOFS ;
: PASS! TO PASS ;                      \ в яйцето TO търси в новия речник
: QV! HOFS - TO QV ;
: END! H TO EH  T TO ET  EGGH HOFS + TO EO ;
EGG
ASM[
1 PASS!
INCLUDE C4F65.F
2 PASS!
INCLUDE C4F65.F
quitv QV!
]ASM
INCLUDE K65.F
' COLD QV !
HERE TO H
." EGG " T U. HERE U.
T EGGT - FIRST + TO T
END!
STOP

\ ---- TSAVE: файлът е от части [работен адрес:2][дължина:2][данни]; първата започва с COLD на машинния код
' (INCL 1- CONST `INCL          \ ldy tos / lda tos+1 / jsr $F008 / sty tos / sta tos+1 / jmp next
: BIOS ( АДРЕС -- ) CODE `INCL @ , `INCL 2+ @ , JSR, `INCL 7 + JMP, ;      \ ИМЕ ( x -- y ) : JSR АДРЕС
$F014 BIOS (FCRE                \ ( име -- 0 ) нов файл;  ( 0 -- 0 ) затваря го
$F018 BIOS (FWR                 \ ( [адрес][дължина] -- брой )
CREATE BLK 0 , 0 ,
CREATE HDR 0 , 0 ,
: WR ( АДРЕС N -- ) DUP BLK 2+ ! SWAP BLK ! BLK (FWR <> IF ." грешка при запис" CR ABORT THEN ;
: SEG ( АДРЕС РАБОТЕН N -- ) DUP HDR 2+ ! SWAP HDR ! HDR 4 WR WR ;
: TSAVE TOKEN? (FCRE DROP
  EGGH EO EH EGGH - SEG                         \ машинният код и нишките
  ET FIRST EGGT ET - - EGGT ET - SEG            \ речникът
  0 (FCRE DROP ;
