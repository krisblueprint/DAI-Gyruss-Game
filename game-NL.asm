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
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        DAD B
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        DAD B
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        DAD B
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        DAD B
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        DAD B
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        DAD B
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        DAD B
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        LDAX D
        ORA M
        MOV M,A
        INX D
        DCX H
        RET
; SPRERASE: B=dx0, C=dy0
SPRERASE:
        CALL GETADR
        LXI B,0xFFAA
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        DAD B
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        DAD B
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        DAD B
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        DAD B
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        DAD B
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        DAD B
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        DAD B
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        MVI M,0
        DCX H
        MVI M,0
        DCX H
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
; ---------------------------------------------------------------- random
RAND:   LHLD V_RND
        MOV D,H
        MOV E,L
        DAD H
        DAD H
        DAD D
        LXI D,0x3619
        DAD D
        SHLD V_RND
        MOV A,H
        XRA L
        RET
; RNDV: willekeurige snelheid in HL (signed, |v| >= 20)
RNDV:   CALL RAND
        MOV L,A
        MVI H,0
        ORA A
        JP RV1
        MVI H,0xFF
RV1:    DAD H
        MOV A,H
        ORA A
        JZ RVP
        INR A
        JZ RVN
        RET
RVP:    MOV A,L
        CPI 20
        RNC
        LXI H,20
        RET
RVN:    MOV A,L
        CPI 0xEC
        RC
        LXI H,0xFFEC
        RET

; ---------------------------------------------------------------- sterrenveld
; ster: +0 x(2) +2 vx(2) +4 y(2) +6 vy(2) +8 pdx +9 pdy (0x80 = niets getekend)
INITSTARS:
        LXI H,STARS
        MVI A,NST
        STA V_CNT
IS1:    SHLD V_EP
        CALL STRESP
        ; verspreid: laat elke ster een willekeurig aantal stappen vooruit lopen
        CALL RAND
        ANI 63
        MOV B,A
IS2:    MOV A,B
        ORA A
        JZ IS3
        PUSH B
        LHLD V_EP
        CALL STEPAX
        CALL STEPAX
        POP B
        DCR B
        JMP IS2
IS3:    LHLD V_EP
        LXI D,10
        DAD D
        LDA V_CNT
        DCR A
        STA V_CNT
        JNZ IS1
        RET
; STEPAX: HL = asrecord (x lo) -> x+=v, v+=v>>4; HL = volgende record, A = geheel deel van x
STEPAX: MOV E,M
        INX H
        MOV D,M
        INX H
        PUSH H
        MOV C,M
        INX H
        MOV B,M
        MOV A,E
        ADD C
        MOV E,A
        MOV A,D
        ADC B
        MOV D,A
        MOV H,B
        MOV L,C
        MOV A,H
        RLC
        MOV A,H
        RAR
        MOV H,A
        MOV A,L
        RAR
        MOV L,A
        MOV A,H
        RLC
        MOV A,H
        RAR
        MOV H,A
        MOV A,L
        RAR
        MOV L,A
        MOV A,H
        RLC
        MOV A,H
        RAR
        MOV H,A
        MOV A,L
        RAR
        MOV L,A
        MOV A,H
        RLC
        MOV A,H
        RAR
        MOV H,A
        MOV A,L
        RAR
        MOV L,A
        DAD B
        POP B
        MOV A,L
        STAX B
        INX B
        MOV A,H
        STAX B
        INX B
        PUSH B
        DCX B
        DCX B
        DCX B
        DCX B
        MOV A,E
        STAX B
        INX B
        MOV A,D
        STAX B
        POP H
        RET
STRESP: LHLD V_EP
        MVI M,0
        INX H
        MVI M,0
        INX H
        PUSH H
        CALL RNDV
        XCHG
        POP H
        MOV M,E
        INX H
        MOV M,D
        INX H
        MVI M,0
        INX H
        MVI M,0
        INX H
        PUSH H
        CALL RNDV
        XCHG
        POP H
        MOV M,E
        INX H
        MOV M,D
        INX H
        MVI M,0x80
        INX H
        MVI M,0
        RET
STARXOR:
        MOV A,B
        ORA A
        JP SX1
        CMA
        INR A
SX1:    CPI 48
        JNC SXF
        MOV A,C
        ORA A
        JP SX2
        CMA
        INR A
SX2:    CPI 48
        JNC SXF
        CALL GETPTR
        DCX H
        XRA M
        MOV M,A
        RET
SXF:    CALL GETPTR
        MOV D,A
        XRA M
        MOV M,A
        DCX H
        MOV A,D
        XRA M
        MOV M,A
        RET
STARTICK:
        LXI H,STARS
        MVI A,NST
        STA V_CNT
ST1:    SHLD V_EP
        LXI D,8
        DAD D
        MOV A,M
        CPI 0x80
        JZ ST2
        MOV B,A
        INX H
        MOV C,M
        CALL STARXOR
ST2:    LHLD V_EP
        CALL STEPAX
        STA V_T2
        CALL STEPAX
        STA V_T3
        LDA V_T2
        ADI 118
        CPI 237
        JNC ST9
        LDA V_T3
        ADI 118
        CPI 237
        JNC ST9
        LHLD V_EP
        LXI D,8
        DAD D
        LDA V_T2
        MOV M,A
        MOV B,A
        INX H
        LDA V_T3
        MOV M,A
        MOV C,A
        CALL STARXOR
        JMP STN
ST9:    CALL STRESP
STN:    LHLD V_EP
        LXI D,10
        DAD D
        LDA V_CNT
        DCR A
        STA V_CNT
        JNZ ST1
        RET

; ---------------------------------------------------------------- ring
MKRING: LXI H,RING
        SHLD V_EP
        XRA A
        STA V_T4
MR1:    LDA V_T4
        ADD A
        ADD A
        MOV B,A
        ADI 64
        MOV E,A
        MVI D,0x0F
        LDAX D
        MVI C,108
        CALL MULSB
        LHLD V_EP
        MOV M,A
        INX H
        MOV A,B
        MOV E,A
        MVI D,0x0F
        LDAX D
        MVI C,108
        PUSH H
        CALL MULSB
        POP H
        MOV M,A
        INX H
        SHLD V_EP
        LDA V_T4
        INR A
        STA V_T4
        CPI 64
        JNZ MR1
        RET
RINGTICK:
        MVI B,5
RT1:    PUSH B
        LDA V_RINGI
        ADD A
        MOV L,A
        MVI H,0
        LXI D,RING
        DAD D
        MOV B,M
        INX H
        MOV C,M
        PUSH B
        CALL PLOT2
        POP B
        INR B
        CALL PLOT2
        LDA V_RINGI
        INR A
        ANI 63
        STA V_RINGI
        POP B
        DCR B
        JNZ RT1
        RET

; ---------------------------------------------------------------- geluid
SILENT: XRA A
        STA 0xFD04
        STA 0xFD05
        STA V_NOIS
        RET
; TONE: A = kanaal 0..2, DE = deler
TONE:   MOV C,A
        RRC
        RRC
        ORI 0x36
        STA 0xFC06          ; 8253: de adreslijnen A1 en A2 kiezen het register (FC00, FC02, FC04, FC06)
        MOV A,C
        ADD A
        MOV L,A
        MVI H,0xFC
        MOV M,E
        MOV M,D
        MOV A,C
        ORA A
        RNZ
        XCHG
        SHLD V_D0           ; deler van kanaal 0 onthouden voor de paddle-meting
        XCHG
        RET
SNDTICK:
        LDA V_TICK
        ANI 3
        JNZ SN9
        LDA V_MPOS
        INR A
        ANI 63
        STA V_MPOS
        MOV L,A
        MVI H,0
        DAD H
        LXI D,MUSIC
        DAD D
        MOV E,M
        INX H
        MOV D,M
        XRA A
        CALL TONE
        LDA V_MPOS
        ANI 0x38
        RRC
        RRC
        MOV L,A
        MVI H,0
        LXI D,BASS
        DAD D
        MOV E,M
        INX H
        MOV D,M
        MVI A,1
        CALL TONE
SN9:    LDA V_SFX
        ORA A
        JZ SNV
        DCR A
        STA V_SFX
        MOV B,A
        LDA V_SFXT
        CPI 1
        JNZ SNE
        MOV A,B
        CMA
        ADI 6
        MOV L,A
        MVI H,0
        DAD H
        DAD H
        DAD H
        DAD H
        DAD H
        DAD H
        DAD H
        LXI D,400
        DAD D
        XCHG
        MVI A,2
        CALL TONE
        MVI A,9
        STA V_V3
        XRA A
        STA V_NOIS
        JMP SNW
