# the cyborg's weapons page, the buster's light and its hung ball: poses (base.py says how)

import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "base", os.path.join(os.path.dirname(os.path.abspath(__file__)), "base.py"))
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)
K, D, I = B.K, B.D, B.I


def pose(lean, turn, arm, elbow, z, cape, off=(20, -60), out=0, twist=0, legs=(-20, 20)):
    return D(pivot=(lean, 0, 0), spine=(twist, turn, 0), upperarm_R=(arm, 0, out),
             forearm_R=(elbow, 0, 0), upperarm_L=(off[0], 0, 0), forearm_L=(off[1], 0, 0),
             thigh_L=(legs[0], 0, 0), shin_L=(max(0, -legs[0]), 0, 0),
             thigh_R=(legs[1], 0, 0), shin_R=(max(0, legs[1] - 10), 0, 0), cape=(cape, 0, 0),
             cape_low=(cape * 0.5, 0, 0), root=("loc", 0, 0, z))


# a walk under a steady arm: thigh and shin of the left and the right leg, six to a round
STRIDE = [(-34, 6, 26, 12), (-20, 12, 16, 46), (0, 4, -10, 58),
          (26, 12, -34, 6), (16, 46, -20, 12), (-10, 58, 0, 4)]


def on_foot(body, step):
    # the hips stay level, so that the arm keeps its line
    left, shin_left, right, shin_right = STRIDE[step % 6]
    return dict(body, thigh_L=(left, 0, 0), shin_L=(shin_left, 0, 0), thigh_R=(right, 0, 0),
                shin_R=(shin_right, 0, 0), root=("loc", 0, 0, -0.9))


def striding(body):
    return [on_foot(body, step) for step in range(6)]


def stepping(bodies, steps):
    return [on_foot(body, step) for body, step in zip(bodies, steps)]


# loading on the walk: aimed from the hip, the flesh hand on the barrel, pressed down by the load
AIM = [
    pose(5, 22, -80, -16, 0, 14, off=(-20, -70)),
    pose(9, 24, -86, -14, 0, 24, off=(-52, -48)),
    pose(14, 26, -90, -12, 0, 38, off=(-70, -28)),
]
# the tap: flicked out, kicked up, down again
TAP = [
    pose(12, 26, -102, -2, 0, 30),
    pose(1, 14, -114, -10, 0, 18),
    pose(4, 20, -92, -14, 0, 12),
]
# a loaded shot: thrust out, the arm thrown up, the steps go backward, caught
FIRE = [
    pose(18, 32, -104, -2, 0, 60, off=(50, -50)),
    pose(-8, 16, -124, -14, 0, 56, off=(40, -40)),
    pose(-4, 16, -112, -18, 0, 34, off=(20, -50)),
    pose(4, 18, -92, -20, 0, 16, off=(-10, -60)),
]
# the great shots: both hands behind it, slung back with the arm over his head, driven back three
# steps bent over the smoking arm, up
FULL = [
    pose(26, 32, -114, -2, 0, 90, off=(-90, -4)),
    pose(-8, 20, -112, -6, 0, 96, off=(-50, -20)),
    pose(-22, 10, -146, -10, 0, 86, off=(40, -20)),
    pose(-24, 8, -156, -14, 0, 64, off=(60, -20)),
    pose(-12, 12, -128, -22, 0, 50, off=(50, -30)),
    pose(6, 16, -88, -30, 0, 44, off=(10, -40)),
    pose(18, 20, -62, -34, 0, 34, off=(-20, -40)),
    pose(12, 20, -64, -44, 0, 18, off=(0, -60)),
]
# the ball: set, then a ring at a time snapped on with a jolt of the arm
PUSH = [
    pose(4, -30, 40, -100, -1.2, 0),
    pose(20, 26, -96, -2, -0.8, 40),
    pose(2, 14, -78, -30, -0.2, 10),
]
SNAP = [
    pose(8, 24, -92, -10, -0.8, 16, off=(-40, -50), legs=(-34, 32)),
    pose(-6, 20, -80, -44, -1.2, 34, off=(-20, -90), legs=(-40, 24)),
]
# the rings obey the fist: held out open, wrenched shut for a hammer, torn down for the burst
CLENCH = [
    pose(12, 28, -104, -6, -0.8, 14, off=(40, -60), legs=(-38, 34)),
    pose(-6, -8, -92, -92, -1.4, 40, off=(-30, -90), legs=(-46, 26)),
    pose(2, 6, -100, -60, -1.1, 26, off=(0, -80), legs=(-42, 30)),
    pose(-12, -26, -140, -70, -0.6, 10, off=(-40, -60), legs=(-40, 30)),
    pose(32, 30, -44, -4, -2.0, 90, off=(70, -20), legs=(-60, 52)),
    pose(22, 22, -40, -16, -1.4, 50, off=(50, -30), legs=(-50, 44)),
    pose(8, 12, -34, -40, -0.6, 14, off=(20, -50), legs=(-26, 24)),
]
JAB = [
    pose(4, -36, 50, -96, -1.0, 0, off=(-60, -30)),
    pose(-8, -56, 64, -108, -1.6, -14, off=(-80, -10)),
    pose(15, 42, -108, -2, -1.4, 84, off=(60, -80), legs=(-48, 40)),
    pose(12, 36, -102, -4, -1.2, 36, off=(50, -90), legs=(-44, 36)),
    pose(6, 6, -50, -60, -0.5, 8),
]
# the fist drawn across to the far shoulder, his back shown, whipped out and past
BACKFIST = [
    pose(2, -60, -60, -110, -1.0, -8, out=-40),
    pose(-10, -110, -70, -120, -1.7, -24, out=-50),
    pose(-12, 62, -78, -2, -1.0, 84, off=(80, -10), out=30, legs=(-52, 20)),
    pose(-6, 52, -78, -4, -0.8, 44, off=(60, -30), out=20, legs=(-46, 24)),
]
# low, the fist far behind, a hook up out of the ground through the ball, held high
DEEP = [
    pose(16, -44, 56, -50, -1.6, -4, off=(-70, -20)),
    pose(44, -64, 34, -14, -3.2, 16, off=(-90, -4), legs=(-60, 50)),
    pose(-10, 34, -102, -2, 1.0, 80, off=(80, -10), legs=(-10, 44)),
    pose(-6, 36, -112, -4, 0.4, 24, off=(70, -40), legs=(-24, 34)),
]

