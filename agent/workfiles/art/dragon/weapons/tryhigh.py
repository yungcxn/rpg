# tryhigh.py: the taller view and the ogre shown at work: a cloud line at 80 px clears its raised club. build.py tryhigh
from tall import *
HIGH = 150
def ogre(L):
    c = High(h=HIGH); me = Dragon(c, 60, 124, L); o = Ogre(c, 150, 126)
    c.each.append(lambda sc, t: sc.put(Cell({(x, 0): 'b' for x in range(-24, 25)}), 150, 126, lift=80, shadow=False))
    def g():
        strip.say('the ogre clears the cloud line'); yield from me.stand(12); o.pose = 'wind'; yield from me.stand(10); o.pose = 'hit'; yield from me.stand(8); o.pose = None; yield from me.stand(4)
    return film(c, g())
SCENES = dict(ogre=ogre); LEVELS = dict(ogre=(3,))
