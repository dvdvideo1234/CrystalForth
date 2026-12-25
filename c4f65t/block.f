\ block.f - блокове от файл за c4f65 (виртуална памет): 4 буфера по 1024 байта
\   INCLUDE BLOCK.F    работи върху готовото ядро, без промяна в него
\   нужен е BIOS с вход $F01C (host.py и neobios.src от 25.12.2026); файлът с блоковете е на канал 6
\ ---- $F01C ( блок -- грешка )  блок = [функция:1][p1:2][p3:2]; резултатите се връщат в p1 и p3
\ : BIOS прави дума за вход на BIOS-а: копие на (INCL с друг адрес след JSR
: BIOS ( АДРЕС -- ) ALIGN HERE 1+ =: ['] (INCL 1- H 14 (CMOVE SWAP H 5 + ! TO H ;
$F01C BIOS (FIO
1024 CONST 1K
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
: #BLKS ( -- n ) FSIZE 64 * SWAP DUP 1023 AND IF 1 ELSE 0 THEN SWAP HW>B U2/ U2/ + + ;
\ ---- 1: блок направо в паметта, без буфери
: FILL ( адрес n знак -- ) OVER 0= IF 2DROP DROP EXIT THEN
   PUSH OVER POP SWAP C! 1- DUP 0= IF 2DROP EXIT THEN PUSH DUP 1+ POP (CMOVE DROP ;
: >BLK ( num -- ) DUP #BLKS U< 0= IF ." няма блок " U. CR ABORT THEN 1K A! 0 16 +* FSEEK ;
: RBLK ( адрес num -- ) >BLK DUP 1K FREAD PUSH I + 1K POP - 0 FILL ;       \ непълен последен блок: остатъкът е 0
: WBLK ( адрес num -- ) >BLK 1K FWRITE ;
: BLOAD ( адрес num n -- ) BEGIN DUP WHILE PUSH 2DUP RBLK 1+ SWAP 1K + SWAP POP 1- REPEAT 2DROP DROP ;
: BSAVE ( адрес num n -- ) BEGIN DUP WHILE PUSH 2DUP WBLK 1+ SWAP 1K + SWAP POP 1- REPEAT 2DROP DROP ;
\ ---- 3: четири буфера (както fLUSH.CF в c4f)
4 CONST NBUFS
CREATE BUF0 4096 ALLOT
CREATE BUFS   -1 , -1 , -1 , -1 ,               \ кой блок е в буфера; -1 = празен
CREATE FBUFS   0 ,  0 ,  0 ,  0 ,               \ <> 0 = променен
0 VALUE PREV                                    \ последно използваният буфер
0 VALUE USE                                     \ последно зареденият
: @BUF PREV 1K * BUF0 + ;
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
   DUP #BLKS U< 0= IF ." няма блок " U. CR ABORT THEN `NEW SWAP ^NUM ! DUP 1K 0 FILL ;
: BLOCK ( num -- адрес ) DUP ?BUF IF DROP @BUF EXIT THEN `NEW SWAP 2DUP RBLK ^NUM ! ;
\ ---- файл с блокове
: -USE FLUSH FCLOSE ;
: USED ( име -- ) FLUSH FOPEN IF ." няма такъв файл" CR ABORT THEN ;
: USING TOKEN? USED ;
: `PAD FSIZE DROP 1023 AND IF @BUF #BLKS 1- 2DUP RBLK WBLK THEN ;     \ допълва непълния последен блок с нули
: BLKS+ ( n -- ) FLUSH `PAD @BUF 1K 32 FILL                              \ n нови празни блока в края
   BEGIN DUP WHILE FSIZE FSEEK @BUF 1K FWRITE 1- REPEAT DROP ;
: NEWFILE ( n -- ) FLUSH TOKEN? DUP FOPEN 0= IF ." вече го има" CR ABORT THEN 3 4 FIO IO? BLKS+ ;   \ n NEWFILE ИМЕ
\ ---- блокове с текст: 16 реда по 64 знака
0 VALUE SCR
0 VALUE BLK
CREATE LNS 256 ALLOT                            \ по един ред за всяко от 4-те нива на LOAD
: CLEAN ( адрес n -- ) BEGIN DUP WHILE PUSH DUP C@ 32 U< IF 32 OVER C! THEN 1+ POP 1- REPEAT 2DROP ;
: LN> ( num ред към -- ) PUSH 64 * SWAP BLOCK + I 64 (CMOVE DROP POP 64 CLEAN ;
: LVL ( -- нивото ) ETIB LNS - DUP 1- 256 U< IF 64 U/MOD NIP ELSE DROP 0 THEN ;
: LOAD ( num -- ) LVL DUP 4 = IF ." LOAD: повече от 4 нива" CR ABORT THEN
   64 * LNS + PUSH BLK PUSH TO BLK                                 \ R: редът  старият BLK
   0 BEGIN DUP 16 U< WHILE BLK OVER J LN> J SWAP PUSH 64 EVAL POP 1+ REPEAT DROP POP TO BLK RDROP ;
: THRU ( от до -- ) PUSH 1- BEGIN 1+ DUP I > 0= WHILE DUP PUSH LOAD POP REPEAT DROP RDROP ;
: LIST ( num -- ) DUP TO SCR U. CR 0 BEGIN DUP 16 U< WHILE
     DUP 10 U< IF SPACE THEN DUP U. SPACE SCR OVER LNS LN> LNS 64 TYPE CR 1+ REPEAT DROP ;
: WIPE ( num -- ) DUP TO SCR BUFFER 1K 32 FILL UPDATE ;
: COPY ( от към -- ) SWAP BLOCK SWAP BUFFER 1K (CMOVE DROP UPDATE ;
: P ( ред -- ) 15 AND 64 * SCR BLOCK + DUP 64 32 FILL PUSH                 \ ред P текст: сменя реда в SCR
   0 PARSE 64 UMIN POP SWAP (CMOVE DROP UPDATE ;
