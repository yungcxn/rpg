exec(open('/tmp/rpgwolf/mk.py').read()); exec(open('/tmp/rpgwolf/limb.py').read())
armless=[r for r in open('/tmp/rpgwolf/right_armless.txt').read().split('\n') if r]
# torso without legs: rows 26.. cleared but the tail
torso=[list(r) for r in armless]
for y in range(26,32):
    for x in range(8,32): torso[y][x]='.'
torso=[''.join(r) for r in torso]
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
FAR=dict(fill='p',shade='w',lit='r')
def leg(g,path,far=False,w=3.0):
    kw=FAR if far else {}
    return limb(g,path,w=w,claw_len=2,**kw)
def arm(g,path,w=3.6): return limb(g,path,w=w)
# leg poses: hip, knee (forward), hock (back), paw (forward)
STAND_N=[(15.5,25.5),(17.5,27.5),(16,29.5),(19,30.3)]
STAND_F=[(11.5,25.5),(12.5,27.5),(10.5,29.5),(13,30.3)]
import subprocess
def body(dx=0,dy=0,lean=0,head_rot=0):
    g=torso
    if head_rot: g=turn_head(g,head_rot)
    # a lean spreads over the torso: the head goes all the way, the chest half
    if lean:
        half=int(lean/2)
        g=shift(g,0,9,dx=lean-half)
        g=shift(g,0,17,dx=half)
    if dx or dy: g=shift(g,0,27,dx=dx,dy=dy)
    return g
def turn_head(g,deg):
    # rotsprite the head (rows 0..14) around the neck, the rest stays
    head=[r if y<=14 else '.'*32 for y,r in enumerate(g)]
    open('/tmp/rpgwolf/head.txt','w').write('\n'.join(head)+'\n')
    out=subprocess.run(['zig','build','px','--','rot','/tmp/rpgwolf/head.txt',str(deg),'15','14'],
        cwd='/home/can/Documents/rpg',capture_output=True,text=True).stdout
    rot=[l.replace(' ','') for l in out.split('\n') if l.strip() and not l.startswith('#')]
    keep=[list(r) if y>14 else list('.'*32) for y,r in enumerate(g)]
    for y in range(32):
        for x in range(32):
            if rot[y][x]!='.' and keep[y][x]=='.': keep[y][x]=rot[y][x]
    return [''.join(r) for r in keep]
def tail_shift(g,dy):
    # the tail (left of the rump) moves on its own
    src=[list(r) for r in g]; out=[list(r) for r in g]
    for y in range(18,31):
        for x in range(0,9): out[y][x]='.'
    for y in range(18,31):
        for x in range(0,9):
            c=src[y][x]
            if c!='.' and 0<=y+dy<32: out[y+dy][x]=c
    return [''.join(r) for r in out]
def frame(dx,dy,lean,legs_far,legs_near,arm_path,head_rot=0,tail=0):
    g=body(dx,dy,lean,head_rot)
    if tail: g=tail_shift(g,tail)
    g=leg(g,legs_far,far=True)
    g=leg(g,legs_near)
    g=arm(g,arm_path)
    return g
