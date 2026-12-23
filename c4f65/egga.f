\ egga.f - яйце с асемблер: и примитивите, и нишките се компилират от старото ядро
INCLUDE ASM65.F
$6000 CONST EGGH
$C000 CONST EGGT
$5FF0 CONST LTOP
0 VALUE OLDT
0 VALUE OLDH
0 VALUE QV
: EGG T TO OLDT H TO OLDH ['] OLDT TO vT  EGGT 5 - TO T  0 T 4+ C!  LTOP LCLR ;
: STOP 0 TO HOFS OLDH TO H OLDT TO T ['] T TO vT ;
: ORG ( АДРЕС -- ) EGGH TO H  H - TO HOFS ;
: PASS! TO PASS ;                      \ в яйцето TO търси в новия речник
: QV! HOFS - TO QV ;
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
STOP
