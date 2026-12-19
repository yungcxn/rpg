# Ebur (kb/design/weapons.txt Ebur): a bow of ivory that turns into a bow of light over 3
# levels. Each facing holds its own bow (a top down read, the references' way): facing a side
# upright before the face, the torso turned open to the viewer with the bow arm out to the
# target (a frieze archer, mirrored for the left), facing down flat at the waist with the arrow
# down the screen, facing up over the head or before the face (UP_HOLD). The hands reach
# grip and nock by ik (export.py REACH). Every frame of the loose has its own bow (pitch, roll,
# draw, bend) and its own body (lean, twist, cape, arm seeds): round 2's one body per facing
# read as two frames (taste.txt 2026-12-19).
import importlib.util
import math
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

LIGHT = "light_warm"
HALF = 9.5
DEPTH = 3.0
SEGMENTS = 6
ARROW_AHEAD = 2.8
VEIN_OUT = 0.45
EMBER_R = 0.26
UP_HOLD = os.environ.get("UP_HOLD", "over")


def vec(env, default):
    return tuple(float(v) for v in os.environ.get(env, default).split(","))


def turn(v, axis, deg):
    # v about the unit axis (rodrigues)
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return S.add(S.mul(v, c), S.mul(S.cross(axis, v), s), S.mul(axis, S.dot(axis, v) * (1 - c)))


# per hold (rest space, facing -y, z up): the grip, the limbs' axis, the arrow's way, the draws
# (brace, full: the nock's way back from the grip), the torso's twist (deg, the bow shoulder to
# the target) and the arms' stretch (bow arm, draw arm; 1: none, over the head the fists rise
# past their reach), raised: the ik seeds lift the arms, floor: the lowest a tip dips (rest
# space z) before the bow is lifted, so it stays in the cell
HOLDS = {
    "side": dict(grip=vec("SIDE_G", "0,-7.4,8.4"), limb=(0, 0, 1), ahead=(0, -1, 0),
                 brace=2.0, full=7.2, twist=-80.0, stretch=(1, 1),
                 floor=float(os.environ.get("SIDE_FLOOR", "-0.5"))),
    "down": dict(grip=vec("DOWN_G", "0.6,-4.6,6.6"), limb=(1, 0, 0),
                 ahead=S.unit((0, -0.35, -1)), brace=2.0, full=4.6, twist=0.0, stretch=(1, 1)),
    # seen from behind: the side archer turned away, the bow canted at the shoulders so its
    # limbs clear the head and cape (raised to the face they hid behind the hair)
    "back": dict(grip=vec("BACK_G", "1.0,-5.0,10.0"), limb=S.unit(vec("BACK_L", "1,0,0.5")),
                 ahead=S.unit((0, -1, 0.2)), brace=2.0, full=6.4, twist=-72.0,
                 stretch=vec("BACK_S", "1.5,1.5")),
    # over the head (the references' way): the bow level above it, the arrow up the screen,
    # the bow fist on the grip, the draw fist low on the string by the hair
    "over": dict(grip=vec("OVER_G", "0.6,-1.0,22.5"), limb=(1, 0, 0),
                 ahead=S.unit((0, -0.35, 1)), brace=2.0, full=5.2, twist=0.0,
                 stretch=vec("OVER_S", "3.5,2.9"), raised=True),
}
HOLD_OF = {"right": "side", "left": "side", "down": "down", "up": UP_HOLD}
# the bow rides the root: the torso's twist turns the body, never the bow
BONES.append(("bow", "root", (0, 0, 8), (0, -1, 8)))

D = dict
# the loose's frames (nock, half, full, loose, follow, rest): the draw (0 brace, 1 full, below
# 0 the string snapped past brace), the arrow on it, the grip's offset (along the aim, up), the
# bow's pitch (deg, + tips the aim down) and roll, the limbs' bend, the draw hand flung off the
# nock (back, up), the body: spine lean (+ forward), the twist's share, the cape's swing and the
# draw arm's ik seed
LOOSE_FRAMES = [
    D(draw=0.0, arrow=True, grip=(-1.4, -1.8), pitch=34, roll=14, bend=0.0,
      fling=None, lean=8, open=0.8, cape=2, seed=((-70, 0, 34), (-40, 0, 20))),
    D(draw=0.5, arrow=True, grip=(-0.4, -0.4), pitch=10, roll=5, bend=0.5,
      fling=None, lean=2, open=0.92, cape=5, seed=((-74, 0, 44), (-90, 0, 30))),
    D(draw=1.0, arrow=True, grip=(0.0, 0.0), pitch=0, roll=0, bend=1.0,
      fling=None, lean=-6, open=1.0, cape=8, seed=((-78, 0, 54), (-130, 0, 30))),
    D(draw=-0.12, arrow=False, grip=(0.9, 0.5), pitch=-6, roll=-4, bend=-0.25,
      fling=(3.2, 1.6), lean=-2, open=1.05, cape=16, seed=((-70, 0, 40), (-60, 0, 50))),
    D(draw=0.0, arrow=False, grip=(0.4, -0.5), pitch=14, roll=-8, bend=0.0,
      fling=(2.6, -0.4), lean=4, open=0.95, cape=11, seed=((-60, 0, 30), (-50, 0, 40))),
    D(draw=0.0, arrow=False, grip=(-1.2, -2.2), pitch=40, roll=16, bend=0.0,
      fling=None, lean=7, open=0.8, cape=4, seed=((-50, 0, 24), (-30, 0, 10))),
]
FULL = LOOSE_FRAMES[2]


