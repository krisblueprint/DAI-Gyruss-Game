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
