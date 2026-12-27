exec(open(__import__("os").path.dirname(__import__("os").path.abspath(__file__)) + "/head.inc").read())
t = tube("trunk", [M(316, 470), M(312, 380), M(306, 310), M(300, 250)], 56, 36, "bark", seed=2, flare=.5)
for i, (c, r) in enumerate((([M(290, 400, -10), M(230, 420, -18), M(150, 438, -10)], 20), ([M(340, 400, -10), M(410, 420, -18), M(500, 438, -10)], 20))):
    tube(f"root{i}", c, r, 4, "bark_root", seed=20 + i, power=.7, flat=.75, gnarl=.12, taper=(30, 1.0))
PARTS.append(("ground", "root", "sphere", (420, 160, 60), M(320, 482, 60), (0, 0, 0), "moss_ground", None))
live = tube("live", [M(300, 280, -6), M(256, 232, -10), M(190, 206, -14), M(120, 200, -16), M(40, 214, -18)], 27, 4, "bark", seed=30, sink=4, gnarl=.1, taper=(16, 2.0))
lead = tube("lead", [M(302, 280, 0), M(298, 210, -4), M(286, 160, -6), M(290, 110, -8), M(280, 66, -8)], 25, 3, "bark", seed=31, gnarl=.1, taper=(16, 2.0))
# the lost half: a square shoulder bolted on, a furnace behind bars in the trunk, a limb of plates
for k, (y0, y1, r) in enumerate(((274, 286, 45), (356, 368, 55))):
    band(f"hoop{k}", t, length(t) - (y1 - 250), length(t) - (y0 - 250), r)
face = surface_depth(WOOD[0], M(312, 320))
box("grate_back", M(312, 320, face + 2), (23, 5, 26), "furnace_iron")
box("grate_fire", M(312, 322, face - 5), (18, 3, 20), "furnace_fire")
for k in range(4):
    rod(f"grate_bar{k}", M(299 + 9 * k, 299, face - 11), M(299 + 9 * k, 341, face - 11), 2.0, "furnace_iron")
box("shoulder", M(352, 236, -34), (33, 20, 24), "plate_furnace", rot=(0, -8, 0))
box("shoulder_rim", M(352, 257, -38), (36, 21, 4.5), "furnace_iron", rot=(0, -8, 0))
for k in range(4):
    blob(f"shoulder_bolt{k}", M(328 + 16 * k, 259 - 2.2 * k, -60), 2.2, "furnace_slot")
limb = tube("limb", [M(366, 236, -30), M(420, 218, -30), M(480, 208, -30), M(545, 212, -28), M(606, 200, -28)], 18, 7, "plate_furnace", bark=0, segs=24)
for k, s in enumerate((36, 88, 140, 188, 232)):
    r = 18 - 11 * s / length(limb)
    tube(f"joint{k}", [at_s(limb, s - 5)[0], at_s(limb, s)[0], at_s(limb, s + 5)[0]], r + 3, r + 3, "furnace_iron", bark=0, segs=24)
for k in range(2):
    tube(f"hose{k}", [M(338 + 8 * k, 334, -46), M(392, 286 + 8 * k, -52), M(450, 238 + 8 * k, -46), M(530, 232 + 6 * k, -40)], 2.4, 2, "cable_pink" if k else "cable", bark=0, segs=8)
pipe("ex0", [M(334, 226, -10), M(338, 176, -10), M(332, 128, -10)], 7.5)
pipe("ex1", [M(360, 222, -14), M(366, 188, -14), M(362, 152, -14)], 6.5)
node("body_2", "cyborg", lead, length(lead) * .7); node("body_3", "cyborg", lead, length(lead) - 2, prev="body_2")
T = [("saber", 228, [(220, 176), (228, 148), (216, 108)], 8, -1), ("staff", 160, [(148, 170), (128, 148), (132, 108)], 7, -1), ("umbrella", 92, [(84, 170), (66, 150), (64, 112)], 6, -1),
     ("fork", 206, [(200, 250), (176, 274), (180, 322)], 7, -1), ("pipe", 128, [(118, 240), (126, 272), (108, 318)], 6, -1)]
for n, x, w, r, side in T:
    twig(n, live, [(x, 206)] + w, r, side=side)
L = length(live)
node("fangs_2", "cyborg", live, L - 44); node("fangs_3", "cyborg", live, L - 2, prev="fangs_2"); spur("fangs", live, L - 24, -1, 9)
T = [("buster", 414, [(418, 182), (436, 154), (430, 116)], 7, 1), ("punch", 482, [(490, 170), (486, 142), (500, 106)], 6.5, 1), ("iron", 552, [(560, 176), (580, 152), (578, 114)], 6, 1),
     ("wheel", 440, [(444, 256), (468, 284), (464, 330)], 7, -1), ("thrower", 512, [(518, 250), (512, 282), (530, 324)], 6, 1), ("drill", 578, [(584, 240), (608, 266), (606, 312)], 5, -1)]
for n, x, w, r, side in T:
    q, _ = at_s(limb, nearest_s(limb, x, 210))
    tube(f"socket_{n}", [q, M(w[0][0], (w[0][1] + 210) / 2, -30)], r + 3, r + 2, "furnace_iron", bark=0, segs=20)
    twig(n, limb, [(x, 210)] + w, r, side=side)
mass("crown0", 236, 56, 34, 34, "leaf", 610, clumps=4, start=M(288, 124, 4))
mass("crown1", 34, 178, 24, 30, "leaf_deep", 612, clumps=3, start=M(56, 212, 0))
mass("crown2", 262, 128, 22, 34, "leaf_deep", 614, clumps=3, start=M(290, 170, 4))
mass("crown3", 176, 172, 20, 34, "leaf_deep", 616, clumps=3, start=M(184, 206, 0))
mass("crown4", 318, 84, 22, 34, "leaf", 618, clumps=3, start=M(292, 118, 4))
emit_foliage()
finish(globals())
