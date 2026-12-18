from pathlib import Path
import tempfile, shutil, subprocess, sys
P=Path(__file__).resolve().parent
with tempfile.TemporaryDirectory(prefix='joust-v033s-') as d:
    T=Path(d)
    for f in (P/'regression').iterdir():
        if f.is_file(): shutil.copy2(f,T/f.name)
    for f in ['assemble_joust.py','joust_v033s_cache_corruption_fix.asm','joust_v033s_cache_corruption_fix.bin']:
        shutil.copy2(P/f,T/f)
    for f in ['test_joust_v033s.py','test_joust_v033s_features.py']:
        print('Running',f,flush=True)
        subprocess.run([sys.executable,str(T/f)],cwd=T,check=True)
    print('PASS: both regression suites completed.')
