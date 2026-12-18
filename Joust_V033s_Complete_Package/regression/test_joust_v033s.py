from pathlib import Path
P=Path(__file__).parent
exec((P/'test_joust_v033q.py').read_text().split("p=P/'joust_v033q_wave_test.asm'")[0])
r=CPU(P/'joust_v033r_egg_bonus_test.asm');p=P/'joust_v033s_cache_corruption_fix.asm';c=CPU(p)
slots={int(x,16) for x in (P/'joust_v033r_cache_slots.txt').read_text().splitlines()}
raw,sy,ls=assemble(p.read_text());a=sy['PACKED_PATTERNS'];z=sy['FINE_LIST_0'];h=sy['HASH_TABLE'];keys={v for k,v in sy.items() if k.startswith('FINE_PATTERN_')}
for pc,b,i,t in ls:
 if t.startswith('FDB '):keys.update(v for j in range(0,len(b),2) if a<=(v:=int.from_bytes(b[j:j+2],'big'))<z)
assert slots=={v+sy['CACHE_BIAS'] for v in keys};assert len(slots)==1320
bad={x:r.m[x] for x in slots if r.m[x]};assert len(bad)>0 and all(c.m[x]==0 for x in slots);print('Initial illegal cache-slot bytes, r:',len(bad),'s: 0',flush=True)
for cpu in [r,c]:
 cpu.run('RESET_CACHE');cpu.set('GLYPH_PREV',1);cpu.set('GLYPH_GEN',2);cpu.set('CACHEPTR',cpu.sy['UPLOAD_QUEUE'],2);cpu.set('MAPCELL',cpu.sy['SHADOW']+100,2)
 addr=r.sy['GRACE_TROLL'];assert addr in slots
 pat=addr-cpu.sy['CACHE_BIAS'];assert pat in keys
 before=cpu.m[addr];cpu.put('X',pat);cpu.run('ALLOC_TILE');after=cpu.m[addr]
 print('Cache allocation:',hex(addr),hex(before),'->',hex(after),'in', 'r' if cpu is r else 's',flush=True)
 assert 0xd8<=after<=0xff
 if cpu is r:assert before!=after
 else:assert before==0
