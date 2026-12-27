# lure_pen.py: what the game draws px by px for the Lure: the kit's own functions, called alone, so that numbers go in and px come out. run: writes test_pen.txt, a line a call, <what> <name value> .. out <x,y,letter> ..
import sys,os,math,functools; sys.dont_write_bytecode=True; ROOT=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),*['..']*5)); sys.path.insert(0,ROOT+'/agent/workfiles/art/alien')
TREE=ROOT
import game
from game import *
import lure as base, lastone as LO, eyes
class Take:                                          # a scene that keeps what is drawn in it, as px round (ox, oy)
    def __init__(s,ox=0,oy=0): s.px={}; s.ox,s.oy=ox,oy
    def flat(s,cell,x,y): s.px.update({(a+round(x)-s.ox,b+round(y)-s.oy):c for (a,b),c in cell.px.items()})
    def put(s,cell,x,y,lift=0,**k): s.flat(cell,x,y-lift)
class Bag:
    def __init__(s,**k): s.__dict__.update(k)
def world(l,mask=None,x=0,y=0,t=0):
    c=Bag(t=t,each=[],lu=Bag(l=l,blades=lambda *a,**k:None),burst=lambda *a,**k:None,rise_=lambda *a,**k:None,go=lambda g:None,jolt=0); c.me=Bag(x=x,y=y,lift=0,hidden=False,cell=lambda:Cell(mask or {})); return c
def grass(l,x,y,r,beat): s=Take(); base.Lure.blades(Bag(l=l,beat=beat),s,x,y,r,0); return s.px        # world px
def coat(l,n,t,mask,hot=False):                      # px round his feet
    c=world(l,mask,t=t); on=base.coat(c); on['n']=n; on['show']=n; on['hit']=t if hot else -9; s=Take(); d=c.each[0]; c.lu.blades=lambda *a,**k:None; d(s,t); return s.px
def climb(l,n,i,frames,t,mask):                      # frame i of frames
    c=world(l,mask,t=t-i); c.on=dict(n=n,show=n); LO.climb(c,n,frames); s=Take(); c.each[0](s,t); return s.px
def ripple(k,r0,r1,high,seed,n=16):                  # k 0 to 1; px round its middle
    c=world(1); st=random.getstate(); random.seed(0); q=random.randrange; random.randrange=lambda *a:seed
    try: base.ripple(c,0,0,r0,r1,n,high)
    finally: random.randrange=q; random.setstate(st)
    s=Take(); c.each[0](s,k*n); return s.px
def smear(l,way,t,thin=False,led=False): return eyes.Comet().smear(l,way,t,thin,led)      # way: px half a px apart, the eye first at 0,0
def suntail(l,r,hist,up,t):                          # hist: its last 6 places (x, height - y), the newest last; px round its middle
    c=world(l); S=Bag(c=c,l=l,r=r,hist=hist,x=hist[-1][0],y=0,up=up,z=0); s=Take(round(S.x),-round(up)); LO.Sun.tail(S,s,t); return s.px
def resampled(P,most):                               # P: places newest first; a place every half px, the newest at 0,0
    out=[(0.,0.)]; last=P[0]; far=0
    for q in P[1:]:
        d=math.dist(last,q)
        while d>=.5 and far<most: k=.5/d; last=(lerp(last[0],q[0],k),lerp(last[1],q[1],k)); out.append((last[0]-P[0][0],last[1]-P[0][1])); far+=.5; d=math.dist(last,q)
    return out
def fry(way,q,on=False):                             # level 3: a black young one of the deep, way its last 8 places round it, newest first, q 0 to 1 of its life
    W=[(a,-b) for a,b in way]; n=max(2,round(len(W)*min(1,(1-q)*2.2,q*8))); W=[(lerp(a[0],b[0],v),lerp(a[1],b[1],v)) for a,b in zip(W[:n],W[1:n]) for v in (0,.34,.67)] or W[:1]; W=[w for i,w in enumerate(W) if sum(math.dist(u,v) for u,v in zip(W[:i],W[1:i+1]))<7]; px={}
    for i,(a,b) in enumerate(W):
        X,Y=round(a),round(-b); px[X,Y]='k'
        if 1<i<8: px[X,Y+1]='k'; px[X,Y-1]='b'
    px[0,0]='s'
    if len(W)>12: px[X,Y-1]=px[X,Y+1]='k'
    return px
