import subprocess
R='/home/can/Documents/rpg'
def smear(cx,cy,r,a0,a1,thick,bands):
    out=subprocess.run(['zig','build','px','--','smear','48','48',str(cx),str(cy),str(r),str(a0),str(a1),str(thick),'0.7','0.6',bands],
        cwd=R,capture_output=True,text=True).stdout
    return [l.replace(' ','') for l in out.split('\n') if l.strip() and not l.startswith('#')]
def over(a,b):
    return [''.join(bb if bb!='.' else aa for aa,bb in zip(ra,rb)) for ra,rb in zip(a,b)]
blank=['.'*48]*48
# per facing: the swipe arc of the claw tips around the shoulder, in overlay px
arcs={'right':(31,24,-123,7),'down':(32,28,-74,127),'up':(30,24,-40,-150)}
def streaks(cx,cy,a0,a1,share,thick,bands,radii=(14,10)):
    # the claw tips' paths: only the last `share` of the arc
    a=a0+(a1-a0)*(1-share)
    g=blank
    for r in radii:
        g=over(g,smear(cx,cy,r,a,a1,thick,bands))
    return g
out={}
for d,(cx,cy,a0,a1) in arcs.items():
    frames=[blank,
            streaks(cx,cy,a0,a1,1.0,2.6,'iW'),
            streaks(cx,cy,a0,a1,0.6,2.2,'iW'),
            streaks(cx,cy,a0,a1,0.3,1.4,'i',radii=(14,)),
            blank]
    out[d]=[''.join(f[y] for f in frames) for y in range(48)]
for d,ty in (('right',46),('down',49),('up',52)):
    open('/tmp/rpgwolf/claw_%s.txt'%d,'w').write('\n'.join(out[d])+'\n')
