#!/usr/bin/env python3
"""Analyze the compact MAME error.log produced by joust_v033d_profile.cmd."""
import argparse, csv, re, statistics, sys
from collections import Counter
from pathlib import Path

PAT = re.compile(r'JPROF,(P|R|Q|D|E|W|w|U1|u1|U2|u2|S|s|M|H|C),([0-9A-Fa-f]+)((?:,[0-9A-Fa-f]+)*)')
QUEUE = 0xB4E4
DIRTY = 0xB720
PAIRS = {'W':'w','U1':'u1','U2':'u2','S':'s'}

def parse(lines):
    for line in lines:
        for m in PAT.finditer(line):
            yield (m[1],int(m[2],16),tuple(int(v,16) for v in m[3].split(',')[1:]))

def frame(events, nxt):
    if not events or events[0][0]!='P': return None
    times={}
    for name in 'RQDE':
        match=[e for e in events if e[0]==name]
        if len(match)!=1: return None
        times[name]=match[0]
    p=events[0][1]; r,q,d,e=[times[k][1] for k in 'RQDE']; end=nxt[1]
    if not p<=r<=q<=d<=e<=end or end==p: return None
    if any(a[1]>b[1] for a,b in zip(events,events[1:])): return None
    md=events[0][2]; qd=times['Q'][2]
    if len(md)!=7 or len(qd)!=5: return None
    wave,tick,player,*enemy=md
    if len(nxt[2])!=7 or nxt[2][1] != ((tick+1)&255): return None
    ptr,full,overflow,listptr,oldend=qd
    if not QUEUE<=ptr<=QUEUE+60 or (ptr-QUEUE)%3: return None
    if not DIRTY<=oldend<=listptr<=DIRTY+160 or (listptr-DIRTY)%2 or (oldend-DIRTY)%2: return None
    # Interval entry to return-instruction boundary; RTS and caller costs are outside.
    pairs={k:[] for k in PAIRS}; opened={}; reverse={v:k for k,v in PAIRS.items()}
    for name,t,_ in events:
        if name in PAIRS:
            if name in opened: return None
            opened[name]=t
        elif name in reverse:
            k=reverse[name]
            if k not in opened: return None
            pairs[k].append((opened.pop(k),t))
    if opened: return None
    def span(k):return sum(b-a for a,b in pairs[k])
    def clip(k,lo,hi):return sum(max(0,min(b,hi)-max(a,lo)) for a,b in pairs[k])
    uploads=len(pairs['U1'])+2*len(pairs['U2']); queued=(ptr-QUEUE)//3
    if uploads!=queued: return None
    misses=sum(x[0]=='M' for x in events); mapped=sum(x[0]=='H' for x in events)
    if misses!=queued or mapped<misses: return None
    return dict(wave=wave,tick=tick,player_state=player,active_enemies=sum(v==1 for v in enemy),nonempty_enemies=sum(v!=0 for v in enemy),fullcopy=full,overflow=overflow,total_cycles=end-p,gameplay_cycles=r-p,compose_cycles=q-r,queue_cycles=d-q,commit_cycles=e-d,loop_cycles=end-e,wait_cycles=span('W'),queue_wait_cycles=clip('W',q,d),upload_cycles=span('U1')+span('U2'),scan_cycles=span('S'),wait_calls=len(pairs['W']),queue_wait_calls=sum(q<=a<d for a,b in pairs['W']),uploads=uploads,cache_hits=mapped-misses,composites=sum(x[0]=='C' for x in events),dirty_entries=(listptr-DIRTY)//2,new_dirty_entries=(listptr-oldend)//2)

def frames(events):
    previous=[]; dropped=0
    for ev in events:
        if ev[0]=='P':
            if previous:
                row=frame(previous,ev)
                if row is None: dropped+=1
                else: yield row
            previous=[ev]
        elif previous: previous.append(ev)
    # Partial final frame intentionally discarded.
    if dropped: print(f'Skipped {dropped} incomplete or inconsistent frame intervals.',file=sys.stderr)

def report(rows):
    def show(group,label):
        n=len(group)
        if not n:return
        print(f'\n{label}: {n} complete gameplay updates')
        for k in ['total_cycles','gameplay_cycles','compose_cycles','queue_cycles','commit_cycles','loop_cycles','wait_cycles','queue_wait_cycles','upload_cycles','scan_cycles','wait_calls','queue_wait_calls','uploads','cache_hits','composites','dirty_entries']:
            values=[v[k] for v in group]; print(f'  {k:22s} mean {statistics.mean(values):10.2f}  median {statistics.median(values):10.2f}  max {max(values):8d}')
        denom=sum(v['total_cycles'] for v in group)
        print('  Fraction of total elapsed cycles (subcategories overlap the phase totals):')
        for k in ['gameplay_cycles','compose_cycles','queue_cycles','commit_cycles','loop_cycles','wait_cycles','upload_cycles','scan_cycles']:
            print(f'    {k:22s} {100*sum(v[k] for v in group)/denom:6.2f}%')
        print('  Upload distribution:',dict(sorted(Counter(v['uploads'] for v in group).items())))
        print('  Queue-wait distribution:',dict(sorted(Counter(v['queue_wait_calls'] for v in group).items())))
        print('  Tile-overflow updates:',sum(v['overflow']!=0 for v in group))
    show(rows,'All valid updates')
    normal=[v for v in rows if not v['fullcopy']]
    show(normal,'Normal dirty-list updates')
    show([v for v in rows if v['fullcopy']],'Full-screen rebuild updates')
    for n in range(5):show([v for v in normal if v['active_enemies']==n],f'Normal updates with {n} active enemies')

def main():
    ap=argparse.ArgumentParser();ap.add_argument('log',type=Path);ap.add_argument('--csv',type=Path,default=Path('joust_v033d_profile_frames.csv'));args=ap.parse_args()
    with args.log.open(errors='replace') as f:rows=list(frames(parse(f)))
    if not rows:sys.exit('No complete valid JPROF frames. Check -log, the exact V0.33d binary, and that gameplay was running.')
    with args.csv.open('w',newline='') as f:
        writer=csv.DictWriter(f,fieldnames=list(rows[0]));writer.writeheader();writer.writerows(rows)
    report(rows);print(f'\nPer-update data saved to {args.csv}')
if __name__=='__main__':main()
