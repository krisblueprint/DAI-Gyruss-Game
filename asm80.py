#!/usr/bin/env python3
"""Kleine 8080-assembler: asm80.py in.asm out.bin [--sym out.sym]"""
import sys,re
R={'B':0,'C':1,'D':2,'E':3,'H':4,'L':5,'M':6,'A':7}
RP={'B':0,'D':1,'H':2,'SP':3}
RPP={'B':0,'D':1,'H':2,'PSW':3}
ALU={'ADD':0x80,'ADC':0x88,'SUB':0x90,'SBB':0x98,'ANA':0xA0,'XRA':0xA8,'ORA':0xB0,'CMP':0xB8}
IMM={'ADI':0xC6,'ACI':0xCE,'SUI':0xD6,'SBI':0xDE,'ANI':0xE6,'XRI':0xEE,'ORI':0xF6,'CPI':0xFE}
NOARG={'NOP':0,'HLT':0x76,'RLC':7,'RRC':0xF,'RAL':0x17,'RAR':0x1F,'DAA':0x27,'CMA':0x2F,'STC':0x37,'CMC':0x3F,
 'XCHG':0xEB,'XTHL':0xE3,'SPHL':0xF9,'PCHL':0xE9,'DI':0xF3,'EI':0xFB,'RET':0xC9}
COND=['NZ','Z','NC','C','PO','PE','P','M']
JMPS={'JMP':0xC3,'CALL':0xCD,'LDA':0x3A,'STA':0x32,'LHLD':0x2A,'SHLD':0x22}
for i,c in enumerate(COND):
    JMPS['J'+c]=0xC2|(i<<3); JMPS['C'+c]=0xC4|(i<<3)
RETS={'R'+c:0xC0|(i<<3) for i,c in enumerate(COND)}
def split_args(s):
    out=[];cur='';q=None
    for ch in s:
        if q:
            cur+=ch
            if ch==q:q=None
        elif ch in '"\'': q=ch;cur+=ch
        elif ch==',': out.append(cur.strip());cur=''
        else: cur+=ch
    if cur.strip(): out.append(cur.strip())
    return out
def strip_comment(l):
    q=None
    for i,ch in enumerate(l):
        if q:
            if ch==q:q=None
        elif ch in '"\'': q=ch
        elif ch==';': return l[:i]
    return l
