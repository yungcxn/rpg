# Low, the user's base: f1 f2 f3 of r5_spider/sets.py, copied. python3 base.py proves the copy draws the same px
from spider import SETS, figure, glyph, level

IDLE = dict(give=(0, 1, 0, 1), tip=(1, None))
U, S, BURN = ("u", "w"), ("w", "w"), ("o", "u")


def new(name, **more):
    level(name, **{**IDLE, **more})


def same(tones):
    return [[tones] * 4] * 4


new("f1", wide=[(1, 1)] * 4, skin=same(U), far=same(S),
    coat=("wuuo", (-0.3, 0.3, 0.8)), under=(3, 2, 1, 0), over=(),
    down=dict(
        legs=[[(35, 42), (37, 43), (37, 46)], [(35, 41), (41, 41), (42, 45)],
              [(35, 39), (40, 37), (43, 41)], [(35, 37), (39, 32), (43, 35)]],
        belly=(31.5, 37.5, 5, 3.2),
        head=(28, 39, ".uuuuuw. uouuuuww uusuusww wuskksww .ewkkwe. ..e..e..")),
    right=dict(
        far=[[(38, 38), (41, 34), (44, 42)], [(35, 37), (37, 33), (39, 40)],
             [(28, 37), (26, 33), (24, 40)], [(25, 38), (21, 34), (18, 41)]],
        belly=(26.5, 38.4, 5.8, 3),
        head=(32, 38, ".uuuuw.. uuouuusw uuuuuuus wwuuuuww ..kkwwek ......ke"),
        near=[[(37, 42), (40, 42), (42, 46)], [(34, 42), (36, 44), (36, 46)],
              [(31, 42), (29, 43), (28, 46)], [(29, 42), (22, 42), (21, 46)]]))
new("f2", wide=[(2, 2, 1)] * 4, skin=same(U), far=same(S), dip=(3, "w", "w"),
    bands={n: ((1, 0, 0.5, BURN),) for n in range(4)}, coat=("kwuo", (-0.35, 0.25, 0.9)),
    down=dict(
        legs=[[(35, 42), (38, 40), (40, 43), (39, 46)],
              [(36, 40), (42, 38), (44, 41), (44, 45)],
              [(36, 38), (43, 34), (47, 37), (47, 42)],
              [(35, 36), (41, 29), (46, 30), (47, 34)]],
        belly=(31.5, 34.5, 7.2, 4.4, 2.0, 0, (9, 0.45)),
        ruff=(),
        head=(27, 36, "..uuuuuu.. .uouuuuww. uuouuuuuww uusuuuusww wuuskksuww .wuwkkwww. .keekkeek. ..ek..ke..")),
    right=dict(
        far=[[(38, 36), (43, 32), (47, 35), (48, 42)],
             [(36, 35), (39, 30), (42, 34), (41, 42)],
             [(31, 35), (27, 30), (24, 34), (24, 42)],
             [(30, 35), (19, 31), (15, 35), (15, 41)]],
        belly=(25, 35, 8.2, 4.4, 2.0, 0, (9, 0.4)),
        ruff=(),
        head=(32, 34, "..uuuuw... .uuouuuww. uuouuuuusw wuuuuuuuus wwuuuuuuuw .kkkkwuuww .....keeek ......kkek"),
        near=[[(38, 41), (43, 39), (46, 42), (46, 46)],
              [(36, 41), (39, 41), (39, 43), (38, 46)],
              [(34, 41), (29, 38), (27, 42), (27, 46)],
              [(33, 40), (24, 37), (19, 41), (18, 46)]]))

level("f3", like="b3")

if __name__ == "__main__":
    for l in "123":
        for f in ("down", "right"):
            old = glyph.load("r5_spider", f"f_{f}_{l}")
            new = [figure(SETS["f" + l], f, i) for i in range(8)]
            print(f, l, "px differ", sum(p != q for a, b in zip(old, new) for r, t in zip(a, b) for p, q in zip(r, t)))
