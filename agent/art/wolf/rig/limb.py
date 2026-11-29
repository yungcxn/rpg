import math
INK='k'
def disc_points(x0,y0,x1,y1,w):
    pts=set()
    n=int(max(abs(x1-x0),abs(y1-y0))*2)+1
    r=w/2
    for i in range(n+1):
        t=i/n; cx=x0+(x1-x0)*t; cy=y0+(y1-y0)*t
        for yy in range(int(cy-r-1),int(cy+r+2)):
            for xx in range(int(cx-r-1),int(cx+r+2)):
                if (xx+0.5-cx)**2+(yy+0.5-cy)**2<=r*r: pts.add((xx,yy))
    return pts
def limb(g, pts_path, w=3.2, fill='r', shade='p', lit='i', claws='k', claw_len=3, tip='e', outline=True):
    """a thick polyline with ink outline, shaded below, lit above; claws fan out past the end"""
    g=[list(r) for r in g]
    body=set()
    for (a,b) in zip(pts_path,pts_path[1:]):
        body|=disc_points(a[0],a[1],b[0],b[1],w)
    # claws: three short strokes from the wrist along the last segment's direction
    (ax,ay),(bx,by)=pts_path[-2],pts_path[-1]
    d=math.hypot(bx-ax,by-ay) or 1; ux,uy=(bx-ax)/d,(by-ay)/d
    px,py=-uy,ux
    claw={}
    for s in (-1,0,1):
        for k in range(1,claw_len+1):
            # the claws fan out a little toward their tips, pale at the very end
            spread=1.0+0.25*k
            cx=bx+ux*(w/2+k)+px*s*spread; cy=by+uy*(w/2+k)+py*s*spread
            claw[(int(math.floor(cx)),int(math.floor(cy)))]= tip if k==claw_len else claws
    for p_ in list(claw):
        if p_ in body: del claw[p_]
    allp=body|set(claw)
    if outline:
        for (x,y) in allp:
            for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                q=(x+dx,y+dy)
                if q not in allp and 0<=q[0]<32 and 0<=q[1]<32: g[q[1]][q[0]]=INK
    cxm=sum(x for x,_ in body)/len(body); cym=sum(y for _,y in body)/len(body)
    for (x,y) in body:
        if not(0<=x<32 and 0<=y<32): continue
        # shade the side away from the upper left light
        nx=x+0.5-cxm; ny=y+0.5-cym
        below=(nx*0.5+ny*0.8)
        g[y][x]= shade if below>0.9 else (lit if below<-1.6 else fill)
        if math.hypot(x+0.5-bx,y+0.5-by) < w*0.55: g[y][x]='w' if below>0 else shade
    for (x,y),c in claw.items():
        if 0<=x<32 and 0<=y<32: g[y][x]=c
    return [''.join(r) for r in g]
