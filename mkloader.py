#!/usr/bin/env python3
"""mkloader.py game.bin out.prog [base=0x1000]: BASIC-programma (REM-regels) dat de machinecode laadt en start."""
import sys,subprocess
game=open(sys.argv[1],'rb').read(); out=sys.argv[2]; BASE=0x1000
START=0x3EC
STAGE=0x6000
stage1_asm=f'''        ORG {STAGE}
        MOV A,H
        CPI 0x10
        JNC FWD
        LXI B,0
        LXI D,0
        PUSH D
P1:     MOV A,M
        ORA A
        JZ P1E
        PUSH H
        MOV E,A
        MVI D,0
        INX H
        INX H
        INX H
        INX H
        MOV A,M
        ADD C
        MOV C,A
        MOV A,B
        ACI 0
        MOV B,A
        POP H
        PUSH H
        DAD D
        INX H
        JMP P1
P1E:    LXI H,{BASE}
        DAD B
        XCHG
P2:     POP H
        MOV A,H
        ORA L
        JZ DONE
        INX H
        INX H
        INX H
        INX H
        MOV C,M
        INX H
        MOV A,E
        SUB C
        MOV E,A
        MOV A,D
        MVI B,0
        SBB B
        MOV D,A
        PUSH D
        MOV B,C
CP2:    MOV A,M
        STAX D
        INX H
        INX D
        DCR B
        JNZ CP2
        POP D
        JMP P2
FWD:    LXI D,{BASE}
NEXT:   MOV A,M
        ORA A
        JZ DONE
        MOV C,A
        PUSH H
        INX H
        INX H
        INX H
        INX H
        MOV B,M
        INX H
COPY:   MOV A,M
        STAX D
        INX H
        INX D
        DCR B
        JNZ COPY
        POP H
        MOV A,L
        ADD C
        MOV L,A
        MOV A,H
        ACI 0
        MOV H,A
        INX H
        JMP NEXT
DONE:   JMP {BASE}
'''
open('/tmp/stage1.asm','w').write(stage1_asm)
subprocess.run(['python3','/home/claude/w/g/asm80.py','/tmp/stage1.asm','/tmp/stage1.bin'],check=True)
st1=open('/tmp/stage1.bin','rb').read()
N=len(st1)
assert N<256
COP=0x6200
cop_asm=f'''        ORG {COP}
        LXI D,{STAGE}
        MVI B,{N}
CL:     MOV A,M
        STAX D
        INX H
        INX D
        DCR B
        JNZ CL
        JMP {STAGE}
'''
open('/tmp/cop.asm','w').write(cop_asm)
subprocess.run(['python3','/home/claude/w/g/asm80.py','/tmp/cop.asm','/tmp/cop.bin'],check=True)
cop=open('/tmp/cop.bin','rb').read(); CN=len(cop)
len0=11+4*CN
stage0=bytes([0xF3,0x11,COP&255,COP>>8,0x01,len0&255,len0>>8,0x09])+bytes([0x7E,0x12,0x23,0x13])*CN+bytes([0xC3,COP&255,COP>>8])
assert len(stage0)==len0
stub=stage0+cop+st1
def rem(num,data):
    assert len(data)<=250
    return bytes([len(data)+4,num>>8,num&255,0xA9,len(data)])+data
L1=bytearray.fromhex('1f000ab3a1a0201714000002a1a314000001002017140000 02a21400003039ff'.replace(' ',''))
body=rem(20,stub)
chunks=[game[i:i+240] for i in range(0,len(game),240)]
lines=bytearray(); dst=BASE
payload=b''
for i,c in enumerate(chunks): payload+=rem(1000+i,c)
L=len(L1)+len(body)+len(payload)
K=L-36
L1[-3]=K>>8; L1[-2]=K&255
prog=bytes(L1)+body+payload+b'\x00'
prog+=b'\x00\x0f'+b'\x00'
open(out,'wb').write(prog)
print(len(prog),'bytes programma;',len(chunks),'regels; stub',len(stub),'bytes; K',K)
