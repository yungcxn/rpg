# his_arms.py: where the hands that hold a weapon are in every blow, as the game shows them: GRIPS {(clip, dir): [main hand a frame]}, OFF the same for the Shears' second hand;
# None: no hand there. x, y as his frames have them, 0, 0 the ground between his feet. behind(): the game draws that blade under him.
# HOLD {(clip, dir, frame, off, level): (dx, dy)}: from level 3 on hood and coat are wider than he: so far the hand and its blade move out to be seen (drawn/holds.txt, scratch/player/kit5/holds.py).
# the hands come from the blade specs (assets/blades), the spec's phase for each of his frames and the side the blade lies on from src/game/player/Pose.zig.
# a body clip is shared by several weapons: its hand is the middle one of theirs.
import glob, os, re, statistics
from his_clips import ROOT, CLIPS
FOOT = (24, 38)                                         # his ground point in a spec's 48 px cell
FRAMES = dict(four=(0, 1, 1, 2, 3)); POSES = {}         # POSES {clip: (his frame for each of the five phases, side)}
def _poses():
    src = open(f'{ROOT}/src/game/player/Pose.zig').read(); snips = open(f'{ROOT}/src/game/art/base/swing_frame.zig').read()
    for n, v in re.findall(r'const (\w+)(?:: | = )\[[\w.]+\]u8 ?(?:= \.)?\{([^}]*)\}', src + snips): FRAMES[n] = tuple(int(q) for q in v.split(','))
    for body in re.findall(r'pub const \w+: Pose = \.\{(.*?)(?:^    \};|\};$)', src, re.S | re.M):
        clip, arc = re.search(r'\.body = art_player\.arcs\.get\(\.(\w+)\)', body), re.search(r'\.arc = \.(\w+)', body); f = re.search(r'\.frames = ([^\n]*?),? *$', body, re.M); side = re.search(r'\.blade_side = \.(\w+)', body)
        if not clip or (arc[1] if arc else 'swing') != clip[1] or '.held = true' in body: continue
        t = f and (tuple(int(q) for q in re.findall(r'\d+', f[1])) if '{' in f[1] else FRAMES.get(f[1].split('.')[-1])); POSES.setdefault(clip[1], (t or FRAMES['four'], side[1] if side else 'side'))
_poses()
def phase_of(clip, i):                                  # the last phase that shows his frame i; Reach levelled runs on seven frames with one grip
    if clip == 'reach_level': return 2
    t = POSES.get(clip, (FRAMES['four'],))[0]; return max((p for p, k in enumerate(t) if k == i), default=None)
def behind(clip, d, phase, off=False):                  # the game's own order (src/game/view/player.zig)
    if off: return d != 'down'
    side = POSES.get(clip, (0, 'side'))[1]; return d == 'up' or phase == 0 and (side == 'behind' or side == 'side' and d in ('left', 'right'))
def _read():
    seen = {}
    for f in sorted(glob.glob(f'{ROOT}/assets/blades/*/*.txt')):
        name, d = os.path.basename(f)[:-4].rsplit('_', 1); off = name.endswith('_off'); clip = name[:-4] if off else name
        if '/claws/' in f or clip not in CLIPS: continue
        H = [re.search(r'\bhand (-?\d+) (-?\d+)', ln) for ln in open(f) if ln.startswith('frame')]; row = []
        for i in range(CLIPS[clip][d][2]):
            p = phase_of(clip, i); h = H[p] if p is not None and p < len(H) else None; row.append(None if h is None else (int(h[1]) - FOOT[0], int(h[2]) - FOOT[1]))
        seen.setdefault((off, clip, d), []).append(row)
    out = {}, {}
    for (off, clip, d), L in seen.items():
        row = [(round(statistics.median(h[0] for h in H)), round(statistics.median(h[1] for h in H))) if (H := [q[i] for q in L if q[i]]) else None for i in range(len(L[0]))]
        if any(row): out[off][clip, d] = row
    return out
GRIPS, OFF = _read(); HOLDS = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'drawn', 'holds.txt'); HOLD = {}
if os.path.exists(HOLDS):
    for ln in open(HOLDS):
        if not ln.startswith('#'): n, d, i, h, lv, x, y = ln.split(); HOLD.update({(n, d, int(i), h == 'off', int(l)): (int(x), int(y)) for l in lv})
if __name__ == '__main__':
    print(len(GRIPS), 'blows with a hand,', len(OFF), 'with two'); print({k: v for k, v in POSES.items() if v != (FRAMES['four'], 'side')})
    for k in sorted(GRIPS): print(*k, GRIPS[k], OFF.get(k, ''))
