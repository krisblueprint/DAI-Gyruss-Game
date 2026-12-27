; ===== GYRUSS-kloon voor de DAI (8080 + AM9511) =====
STK     EQU 0x6190
VARS    EQU 0x0500
LA      EQU 0x0600          ; 266 woorden: adres van de modebyte van elke grafische lijn
STARS   EQU 0x5900          ; NST * 10 bytes
ENEM    EQU 0x0A00          ; NE * 16 bytes
BUL     EQU 0x0AA0          ; NB * 8 bytes
RING    EQU 0x5800          ; 64 * 2 bytes (dx,dy)
SINF    EQU 0x0B00          ; 256 * 4 bytes float sin
SINT    EQU 0x0F00          ; 256 bytes sin * 127
NST     EQU 40
NE      EQU 10
NB      EQU 8
SPR     EQU 0x3000
SPRH    EQU 0x30
CELLT   EQU 0x5000
BITS8   EQU 0x5100
RAIN    EQU 0x5110
APUD    EQU 0xFB00
APUC    EQU 0xFB02
V_SA    EQU VARS+0
V_SPS   EQU VARS+1
V_SPX   EQU VARS+2
V_SPY   EQU VARS+3
V_KEY   EQU VARS+4
V_FCD   EQU VARS+5
V_SCORE EQU VARS+6
V_HI    EQU VARS+9
V_LIVES EQU VARS+12
V_LEVEL EQU VARS+13
V_RND   EQU VARS+14
V_STATE EQU VARS+16
V_TICK  EQU VARS+17
V_ALIVE EQU VARS+19
V_MPOS  EQU VARS+20
V_SFX   EQU VARS+21
V_NOIS  EQU VARS+22
V_DEAD  EQU VARS+23
V_RINGI EQU VARS+24
V_INV   EQU VARS+25
V_HUDT  EQU VARS+26
V_HUDB  EQU VARS+28
V_SDX   EQU VARS+30
V_SDY   EQU VARS+31
V_EP    EQU VARS+32
V_TMP   EQU VARS+36
V_T2    EQU VARS+37
V_T3    EQU VARS+38
V_T4    EQU VARS+39
V_MT    EQU VARS+40
V_BLNK  EQU VARS+41
V_GOT   EQU VARS+42
V_CNT   EQU VARS+43
V_VEC   EQU VARS+48
V_LX    EQU VARS+50
V_RW    EQU VARS+51
V_CL    EQU VARS+52
V_BX    EQU VARS+53
V_BY    EQU VARS+54
V_T4B   EQU VARS+55
V_V3    EQU VARS+56
V_SFXT  EQU VARS+57
V_GP    EQU VARS+58
ID_E0   EQU 16
ID_B    EQU 24
ID_BS   EQU 25
ID_X    EQU 26
ID_EB   EQU 30
V_PH    EQU VARS+60
V_PAD   EQU VARS+62         ; 0 = toetsen, 1 = paddle/joystick
V_PK    EQU VARS+63         ; vorige stand van de P-toets
V_D0    EQU VARS+64         ; deler van toonkanaal 0 (wordt hersteld na een paddle-meting)

        ORG 0x1000
        JMP START
; ---------------------------------------------------------------- start
START:  DI
        LXI SP,STK
        CALL INITMEM
        LXI H,0x1234
        SHLD V_RND
        CALL BUILD
        CALL SILENT
        LDA APUC
        CPI 0xFF
        JNZ APUOK
        LXI H,MNOAPU
        CALL BOTTOM
NOAP:   JMP NOAP
APUOK:  LXI H,MCALC
        CALL BOTTOM
        CALL MKSIN
        CALL MKRING
        CALL INITSTARS
        CALL TITLEINIT
MAIN:   CALL KEYSCAN
        LDA V_STATE
        ORA A
        JZ MTITLE
        CPI 1
        JZ MPLAY
        ; game over
        CALL FRAMEBASE
        LDA V_KEY
        ANI 4
        JZ MAIN
        LDA V_BLNK
        ORA A
        JNZ MAIN
        CALL TITLEINIT
        JMP MAIN
MTITLE: CALL FRAMEBASE
        LDA V_KEY
        ANI 8
        MOV B,A
        LDA V_PK
        MOV C,A
        MOV A,B
        STA V_PK
        ORA A
        JZ MT1
        MOV A,C
        ORA A
        JNZ MT1             ; alleen bij het indrukken van P
        LDA V_PAD
        XRI 1
        STA V_PAD
        CALL SELMSG
        CALL BOTTOM
MT1:
        LDA V_KEY
        ANI 4
        JNZ GOSTART
        LDA V_TICK
        ANI 15
        JNZ MAIN
        CALL BLINKMSG
        JMP MAIN
GOSTART: CALL NEWGAME
        JMP MAIN