SNE:    MOV A,B
        CMA
        ADI 40
        MOV L,A
        MVI H,0
        DAD H
        DAD H
        DAD H
        DAD H
        LXI D,7000
        DAD D
        XCHG
        MVI A,2
        CALL TONE
        MOV A,B
        RRC
        RRC
        ANI 15
        STA V_NOIS
        STA V_V3
        JMP SNW
SNV:    XRA A
        STA V_V3
        STA V_NOIS
SNW:    LDA V_NOIS
        RLC
        RLC
        RLC
        RLC
        MOV B,A
        LDA V_V3
        ORA B
        STA 0xFD05
        MVI A,0x79
        STA 0xFD04
        RET
; sfx starten: A = type (1 schot, 2 explosie, 3 grote explosie)
SFX:    STA V_SFXT
        CPI 1
        MVI A,6
        JZ SFX1
        MVI A,30
SFX1:   STA V_SFX
        RET

; ---------------------------------------------------------------- titel
; letters 5x7 (laagste 5 bits, bit4 = links)
LETTERS: DB 0x0E,0x11,0x10,0x17,0x11,0x11,0x0E
         DB 0x11,0x11,0x0A,0x04,0x04,0x04,0x04
         DB 0x1E,0x11,0x11,0x1E,0x14,0x12,0x11
         DB 0x11,0x11,0x11,0x11,0x11,0x11,0x0E
         DB 0x0F,0x10,0x10,0x0E,0x01,0x01,0x1E
         DB 0x0F,0x10,0x10,0x0E,0x01,0x01,0x1E
; TITLEDRAW: HL = plotroutine (PLOT3 of UNPLOT)
TITLEDRAW:
        SHLD V_VEC
        LXI H,LETTERS
        SHLD V_EP
        MVI A,0xAB
        STA V_LX
        MVI A,6
        STA V_T4
TD1:    MVI A,0xB2
        STA V_T3
        MVI A,7
        STA V_RW
TD2:    LHLD V_EP
        MOV A,M
        INX H
        SHLD V_EP
        STA V_MT
        LDA V_LX
        STA V_T2
        MVI A,5
        STA V_CL
TD3:    LDA V_MT
        ANI 0x10
        CNZ BLOCK5
        LDA V_MT
        ADD A
        STA V_MT
        LDA V_T2
        ADI 5
        STA V_T2
        LDA V_CL
        DCR A
        STA V_CL
        JNZ TD3
        LDA V_T3
        ADI 5
        STA V_T3
        LDA V_RW
        DCR A
        STA V_RW
        JNZ TD2
        LDA V_LX
        ADI 30
        STA V_LX
        LDA V_T4
        DCR A
        STA V_T4
        JNZ TD1
        RET
BLOCK5: MVI A,5
        STA V_BY
BK1:    MVI A,5
        STA V_BX
BK2:    LDA V_BX
        MOV B,A
        LDA V_T2
        ADD B
        DCR A
        MOV B,A
        LDA V_BY
        MOV C,A
        LDA V_T3
        ADD C
        DCR A
        MOV C,A
        CALL DOPLOT
        LDA V_BX
        DCR A
        STA V_BX
        JNZ BK2
        LDA V_BY
        DCR A
        STA V_BY
        JNZ BK1
        RET
DOPLOT: LHLD V_VEC
        PCHL
TITLEINIT:
        CALL CLEARALL
        XRA A
        STA V_STATE
        STA V_BLNK
        LXI H,PLOT3
        CALL TITLEDRAW
        LXI H,MTITLE1
        CALL TOPMSG
        CALL SELMSG
        CALL BOTTOM
        RET
SELMSG: LDA V_PAD
        ORA A
        LXI H,MSTART
        RZ
        LXI H,MSTARTP
        RET
BLINKMSG:
        LDA V_T4B
        XRI 1
        STA V_T4B
        JZ BM1
        CALL SELMSG
        JMP BOTTOM
BM1:    LHLD V_HUDB
        JMP CLRBAND
; ---------------------------------------------------------------- spel
; EF: A = offset -> HL = V_EP + A
EF:     LHLD V_EP
        MOV E,A
        MVI D,0
        DAD D
        RET
CLEARALL:
        LDA V_SPS
        CPI 0xFF
        JZ CA1
        LDA V_SPX
        MOV B,A
        LDA V_SPY
        MOV C,A
        CALL SPRERASE
CA1:    MVI A,0xFF
        STA V_SPS
        LXI H,ENEM
        MVI A,NE
        STA V_CNT
CA2:    SHLD V_EP
        CALL ENERASE
        LHLD V_EP
        MVI M,0
        LXI D,16
        DAD D
        LDA V_CNT
        DCR A
        STA V_CNT
        JNZ CA2
        LXI H,BUL
        MVI A,NB
        STA V_CNT
CA4:    SHLD V_EP
        CALL BULKILL
        LHLD V_EP
        LXI D,8
        DAD D
        LDA V_CNT
        DCR A
        STA V_CNT
        JNZ CA4
        RET

NEWGAME:
        LXI H,UNPLOT
        CALL TITLEDRAW
        XRA A
        STA V_SCORE
        STA V_SCORE+1
        STA V_SCORE+2
        STA V_DEAD
        STA V_FCD
        MVI A,3
        STA V_LIVES
        MVI A,1
        STA V_LEVEL
        STA V_STATE
        MVI A,64
        STA V_SA
        MVI A,40
        STA V_INV
        CALL STARTLEVEL
        CALL HUD
        RET

STARTLEVEL:
        LDA V_LEVEL
        ADI 4
        CPI 11
        JC SL1
        MVI A,10
SL1:    STA V_ALIVE
        LDA V_LEVEL
        DCR A
        CPI 8
        JC SL2
        MVI A,7
SL2:    ADD A
        ADD A
        ADD A
        MOV E,A
        MVI D,0
        LXI H,FGT
        DAD D
        SHLD V_GP
        XRA A
        STA V_T4
        LXI H,ENEM
SL3:    SHLD V_EP
        LDA V_ALIVE
        MOV B,A
        LDA V_T4
        MOV C,A
        CMP B
        JNC SL4
        MVI M,3
        INX H
        MOV A,C
        ANI 1
        MOV M,A
        MVI A,13
        CALL EF
        LDA V_T4
        ADD A
        ADD A
        ADD A
        ADI 6
        MOV M,A
        JMP SL5
SL4:    MVI M,0
SL5:    LHLD V_EP
        LXI D,16
        DAD D
        LDA V_T4
        INR A
        STA V_T4
        CPI NE
        JNZ SL3
        RET

GAMETICK:
        CALL FRAMEBASE
        CALL BULLETS
        CALL ENEMIES
        CALL SHIP
        LDA V_TICK
        ANI 3
        CZ HUD
        LDA V_STATE
        CPI 1
        RNZ
        LDA V_ALIVE
        ORA A
        RNZ
        LDA V_LEVEL
        CPI 9
        JNC LV1
        INR A
        STA V_LEVEL
LV1:    CALL STARTLEVEL
        RET

; ---------------------------------------------------------------- schip
SHIP:   LDA V_DEAD
        ORA A
        JNZ SHDEAD
        LDA V_INV
        ORA A
        JZ SH0
        DCR A
        STA V_INV
SH0:    LDA V_KEY
        MOV B,A
        ANI 1
        JZ SH1
        LDA V_SA
        ADI 3
        STA V_SA
SH1:    MOV A,B
        ANI 2
        JZ SH2
        LDA V_SA
        SUI 3
        STA V_SA
SH2:    LDA V_SA
        ADI 64
        MOV E,A
        MVI D,0x0F
        LDAX D
        MVI C,108
        CALL MULSB
        STA V_SDX
        LDA V_SA
        MOV E,A
        MVI D,0x0F
        LDAX D
        MVI C,108
        CALL MULSB
        STA V_SDY
        LDA V_SPS
        CPI 0xFF
        JZ SH3
        LDA V_SPX
        MOV B,A
        LDA V_SPY
        MOV C,A
        CALL SPRERASE
        MVI A,0xFF
        STA V_SPS
SH3:    LDA V_INV
        ANI 2
        JNZ SH4
        LDA V_SDX
        SUI 4
        STA V_SPX
        MOV B,A
        LDA V_SDY
        SUI 4
        STA V_SPY
        MOV C,A
        LDA V_SA
        RRC
        RRC
        RRC
        RRC
        ANI 15
        STA V_SPS
        CALL SPRDRAW
