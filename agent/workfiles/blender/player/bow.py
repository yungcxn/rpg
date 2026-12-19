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
    strung(tag, "bow", level, grip, limb, ahead, nock, frame["bend"], frame["arrow"])
    return tag


def strung(tag, bone, level, grip, limb, ahead, nock, bend, arrow):
    for i in range(SEGMENTS * 2):
        t0 = -1 + i / SEGMENTS
        t1 = t0 + 1 / SEGMENTS
        a = limb_point(grip, limb, ahead, bend, t0)
        b = limb_point(grip, limb, ahead, bend, t1)
        mid = (t0 + t1) / 2
        r = 0.62 if abs(mid) < 0.8 else 0.5
        lit = level == 3 and abs(mid) > 0.12
        S.rod(f"bow_limb{i}.{tag}", bone, a, b, r, LIGHT if lit else "ivory")
        if level == 2 and 0.15 < abs(mid) < 0.9:
            # an ember vein on both broad faces of the limb: the one the view sees carries it
            for j, side in enumerate((-1, 1)):
                face = S.mul(S.unit(S.cross(limb, ahead)), VEIN_OUT * side)
                S.rod(f"bow_vein{i}_{j}.{tag}", bone, S.add(a, face), S.add(b, face), EMBER_R,
                      "ember")
    S.rod(f"bow_grip.{tag}", bone, S.add(grip, S.mul(limb, -1.0)), S.add(grip, limb), 0.8,
          "ivory_grip")
    string = LIGHT if level == 3 else "bow_string"
    for end in (-1, 1):
        S.rod(f"bow_string{end + 1}.{tag}", bone, limb_point(grip, limb, ahead, bend, end),
              nock, 0.28, string)
    if arrow:
        tip = S.add(grip, S.mul(ahead, ARROW_AHEAD))
        S.rod(f"arrow.{tag}", bone, nock, tip, 0.3,
              "arrow_light" if level == 3 else "arrow_shaft")
        S.rod(f"arrow_head.{tag}", bone, tip, S.add(tip, ahead), 0.55,
              "arrow_light" if level > 1 else "arrow_head", "cone")
        S.rod(f"arrow_fletch.{tag}", bone, nock, S.add(nock, ahead), 0.5,
              "arrow_light" if level == 3 else "arrow_fletch")


# the carry (kb/design/weapons.txt Ebur, the carry): braced, no arrow, a diagonal held in one
# hand (the drawn heads hide anything upright over the shoulders); it rides the hand bone, so
# it swings with the arm. Per facing the hand and the lean: facing down across the body (the
# upper tip in to the chest), facing up out beside the head, from a side in the near hand
# along the body (the upper tip behind, the lower ahead)
CARRY_GRIP = vec("CARRY_G", "4.1,-0.45,4.4")
CARRY_BRACE = 3.4


# per facing: the lean (out of upright, deg) and its way, the hand, the bow arm's upper arm and
# forearm (deg forward, the fist's height), the choke (px the bow rides up through the fist,
# so a tip clears the ground through the stride). The bow is built against the arm's lift
# forward, so it leans as told once held
def hold(facing, lean, way, hand, arm, fore, choke):
    k = facing.upper()
    return D(lean=vec(f"LEAN_{k}", str(lean))[0], way=way, hand=hand,
             arm=vec(f"ARM_{k}", str(arm))[0], fore=vec(f"FORE_{k}", str(fore))[0],
             choke=vec(f"CHOKE_{k}", str(choke))[0])


CARRY_HOLDS = {
    "down": hold("down", 38, "in", "L", -10, -60, 2.0),
    "up": hold("up", 50, "out", "L", -10, -60, 0),
    "right": hold("right", 62, "side", "R", -25, -60, 1.5),
    "left": hold("left", 62, "side", "L", -25, -60, 1.5),
}


def build_carry(level, facing):
    h = CARRY_HOLDS[facing]
    tag = f"c{level}_{facing}"
    sign = 1 if h["hand"] == "L" else -1
    across = (1, 0, 0)
    grip = (sign * CARRY_GRIP[0], CARRY_GRIP[1], CARRY_GRIP[2])
    if h["way"] == "side":
        limb = turn((0, 0, 1), across, -h["lean"])
        ahead = turn((0, -1, 0), across, -h["lean"])
    else:
        out = sign if h["way"] == "out" else -sign
        limb = turn((0, 0, 1), (0, 1, 0), out * h["lean"])
        ahead = turn((out, 0, 0), (0, 1, 0), out * h["lean"])
    lift = -(h["arm"] + h["fore"])
    limb, ahead = (turn(v, across, lift) for v in (limb, ahead))
    grip = S.add(grip, S.mul(limb, h["choke"]))
    nock = S.add(grip, S.mul(ahead, -CARRY_BRACE))
    strung(tag, f"hand.{h['hand']}", level, grip, limb, ahead, nock, 0.0, False)
    return tag


HOLD_NAMES = sorted(set(HOLD_OF.values()))
TAGS = {(level, h, k): build(level, h, k, f) for level in (1, 2, 3) for h in HOLD_NAMES
        for k, f in enumerate(LOOSE_FRAMES)}
CARRIES = {(level, facing): build_carry(level, facing) for level in (1, 2, 3)
           for facing in CARRY_HOLDS}
PARTS = list(P.PARTS) + S.PARTS
BOW = {t: [] for t in list(TAGS.values()) + list(CARRIES.values())}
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


