exec(open('/tmp/rpgwolf/mk.py').read())
base=[r for r in open('/home/can/Documents/rpg/agent/art/wolf/right_idle0.txt').read().split('\n') if r]
def paint(g, top, rows, x0=0, clear=None):
    """replace rows top.. with the given strings at column x0 ('_' keeps the old pixel);
    clear: (x_from, x_to) cleared on those rows first"""
    g=[list(r) for r in g]
    for i,s in enumerate(rows):
        y=top+i
        if clear: 
            for x in range(clear[0],clear[1]): g[y][x]='.'
        for j,c in enumerate(s):
            if c!='_': g[y][x0+j]=c
    return [''.join(r) for r in g]
def shift(g, y0, y1, dy=0, dx=0):
    """move rows y0..y1 (inclusive) by dy, dx; vacated pixels clear"""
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
F={}
F['idle0']=base
# breath out: head and torso sink a pixel onto the legs, claws hang lower
F['idle1']=shift(base,0,25,dy=1)
F['idle1']=paint(F['idle1'],26,["........kpppkkprrrrrk..........."], clear=(8,22))
# lope: legs and arms by frame, the body leaning in, rising on the passing frames
legs = {
 'a':[ # near leg reaching forward, far leg pushing back
  "..kpik..kpkkkkkpprrrrk..........",
  "...kk...kppk....kkpprrrk........",
  ".......kppk.......kkpprrk.......",
  "......kppk..........kprrk.......",
  ".....kkeek.........kkeeekk......"],
 'b':[ # passing: the near leg under the body, the far leg lifting behind
  "..kpik..kpppkkprrrrk............",
  "...kk....kppk.kpprrk............",
  "..........kppkkpprk.............",
  "...........kkkkpprk.............",
  "..............kkeeekk..........."],
 'c':[ # far leg forward, near leg pushing back
  "..kpik...kkpppkkkprrrk..........",
  "...kk...kpppk.....kprrrk........",
  "........kppk.......kprrk........",
  ".......kppk.........kprrk.......",
  "......kkeek..........keeekk....."],
}
def lope(leg, arm_dx, rise):
    g=paint(base,26,legs[leg],clear=(0,32))
    # the tail stays on the rump: redraw its tip on the cleared rows
    g=paint(g,26,["..kpik","...kk."])
    g=shift(g,18,25,dx=0)
    # the near arm swings: forward (+) or back (-), drawn as the hand moving
    if arm_dx:
        g=shift(g,21,25,dx=arm_dx) if False else g
    if rise:
        g=shift(g,0,25,dy=-1)
    return g
F['move0']=lope('a',0,False)
F['move1']=lope('b',0,True)
F['move2']=lope('c',0,False)
F['move3']=lope('b',0,True)
order=['idle0','idle1','move0','move1','move2','move3']
for k in order: save('/tmp/rpgwolf/r_%s.txt'%k, F[k])
rows=[''.join(F[k][y] for k in order) for y in range(32)]
open('/tmp/rpgwolf/right_strip.txt','w').write('\n'.join(rows)+'\n')
