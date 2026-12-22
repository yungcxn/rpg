# the shared part of the cyborg's arsenal poses (agent/tool/px/form/cyborg_arsenal.zig): a group
# file <group>.py lists POSES {name: [pose, ..]}, each pose a dict of bone angles as in kits.py
# (K.SET, K.DASH, K.PUNCH .. to start from), then: globals().update(B.shots(POSES))
# bare: names also rendered without the machine arm as bare_<name>; arm: the arm alone, arm_<name>
# rendered by: zig build px -Darsenal=<group> -- kitframes arsenal_<group>

import importlib.util
import os

_here = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("ideas", os.path.join(_here, "..", "ideas.py"))
I = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(I)
K, D = I.K, I.D

STEP = 10


def shots(poses, bare=(), arm=()):
    actions, out = {}, []
    for n, (name, frames) in enumerate(poses.items()):
        base = 80000 + 1000 * n
        ticks = [base + STEP * i for i in range(len(frames))]
        actions[name] = [(t, K.pose(**f)) for t, f in zip(ticks, frames)]
        out.append((name, name, "right", ticks, list(I.HEAD)))
        if name in bare:
            out.append(("bare_" + name, name, "right", ticks, list(I.HEAD) + I.ARM))
        if name in arm:
            out.append(("arm_" + name, name, "right", ticks, list(I.HEAD) + I.REST))
    keep = ("CELL", "GROUND", "TILT", "PARTS", "BONES", "MARKS")
    return dict({k: getattr(I, k) for k in keep}, ACTIONS=actions, SHOTS=out)
