import re,sys
from pathlib import Path
# Restricted 6809 assembler for the instruction and directive subset of this source.
branches={'BRA':0x20,'BHI':0x22,'BLS':0x23,'BHS':0x24,'BLO':0x25,'BNE':0x26,'BEQ':0x27,'BPL':0x2a,'BMI':0x2b,'BGE':0x2c,'BLT':0x2d,'BGT':0x2e,'BLE':0x2f}
inherent=dict(zip('RTS TSTA TSTB INCA INCB DECA NEGA ASRA LSRA CLRA CLRB ASLA ASLB ROLA MUL DAA NOP'.split(),[0x39,0x4d,0x5d,0x4c,0x5c,0x4a,0x40,0x47,0x44,0x4f,0x5f,0x48,0x58,0x49,0x3d,0x19,0x12]))
base={'SUBA':0x80,'CMPA':0x81,'ANDA':0x84,'BITA':0x85,'LDA':0x86,'STA':0x87,'EORA':0x88,'ORA':0x8a,'ADDA':0x8b,'CMPX':0x8c,'JSR':0x8d,'LDX':0x8e,'STX':0x8f,'CMPB':0xc1,'ANDB':0xc4,'LDB':0xc6,'STB':0xc7,'ORB':0xca,'ADDB':0xcb,'LDD':0xcc,'STD':0xcd,'LDU':0xce,'STU':0xcf,'ADDD':0xc3,'CMPY':0x108c,'LDY':0x108e,'STY':0x108f,'LDS':0x10ce,'CMPD':0x1083}
unary={'CLR':0x0f,'TST':0x0d,'INC':0x0c,'DEC':0x0a,'JMP':0x0e}
reg={'D':0,'X':1,'Y':2,'U':3,'S':4,'PC':5,'A':8,'B':9,'CC':10,'DP':11}; stack={'CC':1,'A':2,'B':4,'DP':8,'X':16,'Y':32,'U':64,'PC':128}
def assemble(src):
 lines=src.splitlines(); sy={}; listing=[]
 def val(s,strict):
  s=s.strip(); s=re.sub(r'\$([0-9A-Fa-f]+)',lambda m:str(int(m[1],16)),s)
  try:return int(s,10)
  except ValueError:pass
  if s in sy:return sy[s]
  if not strict:return 0
  raise ValueError('unknown '+s)
 def b(n):return bytes([n&255])
 def w(n):return (n&65535).to_bytes(2,'big')
 def op(n):return w(n) if n>255 else b(n)
 def indexed(s,strict):
  left,right=s.split(','); rr=right.rstrip('+'); r={'X':0,'Y':0x20,'U':0x40,'S':0x60}[rr]
  if not left:return b(r+{'':0x84,'+':0x80,'++':0x81}[right[len(rr):]])
  if left in ('A','B','D'):return b(r+{'A':0x86,'B':0x85,'D':0x8b}[left])
  if left.startswith(">"):
   return b(r+0x89)+w(val(left[1:],strict))
  v=val(left,strict)
  if -16<=v<=15:return b(r+(v&31))
  if -128<=v<=127:return b(r+0x88)+b(v)
  return b(r+0x89)+w(v)
 def encode(m,a,pc,strict):
  if m=='FCB':return b''.join(b(val(v,strict)) for v in a.split(','))
  if m=='FDB':return b''.join(w(val(v,strict)) for v in a.split(','))
  if m=='ZMB':return bytes(val(a,strict))
  if m in inherent:return b(inherent[m])
  if m in branches or (m.startswith('L') and m[1:] in branches):
   long=m.startswith('L'); code=branches[m[1:] if long else m]; size=3 if m=='LBRA' else 4 if long else 2; d=val(a,strict)-pc-size
   if strict and not (-32768<=d<=32767 if long else -128<=d<=127):raise ValueError(f'branch range {m} {a} {d}')
   return (b(0x16) if m=='LBRA' else b(0x10)+b(code) if long else b(code))+(w(d) if long else b(d))
  if m in ('ORCC','ANDCC'):return b(0x1a if m=='ORCC' else 0x1c)+b(val(a[1:],strict))
  if m=='TFR':return b(0x1f)+b(reg[a.split(',')[0]]*16+reg[a.split(',')[1]])
  if m in ('PSHS','PULS'):return b(0x34 if m=='PSHS' else 0x35)+b(sum(stack[x] for x in a.split(',')))
  if m in ('LEAX','LEAY','LEAU'):return b({'LEAX':0x30,'LEAY':0x31,'LEAU':0x33}[m])+indexed(a,strict)
  if m in unary:
   n=unary[m]
   if ',' in a:return b(n+0x60)+indexed(a,strict)
   if a.startswith('['):return b(n+0x60)+b(0x9f)+w(val(a[1:-1],strict))
   if a.startswith('<'):return b(n)+b(val(a[1:],strict))
   return b(n+0x70)+w(val(a.lstrip('>'),strict))
  n=base[m]
  if a.startswith('#'):return op(n)+(w(val(a[1:],strict)) if m in ('LDS','LDX','LDY','LDU','LDD','ADDD','CMPD','CMPX','CMPY') else b(val(a[1:],strict)))
  if ',' in a:return op(n+0x20)+indexed(a,strict)
  if a.startswith('<'):
   v=val(a[1:],strict)
   if strict and v>255 and v>>8!=0xb9:raise ValueError(f'DP error {a} {v:04x}')
   return op(n+0x10)+b(v)
  return op(n+0x30)+w(val(a.lstrip('>'),strict))
 for strict in (False,True):
  pc=0; out=bytearray()
  for i,line in enumerate(lines,1):
   line=line.split(';')[0].strip()
   if not line:continue
   if line.endswith(':'):
    if strict:assert sy[line[:-1]]==pc,(line,pc,sy[line[:-1]])
    else:sy[line[:-1]]=pc
    continue
   if ' EQU ' in line:
    k,v=line.split(' EQU ');sy[k]=val(v,strict);continue
   p=line.split(None,1);m=p[0];a=p[1] if len(p)>1 else ''
   if m=='ORG':pc=val(a,strict);continue
   if m in ('SETDP','END'):continue
   try:code=encode(m,a,pc,strict)
   except Exception as e:raise ValueError(f'line {i} {pc:04x} {line}: {e}') from e
   if strict:listing.append((pc,code,i,line))
   out+=code;pc+=len(code)
 return bytes(out),sy,listing
if __name__=='__main__':
 src=Path(sys.argv[1]); out,sy,lst=assemble(src.read_text());src.with_suffix('.rebuilt.bin').write_bytes(out);print(len(out),{x:hex(sy[x]) for x in ['SHADOW','ACTIVE_BG','FINE_PATTERN_1304','HASH_TABLE','PLAYER','DIRTY']})
 if len(sys.argv)>2:
  ref=Path(sys.argv[2]).read_bytes();print('exact match',out==ref)
  for pc,code,i,line in lst:
   if ref[pc-0x5000:pc-0x5000+len(code)]!=code:
    print(hex(pc),i,line,code.hex(),ref[pc-0x5000:pc-0x5000+len(code)].hex());break
