import glob,re,collections,sys
c=collections.Counter(); w=collections.defaultdict(set)
for p in glob.glob(sys.argv[1]+'/*.log'):
    L=open(p,errors='ignore').read().split('\n')
    for i,l in enumerate(L):
        if l.startswith('ERROR') and 'still in use at exit' not in l:
            bt=[x.strip() for x in L[i+1:i+7] if re.match(r'\s+\[\d\]',x)][:2]
            k=(re.sub(r'\(.*?\)|[-\d.]+','#',l)[:90],' <- '.join(bt)[:200]); c[k]+=1; w[k].add(p.split('/')[-1][:-4])
for k,n in c.most_common(): print(n,k[0],'\n     ',k[1],'\n     ',sorted(w[k]))
if not c: print('no engine errors')