# the carry per facing: the base idle, walk, run and flinch with the bow arm's swing damped
# (the bow's weight) and its fist lifted a little so the lower tip clears the ground
CARRY_BASE = 70000
# per part its first key, frames, ticks apart, the share of the bow arm's swing kept and the
# bow arm raised further forward from a side (deg: the run's low stance frames)
CARRY_PARTS = (("idle", P.IDLE, 2, 40, 0.5, 0), ("walk", P.WALK, 6, 8, 0.4, 0),
               ("hurt", P.HURT, 1, 0, 0.5, 0),
               ("run", P.RUN, 6, P.run_frame, 0.15, vec("RUN_RAISE", "12")[0]))


def carried(p, facing, share, raise_deg=0.0):
    h = CARRY_HOLDS[facing]
    side = h["hand"]
    q = dict(p)
    swing = p.get(f"upperarm.{side}", (0, 0, 0))
    # only the forward swing: swung back the bow would dip its lower tip into the ground
    q[f"upperarm.{side}"] = (h["arm"] - raise_deg + min(0.0, swing[0]) * share, 0, 0)
    q[f"forearm.{side}"] = (h["fore"], 0, 0)
    return q


# the roll (the drawn body, art/player.zig roll; the left is the right flipped): the bow alone
# drawn over it, turning with a tucked body on the pivot as the drawing tumbles; per frame
# the turn (deg forward) and the drawn ball's middle (cell px down, measured on the sheet;
# None standing)
ROLL = {
    "right": ((0, None), (20, None), (110, 23.8), (180, 20.3), (250, 22.4), (320, 23.5),
              (360, None), (360, None), (360, None)),
    "down": ((60, 18.6), (90, 18.8), (135, 20.9), (180, 22.3), (225, 22.9), (270, 24.7),
             (300, 24.8), (340, 21.0), (360, None)),
    "up": ((0, None), (45, 18.5), (90, 19.0), (135, 21.3), (180, 22.7), (225, 22.0),
           (270, 24.0), (315, 20.2), (360, None)),
}
TUCK = P.pose(spine=(35, 0, 0), neck=(20, 0, 0), thigh_L=(-90, 0, 0), thigh_R=(-90, 0, 0),
              shin_L=(110, 0, 0), shin_R=(110, 0, 0), cape=(10, 0, 0))
# tumbling, the bow fist hugs the ball's middle (ik): the grip turns with the drawing, it
# does not swing round it
ROLL_ARM = D(upperarm=(-50, 0, 0), forearm=(-70, 0, 0))
ROLL_FIST = vec("ROLL_FIST", "1.2,-2.0,1.0")


def roll(facing, side, start, keys):
    ticks = []
    sign = 1 if side == "L" else -1
    for i, (turn_deg, middle) in enumerate(ROLL[facing]):
        tick = start + 4 * i
        if middle is None:
            pose = carried(P.pose(), facing, 0.0)
        else:
            pose = dict(TUCK)
            pose.update({f"{b}.{side}": v for b, v in ROLL_ARM.items()})
            pose["pivot"] = (turn_deg % 360, 0, 0)
            height = P.GROUND[1] - middle
            pose["root"] = ("loc", 0, 0, max(0.0, height - 4.6))
            fist = (sign * ROLL_FIST[0], ROLL_FIST[1], height + ROLL_FIST[2])
            REACH.setdefault(tick, {})[f"forearm.{side}"] = fist
        for b, *_ in BONES:
            pose.setdefault(b, (0, 0, 0))
        keys.append((tick, pose))
        ticks.append(tick)
    alone = set(EVERYTHING)
    for level in (1, 2, 3):
        tag = CARRIES[(level, facing)]
        bow_only = sorted(alone - set(BOW[tag]))
        name = f"carry_roll_l{level}_{facing}"
        SHOTS.append((name, f"carry_{facing}", facing, ticks, bow_only))
        if level > 1:
            SHOTS.append((f"glow_{name}", f"carry_{facing}", facing, ticks,
                          sorted(set(bow_only) | (alone - LIT))))


for fi, facing in enumerate(FACINGS):
    side = CARRY_HOLDS[facing]["hand"]
    keys = []
    for pi, (part, at, frames, every, share, raise_deg) in enumerate(CARRY_PARTS):
        posed = dict(P.ACTIONS[part])
        ticks = [CARRY_BASE + 1000 * fi + 200 * pi + every * i for i in range(frames)]
        for tick, i in zip(ticks, range(frames)):
            lift = raise_deg if CARRY_HOLDS[facing]["way"] == "side" else 0.0
            pose = carried(posed[at + every * i], facing, share, lift)
            for b, *_ in BONES:
                pose.setdefault(b, (0, 0, 0))
            keys.append((tick, pose))
        for level in (1, 2, 3):
            tag = CARRIES[(level, facing)]
            name = f"carry_{part}_l{level}_{facing}"
            SHOTS.append((name, f"carry_{facing}", facing, ticks, hidden(tag)))
            if level > 1:
                SHOTS.append((f"glow_{name}", f"carry_{facing}", facing, ticks, glow(tag)))
    if facing != "left":
        roll(facing, side, CARRY_BASE + 1000 * fi + 200 * len(CARRY_PARTS), keys)
    ACTIONS[f"carry_{facing}"] = keys
