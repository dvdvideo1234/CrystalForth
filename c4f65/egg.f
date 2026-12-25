\ egg.f - яйцето: старото ядро компилира k65.f в нов речник (EGG ... STOP, както в TCOM2.CF)
$6000 CONST EGGH
$C000 CONST EGGT
0 VALUE OLDT
0 VALUE OLDH
: EGG T TO OLDT H TO OLDH ['] OLDT TO vT
  ['] (## T WFND DROP 4+ CSTR +
  FIRST OVER - EGGT SWAP MPUSH TO T      \ примитивите се пренасят наготово
  EGGH TO H ['] (## EGGH - TO HOFS ;
: STOP 0 TO HOFS OLDH TO H OLDT TO T ['] T TO vT ;
EGG
2 $0C C!
INCLUDE K65.F
0 $0C C!
HERE TO H
." EGG " T U. HERE U. ' COLD U.   \ за egg65.py: речник, край на нишките, COLD
T EGGT - FIRST + TO T
STOP
