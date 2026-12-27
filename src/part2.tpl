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
