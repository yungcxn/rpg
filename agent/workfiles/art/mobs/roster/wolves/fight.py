import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(176, 96); c.prop('dark', 152, 34); c.prop('bush', 14, 84)
me = c.hero(88, 58, 'right'); a = c.mob(F, 0, 0, 'left'); b = c.mob(F, 0, 0, 'right')
def ring(w, a0, a1, r0, r1, n):                          # round him, always looking at him
    for i in range(n):
        t = (i + 1) / n; g = math.radians(a0 + (a1 - a0) * t); r = r0 + (r1 - r0) * t
        w.x, w.y = 88 + math.cos(g) * r, 58 + math.sin(g) * r * .5; w.dir = 'left' if w.x > me.x else 'right'
        w.pose = w.feet[(c.t // 5 + (w is b)) % 2]; yield
def away(w, d, n):                                       # looked at: it shrinks back, its eyes on him
    x = w.x
    for i in range(n): w.x = x + d * out((i + 1) / n); w.pose = w.feet[c.t // 5 % 2]; yield
def bite(w, wind, dx, land=True):
    yield from w.pose_for('wind', wind, shake=5); x, y = w.x, w.y
    for i in range(1, 7):
        t = i / 6; w.pose = 'hit'; w.x, w.y, w.lift = x + dx * t, y + (me.y - y) * t, 14 * t * (1 - t)
        if land and i == 6: me.hurt(w)
        yield
    w.lift = 0
    yield from w.lunge('hit', 3, 2 if dx > 0 else -2)
def pace(w, t, d):                                      # to and fro until frame t
    y = w.y; t0 = c.t
    while c.t < t: w.y = y + d * math.sin((c.t - t0) / (t - t0) * math.pi) * 9; w.pose = w.feet[c.t // 6 % 2]; yield
def live(w, g):                                          # its script ends with it
    while not w.dead and next(g, 1) is None: yield
def right():
    yield from ring(a, -58, 0, 62, 46, 26); yield from a.stand(2); yield from away(a, 14, 18)
    yield from pace(a, 76, -.4); yield from away(a, -19, 10); yield from bite(a, 14, -34, False); yield from a.stand(30)
def left():
    yield from ring(b, 122, 180, 62, 42, 26); yield from bite(b, 12, 24); yield from away(b, -20, 12)
    yield from b.stand(3); yield from away(b, -14, 14)
    yield from pace(b, 122, 1); yield from bite(b, 14, 36, False); yield from b.stand(20)
def hero():
    yield from until(lambda: c.t >= 56); me.dir = 'left'; yield from me.stand(8); yield from me.walk(84, 58, 1)
    yield from until(lambda: c.t >= 95); me.dir = 'right'; yield from until(lambda: a.pose == 'hit'); yield from me.swing(a, last=True)
    yield from me.stand(6); yield from until(lambda: c.t >= 131); me.dir = 'left'; yield from until(lambda: b.pose == 'hit'); yield from me.swing(b, last=True); yield from me.stand(20)
c.run(hero(), live(a, right()), live(b, left()), n=162); c.save(__file__); sheet(__file__, F)
