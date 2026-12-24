# moves.py: puts what the body chapter found (leaps, gaits, both sided parts from the front) under every chapter; build.py imports it before one.
# scene before body: alien.py's imports put mobs/ram, with a body.py of its own, ahead on the path
import scene, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import body                                         # sets alien.root, warp, legs, picked, scene.GAIT and scene.LEAP
Alien = scene.Alien; _live = Alien.live
def live(s):
    p = _live(s)
    for a, b in (('blade', 'blades'), ('spur', 'spurs')):
        if a in p.hang and b not in p.hang: p.hang = {**p.hang, b: p.hang[a]}
        if a in p.hide: p.hide = (*p.hide, b)
    return p
Alien.live, Alien.dash = live, body.Body.dash
