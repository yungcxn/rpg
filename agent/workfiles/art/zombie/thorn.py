# thorn.py: his picked body by level (the user 2026-12-25: "the thorn as is"): the drawn thorn man of bodysets.py cut into the puppet's parts, so that he is the pick at rest and moves
# in every pose. zombie.layers() and cell() ask here at level 2 and 3; python3 -B thorn.py checks him against the drawing
import functools
import bodysets
SET = bodysets.SETS['thorn']; KEEP = ('sword', 'tip', 'cuff', 'ring', 'wound')
def grid(f, level): R = SET[f, level].strip('\n').split('\n'); return {(x - 11, y + 2 - len(R)): c for y, r in enumerate(R) for x, c in enumerate(r) if c != '.'}
def cut(level, f, plain, shift):
    """the plain parts [(role, sides, frames)] with their px taken from the drawing: each px of it goes to the part that shows there, or to the nearest one"""
    G = grid(f, level); own = {}
    for role, _, fr in plain:
        if role not in KEEP: own.update({q: role for q in fr[0]})
    parts = {role: {} for role, *_ in plain}; iron_ = {q for role, _, fr in plain if role in ('ring', 'cuff') for q in fr[0]}
    for (x, y), c in G.items():
        if (x, y) in iron_: continue
        role = own.get((x, y))
        if role is None:
            if c == 'k' and any((x + a, y + b) not in G for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): continue
            role = own[min(own, key=lambda q: (q[0] - x) ** 2 + (q[1] - y) ** 2)]
        parts[role][x, y] = c
    out = []
    for role, sides, fr in plain:
        if role in KEEP: out.append((role, sides, fr)); continue
        hidden = {q: c for q, c in fr[0].items() if q not in G or own.get(q) != role}
        px = {**{q: c for q, c in hidden.items() if own.get(q) != role}, **parts[role]}
        out.append((role, sides if role != 'head' else '', [{(x, y + (shift[i % 8] if y <= -4 else 0)): c for (x, y), c in px.items()} for i in range(8)]))
    return out
def bark(px, level):                                 # his trousers with bark on them, as the drawing has it: the same place on a leg in every step
    if level == 1: return px
    out = dict(px)
    for x, y in px:
        if px[x, y] != 'n': continue
        n = 0
        while px.get((x - n - 1, y)) == 'n': n += 1
        if level == 3: out[x, y] = 'wun'[(n + y) % 3]
        elif n % 3 == (1 if y % 2 else 0): out[x, y] = 'w'
    return out
def fits(a, g):                                      # the step (dx, dy) that lays part a best on g
    return min(((dx, dy) for dx in range(-2, 3) for dy in range(-1, 3)), key=lambda d: (sum((x - d[0], y - d[1]) not in a for x, y in g) + sum((x + d[0], y + d[1]) not in g for x, y in a), abs(d[0]) + abs(d[1])))
def walk(level, rest, plain_, stepping):             # the picked walk in the thorn: each part of the thorn man goes the way its plain part goes; a gap that opens stays plain
    out = []
    for (role, sides, worn), (_, _, still), (_, plainsides, fr) in zip(rest, plain_, stepping):
        if role in KEEP: out.append((role, plainsides, fr)); continue
        if role == 'legs': out.append((role, plainsides, [bark(g, level) for g in fr])); continue
        steps = []
        for g in fr:
            dx, dy = fits(still[0], g); w = {(x + dx, y + dy): c for (x, y), c in worn[0].items() if y + dy <= 0}; steps.append({**{q: c for q, c in g.items() if q not in w}, **w})
        out.append((role, sides, steps))
    return out
def bush(level, f, t, bloom=0):                      # the blackthorn out of the wound, inked, round his feet; its flowers open bloom frames ahead of its sway
    b = SET['back']('down' if f == 'up' else f, level, t, bloom); return {(-1 - x, y): c for (x, y), c in b.items()} if f == 'up' else b
def petals(c, me, t):                                # a third of what the drawing let go
    if me.level > 1 and t % (54 if me.level == 2 else 22) == 4: k = t // 7; bodysets.bit(c, me, -5 - k * 5 % 11 if k % 4 else 11, 22 - k * 3 % 9 + me.lift, .12, .0, 'WWWy' if k % 3 else 'WeeW', 46, g=.012, shape='flake', sway=.45, rest=22)
if __name__ == '__main__':
    import zombie
    for f in ('down', 'right', 'up'):
        for l in (2, 3):
            G = grid(f, l); got = zombie.cell(l, f, zombie.Pose()).px; n = [q for q in G if got.get(q) != G[q] and G[q] != 'k']; print(f, l, 'px off the drawing:', len(n), 'of', len(G), sorted((q, G[q], got.get(q)) for q in n)[:12])
