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
def bush(level, f, t):                               # the blackthorn out of the wound, inked, round his feet
    b = SET['back']('down' if f == 'up' else f, level, t, 0); return {(-1 - x, y): c for (x, y), c in b.items()} if f == 'up' else b
def petals(c, me, t):                                # a third of what the drawing let go
    if me.level > 1 and t % (54 if me.level == 2 else 22) == 4: k = t // 7; bodysets.bit(c, me, -5 - k * 5 % 11 if k % 4 else 11, 22 - k * 3 % 9 + me.lift, .12, .0, 'WWWy' if k % 3 else 'WeeW', 46, g=.012, shape='flake', sway=.45, rest=22)
if __name__ == '__main__':
    import zombie
    for f in ('down', 'right'):
        for l in (2, 3):
            G = grid(f, l); got = zombie.cell(l, f, zombie.Pose()).px; n = [q for q in G if got.get(q) != G[q] and G[q] != 'k']; print(f, l, 'px off the drawing:', len(n), 'of', len(G), sorted((q, G[q], got.get(q)) for q in n)[:12])
