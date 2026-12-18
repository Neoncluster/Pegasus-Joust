from pathlib import Path
P=Path(__file__).parent
# Extend existing source-level interpreter with call/stop hooks for isolated hardware boundaries.
s=(P/'test_joust_v033e_fast.py').read_text().split('random.seed(33);totals=Counter()')[0]
s=s.replace("if m=='RTS':","if m=='NOP':continue\n   if m=='RTS':")
s=s.replace("'INC','DEC','INCA','DECA'","'INC','DEC','INCA','INCB','DECA'").replace("m in ('INC','INCA')","m in ('INC','INCA','INCB')")
s=s.replace("stop=self.sy[stop] if stop else -1","stop={self.sy[x] for x in ([stop] if isinstance(stop,str) else stop or [])}")
s=s.replace('while pc!=stop:', 'while pc not in stop:')
s=s.replace("if m in ('JSR','JMP'):\n    if m=='JSR':stack.append(pc)","if m in ('JSR','JMP'):\n    hook=getattr(self,'hooks',{}).get(o)\n    if hook:\n     hook()\n     if m=='JMP':\n      if not stack:return n\n      pc=stack.pop()\n     continue\n    if m=='JSR':stack.append(pc)")
s=s.replace('  return n\n def frame','  self.stopped=pc\n  return n\n def frame')
s=s.replace("elif m in ('TST','TSTA','TSTB'):","elif m=='ORCC':self.c=self.c or bool(self.val(o[1:])&1)\n   elif m=='ANDCC':self.c=self.c and bool(self.val(o[1:])&1)\n   elif m in ('TST','TSTA','TSTB'):")
exec(s)
new=CPU(P/'joust_v033l_countdown_test.asm');old=CPU(P/'joust_v033k_grip_splash_test.asm')
# all original labels stable; exact code outside intentionally changed regions and appended helper.
assert all(new.sy[k]==v for k,v in old.sy.items())
for start,end in [('FRAMEWAIT','RENDER'),('UPLOAD_ONE','LOG_CELL'),('TROLL_STEP','PAIR_CONTACT'),('TROLL_UPDATE','TOTALLO'),('GRIP_POSITION','START_COUNTDOWN')]:
 a=new.sy[start];b=new.sy[end];assert new.m[a:b]==old.m[a:b],(start,end)
print('FIRQ wait, upload, water/troll/splash routines and original address layout unchanged')
# Run actual countdown instructions; simulate tick waits & render hardware boundaries.
for phase in range(8):
 c=CPU(P/'joust_v033l_countdown_test.asm');c.set('WAVE',1);c.set('LIVES',3);c.set('SH_CELL_239',0x80);c.m[0xBEEF]=0x80
 waits=[];renders=[]
 def fw():waits.append(c.m[0xBEEF])
 def render():renders.append((c.getv('PLAYER_STATE'),c.getv('SPAWNWAIT'),c.m[0xBEEF]));c.m[0xBEEF]=c.getv('SH_CELL_239')
 c.hooks={'FRAMEWAIT':fw,'RENDER':render};c.run('START_COUNTDOWN')
 assert waits==[0x80]+[0x86]*50+[0x85]*50+[0x84]*50,waits
 assert renders==[(0,0,0x80),(3,7,0x80)],renders
 assert c.getv('INVUL')==1 and c.getv('PLAYER_STATE')==3
print('Countdown: 3,2,1 exactly 50 waits each, original screen restored, player absent until rise')
# Check the independent death wait, last-life behaviour, and seven visible rise frames.
for lives in range(1,10):
 for extra_fx in (False,True):
  c=CPU(P/'joust_v033l_countdown_test.asm');c.set('LIVES',lives);c.run('RESPAWN');c.set('INVUL',0);c.set('PLAYER_STATE',1);c.put('X',c.sy['ENEMY0']);c.run('DEATH');assert c.getv('PLAYER_STATE')==0 and c.getv('LIVES')==lives-1;expected=6 if lives==1 else 9
  assert c.getv('DELAY')==expected and c.getv('FXTIME')==6
  for t in range(1,expected+1):
   if extra_fx:c.set('FXTIME',6)
   c.run('PLAY',('ENEMIES','FRAME','PLAYER_ACTIVE'))
   assert c.getv('DELAY')==expected-t
   if t<expected:assert c.getv('PLAYER_STATE')==0 and c.getv('OVER')==0
  if lives==1:assert c.getv('OVER')==1 and c.getv('PLAYER_STATE')==0
  else:
   assert c.getv('PLAYER_STATE')==3 and c.getv('SPAWNWAIT')==7 and c.getv('INVUL')==1
   for t in range(1,8):
    c.run('PLAY',('ENEMIES','FRAME','PLAYER_ACTIVE'))
    assert c.getv('SPAWNWAIT')==7-t
    assert c.getv('PLAYER_STATE')==(3 if t<7 else 1)
    assert c.getv('INVUL')==(1 if t<7 else 0)
print('18 death/respawn sequences: independent explosion timer, 3 extra updates, 7 rise frames, immediate vulnerability')
# Actual rider and pterodactyl combat entry paths: same overlap safe during rise, lethal at active transition.
for kind,entry in [(0,'COMBAT'),(3,'PTCOMBAT')]:
 for state in (3,1):
  c=CPU(P/'joust_v033l_countdown_test.asm');c.set('LIVES',3);c.run('RESPAWN');c.set('PLAYER_STATE',state);c.set('INVUL',1 if state==3 else 0);c.set('PLAYER_Y',184);c.set('PLAYER_GROUND',0);c.set('PLAYER_FACE',1);c.set('ENEMY0',104);c.set('ENEMY0_Y',179);c.set('ENEMY0_STATE',1);c.set('ENEMY0_TYPE',kind);c.set('ENEMY0_FACE',1);c.put('X',c.sy['ENEMY0']);c.run(entry)
  assert c.getv('PLAYER_STATE')==(3 if state==3 else 0),(entry,state,c.getv('PLAYER_STATE'))
  assert c.getv('LIVES')==(3 if state==3 else 2)
print('Both rider and pterodactyl combat: protected during emergence, lethal immediately after')
# Compare representative rendering frames (all existing effects, no countdown overlay) with baseline.
random.seed(33)
for t in range(240):
 actors=scenarios(t,['flight','crowd','overlap','mixed','random'][t%5]);actors[4][6]=1;actors[4][11]=0
 for c in (old,new):
  c.set('GRIP_TOP',160+4*(t%16));c.set('TROLLCOL',(t*3)%32);c.set('SPLASH_TIME',t%7);c.set('SPLASH_COL',(t*7)%32)
 a,na,ua,oa=old.frame(actors,t,15);b,nb,ub,ob=new.frame(actors,t,15);assert a==b and ua==ub and oa==ob,(t,ua,ub,oa,ob)
print('240 mixed rendering updates identical to V0.33k (pixels, upload count and overflow)')
