#!/usr/bin/env python3
import math,struct,subprocess,sys
sys.path.insert(0,'.')
import sprites
def f32(v):
    if v==0: return bytes(4)
    s=0x80000000 if v<0 else 0
    a=abs(v); m,e=math.frexp(a)
    mant=int(round(m*2**24))
    if mant>=1<<24: mant>>=1;e+=1
    return struct.pack('<I',s|((e&0x7f)<<24)|mant)
def db(bs): return '        DB '+','.join(str(b) for b in bs)
def rows(draw):
    out=[]
    for r in range(8):
        for k in range(4):
            if draw: out+=['        LDAX D','        ORA M','        MOV M,A','        INX D']
            else: out+=['        MVI M,0']
            out.append('        DCX H')
        if r<7: out+=['        DAD B']
    return '\n'.join(out)
import os
LANG=os.environ.get('GAME_LANG','NL')
LANGS={
 'NL':dict(score='SCORE ',hi='HI ',level='LEVEL ',lives='SCHEPEN ',calc='AM9511 BEREKENT DE SINUSTABEL...',noapu='GEEN AM9511 GEVONDEN - ZET HEM AAN',
   start='SPATIE = START  Z X = DRAAIEN  P = PADDLE',startp='KNOP = START  PADDLE = DRAAIEN  P = TOETS',over='GAME OVER    SPATIE = OPNIEUW'),
 'EN':dict(score='SCORE ',hi='HI ',level='LEVEL ',lives='SHIPS ',calc='AM9511 IS CALCULATING THE SINE TABLE...',noapu='NO AM9511 FOUND - TURN IT ON',
   start='SPACE = START   Z X = ROTATE   P = PADDLE',startp='BUTTON = START  PADDLE = ROTATE  P = KEYS',over='GAME OVER    SPACE = RESTART')}
def s(t): return '        DB "'+t+'",0'
def build():
    src=open('src/part1.tpl').read()+open('src/part2.tpl').read()+open('src/part3.tpl').read()
    src=src.replace('{{DRAWROWS}}',rows(True)).replace('{{ERASEROWS}}',rows(False))
    d=['; ---- gegevens']
    d+=['FKSIN:',db(f32(2*math.pi/256)),'FK127:',db(f32(127.0)),'FR0:',db(f32(3.0)),'FGT:']
    for l in range(8):
        g=1.030+0.0045*l
        d+=[db(f32(g)+f32(1/(g+0.012)))]
    L=LANGS[LANG]
    d+=['TSCORE:',s(L['score']),'THI:',s(L['hi']),'TLVL:',s(L['level']),'TLIVES:',s(L['lives'])]
    d+=['MCALC:',s(L['calc'])]
    d+=['MNOAPU:',s(L['noapu'])]
    d+=['MTITLE1:',s('DAI PERSONAL COMPUTER   8080 + AM9511')]
    d+=['MSTART:',s(L['start'])]
    d+=['MSTARTP:',s(L['startp'])]
    d+=['MGAMEOVER:',s(L['over'])]
    # muziek
    def hz(n): return 440*2**((n-69)/12)
    def div(n): return int(round(2000000/hz(n)))
    chords=[(57,0),(62,1),(55,0),(60,0),(53,0),(62,1),(52,0),(52,0)]  # grondtoon midi, minor?
    prog=[(57,'m'),(50,'m'),(55,'M'),(48,'M'),(53,'M'),(50,'m'),(52,'M'),(52,'M')]
    mus=[];bass=[]
    for root,q in prog:
        third=root+(3 if q=='m' else 4); fifth=root+7
        arp=[root+12,third+12,fifth+12,root+24,fifth+12,third+12,root+12,fifth]
        mus+=[div(n) for n in arp]
        bass.append(div(root-12))
    d+=['MUSIC:','        DW '+','.join(map(str,mus)),'BASS:','        DW '+','.join(map(str,bass))]
    src+='\n'+'\n'.join(d)+'\n'
    # tabellen
    src+='        ORG 0x3000\n'
    gs=sprites.sprite_set()
    for g in gs:
        data=sprites.shifted(g)
        for i in range(0,len(data),32): src+=db(data[i:i+32])+'\n'
    assert len(gs)==32
    cell=bytes([(22+((i-256 if i>=128 else i)>>3)) for i in range(256)])
    src+='        ORG 0x5000\n'
    for i in range(0,256,32): src+=db(cell[i:i+32])+'\n'
    src+='        ORG 0x5100\n'+db([0x80>>i for i in range(8)])+'\n'
    src+='        ORG 0x5110\n'+db([10,14,13,12,9,11,2,3]*4)+'\n'
    open('game.asm','w').write(src)
    r=subprocess.run(['python3','asm80.py','game.asm','game.bin','--sym','game.sym'],capture_output=True,text=True)
    print(r.stdout,r.stderr)
    return r.returncode==0
if __name__=='__main__': sys.exit(0 if build() else 1)
