from pathlib import Path
from PIL import Image
P=Path(__file__).parent
exec((P/'test_joust_v033l.py').read_text().split("new=CPU(P/'joust_v033l_countdown_test.asm')")[0].replace("exec(s)","exec(s.replace('n<25000','n<100000'))"))
p=P/'joust_v033q_wave_test.asm';q=CPU(p);old=CPU(P/'joust_v033p_title_return_test.asm');slots={int(x,16) for x in (P/'joust_v033q_cache_slots.txt').read_text().splitlines()};persistent={i:q.m[i] for i in range(q.sy['HASH_TABLE'],q.sy['UPLOAD_QUEUE']) if i not in slots}
def persist():assert all(q.m[i]==v for i,v in persistent.items())
up=[];copies=[]
def upload():
 a=q.reg('A')|128;x=q.reg('X');g=bytes(q.m[x:x+16]);up.append((a,g));q.phys[a-128]=g;q.put('X',x+16);q.put('A',0);q.put('B',0)
def copy():copies.append(bytes(q.m[q.sy['SHADOW']:q.sy['SHADOW_END']]))
def img(c,screen):
 im=Image.new('1',(256,256))
 for i,code in enumerate(screen):
  for y,v in enumerate(c.phys[code-128]):
   for x in range(8):
    if v&(128>>x):im.putpixel((i%32*8+x,i//32*16+y),1)
 return im
q.hooks={'FRAMEWAIT':lambda:None,'UPLOAD_ONE':upload,'COPY_SCREEN':copy}
q.run('TITLE_BOOT');assert [a for a,g in up]==list(range(0x81,0xf5))+list(range(0xfa,0x100));im=img(q,copies[-1]);assert im.tobytes()==Image.open(P/'joust_v033q_title_preview.png').resize((256,256),Image.Resampling.NEAREST).convert('1').tobytes();persist()
print('Title decoded exactly; logo unchanged, control rows moved -2/0/+2 pixels',flush=True)
up.clear();q.run('COUNT_PREP');assert [a for a,g in up]==list(range(0x81,0xd8));assert all(q.phys[i]==q.static(i+128) for i in range(88));persist()
q.set('OVER',1);q.set('BGVALID',0);up.clear();q.run('RENDER','RENDER_UPLOAD');assert [a for a,g in up]==list(range(0xf4,0x100));screen=bytes(q.m[q.sy['SHADOW']:q.sy['SHADOW_END']]);im=img(q,screen)
# check prompt pixels against original font shifted precisely -8 px, no clipping or other changes.
letters=[0xfa,0xfb,0xfc,0xfd,0xfd,0x80,0xfd,0xfa,0xfe,0xff,0xfc];ref=Image.new('1',(88,32));f=q.sy['PROMPT_FONT']
for j,c in enumerate(letters):
 if c==0x80:continue
 for y,v in enumerate(q.m[f+(c-0xfa)*16:f+(c-0xfa+1)*16]):
  for x in range(8):
   if v&(128>>x):ref.putpixel((j*8+x,y+8),1)
assert im.crop((80,112,168,144)).tobytes()==ref.tobytes()
assert bytes(screen[203:212])==bytes([0x93,0x94,0x95,0x91,0x80,0x8f,0x96,0x91,0x90]);im.resize((768,768),Image.Resampling.NEAREST).save(P/'joust_v033q_over_preview.png');persist();print('Game Over prompt actual glyphs precisely 8 pixels higher; original GAME OVER unchanged',flush=True)
q.set('OVER',0);up.clear();q.run('TITLE_BOOT');assert img(q,copies[-1]).tobytes()==Image.open(P/'joust_v033q_title_preview.png').resize((256,256),Image.Resampling.NEAREST).convert('1').tobytes();q.run('COUNT_PREP');persist();print('Title reentry and static restoration passed',flush=True)
# Test loop key edge detection, wave wrap and no bonus or lives change, actual new wave routines.
q.hooks={};q.set('PLAYER_STATE',1);q.set('LIVES',3);q.set('WAVE',1);q.set('SCOREHI',0x12);q.set('SCORELO',0x34);q.set('KEYS',0);q.set('LAST',0)
for n,raw in enumerate([255,127,127,127,255,127,255,127,255,127,255,127,255,127]):
 before=q.getv('WAVE');q.set('KEYRAW',raw);q.run('LOOP_KEYS',['PLAY','FRAME','EXIT']);assert q.getv('WAVE')==before+int(n in (1,5,7,9,11,13)),(n,before,q.getv('WAVE'));assert q.getv('SCOREHI')==0x12 and q.getv('SCORELO')==0x34 and q.getv('LIVES')==3
q.set('WAVE',99);q.set('LAST',0);q.set('KEYRAW',127);q.run('LOOP_KEYS',['PLAY','FRAME','EXIT']);assert q.getv('WAVE')==1
q.set('PLAYER_STATE',0);q.set('LAST',0);q.run('LOOP_KEYS',['PLAY','FRAME','EXIT']);assert q.getv('WAVE')==1
print('Number 1: one wave per press, held key ignored, release rearms, 99 wraps, dead player cannot skip, lives/score retained',flush=True)
# Rendering comparison and stress including hand/splash.
q=CPU(p);old.run('RESET_CACHE');q.run('RESET_CACHE');random.seed(177);overflow=0
for t in range(240):
 args=scenarios(t,['flight','crowd','overlap','mixed','random'][t%5]);args[4][6]=1
 for c in (q,old):
  c.set('GRIP_TOP',160+4*(t%16));c.set('TROLLCOL',(t*3)%32);c.set('SPLASH_TIME',t%7);c.set('SPLASH_COL',(t*7)%32)
 a,na,ua,oa=old.frame(args,t,15);b,nb,ub,ob=q.frame(args,t,15);assert (a,ua,oa)==(b,ub,ob),(t,ua,ub,oa,ob);persist();overflow+=int(ob>0)
print('240 mixed rendering updates identical to V0.33p; overflow frames',overflow,flush=True)
