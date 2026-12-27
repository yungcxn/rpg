exec(open(__import__("os").path.dirname(__import__("os").path.abspath(__file__)) + "/head.inc").read())
main = tube("main", [M(330, -6, 0), M(328, 40, 0), M(322, 100, -4), M(326, 170, -8), M(320, 250, -8), M(330, 330, -8), M(318, 410, -8), M(330, 500, -8)], 74, 5, "bark", seed=40, flare=0.45, power=.42, gnarl=.04, taper=(20, 2.0))
# a giant's arm of the old world: its fist still holds the root
arm = tube("giant", [M(84, 520, 44), M(160, 440, 40), M(256, 326, 36)], 54, 38, "plate_furnace", bark=0, segs=48)
A = length(arm)
for k, s in enumerate((18, 92, 166)):
    tube(f"giant_ring{k}", [at_s(arm, s)[0], at_s(arm, s + 7)[0], at_s(arm, s + 14)[0]], 57 - k * 5, 56 - k * 5, "furnace_iron", bark=0, segs=48)
for k in range(3):
    a, b = at_s(arm, 118)[0], at_s(arm, 158)[0]
    off = (-15 + 15 * k, -47 + abs(k - 1) * 4, 11 - 11 * k)
    tube(f"giant_slot{k}", [add(a, off), add(b, off)], 3.2, 3.2, "furnace_fire", bark=0, segs=12)
tube("wrist", [M(236, 350, 38), M(268, 312, 32), M(292, 284, 24)], 33, 31, "furnace_iron", bark=0, segs=40)
for k in range(3):
    w0 = M(240 + 14 * k, 345 - 16 * k, 36 - 4 * k)
    tube(f"wrist_ring{k}", [w0, add(w0, (5, -1, 6))], 36, 36, "plate_furnace", bark=0, segs=40)
box("palm", M(306, 268, 34), (40, 18, 44), "plate_furnace", rot=(0, 40, 0))
for k in range(4):
    y = 226 + 21 * k
    f = tube(f"finger{k}", [M(362 + 3 * (k % 2), y - 4, 26), M(372, y - 2, -14), M(352, y, -44), M(318, y + 3, -52), M(290, y + 6, -40)], 12, 9.5, "plate_furnace", bark=0, segs=24)
    tube(f"knuckle{k}", [at_s(f, 50)[0], at_s(f, 55)[0], at_s(f, 60)[0]], 13.4, 13.2, "furnace_iron", bark=0, segs=24)
tube("thumb", [M(268, 306, -10), M(270, 268, -46), M(292, 232, -58), M(312, 212, -56)], 13, 10, "plate_furnace", bark=0, segs=24)
pipe("gex0", [M(112, 462, 10), M(84, 420, 8), M(82, 382, 8)], 12)
pipe("gex1", [M(160, 418, 4), M(132, 382, 4), M(130, 346, 4)], 10)
le = tube("left", [M(300, 84, -10), M(236, 118, -20), M(160, 152, -24), M(108, 206, -24), M(60, 290, -24), M(30, 360, -22)], 20, 4, "bark", seed=41, sink=4, gnarl=.08, taper=(18, 2.0))
ri = tube("right", [M(346, 84, -10), M(420, 116, -20), M(492, 156, -24), M(540, 220, -24), M(560, 310, -24), M(604, 400, -22)], 20, 4, "bark", seed=42, sink=4, gnarl=.08, taper=(18, 2.0))
low = tube("low", [M(330, 344, -8), M(384, 366, -18), M(412, 392, -22), M(424, 420, -22)], 13, 4, "bark", seed=43, sink=4, gnarl=.08, taper=(18, 2.0))
node("body_2", "cyborg", main, length(main) - 62); node("body_3", "cyborg", main, length(main) - 4, prev="body_2")
T = [("saber", le, (222, 126), [(206, 92), (176, 74), (142, 76)], 1), ("buster", le, (150, 160), [(118, 142), (82, 142), (52, 128)], -1), ("punch", le, (112, 204), [(148, 226), (160, 262), (150, 316)], 1),
     ("staff", le, (74, 266), [(42, 256), (22, 232), (26, 196)], 1),
     ("iron", main, (322, 420), [(284, 430), (262, 460), (266, 516)], -1), ("wheel", low, (400, 376), [(432, 360), (466, 366), (500, 350)], 1),
     ("umbrella", ri, (428, 122), [(450, 90), (480, 76), (516, 80)], 1), ("thrower", ri, (506, 172), [(540, 156), (572, 158), (606, 140)], 1), ("pipe", ri, (534, 208), [(496, 232), (480, 268), (488, 322)], -1),
     ("drill", ri, (554, 280), [(590, 270), (612, 246), (608, 208)], 0)]
for n, h, a, w, side in T:
    twig(n, h, [a] + w, 7, side=side)
sp = tube("sp2_drill", [M(600, 262, -28), M(612, 268, -30), M(622, 264, -30)], 2.4, 1.2, "bark", seed=9)
rod("cord_drill", M(621, 264, -31), M(621, 272, -31), .6, "rope"); sign("drill", 621, 272)
for n, h in (("fangs", le), ("fork", ri), ):
    H = length(h)
    node(f"{n}_2", "cyborg", h, H - 48); node(f"{n}_3", "cyborg", h, H - 2, prev=f"{n}_2"); spur(n, h, H - 26, 1 if n == "fangs" else -1, 8)
for k, way in enumerate((((318, 380), (270, 372), (226, 400), (204, 452), (214, 500)), ((250, 384), (212, 366), (176, 372), (150, 404)))):
    tube(f"over{k}", [M(x, y, -34 if i else -12) for i, (x, y) in enumerate(way)], 6 - 2 * k, 1.4, "bark", seed=50 + k, gnarl=.12, taper=(12, .8), collar=0.0)
finish(globals())
