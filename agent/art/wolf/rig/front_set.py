exec(open('/tmp/rpgwolf/mk.py').read()); exec(open('/tmp/rpgwolf/limb.py').read())
import json,sys
facing=sys.argv[1]   # down or up
src=[r for r in open('/home/can/Documents/rpg/agent/art/wolf/%s_idle0.txt'%facing).read().split('\n') if r]
g=[list(r) for r in src]
# torso only: arms (outer columns) and legs (below the trousers) cleared, the body's sides
# closed with ink
for y in range(17,32):
    for x in list(range(0,7))+list(range(25,32)): g[y][x]='.'
for y in range(26,32):
    for x in range(32):
        if facing=='up' and 13<=x<=18 and y<=29: continue   # the tail hangs between the legs
        g[y][x]='.'
for y in range(18,26):
    g[y][6]='k'; g[y][25]='k'
    if g[y][7]=='.': g[y][7]='k'
for x in range(7,25):
    if g[26][x]=='.' and g[25][x] not in '.k': g[26][x]='k'
torso=[''.join(r) for r in g]
def shift(g, y0, y1, dy=0, dx=0):
    src=[list(r) for r in g]; out=[list(r) for r in g]
    for y in range(y0,y1+1):
        for x in range(32): out[y][x]='.'
    for y in range(y0,y1+1):
        for x in range(32):
            c=src[y][x]
            if c=='.': continue
            ny,nx=y+dy,x+dx
            if 0<=ny<32 and 0<=nx<32: out[ny][nx]=c
    return [''.join(r) for r in out]
def M(path): return [(31-x,y) for x,y in path]   # mirror a left limb to the right side
def mv(path,dx,dy): return [(x+dx,y+dy) for x,y in path]
LEG_L=[(12,25),(11,27.5),(11.5,30.3)]
ARM_L=[(6.5,18.5),(5.5,21.5),(5,24)]
def frame(dy=0, arms=(ARM_L,None), legs=(LEG_L,None), head_dy=0, mouth=False, behind_arm=None):
    g=torso
    if head_dy:
        moved=shift(g,0,16,dy=head_dy)
        # the head moved up: the row it left keeps the old neck instead of a gap
        moved=[list(r) for r in moved]
        for x in range(32):
            if moved[16][x]=='.': moved[16][x]=g[16][x]
        g=[''.join(r) for r in moved]
    if dy: g=shift(g,0,27,dy=dy)
    if mouth and facing=='down':
        gg=[list(r) for r in g]
        y=16+dy+head_dy
        # the jaw drops open, black inside, the fangs at its corners
        for x in range(12,20): gg[y][x]='k'
        for x in range(13,19): gg[y+1][x]='k'
        gg[y+1][13]='W'; gg[y+1][18]='W'
        for x in range(13,19): gg[y+2][x]='k'
        g=[''.join(r) for r in gg]
    ll,lr=legs
    lr=lr if lr is not None else M(ll)
    # legs first, behind: the torso (trousers) goes over their tops
    under=['.'*32]*32
    for p in (ll,lr): under=limb(under,p,w=3.6,claw_len=2)
    gg=[list(r) for r in under]
    for y in range(32):
        for x in range(32):
            if g[y][x]!='.': gg[y][x]=g[y][x]
    g=[''.join(r) for r in gg]
    al,ar=arms
    ar=ar if ar is not None else M(al)
    for p in (al,ar): g=limb(g,mv(p,0,dy),w=3.6)
    return g
F={}
F['idle0']=frame()
F['idle1']=frame(dy=1)
# lope: one knee up (shorter leg, paw higher), the other planted; arms swing opposite
UPK=[(12,25),(11.5,26.8),(12.5,28.3)]
ARM_FW=[(6.5,18.5),(7.5,22),(8.5,25.5)]
ARM_BK=[(6.5,18.5),(4.5,20.5),(4,22.5)]
F['move0']=frame(dy=1,arms=(ARM_BK,M(ARM_FW)),legs=(UPK,None))
F['move1']=frame(dy=-1)
F['move2']=frame(dy=1,arms=(ARM_FW,M(ARM_BK)),legs=(LEG_L,M(UPK)))
F['move3']=frame(dy=-1)
# claws: the right arm high (wind up), swiping down at the viewer, low across, recover
F['claw0']=frame(dy=-1,arms=(ARM_L,[(25,18),(27.5,13.5),(26.5,9)]),head_dy=1)
F['claw1']=frame(dy=1,arms=(ARM_L,[(24.5,18.5),(21,23),(17.5,26.5)]))
F['claw2']=frame(dy=1,arms=(ARM_L,[(24.5,19),(19.5,25),(13.5,27)]))
F['claw3']=frame(arms=(ARM_L,[(25,18.5),(25.5,22),(25.5,24.5)]))
# pounce: crouch with the arms drawn back out to the sides, leap with both claws reaching
# at the viewer, land
CROUCH=[(12,25),(9.5,27.5),(11,29.8)]
F['pounce0']=frame(dy=3,arms=([(6.5,19),(3.5,21),(2.5,24)],None),legs=(CROUCH,None))
F['pounce1']=frame(dy=-2,arms=([(7,18),(4.5,22),(3.5,26)],None),legs=([(12,23),(10.5,25),(11.5,26.8)],None))
F['pounce2']=frame(dy=2,arms=([(7,19),(6.5,23.5),(8,27)],None),legs=(CROUCH,None))
# howl: rear up, arms opening; howl with the mouth wide, arms out
F['howl0']=frame(dy=-1,arms=([(6.5,19),(5.5,22),(6.5,24.5)],None),head_dy=-1)
F['howl1']=frame(dy=-1,arms=([(6.5,19),(5,22.5),(6,25.5)],None),head_dy=-1,mouth=True)
# dash: low, arms tucked
F['dash0']=frame(dy=2,arms=([(7,19),(6.5,22),(7.5,24)],None),legs=(CROUCH,None))
F['dash1']=frame(dy=3,arms=([(7,19.5),(7,22.5),(8,24.5)],None),legs=(CROUCH,None))
# hurt: thrown back, head up a pixel, arms out
F['hurt']=frame(head_dy=-1,arms=([(6.5,18.5),(4,20),(2.5,21.5)],None))
if facing=='up':
    # seen from behind, forward is up the screen: the swipe and the leap reach over the head
    F['claw1']=frame(dy=1,arms=(ARM_L,[(24.5,18.5),(21.5,13.5),(18.5,10)]))
    F['claw2']=frame(dy=1,arms=(ARM_L,[(24.5,18),(19.5,15.5),(13.5,15)]))
    F['pounce1']=frame(dy=-2,arms=([(7,18),(6.5,13),(8.5,9)],None),legs=([(12,23),(10.5,25),(11.5,26.8)],None))
    F['pounce2']=frame(dy=2,arms=([(7,19),(6,15.5),(7.5,12.5)],None),legs=(CROUCH,None))
order=['idle0','idle1','move0','move1','move2','move3','claw0','claw1','claw2','claw3',
       'pounce0','pounce1','pounce2','howl0','howl1','dash0','dash1','hurt']
json.dump({k:F[k] for k in order}, open('/tmp/rpgwolf/%s_frames.json'%facing,'w'))
rows=[''.join(F[k][y] for k in order) for y in range(32)]
open('/tmp/rpgwolf/%s_strip.txt'%facing,'w').write('\n'.join(rows)+'\n')