MPLAY:  CALL GAMETICK
        JMP MAIN

; frame basis: sterren, ring, muziek, sfx, HUD
FRAMEBASE:
        CALL STARTICK
        CALL RINGTICK
        CALL RASTER
        CALL SNDTICK
        LHLD V_TICK
        INX H
        SHLD V_TICK
        LDA V_BLNK
        ORA A
        JZ FB9
        DCR A
        STA V_BLNK
FB9:    RET

; ---------------------------------------------------------------- scherm
BUILD:  LXI H,0xBFFF
        MVI B,0x80
        CALL SB
        MVI B,0x9F
        CALL SB
        MVI B,0xAC
        CALL SB
        MVI B,0xBA
        CALL SB
        SHLD V_HUDT
        CALL TXTBAND
        LXI B,LA
        LXI D,266
        XRA A
        STA V_TMP
GL:     MOV A,L
        STAX B
        INX B
        MOV A,H
        STAX B
        INX B
        MVI M,0x20
        DCX H
        PUSH D
        LDA V_TMP
        MOV E,A
        ANI 7
        MVI A,0x40
        JNZ GL2
        MOV A,E
        RRC
        RRC
        RRC
        ANI 0x1F
        MOV E,A
        MVI D,0
        PUSH H
        LXI H,RAIN
        DAD D
        MOV A,M
        POP H
        ORI 0xF0
GL2:    MOV M,A
        DCX H
        LDA V_TMP
        INR A
        STA V_TMP
        MVI D,88
        XRA A
GZ:     MOV M,A
        DCX H
        DCR D
        JNZ GZ
        POP D
        DCX D
        MOV A,D
        ORA E
        JNZ GL
        SHLD V_HUDB
        CALL TXTBAND
        RET
SB:     MVI M,0x20
        DCX H
        MOV M,B
        DCX H
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        RET
TXTBAND:
        MVI M,0x6F
        DCX H
        MVI M,0x40
        DCX H
        MVI B,44
TB1:    MVI M,0x20
        DCX H
        MVI M,0
        DCX H
        DCR B
        JNZ TB1
        RET

; ---------------------------------------------------------------- tekst
; TPOS: HL = bandkop, A = cel -> DE = adres eerste byte van die cel
TPOS:   ADD A
        MOV E,A
        MVI D,0
        INX D
        INX D
        MOV A,L
        SUB E
        MOV E,A
        MOV A,H
        SBB D
        MOV D,A
        RET
; PRINTAT: HL = tekst (0-afgesloten), DE = adres van cel, schrijft verder
PRT:    MOV A,M
        ORA A
        RZ
        STAX D
        DCX D
        DCX D
        INX H
        JMP PRT
; wis band: HL=bandkop
CLRBAND:
        DCX H
        DCX H
        MVI B,44
CB1:    MVI M,0x20
        DCX H
        DCX H
        DCR B
        JNZ CB1
        RET
; BOTTOM: HL=tekst -> wis onderband en print vanaf cel 2
BOTTOM: PUSH H
        LHLD V_HUDB
        CALL CLRBAND
        LHLD V_HUDB
        MVI A,2
        CALL TPOS
        POP H
        JMP PRT
TOPMSG: PUSH H
        LHLD V_HUDT
        CALL CLRBAND
        LHLD V_HUDT
        MVI A,2
        CALL TPOS
        POP H
        JMP PRT
; BCD-cijfers: HL = 3 bytes (laag eerst), DE = cel-adres -> 6 tekens
PRBCD:  INX H
        INX H
        MOV A,M
        CALL PRB2
        DCX H
        MOV A,M
        CALL PRB2
        DCX H
        MOV A,M
        CALL PRB2
        RET
PRB2:   PUSH PSW
        RRC
        RRC
        RRC
        RRC
        ANI 15
        ADI 0x30
        STAX D
        DCX D
        DCX D
        POP PSW
        ANI 15
        ADI 0x30
        STAX D
        DCX D
        DCX D
        RET
; HUD tekenen tijdens spel
HUD:    LHLD V_HUDT
        CALL CLRBAND
        LHLD V_HUDT
        MVI A,1
        CALL TPOS
        LXI H,TSCORE
        CALL PRT
        LXI H,V_SCORE
        CALL PRBCD
        LHLD V_HUDT
        MVI A,18
        CALL TPOS
        LXI H,THI
        CALL PRT
        LXI H,V_HI
        CALL PRBCD
        LHLD V_HUDT
        MVI A,34
        CALL TPOS
        LXI H,TLVL
        CALL PRT
        LDA V_LEVEL
        ADI 0x30
        STAX D
        LHLD V_HUDB
        CALL CLRBAND
        LHLD V_HUDB
        MVI A,2
        CALL TPOS
        LXI H,TLIVES
        CALL PRT
        LDA V_LIVES
        ADI 0x30
        STAX D
        RET

