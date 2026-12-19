# Ebur (kb/design/weapons.txt Ebur): a bow of ivory that turns into a bow of light over 3
# levels. Each facing holds its own bow (a top down read, the references' way): facing a side
# upright before the face, the torso turned open to the viewer with the bow arm out to the
# target (a frieze archer, mirrored for the left), facing down flat at the chest with the arrow
# down the screen, facing up flat over the head. The hands reach grip and nock by ik (export.py
# REACH); the string is a cord per draw. BOW_LOOK picks the level 2 line (vein kept, round 1),
# BOW_LIGHT the light's material.
import importlib.util
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
_spec = importlib.util.spec_from_file_location("player", os.path.join(HERE, "rig.py"))
P = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(P)
import shapes as S  # noqa: E402

CELL, GROUND, TILT = P.CELL, P.GROUND, P.TILT
BONES = list(P.BONES)
WELD = dict(P.WELD)
MARKS = dict(P.MARKS)

LINE = os.environ.get("BOW_LOOK", "vein")
LIGHT = "light_" + os.environ.get("BOW_LIGHT", "warm")
IVORY = os.environ.get("BOW_IVORY", "ivory")
STRING = os.environ.get("BOW_STRING", "bow_string")

HALF = 9.5
DEPTH = 3.0
SEGMENTS = 6
ARROW_AHEAD = 2.8
VEIN_OUT = float(os.environ.get("VEIN_OUT", "0.45"))
VEIN_R = float(os.environ.get("VEIN_R", "0.32"))


def vec(env, default):
    return tuple(float(v) for v in os.environ.get(env, default).split(","))


# per hold: the grip, the limbs' axis, the arrow's way (rest space, facing -y, z up), the draws
# (brace, half, full: the nock's way back from the grip) and the torso's twist (deg, the bow
# shoulder to the target)
HOLDS = {
    "side": (vec("SIDE_G", "0,-7.4,8.4"), (0, 0, 1), (0, -1, 0),
             {"brace": 2.0, "half": 4.4, "full": 7.2}, float(os.environ.get("TWIST", "-80"))),
    "down": (vec("DOWN_G", "0.6,-4.6,6.6"), (1, 0, 0), S.unit((0, -0.35, -1)),
             {"brace": 2.0, "half": 3.2, "full": 4.6}, 0.0),
    "up": (vec("UP_G", "0.6,-1.0,22.5"), (1, 0, 0), S.unit((0, -0.35, 1)),
           {"brace": 2.0, "half": 3.6, "full": 5.2}, 0.0),
}
HOLD_OF = {"right": "side", "left": "side", "down": "down", "up": "up"}
# the bow rides the root: the torso's twist turns the body, never the bow
BONES.append(("bow", "root", (0, 0, 8), (0, -1, 8)))


def limb_point(hold, t):
    # t in -1..1 along the bow (0 the grip): the limbs sweep back to the archer, the tips curl
    # forward again (a recurve)
    grip, limb, ahead = hold[:3]
    a = abs(t)
    back = DEPTH * a * a - (0.7 * max(0.0, a - 0.8) / 0.2) ** 2 * 0.6
    return S.add(grip, S.mul(limb, HALF * t), S.mul(ahead, -back))


def nock_at(hold, draw):
    grip, _limb, ahead, draws = hold[:4]
    return S.add(grip, S.mul(ahead, -draws[draw]))


def lit(level, t):
    a = abs(t)
    if level == 1:
        return False
    if level == 3:
        return a > 0.12
    if LINE == "grip":
        return 0.12 < a < 0.6
    if LINE == "tips":
        return a > 0.65
    return False


def build(level, name):
    tag = f"l{level}_{name}"
    hold = HOLDS[name]
    grip, limb, ahead, draws = hold[:4]
    for i in range(SEGMENTS * 2):
        t0 = -1 + i / SEGMENTS
        t1 = t0 + 1 / SEGMENTS
        a, b = limb_point(hold, t0), limb_point(hold, t1)
        mid = (t0 + t1) / 2
        r = 0.62 if abs(mid) < 0.8 else 0.5
        S.rod(f"bow_limb{i}.{tag}", "bow", a, b, r, LIGHT if lit(level, mid) else IVORY)
        if LINE == "vein" and level == 2 and 0.15 < abs(mid) < 0.9:
            # on both broad faces of the limb: the one the view sees carries it (inside the
            # limb a 0.3 vein showed 0 to 2 px at 1x)
            for k, side in enumerate((-1, 1)):
                face = S.mul(S.unit(S.cross(limb, ahead)), VEIN_OUT * side)
                S.rod(f"bow_vein{i}_{k}.{tag}", "bow", S.add(a, face), S.add(b, face), VEIN_R,
                      LIGHT)
    S.rod(f"bow_grip.{tag}", "bow", S.add(grip, S.mul(limb, -1.0)), S.add(grip, limb), 0.8,
          "ivory_grip")
    string = LIGHT if level == 3 else STRING
    for draw in draws:
        nock = nock_at(hold, draw)
        for end in (-1, 1):
            S.rod(f"bow_string_{draw}{end + 1}.{tag}", "bow", limb_point(hold, end), nock, 0.28,
                  string)
        tip = S.add(grip, S.mul(ahead, ARROW_AHEAD))
        S.rod(f"arrow_{draw}.{tag}", "bow", nock, tip, 0.3,
              "arrow_light" if level == 3 else "arrow_shaft")
        S.rod(f"arrow_head_{draw}.{tag}", "bow", tip, S.add(tip, ahead), 0.55,
              "arrow_light" if level > 1 else "arrow_head", "cone")
        S.rod(f"arrow_fletch_{draw}.{tag}", "bow", nock, S.add(nock, ahead), 0.5,
              "arrow_light" if level == 3 else "arrow_fletch")
    return tag


