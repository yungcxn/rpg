# the checks of the morph file: 1 strip against Low with the gimmick left out, 2 px a level, 3 silhouettes at level 3, face box
import sys; sys.path.insert(0,'..')
import glyph, sets
from sets import G
from spider import SETS, figure
N8=[(a,b) for a in(-1,0,1) for b in(-1,0,1) if a or b]
P=lambda g:{(x,y):c for y,r in enumerate(g) for x,c in enumerate(r) if c!='.'}
FACE={'down':(27,33,36,40),'right':(32,31,43,38)}
HEAD={'1':{'down':(28,39,35,44),'right':(32,38,39,43)},'2':{'down':(27,36,36,43),'right':(32,34,41,41)},'3':{'down':(26,30,37,40),'right':(31,28,43,38)}}
off=0; sil={}
for s in 'abcdefgh':
    for f in('down','right'):
        out=[]
        for l in '123':
            st=[P(g) for g in glyph.load('r6_spider',f'{s}_{f}_{l}')]; low=[P(g) for g in glyph.load('r5_spider',f'f_{f}_{l}')]
            bare=[P(figure(SETS['f'+l],f,i)) for i in range(8)]; off+=sum(a!=b for a,b in zip(bare,low))
            a,b=st[0],low[0]
            gim=sum(a.get(q)!=b.get(q) for q in set(a)|set(b)); new=len(set(a)-set(b)); gone=len(set(b)-set(a))
            x0,y0,x1,y1=HEAD[l][f]
            face=max(sum(p.get((x,y))!=q.get((x,y)) for x in range(x0,x1+1) for y in range(y0,y1+1) if q.get((x,y),'.')!='.') for p,q in zip(st,low))
            lone=max(sum(c!='k' and all(p.get((x+d,y+e))!=c for d,e in N8) for (x,y),c in p.items()) for p in st)
            xs=[x for p in st for x,_ in p]; ys=[y for p in st for _,y in p]
            out.append(f'L{l} gimmick {gim} outside {new} gone {gone} head {face} lone {lone} x{min(xs)}-{max(xs)} y{min(ys)}')
            if l=='3': sil[s,f]=set(a)
        print(s,f' | '.join(out))
print('frames that differ from Low with the gimmick left out:',off)
r=[]
for f in('down','right'):
    for a in 'abcdefgh':
        for b in 'abcdefgh':
            if a<b:
                p,q=sil[a,f],sil[b,f]; r.append((len(p&q)/len(p|q),f,a+b))
print(sorted(r,reverse=True)[:8])