; ---------------------------------------------------------------- pixels en sprites
; GETADR: B=dx, C=dy (signed) -> HL = adres eerste byte, DE verstoord
GETADR: MOV A,C
        ADI 133
        MOV L,A
        MVI H,0
        DAD H
        LXI D,LA
        DAD D
        MOV E,M
        INX H
        MOV D,M
        MVI H,0x50
        MOV L,B
        MOV A,M
        MOV L,A
        MVI H,0
        DAD H
        INX H
        INX H
        MOV A,E
        SUB L
        MOV L,A
        MOV A,D
        SBB H
        MOV H,A
        RET
; GETPTR: als GETADR, A = bitmasker
GETPTR: CALL GETADR
        MOV A,B
        ANI 7
        ADI 0x00
        MOV E,A
        MVI D,0x51
        LDAX D
        RET
PLOT1:  CALL GETPTR
        DCX H
        ORA M
        MOV M,A
        RET
PLOT2:  CALL GETPTR
        ORA M
        MOV M,A
        RET
PLOT3:  CALL GETPTR
        MOV D,A
        ORA M
        MOV M,A
        DCX H
        MOV A,D
        ORA M
        MOV M,A
        RET
UNPLOT: CALL GETPTR
        CMA
        MOV D,A
        ANA M
        MOV M,A
        DCX H
        MOV A,D
        ANA M
        MOV M,A
        RET
; SPRDRAW: A = sprite id, B=dx0, C=dy0
SPRDRAW:
        PUSH PSW
        CALL GETADR
        MOV A,B
        ANI 7
        RRC
        RRC
        RRC
        MOV E,A
        POP PSW
        ADI SPRH
        MOV D,A
        LXI B,0xFFAA
{{DRAWROWS}}
        RET
; SPRERASE: B=dx0, C=dy0
SPRERASE:
        CALL GETADR
        LXI B,0xFFAA
{{ERASEROWS}}
        RET

; ---------------------------------------------------------------- toetsenbord
KEYSCAN:
        MVI A,0x01
        STA 0xFF07
        LDA 0xFF01
        MOV B,A
        MVI A,0x04
        STA 0xFF07
        LDA 0xFF01
        MOV C,A
        MVI A,0x08
        STA 0xFF07
        LDA 0xFF01
        MOV D,A
        MVI A,0x20
        STA 0xFF07
        LDA 0xFF01
        MOV E,A
        XRA A
        MOV L,A
        MOV A,C
        ANI 0x60
        JZ K1
        MVI L,1
K1:     MOV A,B
        ANI 0x20
        JNZ K2
        MOV A,D
        ANI 0x40
        JZ K3
K2:     MOV A,L
        ORI 2
        MOV L,A
K3:     MOV A,E
        ANI 0x20
        JZ K4
        MOV A,L
        ORI 4
        MOV L,A
K4:     MOV A,B
        ANI 0x10
        JZ K5
        MOV A,L
        ORI 8
        MOV L,A
K5:     LDA V_PAD
        ORA A
        JZ K6
        CALL PADSCAN
K6:     MOV A,L
        STA V_KEY
        RET

; ---------------------------------------------------------------- paddle / joystick
; De DAI-paddle: FD06 bit 3 = paddle aan, bits 0-2 = keuze (0 = X-as van poort 1), een leesactie van FD01 start de
; pulsen, de pulsduur wordt gemeten met teller 0 van de 8253 (poort-gate). Knoppen A en B = bit 4 en 5 van FD00.
; In: L = toetsbits. Uit: L met links (1), rechts (2) en vuur (4) erbij.
PADSCAN:
        LDA 0xFD00
        ANI 0x30
        JZ PD1
        MOV A,L
        ORI 4
        MOV L,A
PD1:    MVI A,0x38          ; paddle aan, keuze 0, cassettemotoren uit
        STA 0xFD06
        MVI A,0x30          ; teller 0, mode 0, 16 bit
        STA 0xFC06
        LXI D,0xFFFF
        MOV A,E
        STA 0xFC00
        MOV A,D
        STA 0xFC00
        LDA 0xFD01          ; start de pulsen
        LXI D,0
PD2:    XRA A               ; teller 0 vastleggen
        STA 0xFC06
        LDA 0xFC00
        MOV C,A
        LDA 0xFC00
        MOV B,A
        MOV A,C
        CMP E
        JNZ PD3
        MOV A,B
        CMP D
        JZ PD4              ; twee gelijke metingen: de puls is voorbij
PD3:    MOV D,B
        MOV E,C
        JMP PD2