TAGS = {(level, name): build(level, name) for level in (1, 2, 3) for name in HOLDS}
PARTS = list(P.PARTS) + S.PARTS
BOW = {t: [n for n, *_ in PARTS if n.startswith(("bow_", "arrow_")) and n.endswith("." + t)]
       for t in TAGS.values()}
ALL_BOW = [n for names in BOW.values() for n in names]

D = dict
HEAD = P.HEAD

# a frame: the string's draw, the arrow on it, where the draw hand is (the nock, or a px offset
# off the full nock: flung back on the loose) and the bow arm's euler seed
LEGS = D(thigh_L=(-14, 0, 0), shin_L=(10, 0, 0), thigh_R=(10, 0, 0), shin_R=(6, 0, 0))
LOOSE_FRAMES = [
    ("half", True, None),
    ("full", True, None),
    ("brace", False, (0, 2.0, 0.6)),
    ("brace", False, (0, 3.0, 1.4)),
    ("brace", False, (0, 1.2, -1.6)),
]
SEED = D(upperarm_L=(-80, 0, -18), forearm_L=(-6, 0, 0), upperarm_R=(-78, 0, 54),
         forearm_R=(-110, 0, 30))
RAISE = D(upperarm_L=(-165, 0, -14), forearm_L=(-10, 0, 0), upperarm_R=(-165, 0, 14),
          forearm_R=(-20, 0, 0))


def bones(d):
    return {k.replace("_L", ".L").replace("_R", ".R"): v for k, v in d.items()}


def mirrored(point):
    return (-point[0], point[1], point[2])


def hands(facing):
    # the bow hand and the draw hand: the left draws mirrored, the bow in the right hand
    return ("forearm.R", "forearm.L") if facing == "left" else ("forearm.L", "forearm.R")


def body(facing, base):
    hold = HOLDS[HOLD_OF[facing]]
    twist = hold[4] * (-1 if facing == "left" else 1)
    p = dict(base)
    p.update(bones(RAISE if facing == "up" else SEED))
    p["spine"] = (base.get("spine", (0, 0, 0))[0], twist, 0)
    p["cape"] = (6, 0, 0)
    return p


def reach(facing, frame, rise):
    hold = HOLDS[HOLD_OF[facing]]
    draw, _arrow, flung = frame
    grip = hold[0]
    nock = nock_at(hold, "full") if flung else nock_at(hold, draw)
    if flung:
        nock = S.add(nock, S.mul(S.unit(S.mul(hold[2], -1)), flung[1]), (0, 0, flung[2]))
    lift = (0, 0, rise)
    bow_hand, draw_hand = hands(facing)
    side = mirrored if facing == "left" else (lambda v: v)
    return {bow_hand: side(S.add(grip, lift)), draw_hand: side(S.add(nock, lift))}


ARM = 3.77


def stretches(facing, targets, rise):
    # facing up the fists rise to the bow over the head: arms longer along themselves only
    out = {}
    for hand, point in targets.items():
        side = hand.split(".")[1]
        shoulder = ((3.9 if side == "L" else -3.9), 0, 8.6 + rise)
        far = sum((a - b) ** 2 for a, b in zip(point, shoulder)) ** 0.5
        s = max(1.0, far / ARM * 1.04) if facing == "up" else 1.0
        out[f"upperarm.{side}"] = ("stretch", s)
        out[f"forearm.{side}"] = ("stretch", s)
    return out


def bob(p):
    root = p.get("root", ("loc", 0, 0, 0))
    return root[3] if root[0] == "loc" else 0.0


STAND = P.pose(**LEGS)
WALKS = [p for _t, p in P.ACTIONS["walk"]][:6]
BASE = 64000
STEP = 4
ACTIONS, REACH, SHOTS = {}, {}, []
FACINGS = ("down", "up", "right", "left")


def hidden(tag, frame):
    draw, arrow, _flung = frame
    drop = [n for n in ALL_BOW if not n.endswith("." + tag)]
    drop += [n for n in BOW[tag] if n.startswith("bow_string_") and draw not in n]
    drop += [n for n in BOW[tag] if n.startswith("arrow_") and (not arrow or f"_{draw}." not in n)]
    return HEAD + drop


# one action per facing (the twist and the reach differ): the loose strip, then the drawn walk
# (frame 0 stands at full draw, 1 to 6 stride on the walk's legs)
for fi, facing in enumerate(FACINGS):
    start = BASE + 200 * fi
    frames = LOOSE_FRAMES + [("full", True, None)] * 7
    bases = [STAND] * 6 + WALKS
    keys = []
    for k, (frame, base) in enumerate(zip(frames, bases)):
        tick = start + STEP * k
        pose = P.pose()
        pose.update(base)
        pose = body(facing, pose)
        for b, *_ in BONES:
            pose.setdefault(b, (0, 0, 0))
        targets = reach(facing, frame, bob(base))
        pose.update(stretches(facing, targets, bob(base)))
        keys.append((tick, pose))
        REACH.setdefault(tick, {}).update(targets)
    ACTIONS[f"bow_{facing}"] = keys
    ticks = [t for t, _ in keys]
    for (level, name), tag in TAGS.items():
        if name != HOLD_OF[facing]:
            continue
        per = [hidden(tag, f) for f in frames]
        SHOTS.append((f"bow_l{level}_{facing}", f"bow_{facing}", facing, ticks[:5], per[:5]))
        SHOTS.append((f"bow_walk_l{level}_{facing}", f"bow_{facing}", facing, ticks[5:],
                      per[5:]))
