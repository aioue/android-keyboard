import re,sys,statistics as st
marks=['before setCommunicationDevice','after setCommunicationDevice','recorder job launched','recordingStarted callback done','first audio read returned']
blk=None;cur=None;rows=[]
for line in open(sys.argv[1],errors='replace'):
    m=re.search(r'BLOCK_(\w+)',line)
    if m: blk=m.group(1);continue
    if 'mic tapped t=0ms' in line: cur={'blk':blk};rows.append(cur);continue
    if cur is None: continue
    for k in marks:
        m=re.search(re.escape(k)+r' \+(\d+)ms',line)
        if m and k not in cur: cur[k]=int(m.group(1))
for k in marks:
    print(k)
    for b,n in(('off','old (2 queries)'),('on','new (1 query)')):
        v=[r[k] for r in rows if r['blk']==b and k in r]
        if v:
            q=st.quantiles(v,n=4,method='inclusive') if len(v)>1 else [v[0]]*3
            print(f"  {n}: n={len(v)} median={st.median(v)} q1-q3={q[0]:.0f}-{q[2]:.0f} mean={st.mean(v):.0f} {sorted(v)}")
# derived: after setCommunicationDevice -> recorder job launched (where the 2nd query sat)
for b,n in(('off','old'),('on','new')):
    v=[r['recorder job launched']-r['after setCommunicationDevice'] for r in rows if r['blk']==b and 'recorder job launched' in r and 'after setCommunicationDevice' in r]
    if v: print(f"after-setComm -> job launched {n}: median={st.median(v)} {sorted(v)}")
