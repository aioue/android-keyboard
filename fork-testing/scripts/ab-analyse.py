import re,sys,statistics as st
blk=None; cur=None; rows=[]
for line in open(sys.argv[1],errors='replace'):
    m=re.search(r'PWBLOCK.*BLOCK_(\w+)',line)
    if m: blk=m.group(1); continue
    if 'mic tapped t=0ms' in line:
        cur={'blk':blk,'prewarmed':None,'first':None,'created':None}; rows.append(cur); continue
    if cur is None: continue
    if 'using pre-warmed recorder' in line: cur['prewarmed']=True
    elif 'no pre-warmed recorder' in line: cur['prewarmed']=False
    m=re.search(r'first audio read returned \+(\d+)ms',line)
    if m and cur['first'] is None: cur['first']=int(m.group(1))
    m=re.search(r'AudioRecord created \+(\d+)ms',line)
    if m and cur['created'] is None: cur['created']=int(m.group(1))
def q(v):
    v=sorted(v); 
    return st.quantiles(v,n=4,method='inclusive') if len(v)>=2 else [v[0]]*3
for b in ('off','on'):
    r=[x for x in rows if x['blk']==b]
    ok=[x['first'] for x in r if x['first'] is not None]
    pw=sum(1 for x in r if x['prewarmed'])
    print(f"{b}: presses={len(r)} with first-audio={len(ok)} used-prewarm={pw}")
    if ok:
        qq=q(ok); print(f"   median={st.median(ok)} ms quartiles={qq[0]:.0f}-{qq[2]:.0f} range={min(ok)}-{max(ok)} mean={st.mean(ok):.0f}")
    print("   values:",ok)