class Asm:
    def __init__(s): s.sym={};s.out=bytearray();s.pc=0;s.org=None
    def ev(s,e,final=True):
        e=e.strip()
        def rep(m):
            t=m.group(0)
            if t=='$': return str(s.pc)
            return t
        e=re.sub(r"'(.)'",lambda m:str(ord(m.group(1))),e)
        e=re.sub(r'\$([0-9A-Fa-f]+)\b',lambda m:'0x'+m.group(1),e)
        e=re.sub(r'\b([0-9][0-9A-Fa-f]*)[Hh]\b',lambda m:'0x'+m.group(1),e)
        e=e.replace('$',str(s.pc))
        def nm(m):
            t=m.group(0).upper()
            if t in('LO','HI'):return t
            if t.startswith('0X'):return m.group(0)
            if t in s.sym:return str(s.sym[t])
            if final: raise SystemExit(f'onbekend symbool {t} in "{e}" (pc={s.pc:04X})')
            return '0'
        e2=re.sub(r'\b[A-Za-z_][A-Za-z0-9_]*\b',nm,e)
        e2=e2.replace('/','//')
        return int(eval(e2,{'LO':lambda x:x&255,'HI':lambda x:(x>>8)&255}))
    def run(s,lines,final):
        s.pc=s.org or 0;s.out=bytearray()
        for ln,raw in enumerate(lines,1):
            l=strip_comment(raw).rstrip()
            if not l.strip():continue
            m=re.match(r'^([A-Za-z_][A-Za-z0-9_]*)\s*:\s*(.*)$',l.strip())
            label=None
            if m: label,l=m.group(1).upper(),m.group(2)
            else:
                m=re.match(r'^([A-Za-z_][A-Za-z0-9_]*)\s+EQU\s+(.*)$',l.strip(),re.I)
                if m:
                    s.sym[m.group(1).upper()]=s.ev(m.group(2),final);continue
            l=l.strip()
            if label and not final: s.sym[label]=s.pc
            elif label and final and s.sym.get(label)!=s.pc: raise SystemExit(f'label {label} verschuift')
            if not l:continue
            parts=l.split(None,1);op=parts[0].upper();args=split_args(parts[1]) if len(parts)>1 else []
            try: s.ins(op,args,final)
            except SystemExit: raise
            except Exception as ex: raise SystemExit(f'regel {ln}: {raw.strip()} -> {ex!r}')
    def emit(s,*b):
        for x in b:
            s.out.append(x&255); s.pc+=1
    def ins(s,op,a,final):
        ev=lambda e:s.ev(e,final)
        if op=='ORG':
            v=ev(a[0])
            if s.org is None: s.org=v;s.pc=v
            else:
                while s.pc<v: s.emit(0)
            return
        if op=='DB':
            for x in a:
                if len(x)>=2 and x[0]=='"' and x[-1]=='"':
                    for ch in x[1:-1]: s.emit(ord(ch))
                else: s.emit(ev(x))
            return
        if op=='DW':
            for x in a:
                v=ev(x);s.emit(v,v>>8)
            return
        if op=='DS':
            n=ev(a[0]);f=ev(a[1]) if len(a)>1 else 0
            for _ in range(n):s.emit(f)
            return
        if op in NOARG:s.emit(NOARG[op]);return
        if op=='MOV':
            d,sr=R[a[0].upper()],R[a[1].upper()];s.emit(0x40|d<<3|sr);return
        if op=='MVI':s.emit(0x06|R[a[0].upper()]<<3,ev(a[1]));return
        if op=='LXI':v=ev(a[1]);s.emit(0x01|RP[a[0].upper()]<<4,v,v>>8);return
        if op=='INR':s.emit(0x04|R[a[0].upper()]<<3);return
        if op=='DCR':s.emit(0x05|R[a[0].upper()]<<3);return
        if op=='INX':s.emit(0x03|RP[a[0].upper()]<<4);return
        if op=='DCX':s.emit(0x0B|RP[a[0].upper()]<<4);return
        if op=='DAD':s.emit(0x09|RP[a[0].upper()]<<4);return
        if op in ALU:s.emit(ALU[op]|R[a[0].upper()]);return
        if op in IMM:s.emit(IMM[op],ev(a[0]));return
        if op in JMPS:v=ev(a[0]);s.emit(JMPS[op],v,v>>8);return
        if op in RETS:s.emit(RETS[op]);return
        if op=='RST':s.emit(0xC7|ev(a[0])<<3);return
        if op=='PUSH':s.emit(0xC5|RPP[a[0].upper()]<<4);return
        if op=='POP':s.emit(0xC1|RPP[a[0].upper()]<<4);return
        if op=='LDAX':s.emit(0x0A|RP[a[0].upper()]<<4);return
        if op=='STAX':s.emit(0x02|RP[a[0].upper()]<<4);return
        if op=='IN':s.emit(0xDB,ev(a[0]));return
        if op=='OUT':s.emit(0xD3,ev(a[0]));return
        raise Exception('onbekende opcode '+op)
def main():
    src=open(sys.argv[1]).read().split('\n')
    a=Asm();a.run(src,False);a.run(src,True)
    open(sys.argv[2],'wb').write(a.out)
    if '--sym' in sys.argv:
        with open(sys.argv[sys.argv.index('--sym')+1],'w') as f:
            for k,v in sorted(a.sym.items(),key=lambda kv:kv[1]):f.write(f'{v:04X} {k}\n')
    print(f'{len(a.out)} bytes, org {a.org:04X}')
if __name__=='__main__':main()
