"""stars: how he turns white at dusk and black again at dawn (the user 2026-12-27, "C", The Stars Come Out): stars come out on the black, one by one; each grows from a point to a cross to a field; where the fields meet he is white. at dawn the same way back
stars(day, white, q, k): his two coats on this frame as {(x, y): letter} (the same px in both), k 0 day .. 1 night -> what is drawn. the places are drawn once a level and side on the standing one (S_REST) and move with his breath only: a move needs them carried by the part they sit on"""
from night import *
OUTER = [(1, 0), (-1, 0), (0, 1), (0, -1)]; S_REST = {}
def stars(day, white, q, k):
    """c: stars come out on the black, one by one; each grows from a point to a cross to a field; where the fields meet he is white"""
    o = dict(day); lit = {}; pts = sorted(day); r = random.Random(11 * q.lv + q.side); take = []; b = q.b
    skin = [p for p in S_REST[q.lv, q.side] if S_REST[q.lv, q.side][p] in 'knp']; r.shuffle(skin)
    for p in skin:
        if all(math.dist(p, e) > 7.5 for e in take): take.append(p)
    n = len(take); reach = {}
    for i, (x, y) in enumerate(take):
        born = i / n * .5; age = (k - born) / .5
        if age <= 0: continue
        y -= b * (y < -6); g = max(0, age - .35) / .65
        rad_ = 9.5 * g ** 1.5
        for px_, c in day.items():
            if white[px_] == c: continue
            d = abs(px_[0] - x) + abs(px_[1] - y) if g < .3 else math.dist(px_, (x, y)) * 1.08
            if d <= rad_: o[px_] = white[px_]
        if age < .62:
            arm = 0 if age < .1 else 1 if age < .25 or (q.c + i * 5) % 22 < 14 else 2
            for a, e in [(0, 0)] + [(a * m, e * m) for a, e in OUTER for m in range(1, arm + 1)]:
                p = round(x) + a, round(y) + e
                if p in day and (day[p] in 'knpW' or p in o): lit[p] = 'W' if (a, e) == (0, 0) or arm == 2 and abs(a) + abs(e) == 1 else 'y'
    if k >= 1: return dict(white)
    o.update(lit); return o