PD4:    MVI A,0x30          ; paddle uit
        STA 0xFD06
        MVI A,0x36          ; toonkanaal 0 herstellen
        STA 0xFC06
        LDA V_D0
        STA 0xFC00
        LDA V_D0+1
        STA 0xFC00
        MOV A,B             ; gemeten waarde = 65535 - teller (aantal klokken), minus 50 = positie
        CMA
        ORA A
        JNZ PD6             ; boven 255: helemaal rechts
        MOV A,C
        CMA
        SUI 50
        JC PD7              ; onder 0: helemaal links
        JMP PD8
PD6:    MVI A,0xFF
PD8:    CPI 100
        JNC PD5
PD7:    MOV A,L             ; links = bit 0 (hoek +3)
        ORI 1
        MOV L,A
        RET
PD5:    CPI 146
        RC
        MOV A,L             ; rechts = bit 1 (hoek -3)
        ORI 2
        MOV L,A
        RET

; ---------------------------------------------------------------- APU
APUWAIT:
        LDA APUC
        ANI 0x80
        JNZ APUWAIT
        RET
APUCMD: STA APUC
        JMP APUWAIT
; P16: DE -> stack
P16:    MOV A,E
        STA APUD
        MOV A,D
        STA APUD
        RET
; P32: (HL) -> stack (laag eerst); HL na afloop +3
P32:    MOV A,M
        STA APUD
        INX H
        MOV A,M
        STA APUD
        INX H
        MOV A,M
        STA APUD
        INX H
        MOV A,M
        STA APUD
        RET
; O16: stack -> HL
O16:    LDA APUD
        MOV H,A
        LDA APUD
        MOV L,A
        RET
; O32: stack -> (HL..HL+3); HL blijft het beginadres
O32:    PUSH H
        INX H
        INX H
        INX H
        LDA APUD
        MOV M,A
        DCX H
        LDA APUD
        MOV M,A
        DCX H
        LDA APUD
        MOV M,A
        DCX H
        LDA APUD
        MOV M,A
        POP H
        RET
; MULSB: A = s (signed), C = r (0..127) -> A = (r*s)>>7 (signed)
MULSB:  PUSH H
        PUSH D
        PUSH PSW
        MOV E,C
        MVI D,0
        CALL P16
        POP PSW
        MOV E,A
        MVI D,0
        ORA A
        JP MS1
        MVI D,0xFF
MS1:    CALL P16
        MVI A,0x6E
        CALL APUCMD
        CALL O16
        DAD H
        MOV A,H
        POP D
        POP H
        RET
SINPTR: MOV L,A
        MVI H,0
        DAD H
        DAD H
        LXI D,SINF
        DAD D
        RET
; sinustabel met de AM9511: SINF (float) en SINT (byte)
MKSIN:  LXI D,0
MK1:    PUSH D
        CALL P16
        MVI A,0x1D
        CALL APUCMD
        LXI H,FKSIN
        CALL P32
        MVI A,0x12
        CALL APUCMD
        MVI A,0x02
        CALL APUCMD
        MVI A,0x17
        CALL APUCMD
        POP D
        PUSH D
        MOV L,E
        MVI H,0
        DAD H
        DAD H
        LXI D,SINF
        DAD D
        CALL O32
        LXI H,FK127
        CALL P32
        MVI A,0x12
        CALL APUCMD
        MVI A,0x1F
        CALL APUCMD
        CALL O16
        MOV A,L
        POP D
        PUSH D
        MVI H,0x0F
        MOV L,E
        MOV M,A
        POP D
        INR E
        JNZ MK1
        RET

INITMEM:
        LXI H,0x0500
        MVI B,0
        XRA A
IM1:    MOV M,A
        INX H
        DCR B
        JNZ IM1
        LXI H,0x0A00
        MVI B,0
IM2:    MOV M,A
        INX H
        DCR B
        JNZ IM2
        MVI A,0xFF
        STA V_SPS
        LXI H,ENEM+12
        MVI B,NE
IM3:    MOV M,A
        LXI D,16
        DAD D
        DCR B
        JNZ IM3
        LXI H,BUL+7
        MVI B,NB
IM4:    MOV M,A
        LXI D,8
        DAD D
        DCR B
        JNZ IM4
        RET

; regenboog-raster: elke 8e lijn laadt kleurregister 3; elke 2e tick schuift het patroon op
RASTER: LDA V_TICK
        ANI 1
        RNZ
        LDA V_PH
        INR A
        STA V_PH
        MOV C,A
        LXI H,LA
        MVI B,34
RS1:    MOV E,M
        INX H
        MOV D,M
        INX H
        PUSH H
        PUSH B
        MOV A,B
        ADD C
        ANI 0x1F
        ADI 0x10
        MOV L,A
        MVI H,0x51
        MOV A,M
        ORI 0xF0
        DCX D
        STAX D
        POP B
        POP H
        LXI D,14
        DAD D
        DCR B
        JNZ RS1
        RET
