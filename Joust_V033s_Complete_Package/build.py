from pathlib import Path
from hashlib import sha256
from assemble_joust import assemble
P=Path(__file__).resolve().parent
p=P/'joust_v033s_cache_corruption_fix.asm'
raw,sy,ls=assemble(p.read_text())
assert len(raw)==27648
assert raw==p.with_suffix('.bin').read_bytes(), 'Rebuild differs from release'
p.with_suffix('.rebuilt.bin').write_bytes(raw)
print('PASS: byte-for-byte rebuild',len(raw),'bytes; SHA256',sha256(raw).hexdigest())