SH4:    LDA V_FCD
        ORA A
        JZ SH5
        DCR A
        STA V_FCD
        RET
SH5:    LDA V_KEY
        ANI 4
        RZ
        CALL FIRE
        MVI A,6
        STA V_FCD
        RET
SHDEAD: LDA V_SPS
        CPI 0xFF
        JZ SD1
        LDA V_SPX
        MOV B,A
        LDA V_SPY
        MOV C,A
        CALL SPRERASE
        MVI A,0xFF
        STA V_SPS
SD1:    LDA V_DEAD
        DCR A
        STA V_DEAD
        JZ SDEND
        CMA
        ADI 25
        RRC
        RRC
        RRC
        ANI 3
        ADI ID_X
        STA V_T2
        LDA V_SDX
        SUI 4
        STA V_SPX
        MOV B,A
        LDA V_SDY
        SUI 4
        STA V_SPY
        MOV C,A
        LDA V_T2
        STA V_SPS
        JMP SPRDRAW
SDEND:  LDA V_LIVES
        ORA A
        JZ GAMEOVER
        MVI A,48
        STA V_INV
        RET
SHIPHIT:
        MVI A,24
        STA V_DEAD
        LDA V_LIVES
        DCR A
        STA V_LIVES
        MVI A,3
        JMP SFX

GAMEOVER:
        CALL CLEARALL
        LDA V_SCORE+2
        LXI H,V_HI+2
        CMP M
        JC GO9
        JNZ GO8
        LDA V_SCORE+1
        DCX H
        CMP M
        JC GO9
        JNZ GO8
        LDA V_SCORE
        DCX H
        CMP M
        JC GO9
GO8:    LDA V_SCORE
        STA V_HI
        LDA V_SCORE+1
        STA V_HI+1
        LDA V_SCORE+2
        STA V_HI+2
GO9:    MVI A,2
        STA V_STATE
        MVI A,40
        STA V_BLNK
        CALL HUD
        LXI H,MGAMEOVER
        JMP BOTTOM

; ---------------------------------------------------------------- kogels
; kogel: +0 actief +1 hoek +2 straal +3 dx +4 dy +5 pdx +6 pdy +7 psprite
FIRE:   LXI H,BUL
        MVI B,4
FI1:    MOV A,M
        ORA A
        JZ FI2
        LXI D,8
        DAD D
        DCR B
        JNZ FI1
        RET
FI2:    MVI M,1
        INX H
        LDA V_SA
        MOV M,A
        INX H
        MVI M,104
        LXI D,5
        DAD D
        MVI M,0xFF
        MVI A,1
        JMP SFX
BULKILL:
        MVI M,0
        PUSH H
        LXI D,7
        DAD D
        MOV A,M
        CPI 0xFF
        JZ BK9
        MVI M,0xFF
        DCX H
        MOV C,M
        DCX H
        MOV B,M
        CALL SPRERASE
BK9:    POP H
        RET
BULLETS:
        LXI H,BUL
        MVI A,NB
        STA V_CNT
BU1:    SHLD V_EP
        MOV A,M
        ORA A
        JZ BUN
        MOV B,A
        MVI A,2
        CALL EF
        MOV A,B
        CPI 2
        MOV A,M
        JZ BUE
        SUI 6
        MOV M,A
        CPI 6
        JC BUKILL
        JMP BU0
BUE:    ADI 3
        MOV M,A
        CPI 108
        JNC BUKILL
BU0:    MOV C,A
        DCX H
        MOV A,M
        MOV B,A
        ADI 64
        MOV E,A
        MVI D,0x0F
        LDAX D
        CALL MULSB
        STA V_T2
        MOV A,B
        MOV E,A
        MVI D,0x0F
        LDAX D
        CALL MULSB
        STA V_T3
        MVI A,3
        CALL EF
        LDA V_T2
        MOV M,A
        INX H
        LDA V_T3
        MOV M,A
        MVI A,7
        CALL EF
        MOV A,M
        CPI 0xFF
        JZ BU2
        DCX H
        MOV C,M
        DCX H
        MOV B,M
        CALL SPRERASE
BU2:    LHLD V_EP
        MOV A,M
        CPI 2
        MVI A,ID_EB
        JZ BU3
        MVI A,2
        CALL EF
        MOV A,M
        CPI 37
        MVI A,ID_BS
        JC BU3
        MVI A,ID_B
BU3:    PUSH PSW
        LDA V_T2
        SUI 4
        MOV B,A
        LDA V_T3
        SUI 4
        MOV C,A
        MVI A,5
        CALL EF
        MOV M,B
        INX H
        MOV M,C
        INX H
        POP PSW
        MOV M,A
        CALL SPRDRAW
        ; vijandelijke kogel tegen schip
        LHLD V_EP
        MOV A,M
        CPI 2
        JNZ BUN
        MVI A,2
        CALL EF
        MOV A,M
        CPI 96
        JC BUN
        LDA V_DEAD
        MOV B,A
        LDA V_INV
        ORA B
        JNZ BUN
        LDA V_T2
        LXI H,V_SDX
        SUB M
        ADI 6
        CPI 12
        JNC BUN
        LDA V_T3
        LXI H,V_SDY
        SUB M
        ADI 6
        CPI 12
        JNC BUN
        CALL SHIPHIT
        JMP BUKILL
BUKILL: LHLD V_EP
        CALL BULKILL
BUN:    LHLD V_EP
        LXI D,8
        DAD D
        LDA V_CNT
        DCR A
        STA V_CNT
        JNZ BU1
        RET
; vijand schiet: V_EP = vijand
ENFIRE: LXI H,BUL+32
        MVI B,4
EF1:    MOV A,M
        ORA A
        JZ EF2
        LXI D,8
        DAD D
        DCR B
        RZ
        JMP EF1
EF2:    MVI M,2
        INX H
        PUSH H
        CALL RAND
        ANI 7
        MOV B,A
        LDA V_SA
        ADD B
        SUI 4
        POP H
        MOV M,A
        INX H
        PUSH H
        MVI A,14
        CALL EF
        MOV A,M
        POP H
        MOV M,A
        LXI D,5
        DAD D
        MVI M,0xFF
        RET

; ---------------------------------------------------------------- vijanden
; +0 toestand +1 soort +2 hoek +3 omega +4 r(float) +8 dx +9 dy +10 pdx +11 pdy +12 psprite +13 timer +14 rint
ENEMIES:
        LXI H,ENEM
        MVI A,NE
        STA V_CNT
EN1:    SHLD V_EP
        CALL ENEMYTICK
        LHLD V_EP
        LXI D,16
        DAD D
        LDA V_CNT
        DCR A
        STA V_CNT
        JNZ EN1
        RET
ENERASE:
        MVI A,12
        CALL EF
        MOV A,M
        CPI 0xFF
        RZ
        MVI M,0xFF
        DCX H
        MOV C,M
        DCX H
        MOV B,M
        JMP SPRERASE
ENSPAWN:
        MVI A,4
        CALL EF
        XCHG
        LXI H,FR0
        MVI B,4
ESP1:   MOV A,M
        STAX D
        INX H
        INX D
        DCR B
        JNZ ESP1
        CALL RAND
        MOV B,A
        MVI A,2
        CALL EF
        MOV M,B
        CALL RAND
        ANI 1
        ADI 2
        MOV B,A
        CALL RAND
        ANI 1
        JZ ESP2
        MOV A,B
        CMA
        INR A
        MOV B,A
ESP2:   MVI A,3
        CALL EF
        MOV M,B
        RET
ENWAIT: MVI A,13
        CALL EF
        MOV A,M
        DCR A
        MOV M,A
        RNZ
        MVI A,0
        CALL EF
        MVI M,1
        JMP ENSPAWN
ENEXP:  CALL ENERASE
        MVI A,13
        CALL EF
        MOV A,M
        DCR A
        MOV M,A
        JNZ ENX1
        MVI A,0
        CALL EF
        MVI M,0
        LDA V_ALIVE
        DCR A
        STA V_ALIVE
        RET
ENX1:   MOV A,M
        RRC
        RRC
        ANI 3
        ADI ID_X
        PUSH PSW
        MVI A,8
        CALL EF
        MOV A,M
        SUI 4
        MOV B,A
        INX H
        MOV A,M
        SUI 4
        MOV C,A
        MVI A,10
        CALL EF
        MOV M,B
        INX H
        MOV M,C
        INX H
        POP PSW
        MOV M,A
        JMP SPRDRAW