def bow_of(hold, frame):
    # the frame's bow in rest space: grip, limb axis, aim, nock
    aim = S.unit(S.cross(hold["ahead"], (0, 0, 1)))
    limb = turn(hold["limb"], aim, frame["pitch"])
    ahead = turn(hold["ahead"], aim, frame["pitch"])
    limb = turn(limb, ahead, frame["roll"])
    fwd, up = frame["grip"]
    grip = S.add(hold["grip"], S.mul(ahead, fwd), (0, 0, up))
    if "floor" in hold:
        tips = (limb_point(grip, limb, ahead, frame["bend"], t)[2] for t in (-1, 1))
        grip = S.add(grip, (0, 0, max(0.0, hold["floor"] - min(tips))))
    draw = hold["brace"] + frame["draw"] * (hold["full"] - hold["brace"])
    nock = S.add(grip, S.mul(ahead, -draw))
    return grip, limb, ahead, nock


def limb_point(grip, limb, ahead, bend, t):
    # t in -1..1 along the bow (0 the grip): the limbs sweep back to the archer, more at a
    # deeper draw, the tips curl forward again (a recurve)
    a = abs(t)
    depth = DEPTH * (1 + 0.4 * bend)
    back = depth * a * a - (0.7 * max(0.0, a - 0.8) / 0.2) ** 2 * 0.6
    return S.add(grip, S.mul(limb, HALF * t), S.mul(ahead, -back))


def build(level, hold_name, k, frame):
    tag = f"l{level}_{hold_name}_{k}"
    grip, limb, ahead, nock = bow_of(HOLDS[hold_name], frame)
    bend = frame["bend"]
    for i in range(SEGMENTS * 2):
        t0 = -1 + i / SEGMENTS
        t1 = t0 + 1 / SEGMENTS
        a = limb_point(grip, limb, ahead, bend, t0)
        b = limb_point(grip, limb, ahead, bend, t1)
        mid = (t0 + t1) / 2
        r = 0.62 if abs(mid) < 0.8 else 0.5
        lit = level == 3 and abs(mid) > 0.12
        S.rod(f"bow_limb{i}.{tag}", "bow", a, b, r, LIGHT if lit else "ivory")
        if level == 2 and 0.15 < abs(mid) < 0.9:
            # an ember vein on both broad faces of the limb: the one the view sees carries it
            for j, side in enumerate((-1, 1)):
                face = S.mul(S.unit(S.cross(limb, ahead)), VEIN_OUT * side)
                S.rod(f"bow_vein{i}_{j}.{tag}", "bow", S.add(a, face), S.add(b, face), EMBER_R,
                      "ember")
    S.rod(f"bow_grip.{tag}", "bow", S.add(grip, S.mul(limb, -1.0)), S.add(grip, limb), 0.8,
          "ivory_grip")
    string = LIGHT if level == 3 else "bow_string"
    for end in (-1, 1):
        S.rod(f"bow_string{end + 1}.{tag}", "bow", limb_point(grip, limb, ahead, bend, end),
              nock, 0.28, string)
    if frame["arrow"]:
        tip = S.add(grip, S.mul(ahead, ARROW_AHEAD))
        S.rod(f"arrow.{tag}", "bow", nock, tip, 0.3,
              "arrow_light" if level == 3 else "arrow_shaft")
        S.rod(f"arrow_head.{tag}", "bow", tip, S.add(tip, ahead), 0.55,
              "arrow_light" if level > 1 else "arrow_head", "cone")
        S.rod(f"arrow_fletch.{tag}", "bow", nock, S.add(nock, ahead), 0.5,
              "arrow_light" if level == 3 else "arrow_fletch")
    return tag


HOLD_NAMES = sorted(set(HOLD_OF.values()))
TAGS = {(level, h, k): build(level, h, k, f) for level in (1, 2, 3) for h in HOLD_NAMES
        for k, f in enumerate(LOOSE_FRAMES)}
PARTS = list(P.PARTS) + S.PARTS
BOW = {t: [] for t in TAGS.values()}
for n, *_ in PARTS:
    if n.startswith(("bow_", "arrow")):
        BOW[n.split(".", 1)[1]].append(n)
