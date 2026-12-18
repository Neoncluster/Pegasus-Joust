from pathlib import Path
from assemble_joust import assemble
p=Path('joust_v033r_egg_bonus_test.asm');s=p.read_text();old,sy,ls=assemble(s);assert old==p.with_suffix('.bin').read_bytes()
def rep(a,b):
 global s
 assert s.count(a)==1,(a,s.count(a));s=s.replace(a,b)
# Remove both executable blocks from writable cache locations.
a=s.index('GRACE_TROLL:');z=s.index('POP_ROW:',a);assert sy['POP_ROW']-sy['GRACE_TROLL']==79;s=s[:a]+'        ZMB 79\n'+s[z:]
rep('        ZMB 11\nBOOT_RESIDENT_DEFER:', '''GRACE_TROLL:
        TST <INVUL
        LBEQ TROLL_STEP
        DEC <INVUL
        JMP GRACE_CHECK_X
BOOT_RESIDENT_DEFER:''')
rep('        FDB $B364\n        ZMB 26\n','''        FDB $B364
        ZMB 1
GRACE_CHECK_X:
        LDA <PLAYER
        SUBA #$60
        CMPA #$20
        BHS GRACE_END
        JMP GRACE_CHECK_Y
        ZMB 2
GRACE_CHECK_Y:
        LDA <PLAYER_Y
        CMPA #$A8
        BHS GRACE_DONE
GRACE_END:
        CLR <INVUL
GRACE_DONE:
        JMP TROLL_STEP
        ZMB 1
''')
# The 26-byte span is 12 safe + 1 writable + 11 safe + 2 writable.
rep('POP_COMPOSE:\n        JMP POP_ALLOC\n        ZMB 10','''POP_COMPOSE:
        LDX <NEWPTR
        STU <NEWPTR
        JMP POP_ALLOC
        ZMB 6''')
rep('POP_STUB:\n        JMP POP_DRAW\n        ZMB 5','''POP_STUB:
        JMP POP_DRAW
POP_ALLOC:
        INC <NEXTCODE
        JMP POP_MAP''')
rep('OVER_PROMPT_READY:\n'+ '        NOP\n'*6+'\n        BRA RENDER_UPLOAD','''OVER_PROMPT_READY:
        BRA RENDER_UPLOAD
POP_MAP:
        STY <MAPCELL
        JMP POP_LOG''')
rep('COUNT_CODES_END:\n        ZMB 6','''COUNT_CODES_END:
POP_LOG:
        JSR LOG_CELL
        JMP ALLOC_TILE''')
rep(s.splitlines()[0],'; AP Joust V0.33s: repair cache/code overlap; retain all V0.33r features')
b,ns,l=assemble(s);assert len(b)==len(old)==27648
slots={int(x,16) for x in Path('joust_v033r_cache_slots.txt').read_text().splitlines()}
assert all(b[a-0x5000]==0 for a in slots),[(hex(a),b[a-0x5000]) for a in slots if b[a-0x5000]]
for pc,code,i,t in l:
 if ns['HASH_TABLE']<=pc<ns['UPLOAD_QUEUE'] and not t.startswith('ZMB'):
  assert not slots.intersection(range(pc,pc+len(code))),(hex(pc),t)
for k,v in sy.items():
 if k not in ('GRACE_TROLL','GRACE_END','GRACE_DONE','POP_ALLOC'):assert ns[k]==v,(k,hex(v),hex(ns[k]))
assert b[sy['FRAMEWAIT']-0x5000:sy['RENDER']-0x5000]==old[sy['FRAMEWAIT']-0x5000:sy['RENDER']-0x5000]
assert b[sy['RENDER_UPLOAD']-0x5000:sy['LOG_CELL']-0x5000]==old[sy['RENDER_UPLOAD']-0x5000:sy['LOG_CELL']-0x5000]
out=Path('joust_v033s_cache_corruption_fix.asm');out.write_text(s);out.with_suffix('.bin').write_bytes(b)
print('built',len(b),'bytes; all',len(slots),'writable slots clear; code/data disjoint')