ENEMYTICK:
        LHLD V_EP
        MOV A,M
        ORA A
        RZ
        CPI 3
        JZ ENWAIT
        CPI 4
        JZ ENEXP
        MVI A,2
        CALL EF
        MOV A,M
        INX H
        ADD M
        DCX H
        MOV M,A
        MVI A,4
        CALL EF
        CALL P32
        LHLD V_EP
        MOV A,M
        LHLD V_GP
        CPI 1
        JZ EM1
        INX H
        INX H
        INX H
        INX H
EM1:    CALL P32
        MVI A,0x12
        CALL APUCMD
        MVI A,0x17
        CALL APUCMD
        MVI A,4
        CALL EF
        CALL O32
        MVI A,0x1F
        CALL APUCMD
        CALL O16
        MOV B,L
        MVI A,14
        CALL EF
        MOV M,B
        MVI A,0
        CALL EF
        MOV A,M
        CPI 1
        JNZ EN2
        MOV A,B
        CPI 104
        JC EN4
        MVI M,2
        JMP EN4
EN2:    MOV A,B
        CPI 4
        JNC EN4
        CALL ENERASE
        MVI A,0
        CALL EF
        MVI M,1
        JMP ENSPAWN
EN4:    MVI A,4
        CALL EF
        CALL P32
        MVI A,2
        CALL EF
        MOV A,M
        ADI 64
        CALL SINPTR
        CALL P32
        MVI A,0x12
        CALL APUCMD
        MVI A,0x1F
        CALL APUCMD
        CALL O16
        MOV A,L
        STA V_T2
        MVI A,4
        CALL EF
        CALL P32
        MVI A,2
        CALL EF
        MOV A,M
        CALL SINPTR
        CALL P32
        MVI A,0x12
        CALL APUCMD
        MVI A,0x1F
        CALL APUCMD
        CALL O16
        MOV A,L
        STA V_T3
        MVI A,8
        CALL EF
        LDA V_T2
        MOV M,A
        INX H
        LDA V_T3
        MOV M,A
        CALL ENBULHIT
        JNC EN5x
        MVI A,0
        CALL EF
        MVI M,4
        MVI A,13
        CALL EF
        MVI M,11
        CALL ADD100
        MVI A,2
        JMP SFX
EN5x:   MVI A,0
        CALL EF
        MOV A,M
        CPI 1
        JNZ EN5
        MVI A,14
        CALL EF
        MOV A,M
        CPI 24
        JC EN5
        CPI 90
        JNC EN5
        LDA V_LEVEL
        ADI 2
        MOV B,A
        CALL RAND
        CMP B
        JNC EN5
        CALL ENFIRE
EN5:    MVI A,14
        CALL EF
        MOV A,M
        CPI 88
        JC EN6
        LDA V_DEAD
        ORA A
        JNZ EN6
        LDA V_INV
        ORA A
        JNZ EN6
        LDA V_T2
        LXI H,V_SDX
        SUB M
        ADI 8
        CPI 16
        JNC EN6
        LDA V_T3
        LXI H,V_SDY
        SUB M
        ADI 8
        CPI 16
        JNC EN6
        CALL SHIPHIT
        MVI A,0
        CALL EF
        MVI M,4
        MVI A,13
        CALL EF
        MVI M,11
        RET
EN6:    MVI A,14
        CALL EF
        MOV A,M
        MVI B,0
        CPI 14
        JC EN8
        INR B
        CPI 32
        JC EN8
        INR B
        CPI 56
        JC EN8
        INR B
EN8:    MVI A,1
        CALL EF
        MOV A,M
        ADD A
        ADD A
        ADD B
        ADI ID_E0
        PUSH PSW
        CALL ENERASE
        LDA V_T2
        SUI 4
        MOV B,A
        LDA V_T3
        SUI 4
        MOV C,A
        MVI A,10
        CALL EF
        MOV M,B
        INX H
        MOV M,C
        INX H
        POP PSW
        MOV M,A
        JMP SPRDRAW
; kogels tegen deze vijand (V_T2,V_T3 = positie): carry = geraakt
ENBULHIT:
        LXI H,BUL
        MVI B,NB
EB1:    MOV A,M
        CPI 1
        JNZ EBN
        PUSH H
        PUSH B
        INX H
        INX H
        INX H
        MOV C,M
        INX H
        MOV D,M
        LDA V_T2
        SUB C
        ADI 6
        CPI 12
        JNC EB2
        LDA V_T3
        SUB D
        ADI 6
        CPI 12
        JNC EB2
        POP B
        POP H
        CALL BULKILL
        STC
        RET
EB2:    POP B
        POP H
EBN:    LXI D,8
        DAD D
        DCR B
        JNZ EB1
        ORA A
        RET
ADD100: LXI H,V_SCORE+1
        MOV A,M
        ADI 1
        DAA
        MOV M,A
        INX H
        MOV A,M
        ACI 0
        DAA
        MOV M,A
        RET

; ---- gegevens
FKSIN:
        DB 219,15,201,123
FK127:
        DB 0,0,254,7
FR0:
        DB 0,0,192,2
FGT:
        DB 10,215,131,1,111,174,245,0
        DB 127,106,132,1,252,159,244,0
        DB 244,253,132,1,218,147,243,0
        DB 104,145,133,1,1,138,242,0
        DB 221,36,134,1,106,130,241,0
        DB 82,184,134,1,14,125,240,0
        DB 199,75,135,1,229,121,239,0
        DB 59,223,135,1,232,120,238,0
TSCORE:
        DB "SCORE ",0
THI:
        DB "HI ",0
TLVL:
        DB "LEVEL ",0
TLIVES:
        DB "SCHEPEN ",0
MCALC:
        DB "AM9511 BEREKENT DE SINUSTABEL...",0
MNOAPU:
        DB "GEEN AM9511 GEVONDEN - ZET HEM AAN",0
MTITLE1:
        DB "DAI PERSONAL COMPUTER   8080 + AM9511",0
MSTART:
        DB "SPATIE = START  Z X = DRAAIEN  P = PADDLE",0
MSTARTP:
        DB "KNOP = START  PADDLE = DRAAIEN  P = TOETS",0
MGAMEOVER:
        DB "GAME OVER    SPATIE = OPNIEUW",0
MUSIC:
        DW 4545,3822,3034,2273,3034,3822,4545,6067,6810,5727,4545,3405,4545,5727,6810,9091,5102,4050,3405,2551,3405,4050,5102,6810,7645,6067,5102,3822,5102,6067,7645,10204,5727,4545,3822,2863,3822,4545,5727,7645,6810,5727,4545,3405,4545,5727,6810,9091,6067,4816,4050,3034,4050,4816,6067,8099,6067,4816,4050,3034,4050,4816,6067,8099
