# legs.py: long legs for a style drawn on short ones: his trunk goes up, fists and feet stay where they strike. grow(cls) once in the chapter file
# why: on short legs he squats in every frame (four strangers: "on the toilet"); a stance to copy: rise_man.STAND
import copy
import man as kit
def tall(p, d=7, low=0):                             # low: how far the resting fists come down as well
    if p.roll or p.sink < -7: return p                # upside down or drawn long already
    k = min(1, (7 + p.sink) / 4) * d; q = copy.copy(p); q.sink = p.sink - k; q.feet = p.feet or kit.REST_FEET; q.knee = tuple(v * .6 for v in p.knee)
    for n in ('near', 'far'):
        h = getattr(p, n) or kit.REST_HAND[n == 'far']; setattr(q, n, (h[0], h[1] + k + low))
    return q
def grow(cls, d=7, leg=23):
    kit.LEG = leg; live = cls.live
    def f(s): return tall(live(s), d)
    cls.live = f
