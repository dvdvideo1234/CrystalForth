\ block.f - блокове от файл за c4f65 (виртуална памет): буфери общо 4096 байта: 8 по 512 или 4 по 1024
\   блокът е BLKLEN байта = 512, 16 реда по C/L = 32 знака (константи в ядрото)
\   за старите файлове с 1024 (16 x 64), преди INCLUDE BLOCK.F :   1024 ' BLKLEN 2+ !  64 ' C/L 2+ !
\   INCLUDE BLOCK.F    работи върху готовото ядро, без промяна в него
\   нужен е BIOS с вход $F01C (host.py и neobios.src от 25.12.2026); файлът с блоковете е на канал 6
\ ---- $F01C ( блок -- грешка )  блок = [функция:1][p1:2][p3:2]; резултатите се връщат в p1 и p3
\ : BIOS прави дума за вход на BIOS-а: копие на (INCL с друг адрес след JSR
: BIOS ( АДРЕС -- ) ALIGN HERE 1+ =: ['] (INCL 1- H 10 (CMOVE SWAP H 4 + ! TO H ;
$F01C BIOS (FIO
CREATE FB 0 , 0 , 0 ,
: FP1 FB 1+ ;
: FP3 FB 3 + ;
: FIO ( p1 p3 функция -- грешка ) FB C! FP3 ! FP1 ! FB (FIO ;
: IO? ( грешка -- ) IF ." грешка при файла с блокове" CR ABORT THEN ;
\ ---- файлът
: FOPEN ( име -- грешка ) 2 4 FIO ;             \ за четене и запис; трябва да го има
: FCLOSE 0 0 5 FIO DROP ;
: FSEEK ( мл ст -- ) 6 FIO IO? ;                \ позиция в байтове, 32 бита
: FTELL ( -- мл ст ) 0 0 7 FIO IO? FP1 @ FP3 @ ;
: FREAD ( адрес n -- брой ) 8 FIO IO? FP3 @ ;
: FWRITE ( адрес n -- ) DUP PUSH 9 FIO IO? FP3 @ POP <> IO? ;
: FSIZE ( -- мл ст ) 0 0 10 FIO IO? FP1 @ FP3 @ ;
\ ---- прозорецът: блок 0 е на BLKOFST байта от началото на файла; оттам се виждат до 65535 блока (32 MB при 512)
: (D!; SWAP POP 2+ PUSH !R+ !R+ RDROP ;          \ TO за DVALUE
: DVALUE ( мл ст -- ) ['] (D!; , =H ['] (## , SWAP , , ['] (X , ;
0. DVALUE BLKOFST
: `REST ( -- мл ст ) FSIZE BLKOFST ROT SWAP - PUSH 2DUP U< POP + PUSH - POP ;   \ байтове от BLKOFST до края
: #BLKS ( -- n ) `REST DUP 0< IF 2DROP 0 EXIT THEN  DUP BLKLEN U< 0= IF 2DROP -1 EXIT THEN
   BLKLEN A! 16 -/ IF DUP 1+ IF 1+ THEN THEN ;                               \ и непълният последен
\ ---- 1: блок направо в паметта, без буфери
: FILL ( адрес n знак -- ) OVER 0= IF 2DROP DROP EXIT THEN
   PUSH OVER POP SWAP C! 1- DUP 0= IF 2DROP EXIT THEN PUSH DUP 1+ POP (CMOVE DROP ;
: >BLK ( num -- ) DUP #BLKS U< 0= IF ." няма блок " U. CR ABORT THEN BLKLEN A! BLKOFST PUSH 16 +* POP + FSEEK ;
: RBLK ( адрес num -- ) >BLK DUP BLKLEN FREAD PUSH I + BLKLEN POP - 0 FILL ;       \ непълен последен блок: остатъкът е 0
: WBLK ( адрес num -- ) >BLK BLKLEN FWRITE ;
: BLOAD ( адрес num n -- ) BEGIN DUP WHILE PUSH 2DUP RBLK 1+ SWAP BLKLEN + SWAP POP 1- REPEAT 2DROP DROP ;
: BSAVE ( адрес num n -- ) BEGIN DUP WHILE PUSH 2DUP WBLK 1+ SWAP BLKLEN + SWAP POP 1- REPEAT 2DROP DROP ;
\ ---- 3: буферите (както fLUSH.CF в c4f)
4096 BLKLEN U/MOD NIP CONST NBUFS
CREATE BUF0 4096 ALLOT
CREATE BUFS   -1 , -1 , -1 , -1 , -1 , -1 , -1 , -1 ,               \ кой блок е в буфера; -1 = празен
CREATE FBUFS   0 ,  0 ,  0 ,  0 ,  0 ,  0 ,  0 ,  0 ,               \ <> 0 = променен
0 VALUE PREV                                    \ последно използваният буфер
0 VALUE USE                                     \ последно зареденият
: @BUF PREV BLKLEN * BUF0 + ;
: ^NUM PREV 2* BUFS + ;
: ^FLG PREV 2* FBUFS + ;
: UPDATE 1 ^FLG ! ;
: DISCARD 0 ^FLG ! ;
: +BUF USE 1+ NBUFS 1- AND TO USE ;
: ?SAVE ^FLG @ IF ^NUM @ 1+ IF @BUF ^NUM @ WBLK THEN DISCARD THEN ;
: !BUFS NBUFS BEGIN DUP WHILE +BUF USE TO PREV ?SAVE 1- REPEAT DROP ;
: /BUFS NBUFS BEGIN DUP WHILE +BUF USE TO PREV DISCARD -1 ^NUM ! 1- REPEAT DROP ;
: FLUSH !BUFS /BUFS ;
: ?BUF ( num -- f ) PUSH 0 BEGIN DUP NBUFS U< WHILE
     DUP 2* BUFS + @ I = IF TO PREV RDROP -1 EXIT THEN 1+ REPEAT DROP RDROP 0 ;
: `NEW ( -- адрес ) BEGIN +BUF USE PREV <> UNTIL USE TO PREV ?SAVE -1 ^NUM ! @BUF ;
: BUFFER ( num -- адрес ) DUP ?BUF IF DROP @BUF EXIT THEN
   DUP #BLKS U< 0= IF ." няма блок " U. CR ABORT THEN `NEW SWAP ^NUM ! DUP BLKLEN 0 FILL ;
: BLOCK ( num -- адрес ) DUP ?BUF IF DROP @BUF EXIT THEN `NEW SWAP 2DUP RBLK ^NUM ! ;
\ ---- файл с блокове
: WINDOW ( мл ст -- ) BLK 1+ IF ." WINDOW: не от блок" CR ABORT THEN FLUSH TO BLKOFST ;   \ кратно на BLKLEN
: -USE FLUSH FCLOSE ;
: USED ( име -- ) -USE 0. TO BLKOFST FOPEN IF ." няма такъв файл" CR ABORT THEN ;
: USING TOKEN? USED ;
: `PAD FSIZE DROP NEG BLKLEN 1- AND ?DUP IF @BUF SWAP 2DUP 0 FILL FSIZE FSEEK FWRITE THEN ;   \ допълва непълния последен блок с нули
: BLKS+ ( n -- ) FLUSH `PAD @BUF BLKLEN 32 FILL                              \ n нови празни блока в края
   BEGIN DUP WHILE FSIZE FSEEK @BUF BLKLEN FWRITE 1- REPEAT DROP ;
: NEWFILE ( n -- ) -USE 0. TO BLKOFST TOKEN? DUP FOPEN 0= IF ." вече го има" CR ABORT THEN 3 4 FIO IO? BLKS+ ;   \ n NEWFILE ИМЕ
\ ---- блокове с текст: 16 реда по C/L знака
0 VALUE SCR
CREATE LNS 64 ALLOT                             \ редът за LIST
: CLEAN ( адрес n -- ) BEGIN DUP WHILE PUSH DUP C@ 32 U< IF 32 OVER C! THEN 1+ POP 1- REPEAT 2DROP ;
: LN> ( num ред към -- ) PUSH C/L * SWAP BLOCK + I C/L (CMOVE DROP POP C/L CLEAN ;
: SRC ( num -- край ) DUP ?BUF IF DROP @BUF ELSE BLOCK DUP BLKLEN CLEAN THEN BLKLEN + ;   \ за PARSE в ядрото, при всяка дума
' SRC TO vBLK
: LOAD ( num -- ) RP@ NEG 127 AND 80 > IF ." LOAD: много нива" CR ABORT THEN     \ R: заети над 40 от 64 клетки
   DUP BLOCK BLKLEN CLEAN 0 BLKLEN ROT EVALB ;
: THRU ( от до -- ) PUSH 1- BEGIN 1+ DUP I > 0= WHILE DUP PUSH LOAD POP REPEAT DROP RDROP ;
: LIST ( num -- ) DUP TO SCR U. CR 0 BEGIN DUP 16 U< WHILE
     DUP 10 U< IF SPACE THEN DUP U. SPACE SCR OVER LNS LN> LNS C/L TYPE CR 1+ REPEAT DROP ;
: WIPE ( num -- ) DUP TO SCR BUFFER BLKLEN 32 FILL UPDATE ;
: COPY ( от към -- ) SWAP BLOCK SWAP BUFFER BLKLEN (CMOVE DROP UPDATE ;
: P ( ред -- ) 15 AND C/L * SCR BLOCK + DUP C/L 32 FILL PUSH                 \ ред P текст: сменя реда в SCR
   0 PARSE C/L UMIN POP SWAP (CMOVE DROP UPDATE ;
