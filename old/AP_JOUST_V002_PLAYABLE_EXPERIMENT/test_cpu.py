"""Limited MC6809 opcode-level test harness. ROM graphics and keyboard/clock hardware stubbed.
Not a general-purpose emulator; verifies game machine code, not video timing."""
from pathlib import Path
P=Path(__file__).resolve().parent
sy={k:int(v,16) for k,v in (s.split() for s in (P/'symbols.txt').read_text().splitlines())}
rom=(P/'joust_v002.bin').read_bytes()
class CPU:
 def __init__(self):
  self.m=bytearray(65536);self.m[0x5000:0x5000+len(rom)]=rom;self.a=self.b=self.x=self.y=0;self.s=0xbce0;self.pc=0x5000;self.cc=0;self.pcg=[bytes(16) for _ in range(128)];self.keys=0;self.uploads=0;self.steps=0
 def get(self,k):return self.m[sy[k]]
 def put(self,k,v):self.m[sy[k]]=v&255
 def rd16(self,a):return self.m[a]*256+self.m[(a+1)&65535]
 def wr16(self,a,v):self.m[a]=(v>>8)&255;self.m[(a+1)&65535]=v&255
 def byte(self):v=self.m[self.pc];self.pc=(self.pc+1)&65535;return v
 def word(self):return self.byte()*256+self.byte()
 def push(self,v):self.s-=2;self.wr16(self.s,v)
 def pop(self):v=self.rd16(self.s);self.s+=2;return v
 def d(self):return self.a*256+self.b
 def sd(self,v):self.a=(v>>8)&255;self.b=v&255
 def flags(self,v,bits=8,carry=None,over=0):
  mask=(1<<bits)-1;v&=mask;self.cc=(self.cc&~14)|(8 if v&(1<<(bits-1)) else 0)|(4 if not v else 0)|(2 if over else 0)
  if carry is not None:self.cc=(self.cc&~1)|int(bool(carry))
  return v
 def ar(self,a,b,sub=False,bits=8,carry=0):
  r=a-b-carry if sub else a+b+carry;mask=(1<<bits)-1;sign=1<<(bits-1);over=((a^b)&(a^r)&sign) if sub else ((~(a^b))&(a^r)&sign)
  if not sub and bits==8:self.cc=(self.cc&~32)|(32 if (a&15)+(b&15)+carry>15 else 0)
  return self.flags(r,bits,r<0 or r>mask,over)
 def idx(self):
  p=self.byte();reg=['x','y','u','s'][(p>>5)&3];v=getattr(self,reg)
  if p<128:o=p&31;o=o-32 if o&16 else o;return (v+o)&65535
  k=p&31
  if k in (0,1):setattr(self,reg,v+1+k);return v
  if k==4:return v
  if k==11:return (v+self.d())&65535
  if k==9:return (v+self.word())&65535
  raise Exception(('idx',hex(p),hex(self.pc)))
 def step(self):
  self.steps+=1;addr=self.pc
  if addr==sy['SCAN']:self.put('KEYS',self.keys);self.pc=self.pop();return
  op=self.byte();pre=False
  if op==0x10:pre=True;op=self.byte()
  if op==0xad:
   assert self.byte()==0x9f and self.word()==0xf818
   assert self.a<128 and 0x5000<=self.x<=0xbd00-16
   self.pcg[self.a]=bytes(self.m[self.x:self.x+16]);self.x+=16;self.uploads+=1;return
  if op==0x39:self.pc=self.pop();return
  if op in (0xbd,0x7e):v=self.word();self.push(self.pc) if op==0xbd else None;self.pc=v;return
  if op in (0x16,0x17) or pre and 0x20<=op<=0x2f:
   o=self.word();o=o-65536 if o&32768 else o;c=bool(self.cc&1);z=bool(self.cc&4);n=bool(self.cc&8);v=bool(self.cc&2)
   if op==0x17:self.push(self.pc)
   take={0x16:True,0x17:True,0x22:not c and not z,0x23:c or z,0x24:not c,0x25:c,0x26:not z,0x27:z,0x2a:not n,0x2b:n,0x2c:n==v,0x2d:n!=v,0x2e:not z and n==v,0x2f:z or n!=v}[op]
   if take:self.pc=(self.pc+o)&65535
   return
  if op in (0x1a,0x1c):v=self.byte();self.cc=self.cc|v if op==0x1a else self.cc&v;return
  if op==0x1f:
   p=self.byte();assert p==0x89;self.b=self.a;return
  if op in (0x30,0x31):v=self.idx();setattr(self,'x' if op==0x30 else 'y',v);self.cc=(self.cc&~4)|(4 if v==0 else 0);return
  if op in (0x34,0x35):assert self.byte()==2
  if op==0x34:self.s-=1;self.m[self.s]=self.a;return
  if op==0x35:self.a=self.m[self.s];self.s+=1;return
  if op==0x3d:self.sd(self.a*self.b);self.cc=(self.cc&~5)|(4 if not self.d() else 0)|(1 if self.b&128 else 0);return
  if op==0x19:
   a=self.a;adj=(6 if (a&15)>9 or self.cc&32 else 0)+(0x60 if a>0x99 or self.cc&1 or ((a&0xf0)>0x80 and (a&15)>9) else 0);self.a=self.flags(a+adj,carry=(a+adj>255 or self.cc&1));return
  # unary accumulator or memory
  if op in (0x40,0x43,0x44,0x48,0x49,0x4a,0x4c,0x4d,0x4f,0x54,0x58,0x5a,0x5c,0x5d,0x5f,0x6f,0x6c,0x6a,0x6d,0x7f,0x7c,0x7a,0x7d):
   loc=None;reg=None
   if op>=0x60:loc=self.idx() if op<0x70 else self.word();v=self.m[loc]
   else:reg='a' if op<0x50 else 'b';v=getattr(self,reg)
   k=op&15
   if k==0:r=self.ar(0,v,True)
   elif k==3:r=self.flags(~v,carry=1)
   elif k==4:r=self.flags(v>>1,carry=v&1)
   elif k in (8,9):r=self.flags(v*2+(self.cc&1 if k==9 else 0),carry=v&128)
   elif k==10:r=self.flags(v-1,over=v==128)
   elif k==12:r=self.flags(v+1,over=v==127)
   elif k==13:self.flags(v);return
   elif k==15:r=self.flags(0,carry=0)
   if loc is not None:self.m[loc]=r
   else:setattr(self,reg,r)
   return
  # immediate, indexed, extended ALU and loads/stores
  hi=op>>4;k=op&15
  if hi in (8,10,11,12,14,15):
   mode='imm' if hi in (8,12) else 'idx' if hi in (10,14) else 'ext';g=hi>=12;reg='b' if g else 'a';a=getattr(self,reg)
   word=(k in (3,12,14,15) or g and k==13 or pre and k==3)
   # 0x8c CMPX or CMPY; group B 0xcc LDD; 0xed STD. word width
   if mode=='imm':v=self.word() if word else self.byte();loc=None
   else:loc=self.idx() if mode=='idx' else self.word();v=self.rd16(loc) if word else self.m[loc]
   if k==6:setattr(self,reg,self.flags(v));return
   if k==7:self.m[loc]=self.flags(a);return
   if k==0:setattr(self,reg,self.ar(a,v,True));return
   if k==1:self.ar(a,v,True);return
   if k==3:
    if pre:self.ar(self.d(),v,True,16)
    elif g:self.sd(self.ar(self.d(),v,False,16))
    else:self.sd(self.ar(self.d(),v,True,16))
    return
   if k==4:setattr(self,reg,self.flags(a&v));return
   if k==5:self.flags(a&v);return
   if k==8:setattr(self,reg,self.flags(a^v));return
   if k==9:setattr(self,reg,self.ar(a,v,carry=self.cc&1));return
   if k==10:setattr(self,reg,self.flags(a|v));return
   if k==11:setattr(self,reg,self.ar(a,v));return
   if k==12:
    if g:self.sd(self.flags(v,16))
    else:self.ar(self.y if pre else self.x,v,True,16)
    return
   if k==13 and g:self.wr16(loc,self.flags(self.d(),16));return
   if k==14:setattr(self,'y' if pre else 'u' if g else 'x',self.flags(v,16));return
   if k==15:self.wr16(loc,self.flags(getattr(self,'y' if pre else 'u' if g else 'x'),16));return
  raise Exception(('unhandled',hex(addr),hex(op),pre))
 def until(self,addr,limit=200000):
  for _ in range(limit):
   if self.pc==addr:return
   self.step()
  raise Exception(('limit',hex(self.pc)))
 def frame(self,keys=0):
  self.keys=keys;self.m[0xbdc2]=(self.m[0xbdc2]+2)&255;self.step();self.until(sy['LOOP'])
 def call(self,name):self.push(0x4000);self.pc=sy[name];self.until(0x4000)
