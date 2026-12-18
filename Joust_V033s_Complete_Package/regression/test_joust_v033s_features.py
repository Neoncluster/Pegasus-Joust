from pathlib import Path
P=Path(__file__).parent
exec((P/'test_joust_v033q.py').read_text().split("p=P/'joust_v033q_wave_test.asm'")[0])
p=P/'joust_v033s_cache_corruption_fix.asm';c=CPU(p);q=CPU(P/'joust_v033q_wave_test.asm')
assert c.raw[c.sy['FRAMEWAIT']-0x5000:c.sy['RENDER']-0x5000]==q.raw[q.sy['FRAMEWAIT']-0x5000:q.sy['RENDER']-0x5000]
for x,y,expected in [(112,184,23),(96,168,23),(127,184,23),(95,184,0),(128,184,0),(112,167,0)]:
 c.run('RESPAWN');c.set('PLAYER_STATE',3);c.set('SPAWNWAIT',1);c.run('PLAYER_RISING','DEATH_WAIT');assert c.getv('INVUL')==24;c.set('PLAYER',x);c.set('PLAYER_Y',y);c.run('GRACE_TROLL');assert c.getv('INVUL')==expected,(x,y,c.getv('INVUL'))
c.set('PLAYER',112);c.set('PLAYER_Y',184);c.set('INVUL',24)
for i in range(24):c.run('GRACE_TROLL');assert c.getv('INVUL')==23-i
print('Grace: 24 updates maximum; ends at x<96 or x>=128 or y<168; rise starts with invulnerability',flush=True)
for kind in range(1,5):
 c=CPU(p);c.set('POP_KIND',kind);c.set('POP_TIME',18);c.set('POP_CELL',c.sy['SHADOW']+100,2)
 args=[actor(0,0,state=0)]*5
 out,_,_,_=c.frame(args,0,15)
 got=out[100][5:10]+out[101][5:10]
 a=['25','50','75','10'][kind-1];b='00' if kind==4 else '0'
 expect=bytes(c.m[c.sy['POP_'+a]:c.sy['POP_'+a]+5])+bytes(c.m[c.sy['POP_'+b]:c.sy['POP_'+b]+5]);assert got==expect,(kind,got,expect)
 assert c.getv('NEWPTR',2)<=c.sy['SLOT_KEYS'];assert c.getv('NEXTCODE')==2
 for t in range(18):c.run('POP_AGE');assert c.getv('POP_TIME')==17-t
 out,_,_,_=c.frame(args,1,15);assert not any(out[100]) and not any(out[101])
print('All four popup values render exactly and restore; 18-update duration',flush=True)
slots={int(x,16) for x in (P/'joust_v033r_cache_slots.txt').read_text().splitlines()};c=CPU(p);persistent={i:c.m[i] for i in range(c.sy['HASH_TABLE'],c.sy['UPLOAD_QUEUE']) if i not in slots};random.seed(177);ov=0
for t in range(240):
 args=scenarios(t,['flight','crowd','overlap','mixed','random'][t%5]);args[4][6]=1
 c.set('GRIP_TOP',160+4*(t%16));c.set('TROLLCOL',(t*3)%32);c.set('SPLASH_TIME',t%7);c.set('SPLASH_COL',(t*7)%32);c.set('POP_TIME',18 if t%3 else 0);c.set('POP_KIND',t%4+1);c.set('POP_CELL',c.sy['SHADOW']+((t*7)%14)*32+(t%31),2)
 a,n,u,o=c.frame(args,t,15);assert c.getv('NEWPTR',2)<=c.sy['SLOT_KEYS'];assert all(c.m[i]==v for i,v in persistent.items());ov+=int(o>0)
print('240 mixed-effect frames; tile-buffer and persistent code bounds pass; existing overflow frames:',ov,flush=True)