def mv(path,dx,dy): return [(x+dx,y+dy) for x,y in path]
HANG=[(18.5,18.5),(20.5,21.5),(21.5,23.5)]
F={}
F['idle0']=frame(0,0,0,STAND_F,STAND_N,HANG)
F['idle1']=frame(0,1,0,mv(STAND_F,0,0),mv(STAND_N,0,0),mv(HANG,0,1))
# lope: stride, passing (body up), other stride, passing
A_N=[(15.5,25.5),(19,27.5),(19.5,29.5),(22.5,30.3)]   # near leg forward
A_F=[(11.5,25.5),(10,27.5),(7.5,29),(9,30.3)]         # far leg back
P_N=[(15.5,24.5),(16.5,27),(15,28.5),(17.5,29.3)]     # passing: near leg under, lifting
P_F=[(11.5,24.5),(12.5,26.5),(11,28.5),(13.5,30.3)]
C_N=[(15.5,25.5),(13.5,27.5),(11.5,29),(13.5,30.3)]   # near leg back
C_F=[(11.5,25.5),(15,27.5),(15.5,29.5),(18.5,30.3)]   # far leg forward
ARM_BACK=[(18.5,18.5),(17.5,21.5),(16,24)]
ARM_FWD=[(18.5,18.5),(21.5,21),(24,22.5)]
F['move0']=frame(0,0,2,A_F,A_N,mv(ARM_BACK,1,0),tail=-1)
F['move1']=frame(0,-1,2,P_F,P_N,mv(HANG,2,-1),tail=1)
F['move2']=frame(0,0,2,C_F,C_N,mv(ARM_FWD,1,0),tail=-1)
F['move3']=frame(0,-1,2,mv(P_N,-4,0),mv(P_F,4,0),mv(HANG,2,-1),tail=1)
# claws: wind up (lean back, arm high behind the head), swipe (lunge, arm out), follow
# through (arm low across the front), recover
F['claw0']=frame(-1,0,-1,STAND_F,mv(STAND_N,1,0),[(17.5,18),(14.5,14),(12.5,10)])
F['claw1']=frame(1,0,3,A_F,A_N,[(20,17.5),(24,20),(28,17.5)])
F['claw2']=frame(1,0,2,A_F,A_N,[(19.5,18),(21.5,22.5),(25.5,24)])
F['claw3']=frame(0,0,0,STAND_F,STAND_N,[(18.5,18.5),(21,21.5),(22.5,23.5)])
# pounce: crouch (low, arms back), leap (stretched, claws ahead, legs trailing), land
CR_N=[(15.5,27.5),(19,28.5),(16,30),(19.5,30.4)]
CR_F=[(11.5,27.5),(14,28.5),(10.5,30),(13.5,30.4)]
F['pounce0']=frame(-1,2,-1,CR_F,CR_N,[(17.5,20.5),(14.5,23.5),(12.5,25.5)])
LP_N=[(14.5,22.5),(11,24.5),(7.5,25.5),(4.5,26)]
LP_F=[(11.5,22.5),(8,25),(4.5,26.5),(2,27.5)]
F['pounce1']=frame(2,-1,2,mv(LP_F,0,2),mv(LP_N,0,2),[(20.5,16.5),(24,17),(27.5,18)])
F['pounce2']=frame(1,2,2,CR_F,mv(CR_N,1,0),[(19.5,20.5),(22.5,24.5),(24.5,27.5)])
# howl: rear back (chest out, head up), howl (snout to the sky, arms out)
F['howl0']=frame(-1,0,-1,STAND_F,STAND_N,[(17.5,18.5),(19.5,21),(21,23)],head_rot=-25)
F['howl1']=frame(-1,0,-1,STAND_F,STAND_N,[(17.5,18),(20.5,19.5),(23.5,20)],head_rot=-55)
# dash: low and long, legs streaming behind
F['dash0']=frame(2,2,3,LP_F,mv(LP_N,0,1),[(20.5,19.5),(23.5,21.5),(25.5,23)])
F['dash1']=frame(3,0,3,mv(CR_F,-1,-1),mv(CR_N,1,-1),[(21.5,18.5),(25,20),(27.5,21.5)])
# hurt: knocked back, head jolted up and back, arm thrown out
F['hurt']=frame(-1,0,-2,mv(STAND_F,1,0),mv(STAND_N,-1,0),[(17.5,18.5),(15.5,21.5),(13.5,23)])
order=['idle0','idle1','move0','move1','move2','move3','claw0','claw1','claw2','claw3',
       'pounce0','pounce1','pounce2','howl0','howl1','dash0','dash1','hurt']
import json
json.dump({k:F[k] for k in order}, open('/tmp/rpgwolf/right_frames.json','w'))
rows=[''.join(F[k][y] for k in order) for y in range(32)]
open('/tmp/rpgwolf/right_strip.txt','w').write('\n'.join(rows)+'\n')