if __name__=='__main__':
 c=CPU();c.until(sy['LOOP']);assert c.get('LIVES')==3 and c.get('WAVE')==1 and c.get('PLAYER_Y')==184
 assert c.s==0xbce0
 c.frame(4);assert c.get('PLAYER_Y')<184 and c.get('PLAYER_VY')>=248
 for i in range(40):c.frame(2|(4 if i%8==0 else 0))
 assert c.get('PLAYER_X')!=104
 # Score carry and wrap from machine code
 c.put('SCOREHI',0);c.put('SCORELO',0);c.a=0x25;c.call('ADD_SCORE');assert (c.get('SCOREHI'),c.get('SCORELO'))==(2,0x50)
 c.a=0x25;c.call('ADD_SCORE');assert (c.get('SCOREHI'),c.get('SCORELO'))==(5,0)
 # Test collision / pickup and life loss with actual game routine.
 c.put('INVUL',0);c.put('PLAYER_X',100);c.put('PLAYER_Y',60);c.put('ENEMY0_X',100);c.put('ENEMY0_Y',70);c.put('ENEMY0_VY',0);c.put('ENEMY0_STATE',1);c.put('TICK',1);c.put('AIOFF',0);c.x=sy['ENEMY0'];c.call('ENEMY_STEP');assert c.get('ENEMY0_STATE')==2
 c.put('PLAYER_Y',c.get('ENEMY0_Y'));c.put('PLAYER_X',c.get('ENEMY0_X'));c.x=sy['ENEMY0'];c.call('ENEMY_STEP');assert c.get('ENEMY0_STATE')==0
 c.put('LIVES',1);c.call('DEATH');assert c.get('OVER')==1 and c.get('PLAYER_STATE')==0
 c.pc=sy['LOOP'];c.frame(0);c.frame(4);assert c.get('LIVES')==3 and c.get('OVER')==0
 for i in range(350):c.frame((1 if i%80<40 else 2)|(4 if i%9==0 else 0))
 assert c.s==0xbce0
 print(f'PASS opcode harness: {c.steps:,} instructions; startup, movement/flap, score carry, combat, egg collection, death, restart and 350 frames; {c.uploads:,} stub PCG uploads. Hardware timing and ROM behaviour NOT tested.')
 # Reconstruct screen at startup from actual opcode execution, including PCG writes.
 from PIL import Image
 c=CPU();c.until(sy['LOOP']);im=Image.new('1',(256,256));pix=im.load()
 for i,code in enumerate(c.m[0xbe00:0xc000]):
  for y,v in enumerate(c.pcg[code&127]):
   for x in range(8):pix[i%32*8+x,i//32*16+y]=255 if v&(128>>x) else 0
 im.save(P/'native_preview.png');im.resize((768,768),Image.Resampling.NEAREST).save(P/'preview.png')
