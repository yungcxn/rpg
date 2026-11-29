exec(open('/tmp/rpgwolf/mk.py').read()); exec(open('/tmp/rpgwolf/limb.py').read())
base=[r for r in open('/tmp/rpgwolf/right_armless.txt').read().split('\n') if r]
poses={
 'hang':   [(18.5,18.5),(20.5,21.5),(21.5,23.5)],
 'windup': [(17.5,18),(14.5,14),(12.5,10.5)],
 'swipe':  [(18.5,18),(23,18.5),(27,19)],
 'follow': [(18.5,18.5),(21.5,22.5),(24.5,25)],
}
frames=[limb(base,v) for v in poses.values()]
rows=[''.join(f[y] for f in frames) for y in range(32)]
open('/tmp/rpgwolf/arms.txt','w').write('\n'.join(rows)+'\n')