BASS:
        DW 18182,27242,20408,30578,22908,27242,24270,24270
        ORG 0x3000
        DB 2,0,0,0,15,0,0,0,120,128,0,0,126,130,0,0,126,2,0,0,58,2,0,0,12,0,0,0,12,0,0,0
        DB 1,0,0,0,7,0,128,0,60,64,0,0,63,65,0,0,63,1,0,0,29,1,0,0,6,0,0,0,6,0,0,0
        DB 0,0,128,0,3,0,192,0,30,32,0,0,31,32,128,128,31,0,128,128,14,0,128,128,3,0,0,0,3,0,0,0
        DB 0,0,64,0,1,0,224,0,15,16,0,0,15,16,192,64,15,0,192,64,7,0,64,64,1,0,128,0,1,0,128,0
        DB 0,0,32,0,0,0,240,0,7,8,128,0,7,8,224,32,7,0,224,32,3,0,160,32,0,0,192,0,0,0,192,0
        DB 0,0,16,0,0,0,120,0,3,4,192,0,3,4,240,16,3,0,240,16,1,0,208,16,0,0,96,0,0,0,96,0
        DB 0,0,8,0,0,0,60,0,1,2,224,0,1,2,248,8,1,0,248,8,0,0,232,8,0,0,48,0,0,0,48,0
        DB 0,0,4,0,0,0,30,0,0,1,240,0,0,1,252,4,0,0,252,4,0,0,116,4,0,0,24,0,0,0,24,0
        DB 0,0,0,0,16,64,0,0,127,128,0,0,124,0,0,0,126,2,0,0,30,6,0,0,48,0,0,0,16,0,0,0
        DB 0,0,0,0,8,32,0,0,63,64,128,0,62,0,0,0,63,1,0,0,15,3,0,0,24,0,0,0,8,0,0,0
        DB 0,0,0,0,4,16,0,0,31,32,192,0,31,0,0,0,31,0,128,128,7,1,128,128,12,0,0,0,4,0,0,0
        DB 0,0,0,0,2,8,0,0,15,16,224,0,15,0,128,0,15,0,192,64,3,0,192,192,6,0,0,0,2,0,0,0
        DB 0,0,0,0,1,4,0,0,7,8,240,0,7,0,192,0,7,0,224,32,1,0,224,96,3,0,0,0,1,0,0,0
        DB 0,0,0,0,0,2,128,0,3,4,248,0,3,0,224,0,3,0,240,16,0,0,240,48,1,0,128,0,0,0,128,0
        DB 0,0,0,0,0,1,64,0,1,2,252,0,1,0,240,0,1,0,248,8,0,0,120,24,0,0,192,0,0,0,64,0
        DB 0,0,0,0,0,0,32,128,0,1,254,0,0,0,248,0,0,0,252,4,0,0,60,12,0,0,96,0,0,0,32,0
        DB 0,32,0,0,56,64,0,0,58,0,0,0,127,0,0,0,60,0,0,0,60,4,0,0,44,12,0,0,32,0,0,0
        DB 0,16,0,0,28,32,0,0,29,0,0,0,63,0,128,0,30,0,0,0,30,2,0,0,22,6,0,0,16,0,0,0
        DB 0,8,0,0,14,16,0,0,14,0,128,0,31,0,192,0,15,0,0,0,15,1,0,0,11,3,0,0,8,0,0,0
        DB 0,4,0,0,7,8,0,0,7,0,64,0,15,0,224,0,7,0,128,0,7,0,128,128,5,1,128,128,4,0,0,0
        DB 0,2,0,0,3,4,128,0,3,0,160,0,7,0,240,0,3,0,192,0,3,0,192,64,2,0,192,192,2,0,0,0
        DB 0,1,0,0,1,2,192,0,1,0,208,0,3,0,248,0,1,0,224,0,1,0,224,32,1,0,96,96,1,0,0,0
        DB 0,0,0,128,0,1,224,0,0,0,232,0,1,0,252,0,0,0,240,0,0,0,240,16,0,0,176,48,0,0,128,0
        DB 0,0,0,64,0,0,112,128,0,0,116,0,0,0,254,0,0,0,120,0,0,0,120,8,0,0,88,24,0,0,64,0
        DB 0,48,0,0,56,0,0,0,60,0,0,0,60,0,0,0,127,0,0,0,91,0,0,0,220,28,0,0,64,0,0,0
        DB 0,24,0,0,28,0,0,0,30,0,0,0,30,0,0,0,63,0,128,0,45,0,128,0,110,14,0,0,32,0,0,0
        DB 0,12,0,0,14,0,0,0,15,0,0,0,15,0,0,0,31,0,192,0,22,0,192,0,55,7,0,0,16,0,0,0
        DB 0,6,0,0,7,0,0,0,7,0,128,0,7,0,128,0,15,0,224,0,11,0,96,0,27,3,128,128,8,0,0,0
        DB 0,3,0,0,3,0,128,0,3,0,192,0,3,0,192,0,7,0,240,0,5,0,176,0,13,1,192,192,4,0,0,0
        DB 0,1,0,128,1,0,192,0,1,0,224,0,1,0,224,0,3,0,248,0,2,0,216,0,6,0,224,224,2,0,0,0
        DB 0,0,0,192,0,0,224,0,0,0,240,0,0,0,240,0,1,0,252,0,1,0,108,0,3,0,112,112,1,0,0,0
        DB 0,0,0,96,0,0,112,0,0,0,120,0,0,0,120,0,0,0,254,0,0,0,182,0,1,0,184,56,0,0,128,0
        DB 0,12,0,0,28,0,0,0,60,0,0,0,60,0,0,0,254,0,0,0,218,0,0,0,59,56,0,0,2,0,0,0
        DB 0,6,0,0,14,0,0,0,30,0,0,0,30,0,0,0,127,0,0,0,109,0,0,0,29,28,128,0,1,0,0,0
        DB 0,3,0,0,7,0,0,0,15,0,0,0,15,0,0,0,63,0,128,0,54,0,128,0,14,14,192,0,0,0,128,0
        DB 0,1,0,128,3,0,128,0,7,0,128,0,7,0,128,0,31,0,192,0,27,0,64,0,7,7,96,0,0,0,64,0
        DB 0,0,0,192,1,0,192,0,3,0,192,0,3,0,192,0,15,0,224,0,13,0,160,0,3,3,176,128,0,0,32,0
        DB 0,0,0,96,0,0,224,0,1,0,224,0,1,0,224,0,7,0,240,0,6,0,208,0,1,1,216,192,0,0,16,0
        DB 0,0,0,48,0,0,112,0,0,0,240,0,0,0,240,0,3,0,248,0,3,0,104,0,0,0,236,224,0,0,8,0
        DB 0,0,0,24,0,0,56,0,0,0,120,0,0,0,120,0,1,0,252,0,1,0,180,0,0,0,118,112,0,0,4,0
        DB 0,4,0,0,28,2,0,0,92,0,0,0,254,0,0,0,60,0,0,0,60,32,0,0,52,48,0,0,4,0,0,0
        DB 0,2,0,0,14,1,0,0,46,0,0,0,127,0,0,0,30,0,0,0,30,16,0,0,26,24,0,0,2,0,0,0
        DB 0,1,0,0,7,0,0,128,23,0,0,0,63,0,128,0,15,0,0,0,15,8,0,0,13,12,0,0,1,0,0,0
        DB 0,0,0,128,3,0,128,64,11,0,128,0,31,0,192,0,7,0,128,0,7,4,128,0,6,6,128,0,0,0,128,0
        DB 0,0,0,64,1,0,192,32,5,0,192,0,15,0,224,0,3,0,192,0,3,2,192,0,3,3,64,0,0,0,64,0
        DB 0,0,0,32,0,0,224,16,2,0,224,0,7,0,240,0,1,0,224,0,1,1,224,0,1,1,160,128,0,0,32,0
        DB 0,0,0,16,0,0,112,8,1,0,112,0,3,0,248,0,0,0,240,0,0,0,240,128,0,0,208,192,0,0,16,0
        DB 0,0,0,8,0,0,56,4,0,0,184,0,1,0,252,0,0,0,120,0,0,0,120,64,0,0,104,96,0,0,8,0
        DB 0,0,0,0,8,2,0,0,254,1,0,0,62,0,0,0,126,64,0,0,120,96,0,0,12,0,0,0,8,0,0,0
        DB 0,0,0,0,4,1,0,0,127,0,0,128,31,0,0,0,63,32,0,0,60,48,0,0,6,0,0,0,4,0,0,0
        DB 0,0,0,0,2,0,0,128,63,0,128,64,15,0,128,0,31,16,128,0,30,24,0,0,3,0,0,0,2,0,0,0
        DB 0,0,0,0,1,0,0,64,31,0,192,32,7,0,192,0,15,8,192,0,15,12,0,0,1,0,128,0,1,0,0,0
        DB 0,0,0,0,0,0,128,32,15,0,224,16,3,0,224,0,7,4,224,0,7,6,128,0,0,0,192,0,0,0,128,0
        DB 0,0,0,0,0,0,64,16,7,0,240,8,1,0,240,0,3,2,240,0,3,3,192,0,0,0,96,0,0,0,64,0
        DB 0,0,0,0,0,0,32,8,3,0,248,4,0,0,248,0,1,1,248,0,1,1,224,128,0,0,48,0,0,0,32,0
        DB 0,0,0,0,0,0,16,4,1,0,252,2,0,0,124,0,0,0,252,128,0,0,240,192,0,0,24,0,0,0,16,0
        DB 64,0,0,0,240,0,0,0,30,1,0,0,126,65,0,0,126,64,0,0,92,64,0,0,48,0,0,0,48,0,0,0
        DB 32,0,0,0,120,0,0,0,15,0,0,128,63,32,0,128,63,32,0,0,46,32,0,0,24,0,0,0,24,0,0,0
        DB 16,0,0,0,60,0,0,0,7,0,128,64,31,16,128,64,31,16,128,0,23,16,0,0,12,0,0,0,12,0,0,0
        DB 8,0,0,0,30,0,0,0,3,0,192,32,15,8,192,32,15,8,192,0,11,8,128,0,6,0,0,0,6,0,0,0
        DB 4,0,0,0,15,0,0,0,1,0,224,16,7,4,224,16,7,4,224,0,5,4,192,0,3,0,0,0,3,0,0,0
        DB 2,0,0,0,7,0,128,0,0,0,240,8,3,2,240,8,3,2,240,0,2,2,224,0,1,0,128,0,1,0,128,0
        DB 1,0,0,0,3,0,192,0,0,0,120,4,1,1,248,4,1,1,248,0,1,1,112,0,0,0,192,0,0,0,192,0
        DB 0,0,128,0,1,0,224,0,0,0,60,2,0,0,252,130,0,0,252,128,0,0,184,128,0,0,96,0,0,0,96,0
        DB 48,0,0,0,48,0,0,0,92,64,0,0,126,64,0,0,126,65,0,0,30,1,0,0,240,0,0,0,64,0,0,0
        DB 24,0,0,0,24,0,0,0,46,32,0,0,63,32,0,0,63,32,0,128,15,0,0,128,120,0,0,0,32,0,0,0
        DB 12,0,0,0,12,0,0,0,23,16,0,0,31,16,128,0,31,16,128,64,7,0,128,64,60,0,0,0,16,0,0,0
        DB 6,0,0,0,6,0,0,0,11,8,128,0,15,8,192,0,15,8,192,32,3,0,192,32,30,0,0,0,8,0,0,0
        DB 3,0,0,0,3,0,0,0,5,4,192,0,7,4,224,0,7,4,224,16,1,0,224,16,15,0,0,0,4,0,0,0
        DB 1,0,128,0,1,0,128,0,2,2,224,0,3,2,240,0,3,2,240,8,0,0,240,8,7,0,128,0,2,0,0,0
        DB 0,0,192,0,0,0,192,0,1,1,112,0,1,1,248,0,1,1,248,4,0,0,120,4,3,0,192,0,1,0,0,0
        DB 0,0,96,0,0,0,96,0,0,0,184,128,0,0,252,128,0,0,252,130,0,0,60,2,1,0,224,0,0,0,128,0
        DB 8,0,0,0,12,0,0,0,120,96,0,0,126,64,0,0,62,0,0,0,254,1,0,0,8,2,0,0,0,0,0,0
        DB 4,0,0,0,6,0,0,0,60,48,0,0,63,32,0,0,31,0,0,0,127,0,0,128,4,1,0,0,0,0,0,0
        DB 2,0,0,0,3,0,0,0,30,24,0,0,31,16,128,0,15,0,128,0,63,0,128,64,2,0,0,128,0,0,0,0
        DB 1,0,0,0,1,0,128,0,15,12,0,0,15,8,192,0,7,0,192,0,31,0,192,32,1,0,0,64,0,0,0,0
        DB 0,0,128,0,0,0,192,0,7,6,128,0,7,4,224,0,3,0,224,0,15,0,224,16,0,0,128,32,0,0,0,0
        DB 0,0,64,0,0,0,96,0,3,3,192,0,3,2,240,0,1,0,240,0,7,0,240,8,0,0,64,16,0,0,0,0
        DB 0,0,32,0,0,0,48,0,1,1,224,128,1,1,248,0,0,0,248,0,3,0,248,4,0,0,32,8,0,0,0,0
        DB 0,0,16,0,0,0,24,0,0,0,240,192,0,0,252,128,0,0,124,0,1,0,252,2,0,0,16,4,0,0,0,0
        DB 4,0,0,0,52,48,0,0,60,32,0,0,60,0,0,0,254,0,0,0,92,0,0,0,28,2,0,0,0,4,0,0
        DB 2,0,0,0,26,24,0,0,30,16,0,0,30,0,0,0,127,0,0,0,46,0,0,0,14,1,0,0,0,2,0,0
        DB 1,0,0,0,13,12,0,0,15,8,0,0,15,0,0,0,63,0,128,0,23,0,0,0,7,0,0,128,0,1,0,0
        DB 0,0,128,0,6,6,128,0,7,4,128,0,7,0,128,0,31,0,192,0,11,0,128,0,3,0,128,64,0,0,0,128
        DB 0,0,64,0,3,3,64,0,3,2,192,0,3,0,192,0,15,0,224,0,5,0,192,0,1,0,192,32,0,0,0,64
        DB 0,0,32,0,1,1,160,128,1,1,224,0,1,0,224,0,7,0,240,0,2,0,224,0,0,0,224,16,0,0,0,32
        DB 0,0,16,0,0,0,208,192,0,0,240,128,0,0,240,0,3,0,248,0,1,0,112,0,0,0,112,8,0,0,0,16
        DB 0,0,8,0,0,0,104,96,0,0,120,64,0,0,120,0,1,0,252,0,0,0,184,0,0,0,56,4,0,0,0,8
        DB 2,0,0,0,59,56,0,0,218,0,0,0,254,0,0,0,60,0,0,0,60,0,0,0,28,0,0,0,0,12,0,0
        DB 1,0,0,0,29,28,128,0,109,0,0,0,127,0,0,0,30,0,0,0,30,0,0,0,14,0,0,0,0,6,0,0
        DB 0,0,128,0,14,14,192,0,54,0,128,0,63,0,128,0,15,0,0,0,15,0,0,0,7,0,0,0,0,3,0,0
        DB 0,0,64,0,7,7,96,0,27,0,64,0,31,0,192,0,7,0,128,0,7,0,128,0,3,0,128,0,0,1,0,128
        DB 0,0,32,0,3,3,176,128,13,0,160,0,15,0,224,0,3,0,192,0,3,0,192,0,1,0,192,0,0,0,0,192
        DB 0,0,16,0,1,1,216,192,6,0,208,0,7,0,240,0,1,0,224,0,1,0,224,0,0,0,224,0,0,0,0,96
        DB 0,0,8,0,0,0,236,224,3,0,104,0,3,0,248,0,0,0,240,0,0,0,240,0,0,0,112,0,0,0,0,48
        DB 0,0,4,0,0,0,118,112,1,0,180,0,1,0,252,0,0,0,120,0,0,0,120,0,0,0,56,0,0,0,0,24
        DB 64,0,0,0,220,28,0,0,91,0,0,0,127,0,0,0,60,0,0,0,60,0,0,0,56,0,0,0,0,48,0,0
        DB 32,0,0,0,110,14,0,0,45,0,128,0,63,0,128,0,30,0,0,0,30,0,0,0,28,0,0,0,0,24,0,0
        DB 16,0,0,0,55,7,0,0,22,0,192,0,31,0,192,0,15,0,0,0,15,0,0,0,14,0,0,0,0,12,0,0
        DB 8,0,0,0,27,3,128,128,11,0,96,0,15,0,224,0,7,0,128,0,7,0,128,0,7,0,0,0,0,6,0,0
        DB 4,0,0,0,13,1,192,192,5,0,176,0,7,0,240,0,3,0,192,0,3,0,192,0,3,0,128,0,0,3,0,0
        DB 2,0,0,0,6,0,224,224,2,0,216,0,3,0,248,0,1,0,224,0,1,0,224,0,1,0,192,0,0,1,0,128
        DB 1,0,0,0,3,0,112,112,1,0,108,0,1,0,252,0,0,0,240,0,0,0,240,0,0,0,224,0,0,0,0,192
        DB 0,0,128,0,1,0,184,56,0,0,182,0,0,0,254,0,0,0,120,0,0,0,120,0,0,0,112,0,0,0,0,96
        DB 32,0,0,0,44,12,0,0,60,4,0,0,60,0,0,0,127,0,0,0,58,0,0,0,56,64,0,0,0,32,0,0
        DB 16,0,0,0,22,6,0,0,30,2,0,0,30,0,0,0,63,0,128,0,29,0,0,0,28,32,0,0,0,16,0,0
        DB 8,0,0,0,11,3,0,0,15,1,0,0,15,0,0,0,31,0,192,0,14,0,128,0,14,16,0,0,0,8,0,0
        DB 4,0,0,0,5,1,128,128,7,0,128,128,7,0,128,0,15,0,224,0,7,0,64,0,7,8,0,0,0,4,0,0
        DB 2,0,0,0,2,0,192,192,3,0,192,64,3,0,192,0,7,0,240,0,3,0,160,0,3,4,128,0,0,2,0,0
        DB 1,0,0,0,1,0,96,96,1,0,224,32,1,0,224,0,3,0,248,0,1,0,208,0,1,2,192,0,0,1,0,0
        DB 0,0,128,0,0,0,176,48,0,0,240,16,0,0,240,0,1,0,252,0,0,0,232,0,0,1,224,0,0,0,0,128
        DB 0,0,64,0,0,0,88,24,0,0,120,8,0,0,120,0,0,0,254,0,0,0,116,0,0,0,112,128,0,0,0,64
        DB 16,0,0,0,48,0,0,0,30,6,0,0,126,2,0,0,124,0,0,0,127,128,0,0,16,64,0,0,0,0,0,0
        DB 8,0,0,0,24,0,0,0,15,3,0,0,63,1,0,0,62,0,0,0,63,64,128,0,8,32,0,0,0,0,0,0
        DB 4,0,0,0,12,0,0,0,7,1,128,128,31,0,128,128,31,0,0,0,31,32,192,0,4,16,0,0,0,0,0,0
        DB 2,0,0,0,6,0,0,0,3,0,192,192,15,0,192,64,15,0,128,0,15,16,224,0,2,8,0,0,0,0,0,0
        DB 1,0,0,0,3,0,0,0,1,0,224,96,7,0,224,32,7,0,192,0,7,8,240,0,1,4,0,0,0,0,0,0
        DB 0,0,128,0,1,0,128,0,0,0,240,48,3,0,240,16,3,0,224,0,3,4,248,0,0,2,128,0,0,0,0,0
        DB 0,0,64,0,0,0,192,0,0,0,120,24,1,0,248,8,1,0,240,0,1,2,252,0,0,1,64,0,0,0,0,0
        DB 0,0,32,0,0,0,96,0,0,0,60,12,0,0,252,4,0,0,248,0,0,1,254,0,0,0,32,128,0,0,0,0
        DB 12,0,0,0,12,0,0,0,58,2,0,0,126,2,0,0,126,130,0,0,120,128,0,0,15,0,0,0,2,0,0,0
        DB 6,0,0,0,6,0,0,0,29,1,0,0,63,1,0,0,63,65,0,0,60,64,0,0,7,0,128,0,1,0,0,0
        DB 3,0,0,0,3,0,0,0,14,0,128,128,31,0,128,128,31,32,128,128,30,32,0,0,3,0,192,0,0,0,128,0
        DB 1,0,128,0,1,0,128,0,7,0,64,64,15,0,192,64,15,16,192,64,15,16,0,0,1,0,224,0,0,0,64,0
        DB 0,0,192,0,0,0,192,0,3,0,160,32,7,0,224,32,7,8,224,32,7,8,128,0,0,0,240,0,0,0,32,0
        DB 0,0,96,0,0,0,96,0,1,0,208,16,3,0,240,16,3,4,240,16,3,4,192,0,0,0,120,0,0,0,16,0
        DB 0,0,48,0,0,0,48,0,0,0,232,8,1,0,248,8,1,2,248,8,1,2,224,0,0,0,60,0,0,0,8,0
        DB 0,0,24,0,0,0,24,0,0,0,116,4,0,0,252,4,0,1,252,4,0,1,240,0,0,0,30,0,0,0,4,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,16,16,0,0,56,56,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,8,8,0,0,28,28,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,4,4,0,0,14,14,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,2,2,0,0,7,7,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,1,1,0,0,3,3,128,128,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,128,128,1,1,192,192,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,64,64,0,0,224,224,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,32,32,0,0,112,112,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,56,56,0,0,108,124,0,0,56,56,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,28,28,0,0,54,62,0,0,28,28,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,14,14,0,0,27,31,0,0,14,14,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,7,7,0,0,13,15,128,128,7,7,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,3,3,128,128,6,7,192,192,3,3,128,128,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,1,1,192,192,3,3,96,224,1,1,192,192,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,224,224,1,1,176,240,0,0,224,224,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,112,112,0,0,216,248,0,0,112,112,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,24,24,0,0,60,60,0,0,102,126,0,0,60,60,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,12,12,0,0,30,30,0,0,51,63,0,0,30,30,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,6,6,0,0,15,15,0,0,25,31,128,128,15,15,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,3,3,0,0,7,7,128,128,12,15,192,192,7,7,128,128,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,1,1,128,128,3,3,192,192,6,7,96,224,3,3,192,192,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,192,192,1,1,224,224,3,3,48,240,1,1,224,224,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,96,96,0,0,240,240,1,1,152,248,0,0,240,240,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,48,48,0,0,120,120,0,0,204,252,0,0,120,120,0,0,0,0,0,0,0,0
        DB 0,0,0,0,60,60,0,0,126,126,0,0,231,255,0,0,255,255,0,0,126,126,0,0,36,36,0,0,0,0,0,0
        DB 0,0,0,0,30,30,0,0,63,63,0,0,115,127,128,128,127,127,128,128,63,63,0,0,18,18,0,0,0,0,0,0
        DB 0,0,0,0,15,15,0,0,31,31,128,128,57,63,192,192,63,63,192,192,31,31,128,128,9,9,0,0,0,0,0,0
        DB 0,0,0,0,7,7,128,128,15,15,192,192,28,31,224,224,31,31,224,224,15,15,192,192,4,4,128,128,0,0,0,0
        DB 0,0,0,0,3,3,192,192,7,7,224,224,14,15,112,240,15,15,240,240,7,7,224,224,2,2,64,64,0,0,0,0
        DB 0,0,0,0,1,1,224,224,3,3,240,240,7,7,56,248,7,7,248,248,3,3,240,240,1,1,32,32,0,0,0,0
        DB 0,0,0,0,0,0,240,240,1,1,248,248,3,3,156,252,3,3,252,252,1,1,248,248,0,0,144,144,0,0,0,0
        DB 0,0,0,0,0,0,120,120,0,0,252,252,1,1,206,254,1,1,254,254,0,0,252,252,0,0,72,72,0,0,0,0
        DB 0,0,0,0,0,0,0,0,16,16,0,0,56,56,0,0,16,16,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,8,8,0,0,28,28,0,0,8,8,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,4,4,0,0,14,14,0,0,4,4,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,2,2,0,0,7,7,0,0,2,2,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,1,1,0,0,3,3,128,128,1,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,128,128,1,1,192,192,0,0,128,128,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,64,64,0,0,224,224,0,0,64,64,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,32,32,0,0,112,112,0,0,32,32,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,40,40,0,0,124,124,0,0,56,56,0,0,16,16,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,20,20,0,0,62,62,0,0,28,28,0,0,8,8,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,10,10,0,0,31,31,0,0,14,14,0,0,4,4,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,5,5,0,0,15,15,128,128,7,7,0,0,2,2,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,2,2,128,128,7,7,192,192,3,3,128,128,1,1,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,1,1,64,64,3,3,224,224,1,1,192,192,0,0,128,128,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,160,160,1,1,240,240,0,0,224,224,0,0,64,64,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,80,80,0,0,248,248,0,0,112,112,0,0,32,32,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,90,90,0,0,126,126,0,0,60,60,0,0,90,90,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,45,45,0,0,63,63,0,0,30,30,0,0,45,45,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,22,22,128,128,31,31,128,128,15,15,0,0,22,22,128,128,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,11,11,64,64,15,15,192,192,7,7,128,128,11,11,64,64,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,5,5,160,160,7,7,224,224,3,3,192,192,5,5,160,160,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,2,2,208,208,3,3,240,240,1,1,224,224,2,2,208,208,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,1,1,104,104,1,1,248,248,0,0,240,240,1,1,104,104,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,180,180,0,0,252,252,0,0,120,120,0,0,180,180,0,0,0,0,0,0,0,0
        DB 0,0,0,0,153,153,0,0,126,126,0,0,231,255,0,0,126,126,0,0,153,153,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,76,76,128,128,63,63,0,0,115,127,128,128,63,63,0,0,76,76,128,128,0,0,0,0,0,0,0,0
        DB 0,0,0,0,38,38,64,64,31,31,128,128,57,63,192,192,31,31,128,128,38,38,64,64,0,0,0,0,0,0,0,0
        DB 0,0,0,0,19,19,32,32,15,15,192,192,28,31,224,224,15,15,192,192,19,19,32,32,0,0,0,0,0,0,0,0
        DB 0,0,0,0,9,9,144,144,7,7,224,224,14,15,112,240,7,7,224,224,9,9,144,144,0,0,0,0,0,0,0,0
        DB 0,0,0,0,4,4,200,200,3,3,240,240,7,7,56,248,3,3,240,240,4,4,200,200,0,0,0,0,0,0,0,0
        DB 0,0,0,0,2,2,100,100,1,1,248,248,3,3,156,252,1,1,248,248,2,2,100,100,0,0,0,0,0,0,0,0
        DB 0,0,0,0,1,1,50,50,0,0,252,252,1,1,206,254,0,0,252,252,1,1,50,50,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,0,16,0,0,0,16,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,0,8,0,0,0,8,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,0,4,0,0,0,4,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,0,2,0,0,0,2,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,0,1,0,0,0,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,128,0,0,0,128,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,64,0,0,0,64,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,32,0,0,0,32,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,16,0,0,0,56,0,0,0,16,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,8,0,0,0,28,0,0,0,8,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,4,0,0,0,14,0,0,0,4,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,2,0,0,0,7,0,0,0,2,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,1,0,0,0,3,0,128,0,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,128,0,1,0,192,0,0,0,128,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,64,0,0,0,224,0,0,0,64,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,32,0,0,0,112,0,0,0,32,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,16,0,0,16,146,0,0,56,56,0,0,108,124,0,0,56,56,0,0,16,146,0,0,0,16,0,0,0,0,0,0
        DB 0,8,0,0,8,73,0,0,28,28,0,0,54,62,0,0,28,28,0,0,8,73,0,0,0,8,0,0,0,0,0,0
        DB 0,4,0,0,4,36,0,128,14,14,0,0,27,31,0,0,14,14,0,0,4,36,0,128,0,4,0,0,0,0,0,0
        DB 0,2,0,0,2,18,0,64,7,7,0,0,13,15,128,128,7,7,0,0,2,18,0,64,0,2,0,0,0,0,0,0
        DB 0,1,0,0,1,9,0,32,3,3,128,128,6,7,192,192,3,3,128,128,1,9,0,32,0,1,0,0,0,0,0,0
        DB 0,0,0,128,0,4,128,144,1,1,192,192,3,3,96,224,1,1,192,192,0,4,128,144,0,0,0,128,0,0,0,0
        DB 0,0,0,64,0,2,64,72,0,0,224,224,1,1,176,240,0,0,224,224,0,2,64,72,0,0,0,64,0,0,0,0
        DB 0,0,0,32,0,1,32,36,0,0,112,112,0,0,216,248,0,0,112,112,0,1,32,36,0,0,0,32,0,0,0,0
        DB 16,84,0,0,56,56,0,0,252,254,0,0,108,124,0,0,252,254,0,0,56,56,0,0,16,84,0,0,0,0,0,0
        DB 8,42,0,0,28,28,0,0,126,127,0,0,54,62,0,0,126,127,0,0,28,28,0,0,8,42,0,0,0,0,0,0
        DB 4,21,0,0,14,14,0,0,63,63,0,128,27,31,0,0,63,63,0,128,14,14,0,0,4,21,0,0,0,0,0,0
        DB 2,10,0,128,7,7,0,0,31,31,128,192,13,15,128,128,31,31,128,192,7,7,0,0,2,10,0,128,0,0,0,0
        DB 1,5,0,64,3,3,128,128,15,15,192,224,6,7,192,192,15,15,192,224,3,3,128,128,1,5,0,64,0,0,0,0
        DB 0,2,128,160,1,1,192,192,7,7,224,240,3,3,96,224,7,7,224,240,1,1,192,192,0,2,128,160,0,0,0,0
        DB 0,1,64,80,0,0,224,224,3,3,240,248,1,1,176,240,3,3,240,248,0,0,224,224,0,1,64,80,0,0,0,0
        DB 0,0,32,168,0,0,112,112,1,1,248,252,0,0,216,248,1,1,248,252,0,0,112,112,0,0,32,168,0,0,0,0
        DB 16,146,0,0,40,40,0,0,68,68,0,0,130,146,0,0,68,68,0,0,40,40,0,0,16,146,0,0,0,0,0,0
        DB 8,73,0,0,20,20,0,0,34,34,0,0,65,73,0,0,34,34,0,0,20,20,0,0,8,73,0,0,0,0,0,0
        DB 4,36,0,128,10,10,0,0,17,17,0,0,32,36,128,128,17,17,0,0,10,10,0,0,4,36,0,128,0,0,0,0
        DB 2,18,0,64,5,5,0,0,8,8,128,128,16,18,64,64,8,8,128,128,5,5,0,0,2,18,0,64,0,0,0,0
        DB 1,9,0,32,2,2,128,128,4,4,64,64,8,9,32,32,4,4,64,64,2,2,128,128,1,9,0,32,0,0,0,0
        DB 0,4,128,144,1,1,64,64,2,2,32,32,4,4,16,144,2,2,32,32,1,1,64,64,0,4,128,144,0,0,0,0
        DB 0,2,64,72,0,0,160,160,1,1,16,16,2,2,8,72,1,1,16,16,0,0,160,160,0,2,64,72,0,0,0,0
        DB 0,1,32,36,0,0,80,80,0,0,136,136,1,1,4,36,0,0,136,136,0,0,80,80,0,1,32,36,0,0,0,0
        DB 0,130,0,0,16,16,0,0,68,68,0,0,0,16,0,0,68,68,0,0,16,16,0,0,0,130,0,0,0,0,0,0
        DB 0,65,0,0,8,8,0,0,34,34,0,0,0,8,0,0,34,34,0,0,8,8,0,0,0,65,0,0,0,0,0,0
        DB 0,32,0,128,4,4,0,0,17,17,0,0,0,4,0,0,17,17,0,0,4,4,0,0,0,32,0,128,0,0,0,0
        DB 0,16,0,64,2,2,0,0,8,8,128,128,0,2,0,0,8,8,128,128,2,2,0,0,0,16,0,64,0,0,0,0
        DB 0,8,0,32,1,1,0,0,4,4,64,64,0,1,0,0,4,4,64,64,1,1,0,0,0,8,0,32,0,0,0,0
        DB 0,4,0,16,0,0,128,128,2,2,32,32,0,0,0,128,2,2,32,32,0,0,128,128,0,4,0,16,0,0,0,0
        DB 0,2,0,8,0,0,64,64,1,1,16,16,0,0,0,64,1,1,16,16,0,0,64,64,0,2,0,8,0,0,0,0
        DB 0,1,0,4,0,0,32,32,0,0,136,136,0,0,0,32,0,0,136,136,0,0,32,32,0,1,0,4,0,0,0,0
        DB 0,0,0,0,0,0,0,0,16,16,0,0,56,56,0,0,16,16,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,8,8,0,0,28,28,0,0,8,8,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,4,4,0,0,14,14,0,0,4,4,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,2,2,0,0,7,7,0,0,2,2,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,1,1,0,0,3,3,128,128,1,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,128,128,1,1,192,192,0,0,128,128,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,64,64,0,0,224,224,0,0,64,64,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,32,32,0,0,112,112,0,0,32,32,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,24,24,0,0,24,24,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,12,12,0,0,12,12,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,6,6,0,0,6,6,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,3,3,0,0,3,3,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,1,1,128,128,1,1,128,128,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,192,192,0,0,192,192,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,96,96,0,0,96,96,0,0,0,0,0,0,0,0,0,0,0,0
        DB 0,0,0,0,0,0,0,0,0,0,0,0,0,0,48,48,0,0,48,48,0,0,0,0,0,0,0,0,0,0,0,0
        ORG 0x5000
        DB 22,22,22,22,22,22,22,22,23,23,23,23,23,23,23,23,24,24,24,24,24,24,24,24,25,25,25,25,25,25,25,25
        DB 26,26,26,26,26,26,26,26,27,27,27,27,27,27,27,27,28,28,28,28,28,28,28,28,29,29,29,29,29,29,29,29
        DB 30,30,30,30,30,30,30,30,31,31,31,31,31,31,31,31,32,32,32,32,32,32,32,32,33,33,33,33,33,33,33,33
        DB 34,34,34,34,34,34,34,34,35,35,35,35,35,35,35,35,36,36,36,36,36,36,36,36,37,37,37,37,37,37,37,37
        DB 6,6,6,6,6,6,6,6,7,7,7,7,7,7,7,7,8,8,8,8,8,8,8,8,9,9,9,9,9,9,9,9
        DB 10,10,10,10,10,10,10,10,11,11,11,11,11,11,11,11,12,12,12,12,12,12,12,12,13,13,13,13,13,13,13,13
        DB 14,14,14,14,14,14,14,14,15,15,15,15,15,15,15,15,16,16,16,16,16,16,16,16,17,17,17,17,17,17,17,17
        DB 18,18,18,18,18,18,18,18,19,19,19,19,19,19,19,19,20,20,20,20,20,20,20,20,21,21,21,21,21,21,21,21
        ORG 0x5100
        DB 128,64,32,16,8,4,2,1
        ORG 0x5110
        DB 10,14,13,12,9,11,2,3,10,14,13,12,9,11,2,3,10,14,13,12,9,11,2,3,10,14,13,12,9,11,2,3
