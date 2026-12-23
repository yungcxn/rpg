# facebox.py: writes face.txt (eyes, muzzle, jaw; frame 0) and proves the face px the same at levels 1 2 3 in every frame
import sys; sys.path.insert(0,'..'); import glyph, face, model, go
out=[]; bad=0
for s,n in go.NAME.items():
    for f in('down','right'):
        B,yaw,h=model.build(s,1,0,f); rows,ax,ay=face.grid(s,f,0); a,b,z=h.c
        x0=int(round(32+(a if f=='down' else b)))-ax; y0=int(round(46-z+(b*.25 if f=='down' else -a*.25)))-ay
        px=[(x0+x,y0+y) for y,r in enumerate(rows) if y>7 for x,c in enumerate(r) if c not in '.PQED']
        xs=[p[0] for p in px]; ys=[p[1] for p in px]; out.append(f'face {n} {f} {min(xs)} {min(ys)} {max(xs)} {max(ys)}')
        L=[glyph.load('r7_wolf',f'{n}_{f}_{l}') for l in '123']
        for i in range(8):
            rows,ax,ay=face.grid(s,f,i); _,_,h=model.build(s,1,i,f); a,b,z=h.c; yy=int(round(46-z+(b*.25 if f=='down' else -a*.25)))-ay
            q=[(x0+x,yy+y) for y,r in enumerate(rows) if y>7 for x,c in enumerate(r) if c not in '.PQED']
            d=sum(len({g[i][y][x] for g in L})>1 for x,y in q); bad+=d
print(*out,sep='\n'); print('face px that differ between levels, all frames:',bad); open('face.txt','w').write('\n'.join(out)+'\n')
