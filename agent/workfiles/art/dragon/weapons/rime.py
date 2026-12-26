"""the Frost Antlers, round 3 (chapter 8): frost.py's set a with a side of its own; the front and the play are frost.py's"""
import frost, strip
from rime_play import *

def arms(set_):
    """as frost.arms: stands, walks, comes round to us, goes home"""
    def fn(L):
        old = frost.Head; frost.Head = lambda me, look: Alive(me, set_)
        try: return frost.arms('a')(L)
        finally: frost.Head = old
    return fn
def grow(set_):
    """slowly, from the side: bare, beams, boughs, hoar; then he shakes it off and it hangs in the air as glitter"""
    def fn(L):
        c = Stage(); me = Dragon(c, 82, 92, L); q = Rime(me, set_) if set_ else horn.Head(me, 'a'); q.span = 130; q.bare = True; q.slow = 1.25
        if set_: q.on.append(lambda ks: glitter(q, ks))
        def g():
            strip.say('bare: only his skull'); yield from me.stand(8); yield from me.play(Key(dict(hip=(-1, 1), chest=(-2, 4), head=(-1, 7), wing=-.2, tail=.2), 7, how='both')); strip.say('the beam, the boughs, then the hoar' if set_ else 'before: all of it at once'); q.bare = False; q.full = 1. if set_ else 0.
            for i, _ in enumerate(me.play(Key(dict(hip=(-1, 1), chest=(-2, 2), head=(-2, 3), wing=0, tail=.2), 14, how='both'), Key(dict(hip=(-2, 1), chest=(-3, -3), head=(-3, -5), wing=.35, tail=-.2), 16, how='both'))): q.full = 1. if set_ else (i + 1) / 30; yield
            yield from me.play(Key(dict(hip=(-1, 1), chest=(-2, -1), head=(-1, -3), wing=.2, tail=-.1), 5, how='both')); yield from me.play(Key(me.rest, 9, how='both')); me.calm = True; yield from me.stand(22); strip.say('shaken off, it hangs in the air' if set_ else 'and gone')
            yield from me.play(Key(dict(chest=(-2, 2), head=(-3, 4)), 5, how='both'), Key(dict(chest=(1, 1), head=(4, 1), wing=.3), 3)); q.bare = True; yield from me.play(Key(dict(chest=(0, 1), head=(-1, 2), wing=.1), 5), Key(dict(chest=(0, -2), head=(0, -3)), 9, how='both'), Key(me.rest, 10, how='both')); me.calm = True; me.i = len(c.sc.frames) - 131; c.close = 127; yield from me.stand(8)
            while len(c.sc.frames) < 129: yield
        c.run(g(), n=130); c.sc._close(); return c.sc.frames[:130]
    return fn
SCENES = dict(grow_old=grow(None), grow_a=grow('a'), grow_b=grow('b'), arms_a=arms('a'), arms_b=arms('b'))
SCENES.update(PLAYS); LEVELS = dict(big=(2,), fight=(3,))