ALL_BOW = [n for names in BOW.values() for n in names]
LIGHTS = (LIGHT, "arrow_light", "ember")
LIT = {n for n, _b, _s, _z, _a, _r, mat, _h in PARTS if mat in LIGHTS}
EVERYTHING = [n for n, *_ in PARTS]
HEAD = P.HEAD

LEGS = D(thigh_L=(-14, 0, 0), shin_L=(10, 0, 0), thigh_R=(10, 0, 0), shin_R=(6, 0, 0))
BOW_ARM = D(upperarm_L=(-80, 0, -18), forearm_L=(-6, 0, 0))
RAISE = D(upperarm_L=(-165, 0, -14), forearm_L=(-10, 0, 0), upperarm_R=(-150, 0, 24),
          forearm_R=(-40, 0, 0))


def bones(d):
    return {k.replace("_L", ".L").replace("_R", ".R"): v for k, v in d.items()}


def mirrored(point):
    return (-point[0], point[1], point[2])


def hands(facing):
    # the bow hand and the draw hand: the left draws mirrored, the bow in the right hand
    return ("forearm.R", "forearm.L") if facing == "left" else ("forearm.L", "forearm.R")


def body(facing, base, frame):
    hold = HOLDS[HOLD_OF[facing]]
    twist = hold["twist"] * frame["open"] * (-1 if facing == "left" else 1)
    upper, fore = frame["seed"]
    arms = RAISE if hold.get("raised") else D(BOW_ARM, upperarm_R=upper, forearm_R=fore)
    if facing == "left":
        arms = {k.translate(str.maketrans("LR", "RL")): (v[0], -v[1], -v[2])
                for k, v in arms.items()}
    p = dict(base)
    p.update(bones(arms))
    lean = base.get("spine", (0, 0, 0))[0] + frame["lean"]
    p["spine"] = (lean, twist, 0)
    p["cape"] = (frame["cape"], 0, 0)
    # every facing keys the stretch (1 where none): a scale key holds until the next one
    bow_side, draw_side = ("R", "L") if facing == "left" else ("L", "R")
    for side, stretch in zip((bow_side, draw_side), hold["stretch"]):
        for bone in (f"upperarm.{side}", f"forearm.{side}"):
            p[bone] = ("stretch", stretch, *p[bone])
    return p


def reach(facing, frame, rise):
    hold = HOLDS[HOLD_OF[facing]]
    grip, _limb, ahead, nock = bow_of(hold, frame)
    if frame["fling"]:
        back, up = frame["fling"]
        nock = S.add(bow_of(hold, FULL)[3], S.mul(ahead, -back), (0, 0, up))
    lift = (0, 0, rise)
    bow_hand, draw_hand = hands(facing)
    side = mirrored if facing == "left" else (lambda v: v)
    return {bow_hand: side(S.add(grip, lift)), draw_hand: side(S.add(nock, lift))}


def bob(p):
    root = p.get("root", ("loc", 0, 0, 0))
    return root[3] if root[0] == "loc" else 0.0


STAND = P.pose(**LEGS)
WALKS = [p for _t, p in P.ACTIONS["walk"]][:6]
BASE = 64000
STEP = 4
ACTIONS, REACH, SHOTS = {}, {}, []
FACINGS = ("down", "up", "right", "left")
LOOSE = len(LOOSE_FRAMES)


def hidden(tag):
    return HEAD + [n for n in ALL_BOW if not n.endswith("." + tag)]


def glow(tag):
    # the light parts alone: the mask the warm halo grows from
    return sorted(set(hidden(tag)) | (set(EVERYTHING) - LIT))


# one action per facing: the loose strip, then the drawn walk (frame 0 stands at full draw,
# 1 to 6 stride on the walk's legs)
for fi, facing in enumerate(FACINGS):
    start = BASE + 200 * fi
    frames = LOOSE_FRAMES + [FULL] * 7
    bases = [STAND] * (LOOSE + 1) + WALKS
    keys = []
    for k, (frame, base) in enumerate(zip(frames, bases)):
        tick = start + STEP * k
        pose = P.pose()
        pose.update(base)
        pose = body(facing, pose, frame)
        for b, *_ in BONES:
            pose.setdefault(b, (0, 0, 0))
        REACH.setdefault(tick, {}).update(reach(facing, frame, bob(base)))
        keys.append((tick, pose))
    ACTIONS[f"bow_{facing}"] = keys
    ticks = [t for t, _ in keys]
    hold = HOLD_OF[facing]
    for level in (1, 2, 3):
        tags = [TAGS[(level, hold, LOOSE_FRAMES.index(f))] for f in frames]
        for shot, sl in (("bow", slice(0, LOOSE)), ("bow_walk", slice(LOOSE, None))):
            SHOTS.append((f"{shot}_l{level}_{facing}", f"bow_{facing}", facing, ticks[sl],
                          [hidden(t) for t in tags[sl]]))
            if level > 1:
                SHOTS.append((f"glow_{shot}_l{level}_{facing}", f"bow_{facing}", facing,
                              ticks[sl], [glow(t) for t in tags[sl]]))
