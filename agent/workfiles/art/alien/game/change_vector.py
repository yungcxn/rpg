# the numbers and px of the picked change, a frame a line: what seam and arms_ were asked and drew
import sys, os, json
A='/home/can/Documents/rpg/agent/workfiles/art/alien'; os.chdir(A); sys.path.insert(0,A)
import morph
log=[]; now=[]
S0=morph.seam; A0=morph.arms_; R0=morph.ring_px
def seam(sc,wide,top,low=0,hot=False,t=0): now.append(('seam',wide,top,low,hot,t)); return S0(sc,wide,top,low,hot,t)
def arms_(kind,ends,w=3.4,sag=3,wild=0,t=0,cut=1.0): now.append(('arms',ends,sag,wild,t,cut)); return A0(kind,ends,w,sag,wild,t,cut)
def ring_px(turn): now.append(('ring',turn)); return R0(turn)
morph.seam,morph.arms_,morph.ring_px=seam,arms_,ring_px
Him=morph.Him; d0=Him.draw
def draw(s,sc): now.append(('him',s.dx,s.shade,len(s.px),s.c.t)); return d0(s,sc)
Him.draw=draw
f0=morph.stage.Scene.frame
def frame(s): log.append(list(now)); now.clear(); return f0(s)
morph.stage.Scene.frame=frame
fr=morph.film(1,morph.reach)


# the test's file: a part a line: way, frame, part, how many px, then the px
out=['# the picked change px for px (workfiles/art/alien/morph.py reach, Red Arms at level 1, facing right): the seam','# round its foot, the arms round his feet; a run of px a word: x,y,how many,color. written by workfiles/art/alien/game/change_vector.py']
def runs(px):
    r=[]
    for (x,y),v in sorted(px.items(), key=lambda q:(q[0][1],q[0][0])):
        if r and r[-1][1]==y and r[-1][0]+r[-1][2]==x and r[-1][3]==v: r[-1][2]+=1
        else: r.append([x,y,1,v])
    return ' '.join(f'{a},{b},{n},{v}' for a,b,n,v in r)
class Sc:
    def put(s,cell,x,y,**k): s.px={(a+x-morph.X-morph.SX,b+y-morph.Y+1):v for (a,b),v in cell.px.items()}
seen=[l for l in log if any(q[0]=='him' for q in l)]
for l in seen:
    t=next(q for q in l if q[0]=='him')[4]
    way,f=('into',t-6) if 6<=t<52 else ('back',t-70) if t>=70 and t<93 else (None,0)
    if not way: continue
    for q in l:
        if q[0]=='seam': sc=Sc(); sc.px={}; S0(sc,*q[1:]); out.append(f'{way} {f} seam '+runs(sc.px))
        if q[0]=='arms': _,ends,sag,wild,tt,cut=q; out.append(f'{way} {f} arms '+runs({(x,y+1):v for (x,y),v in A0(1,ends,3.4,sag,wild,tt,cut).items()}))
T='/home/can/Documents/rpg/src/game/art/form/alien/change/test_reached.txt'
open(T,'w').write('\n'.join(out)+'\n'); print(len(out),os.path.getsize(T))
