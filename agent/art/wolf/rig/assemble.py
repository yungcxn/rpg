import json
order=['idle0','idle1','move0','move1','move2','move3','claw0','claw1','claw2','claw3',
       'pounce0','pounce1','pounce2','howl0','howl1','dash0','dash1','hurt']
def flash(f):
    # a clean silhouette: everything inside the ink outline white
    g=[list(r) for r in f]
    for y in range(32):
        for x in range(32):
            if g[y][x] not in '.k': g[y][x]='W'
    return [''.join(r) for r in g]
for d in ('down','up','right'):
    F=json.load(open('/tmp/rpgwolf/%s_frames.json'%d))
    frames=[F[k] for k in order]+[flash(F['hurt'])]
    rows=[''.join(f[y] for f in frames) for y in range(32)]
    open('/tmp/rpgwolf/put_%s.txt'%d,'w').write('\n'.join(rows)+'\n')
    for k in order: open('/home/can/Documents/rpg/agent/art/wolf/%s_%s.txt'%(d,k),'w').write('\n'.join(F[k])+'\n')
m=json.load(open('/tmp/rpgwolf/morph_frames.json'))
open('/tmp/rpgwolf/put_morph.txt','w').write('\n'.join(''.join(f[y] for f in m) for y in range(32))+'\n')
for i,f in enumerate(m): open('/home/can/Documents/rpg/agent/art/wolf/morph_%d.txt'%i,'w').write('\n'.join(f)+'\n')
