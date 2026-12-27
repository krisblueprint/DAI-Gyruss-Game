import math,struct
# kleuren: 0 zwart, 1 = slot1 (wit)=B-vlak, 2 = slot2 (cyaan)=A-vlak, 3 = slot3 (regenboog)=beide vlakken
SHIP_BASE=[
 "...11...",
 "...22...",
 "..2222..",
 "..2222..",
 ".222222.",
 "22.22.22",
 "2..33..2",
 "........"]
def ship_grid(angle_deg):
    a=math.radians(angle_deg); c,s_=math.cos(a),math.sin(a)
    g=[[0]*8 for _ in range(8)]
    for py in range(8):
        for px in range(8):
            X=px-3.5;Y=py-3.5
            xr= c*X+s_*Y+3.5; yr=-s_*X+c*Y+3.5
            ix=int(math.floor(xr+0.5));iy=int(math.floor(yr+0.5))
            if 0<=ix<8 and 0<=iy<8:
                ch=SHIP_BASE[iy][ix]
                if ch in '123': g[py][px]=int(ch)
    return g
def art(rows,size=8):
    h=len(rows);w=max(len(r) for r in rows)
    g=[[0]*8 for _ in range(8)]
    oy=(8-h)//2;ox=(8-w)//2
    for y,r in enumerate(rows):
        for x,ch in enumerate(r):
            if ch in '123': g[oy+y][ox+x]=int(ch)
    return g
ENEMY0=[ # schotel
 [".3.","333"],
 [".333.","33133",".333."],
 ["..33..",".3333.","331133",".3333."],
 ["..3333..",".33333 3.".replace(' ',''),"33311333","33333333",".333333.","..3..3.."],
]
ENEMY1=[ # libel/diamant
 [".3.","333",".3."],
 [".3.3.","33333",".333.","..3.."],
 ["3.33.3","333333",".3333.","3.33.3"],
 ["3..33..3",".333333.","33311333",".333333.","3..33..3"],
]
BULLET=[["1","1"],[".1.","111",".1."]]
EXPL=[
 ["...1....","1..3..1.","..333...",".33133..","..333...","1..3..1.","...1....","........"],
 [".1.3.1..","..333...","3333331.",".33133..","3333331.","..333...",".1.3.1..","........"],
 ["1..3..1.","..3.3...",".3...3..","3..1..3.",".3...3..","..3.3...","1..3..1.","........"],
 ["1.....1.","...3....",".3...3..","...1....",".3...3..","...3....","1.....1.","........"],
]
def to_plane(g):
    A=[0]*8;B=[0]*8
    for y in range(8):
        for x in range(8):
            c=g[y][x]
            if c&2:A[y]|=0x80>>x
            if c&1:B[y]|=0x80>>x
    return A,B
def shifted(g):
    A,B=to_plane(g);out=bytearray()
    for s in range(8):
        for y in range(8):
            a=(A[y]<<8)>>s; b=(B[y]<<8)>>s
            out+=bytes([(a>>8)&255,(b>>8)&255,a&255,b&255])
    return bytes(out)
def sprite_set():
    grids=[]
    for k in range(16):
        grids.append(ship_grid((16*k+8-64)*360/256))      # 0..15 schip
    for sz in ENEMY0: grids.append(art(sz))                 # 16..19
    for sz in ENEMY1: grids.append(art(sz))                 # 20..23
    for b in BULLET: grids.append(art(b))                    # 24,25
    for e in EXPL: grids.append(art(e))                      # 26..29
    grids.append(art([".3.","333",".3."]))                    # 30 vijandkogel
    grids.append(art(["33","33"]))                            # 31
    return grids
ID_E0,ID_E1,ID_B,ID_BS,ID_X=16,20,24,25,26
if __name__=='__main__':
    gs=sprite_set()
    for i in (0,4,8,12,16,19,20,23,26):
        print(i)
        for r in gs[i]: print(''.join('.1234'[c] if c else '.' for c in r))