def flecks(vx,vy,t,up=False,x=0,y=0):                # behind a lamp that swims after him faster than 4.5 px a frame
    v=math.hypot(vx,vy); r=min(7 if up else 15,v*2.4); out={}
    for m in range(round(r*2)):
        d=3+m/2; z=2.3*(1-m/r/2)**.7; X,Y=x-vx/v*d,y-vy/v*d+1.1*math.sin(d*.55+t*.9); q=-z
        while q<=z:
            e=math.floor(X-vy/v*q+.5),math.floor(Y+vx/v*q+.5)
            if scene.kept(e[0]+t,e[1],1.25-m/r/2): out.setdefault(e,'y' if abs(q)<z*.5 and m<r else 'b')
            q+=.5
    return out
import scene
BEATS={1:9,2:7,3:5}
RULES='''# the Lure by pen. python: rules in workfiles/art/alien/<file>, constants with them; here what goes in and what comes out. frames of two ticks, y down, letters as stage.BACK
# noise2 is a u32 hash of whole numbers, soft its smooth cells of 3 px (scene.py): both port exactly. round is to the nearest
# grass   Lure.blades (lure.py). the lit tufts stand on a grid of the land, 7 x 4 px: light x, y, reach r, beat = max(0, sin(.17 t))^4. flat, over the grass only.
#         r at his feet while lamp 1 is home: 9 11 14, under the lamp; a lamp in flight or at rest 11 14 16 (y + 2); the coat 14 + 4 skins (y + 1); the sun 2.2 its radius (y + 2)
# coat    coat (lure.py) round his px with his lamps that are home (mask): skins n eases to its number .2 up, .34 down a frame; m = min(6.2, 1.9 + 1.25 n) px wide; hot 5 frames after a skin comes or goes. laid before him
# climb   climb (lastone.py): let go, the skins run up him in 9 14 15 frames (level 1 2 3), torn from the feet
# ripple  ripple (lure.py): a wave of turf, k 0 to 1 over its frames, from r0 to r1 px, high px; seed any. flat. bite: R .9 to 1.75 R, 15 frames, 2 + level high as it breaks the turf; sinking R 1.1 to .3, 12, 3.
#         the greatest: .9 to 1.7, 15, 3 + level; the sun lands: 10 to 40, 14, 3 + level; a tug: 34 to 9, 7, 2. level 3, heavy: five from his hands to the place, 9 px apart, 2 frames after each other: 5 to 11, 9, 5
# smear   Comet.smear (eyes.py) with lick, ribbon, flame, edged. way: where the eye was, half a px a step, the eye first. its length: the last 3.2 3.2 3.6 frames, 25 27 30 px at most; home 1.4 times as long; thin: another
#         one is in flight, 21 px; led by the stick: 12 9 9 frames, 30 25 25 px. under 20 places none. cut where it turned back. it runs in to nothing in 3 frames at its goal
# suntail Sun.tail (lastone.py): the last 6 places of the thrown sun, drawn while it goes more than 7 px in 2 frames
# fry     level 3, what lives round a lamp: Lure.alive and moving (lure.py): one every 46 frames, 40 frames long, round the lamp on r = 4 + 13 q, angle +.16 a frame
# flecks  lamps() of body_lamp.py: a lamp that swims after him faster than 4.5 px a frame leaves its light in the water
# particles, no picture: shards (shard1 2 3 by age, their angle the way they go): n 4, 2 off a tear, off a foe's far side 6 px; speed 3.6 4 4.4 (.6 to 1.2 of it) a frame, 90 degrees wide, drag .86, up .55, gravity .16, 9 frames
# drip: from the lamp every 30 frames, falls .16, splash 1 2 3 over 13 frames. moth: every 17 frames, round the lamp on r = 15 (1 - q)^.7, 44 frames, wings a frame of two, the last 4 frames picture 3
'''
def row(name,args,px): return f'{name} '+' '.join(f'{k} {v}' for k,v in args.items())+' out '+' '.join(f'{x},{y},{c}' for (x,y),c in sorted(px.items(),key=lambda q:(q[0][1],q[0][0])))
def data():
    import lure_moves as M, lurefx_moves as fx
    out=[]; most={}
    def add(name,args,px): out.append(row(name,args,px)); most.setdefault(name,[]).append(len(px))
    for l in (1,2,3):
        for i,(x,y,r,b) in enumerate(((100,60,(11,14,16)[l-1],0),(103,61,(11,14,16)[l-1],1),(-37,213,14+4*l,.4),(50,80,(9,11,14)[l-1],.7))): add('grass',dict(level=l,x=x,y=y,r=r,beat=b),grass(l,x,y,r,b))
        for f,mv,i in (('right','home',4),('down','walk',3),('up','idle',9),('right','dash',9)):
            k=M.moves(mv,f,l)[i]; mask={**k.L['']}
            for j in range(l,0,-1): x,y=k.marks[f'lamp{j}']; mask.update({(a+x,b+y):c for (a,b),c in fx.lamp_px(l,f,j,0).items()})
            for n in range(1,l+1): add('coat',dict(level=l,skins=n,t=17+i,hot=int(n==l and i==4),mask=f'{mv}/{f}/{i}+lamps'),coat(l,n,17+i,mask,n==l and i==4))
            if mv=='home': [add('climb',dict(level=l,skins=l,frame=q,of=BEATS[l]*l,t=40+q,mask=f'{mv}/{f}/{i}+lamps'),climb(l,l,q,BEATS[l]*l,40+q,mask)) for q in (1,4,BEATS[l]*l-2)]
        for k,r0,r1,h in ((0,14.4,28,2+l),(.4,14.4*l,28*l,2+l),(.8,40,12,3)): add('ripple',dict(k=k,r0=r0,r1=r1,high=h,seed=7),ripple(k,r0,r1,h,7))
        for a,led,thin in ((0,0,0),(35,0,0),(-90,0,0),(160,0,1),(90,1,0),(10,1,0)):
            v=2.4 if led else 9; P=[(-math.cos(math.radians(a+q*1.5))*v*q,-math.sin(math.radians(a+q*1.5))*v*q) for q in range(13 if led else 5)]; W=resampled(P,(21 if thin else ((30,25,25) if led else (25,27,30))[l-1])); add('smear',dict(level=l,t=11,thin=thin,led=led,way=f'arc a {a} v {v} n {len(P)} most {(21 if thin else ((30,25,25) if led else (25,27,30))[l-1])}'),smear(l,W,11,bool(thin),bool(led)))
        H=[(q*6.,40+9*math.sin(q*.5)) for q in range(6)]; add('suntail',dict(level=l,r=LO.SUNR[l-1],t=5,up=round(H[-1][1]),way=';'.join(f'{a:.1f},{b:.2f}' for a,b in H)),suntail(l,LO.SUNR[l-1],H,H[-1][1],5))
    W=[(q*1.2,2*math.sin(q*.8)) for q in range(8)]; [add('fry',dict(q=q,way=';'.join(f'{a:.2f},{b:.2f}' for a,b in W)),fry(W,q)) for q in (.05,.4,.9)]; [add('flecks',dict(vx=a,vy=b,t=3),flecks(a,b,3)) for a,b in ((6,0),(0,-5),(5,4))]
    # places of him as ticks of his strip; so many calls as show a slip, not all
    kept=[]; seen={}
    for q in out:
        w=q.split(' out ')[0].split(); d=dict(zip(w[1::2],w[2::2])); key=w[0],d.get('level')
        if w[0]=='coat' and (d['skins']!=d['level'] or 'dash' in d['mask']) or w[0]=='climb' and seen.get(key,0)>1: continue
        seen[key]=seen.get(key,0)+1; kept.append(q.replace('home/right/4+','home/right/16+').replace('walk/down/3+','walk/down/6+').replace('idle/up/9+','idle/up/18+'))
    open(TREE+'/src/game/art/form/alien/lure/test_pen.txt','w').write('\n'.join(kept)+'\n'); print(len(kept),{k:(min(v),max(v)) for k,v in most.items()})
if __name__=='__main__': data()
