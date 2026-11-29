exec(open('/tmp/rpgwolf/mk.py').read()); exec(open('/tmp/rpgwolf/limb.py').read())
import json
down=json.load(open('/tmp/rpgwolf/down_frames.json'))
player=[l.rstrip('\n') for l in open('/tmp/rpgwolf/player32.txt') if l.strip()]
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
# 0: the player hunching: head and shoulders sink, the cape flares
m0=shift(player,0,24,dy=1)
# 1: hair turns to red fur and rises into ears, the arms swell into the wolf's colors
g=[list(r) for r in m0]
for y in range(32):
    for x in range(32):
        c=g[y][x]
        if y<16 and c=='u': g[y][x]='r'
        elif y<16 and c=='w': g[y][x]='p'
ears={7:{11:'k',20:'k'},8:{10:'k',11:'p',12:'k',19:'k',20:'p',21:'k'},
      9:{9:'k',10:'p',11:'p',12:'p',13:'k',18:'k',19:'p',20:'p',21:'p',22:'k'}}
for y,row in ears.items():
    for x,c in row.items(): g[y][x]=c
m1=[''.join(r) for r in g]
for side in (1,-1):
    a=[(9.5,21),(7,23.5),(6,26)]
    a=a if side==1 else [(31-x,y) for x,y in a]
    m1=limb(m1,a,w=3.2)
# 2: a crouched, half grown wolf (the crouch pose, its head low)
m2=down['pounce0']
# 3: the roar (the howl, mouth wide), 4: the wolf
import subprocess,sys
sys.argv=['front_set.py','down']
m3=down['howl1']
m4=down['idle0']
frames=[m0,m1,m2,m3,m4]
json.dump(frames, open('/tmp/rpgwolf/morph_frames.json','w'))
rows=[''.join(f[y] for f in frames) for y in range(32)]
open('/tmp/rpgwolf/morph_strip.txt','w').write('\n'.join(rows)+'\n')
