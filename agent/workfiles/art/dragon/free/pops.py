"""pops: how much of his outline two neighbouring frames share, head's jump in px: a low share or a big jump at a join is a pop. python3 pops.py"""
import crossing
from crossing import *
def clip_(job):
    clip, facing, lv = job; T = played(lv, clip, 3 * 14 if CLIPS[clip][0][1] == 0 else None); P = [drawn_at(k.m, lv, facing, getattr(k, 'breath', (0, 0))) for k, _ in T]; out = []; loop = clip not in ('brake',)
    for i in range(1 - loop, len(P)):
        a, b = set(P[i - 1]), set(P[i]); share = len(a & b) / len(a | b); H = [built(T[j][0].m, lv, facing == 'right')['head'] for j in (i - 1, i)]; jump = math.dist(*H) if facing == 'right' else abs(H[0] - H[1]); out.append((share, jump, i))
    if CLIPS[clip][0][1] == 0: out = out[1:]
    s, j = min(out), max(out, key=lambda v: v[1]); return f'{clip} {facing} {lv}: least shared {s[0]:.2f} at {s[2]}, head jumps {j[1]:.1f} at {j[2]}', s[0], j[1]
if __name__ == '__main__':
    from multiprocessing import get_context
    R = get_context('fork').Pool(10).map(clip_, [(c, f, l) for c in CLIPS for f in FACINGS for l in (1, 2, 3)], 1)
    for line, s, j in R:
        if s < .62 or j > 5.5: print(line)
    print(len(R), 'clips measured')