POSES = {
    "bu_aim1": striding(AIM[0]), "bu_aim2": striding(AIM[1]), "bu_aim3": striding(AIM[2]),
    "bu_tap": stepping(TAP, (0, 1, 2)), "bu_fire": stepping(FIRE, (0, 5, 4, 4)),
    "bu_full": stepping(FULL, (0, 5, 4, 3, 2, 1, 0, 1)), "bu_push": PUSH, "bu_snap": SNAP,
    "bu_clench": CLENCH, "bu_jab": JAB, "bu_backfist": BACKFIST, "bu_deep": DEEP,
}

globals().update(B.shots(POSES))


# the camera looks along the ground: an arm thrust ahead shows its fist before his chest from the
# front and behind. There it goes where the ball stands on the screen: up past his head as he turns
# his back, down before his knees as he faces us. name: {facing: {frame: changes}}
def reach(body, **change):
    lean = change.pop("lean", body["pivot"][0])
    arm = change.pop("arm")
    return dict(body, pivot=(lean, 0, 0), upperarm_R=(arm - lean, 0, change.pop("out", 0)),
                forearm_R=(change.pop("elbow", -4), 0, 0), **change)


UP = dict(arm=-150, out=-30)
KICK = dict(arm=-172, out=-16)
DOWN = dict(arm=-34, elbow=-6)
BACK = dict(arm=40, out=-52, elbow=-60)
HIT = dict(arm=-30, elbow=-2, out=-8)
TURNED = {
    "bu_aim2": {"up": UP, "down": dict(DOWN, elbow=-14)},
    "bu_aim3": {"up": UP, "down": dict(DOWN, elbow=-10)},
    "bu_tap": {"up": {0: UP, 1: KICK, 2: UP}, "down": {0: DOWN, 1: dict(arm=-62, elbow=-10), 2: DOWN}},
    "bu_fire": {"up": {0: UP, 1: KICK, 2: KICK, 3: UP},
                "down": {0: DOWN, 1: dict(arm=-80, elbow=-12), 2: dict(arm=-62, elbow=-14), 3: DOWN}},
    "bu_full": {"up": {0: UP, 1: UP, 2: KICK, 3: KICK, 5: dict(UP, arm=-120)},
                "down": {0: DOWN, 1: dict(DOWN, arm=-52)}},
    "bu_push": {"up": {1: UP, 2: dict(UP, arm=-130, elbow=-20)}, "down": {1: DOWN}},
    "bu_jab": {"up": {2: UP, 3: UP}, "down": {1: BACK, 2: HIT, 3: HIT}},
    "bu_backfist": {"up": {2: UP, 3: UP}, "down": {2: HIT, 3: HIT}},
    "bu_deep": {"up": {2: UP, 3: KICK}, "down": {0: BACK, 1: dict(BACK, lean=30), 2: HIT, 3: dict(HIT, arm=-50)}},
    "bu_snap": {"down": {1: BACK}},
    "bu_clench": {"up": {0: UP}},
}


def turn(name, facing, frames):
    how = TURNED.get(name, {}).get(facing)
    if how is None:
        return None
    if isinstance(next(iter(how)), str):
        how = {i: how for i in range(len(frames))}
    return [reach(f, **how[i]) if i in how else f for i, f in enumerate(frames)]


for _n, (_shot, _action, _facing, _ticks, _hidden) in enumerate(SHOTS):
    _frames = turn(_action, _facing, POSES.get(_action, ()))
    if _frames:
        # all poses stand on one line of time
        _own = [t + {"down": 300, "up": 600}[_facing] for t in _ticks]
        ACTIONS[_shot] = [(t, K.pose(**f)) for t, f in zip(_own, _frames)]
        SHOTS[_n] = (_shot, _shot, _facing, _own, _hidden)
