from pathlib import Path
from assemble_joust import assemble
from collections import Counter
import random,statistics,math
P=Path(__file__).parent
# Source-level 6809 interpreter for renderer-only comparison. Correct indexed auto-increment,
# flags, signed register offsets, JSR/RTS and stack saves. Hardware transfer routines are
# modeled at the queue boundary, not executed; instruction counts exclude FIRQ overhead.
class CPU:
 def __init__(self,path):
  self.raw,self.sy,ls=assemble(path.read_text());assert self.raw==path.with_suffix('.bin').read_bytes();self.m=bytearray(65536);self.m[0x5000:0x5000+len(self.raw)]=self.raw;self.ins={pc:(t.split(None,1),len(b)) for pc,b,i,t in ls};self.r={k:0 for k in 'ABXYU'};self.c=self.n=self.z=self.v=False;self.phys=[None]*128;self.last_live={};self.counts=Counter();self.upload_hist=[];self.old_gen=None
  for c in range(88):self.phys[c]=self.static(c+128)
  self.set('FREECODE',216);self.set('GLYPH_GEN',1);self.set('FREEPTR',self.sy['SLOT_FLAGS'],2)
 def val(self,s):return int(s[1:],16) if s.startswith('$') else int(s) if s.lstrip('-').isdigit() else self.sy[s]
 def reg(self,r):return self.r['A']*256+self.r['B'] if r=='D' else self.r[r]
 def put(self,r,v):
  if r=='D':self.r['A']=v>>8&255;self.r['B']=v&255
  else:self.r[r]=v&(255 if r in 'AB' else 65535)
 def addr(self,s):
  if ',' not in s:return self.val(s.lstrip('<>'))
  a,b=s.split(',');r=b.rstrip('+');v=self.reg(a) if a in ('A','B','D') else self.val(a.lstrip('>')) if a else 0
  if a in ('A','B') and v>=128:v-=256
  if a=='D' and v>=32768:v-=65536
  p=(self.r[r]+v)&65535;self.put(r,self.r[r]+len(b)-len(r));return p
 def get(self,o,w=8):
  if o.startswith('#'):return self.val(o[1:])
  p=self.addr(o);return int.from_bytes(self.m[p:p+w//8],'big')
 def flags(self,v,w=8):
  v&=(1<<w)-1;self.n=bool(v&(1<<(w-1)));self.z=v==0;self.v=False;return v
 def set(self,k,v,w=1):p=self.sy[k];self.m[p:p+w]=v.to_bytes(w,'big')
 def getv(self,k,w=1):p=self.sy[k];return int.from_bytes(self.m[p:p+w],'big')
 def static(self,c):p=self.sy['STATIC']+(c-128)*16;return bytes(self.m[p:p+16])
 def run(self,label,stop=None):
  pc=self.sy[label];stack=[];saved=[];n=0;stop=self.sy[stop] if stop else -1
  while pc!=stop:
   n+=1;assert n<25000,(label,hex(pc));a,sz=self.ins[pc];m=a[0];o=a[1] if len(a)>1 else '';pc+=sz
   self.counts[m]+=1
   if m=='RTS':
    if not stack:return n
    pc=stack.pop();continue
   if m in ('JSR','JMP'):
    if m=='JSR':stack.append(pc)
    pc=self.addr(o) if ',' in o else self.sy[o];continue
   if m in ('PSHS','PULS'):
    if m=='PSHS':saved.append([(r,self.reg(r)) for r in o.split(',')])
    else:
     a=saved.pop();assert [x[0] for x in a]==o.split(',');[self.put(r,v) for r,v in a]
    continue
   br=m[1:] if m.startswith('LB') else m
   if br in ('BRA','BEQ','BNE','BMI','BPL','BHS','BLO','BHI','BLS','BGE','BLT','BGT','BLE'):
    cond={'BRA':True,'BEQ':self.z,'BNE':not self.z,'BMI':self.n,'BPL':not self.n,'BHS':not self.c,'BLO':self.c,'BHI':not self.c and not self.z,'BLS':self.c or self.z,'BGE':self.n==self.v,'BLT':self.n!=self.v,'BGT':not self.z and self.n==self.v,'BLE':self.z or self.n!=self.v}[br]
    if cond:pc=self.sy[o]
   elif m in ('LDA','LDB','LDX','LDY','LDU','LDD'):
    r=m[2:];w=16 if r in 'XYUD' else 8;self.put(r,self.flags(self.get(o,w),w))
   elif m in ('STA','STB','STX','STY','STU','STD'):
    r=m[2:];w=2 if r in 'XYUD' else 1;v=self.reg(r);p=self.addr(o);self.m[p:p+w]=v.to_bytes(w,'big');self.flags(v,w*8)
   elif m in ('CMPA','CMPB','CMPX','CMPD','CMPY','ADDA','ADDB','ADDD','SUBA'):
    r=m[-1];w=16 if r in 'XYD' else 8;a=self.reg(r);b=self.get(o,w);isadd=m.startswith('ADD');v=a+b if isadd else a-b;z=self.flags(v,w);self.c=v>=(1<<w) if isadd else v<0;self.v=bool((~(a^b) if isadd else (a^b))&(a^z)&(1<<(w-1)))
    if not m.startswith('CMP'):self.put(r,z)
   elif m in ('ANDA','ANDB','ORA','ORB','BITA','EORA'):
    r=m[-1];a=self.reg(r);b=self.get(o);v=self.flags(a^b if m=='EORA' else a|b if m.startswith('OR') else a&b)
    if m!='BITA':self.put(r,v)
   elif m in ('TST','TSTA','TSTB'):self.flags(self.get(o) if m=='TST' else self.reg(m[-1]))
   elif m=='CLR':self.m[self.addr(o)]=self.flags(0);self.c=False
   elif m in ('CLRA','CLRB'):self.put(m[-1],self.flags(0));self.c=False
   elif m=='TFR':a,b=o.split(',');self.put(b,self.reg(a))
   elif m in ('LEAX','LEAY','LEAU'):
    r=m[-1];self.put(r,self.addr(o))
    if r in 'XY':self.z=self.reg(r)==0
   elif m=='MUL':v=self.reg('A')*self.reg('B');self.put('D',v);self.z=v==0;self.c=bool(v&128)
   elif m in ('INC','DEC','INCA','DECA','NEGA','ASLA','ASLB','ASRA','LSRA','ROLA'):
    r=m[-1] if m not in ('INC','DEC') else None;p=self.addr(o) if not r else None;a=self.reg(r) if r else self.m[p]
    if m in ('INC','INCA'):v=a+1;ov=a==127
    elif m in ('DEC','DECA'):v=a-1;ov=a==128
    elif m=='NEGA':v=-a;ov=a==128;self.c=a!=0
    elif m in ('ASLA','ASLB','ROLA'):v=a*2+(self.c if m=='ROLA' else 0);self.c=bool(a&128);ov=bool((a^v)&128)
    else:v=(a>>1)|(a&128 if m=='ASRA' else 0);self.c=bool(a&1);ov=False
    v=self.flags(v);self.v=ov
    if r:self.put(r,v)
    else:self.m[p]=v
   else:raise Exception((label,m,o))
  return n
 def frame(self,actors,t,waveflags=15):
  for i,k in enumerate(['ENEMY0','ENEMY1','ENEMY2','ENEMY3','PLAYER']):
   p=self.sy[k];self.m[p:p+15]=bytes(actors[i]) if i<len(actors) else bytes(15)
  self.set('TICK',t&255);self.set('WAVE',1);self.set('LIVES',3);self.set('WAVEFLAGS',waveflags)
  n=self.run('RENDER','RENDER_UPLOAD');q=self.sy['UPLOAD_QUEUE'];end=self.getv('CACHEPTR',2);assert (end-q)%3==0 and 0<=end-q<=60
  uploads=(end-q)//3;queued=set()
  for a in range(q,end,3):
   c=self.m[a];p=int.from_bytes(self.m[a+1:a+3],'big');assert 216<=c<=255 and c not in queued;queued.add(c);bitmap=bytes(self.m[p:p+16]);assert c not in self.last_live,(t,c,'visible old slot overwritten');self.phys[c-128]=bitmap
  screen=self.m[self.sy['SHADOW']:self.sy['SHADOW_END']];out=tuple(self.phys[c-128] for c in screen);assert all(x is not None for x in out)
  self.screen_codes=bytes(screen); self.queued_bitmaps=tuple((c,self.phys[c-128]) for c in sorted(queued))
  self.last_live={c:self.phys[c-128] for c in screen if c>=216}
  # Every currently referenced slot must still point at the actual 16-byte tile for this frame.
  for c,bitmap in self.last_live.items():
   p=self.sy['SLOT_KEYS']+2*(c-216);ptr=int.from_bytes(self.m[p:p+2],'big');assert bytes(self.m[ptr:ptr+16])==bitmap,(t,c,hex(ptr))
  # Model commit without hardware writes, preserving real dirty-list compaction code.
  self.run('COMPACT_LIST');self.upload_hist.append(uploads)
  return out,n,uploads,self.getv('OVERFLOW')

def actor(x,y,ground=False,face=0,flap=0,state=1,kind=0,phase=0,vx=1,prep=0,skid=0):return [x%256,y%256,vx&255,0,face,flap,state,int(ground),prep,0,0,kind,skid,0,phase&255]

def scenarios(t,mode):
 if mode=='flight':return [actor(20+t*(i+1)+i*50,35+i*32+int(15*math.sin(t/15+i)),face=i%2,flap=(t//3+i)%6) for i in range(5)]
 if mode=='crowd':return [actor(35+(t*(i+1)+i*13)%175,184,True,i%2,phase=t+i) for i in range(5)]
 if mode=='repeat':return [actor(43+i*36,184,True,i%2,phase=(t//12+i)%16,vx=0) for i in range(5)]
 if mode=='overlap':return [actor(95+(t+i*3)%12,118+(i%2)*4,False,i%2,flap=(t//4)%6) for i in range(5)]
 if mode=='mixed':return [actor(t*3+i*73,32+i*35+int(10*math.sin(t/10)),False,i%2,flap=t%6,kind=3 if i==2 else 0,state=2 if i==1 else 1) for i in range(5)]
 if mode=='random':return [actor(random.randrange(256),random.randrange(201),random.random()<.3,random.randrange(2),random.randrange(6),state=random.choice([0,1,1,1,2]),kind=random.choice([0,0,0,3]),phase=random.randrange(16)) for i in range(5)]
random.seed(33);totals=Counter()
for mode in ('flight','crowd','repeat','overlap','mixed','random'):
 old=CPU(P/'joust_v033d_speed_test.asm');new=CPU(P/'joust_v033e_speed_test.asm');stat=Counter()
 for t in range(600):
  args=scenarios(t,mode);flags=15 if mode!='random' else random.randrange(16)
  a,na,ua,oa=old.frame(args,t,flags);b,nb,ub,ob=new.frame(args,t,flags)
  assert old.screen_codes==new.screen_codes and old.queued_bitmaps==new.queued_bitmaps,(mode,t,"physical codes/queue mismatch");assert oa==ob,(mode,t,oa,ob);assert a==b,(mode,t,[(i,x.hex(),y.hex()) for i,(x,y) in enumerate(zip(a,b)) if x!=y][:3]);stat.update({'frames':1,'old_instructions':na,'new_instructions':nb,'old_uploads':ua,'new_uploads':ub,'old_batches':(ua+9)//10,'new_batches':(ub+9)//10})
 print(mode,dict(stat),flush=True);totals.update(stat)
print('TOTAL',dict(totals))

# Additional mixed rendering states: rising player, HUD, troll, effects, cliff changes, game over.
old=CPU(P/'joust_v033d_speed_test.asm');new=CPU(P/'joust_v033e_speed_test.asm')
for t in range(300):
 args=scenarios(t,'mixed');args[4][6]=3 if t%9<7 else 1
 for cpu in (old,new):
  cpu.set('SPAWNWAIT',t%7+1);cpu.set('TROLLTIME',t%3);cpu.set('TROLLCOL',t%32);cpu.set('FXTIME',t%4);cpu.set('FXCELL',cpu.sy['SHADOW']+t%400,2);cpu.set('OVER',int(t%29==0));cpu.set('SCORELO',t%100);cpu.set('SCOREHI',t//100)
 a,na,ua,oa=old.frame(args,t,(t//19)%16);b,nb,ub,ob=new.frame(args,t,(t//19)%16)
 assert a==b and ua==ub and oa==ob and old.screen_codes==new.screen_codes and old.queued_bitmaps==new.queued_bitmaps,t
print('300 extra mixed-state updates matched (rising, HUD, troll, effects, cliff changes, game over)')
