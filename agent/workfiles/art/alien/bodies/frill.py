# frill.py: the open feelers of set c with skin between them, as rows
import math
def fan(cx, cy, x0, x1, y0, y1, ribs, dip, w0=1.1, tip=2.6):
    """ribs: (angle deg from +x counterclockwise as seen, radius)"""
    ribs = sorted(ribs); rows = []
    for y in range(y0, y1 + 1):
        r = ''
        for x in range(x0, x1 + 1):
            dx, dy = x - cx, (cy - y); d = math.hypot(dx, dy); a = math.degrees(math.atan2(dy, dx)) % 360; c = '.'
            for (a0, r0), (a1, r1) in zip(ribs, ribs[1:]):
                if a0 <= a <= a1:
                    t = (a - a0) / (a1 - a0); e = r0 + (r1 - r0) * t - dip * math.sin(math.pi * t)
                    if d <= e: c = 'w'
            for a0, r0 in ribs:
                A = math.radians(a0); along = dx * math.cos(A) + dy * math.sin(A); off = abs(-dx * math.sin(A) + dy * math.cos(A))
                if 0 <= along <= r0 and off <= w0 * (1 - .45 * along / r0): c = 'p' if along < r0 - tip else '1'
            r += c
        rows.append(r)
    return rows
def left(rows): return rows
import sys
if __name__ == '__main__':
    out = []
    out.append('= c2_down feelers at 16 17 on body z 0 move lag sym -'); out += [r.replace('1', 'p') for r in fan(29, 30, 16, 31, 17, 36, [(200, 11), (174, 12.5), (146, 12.5)], 3.5)]
    out.append('= c3_down feelers at 15 14 on body z 0 move lag sym -'); out += fan(30.5, 29.5, 15, 31, 14, 36, [(188, 13.2), (163, 13.8), (138, 14), (113, 13)], 3)
    out.append('= c2_right feelers at 10 14 on head z 0 move lag'); out += [r.replace('1', 'p') for r in fan(28, 28, 10, 30, 14, 38, [(212, 14), (186, 15), (158, 14)], 3.5)]
    out.append('= c3_right feelers at 10 10 on head z 0 move lag'); out += fan(28, 27, 10, 30, 10, 36, [(200, 15.5), (174, 16), (148, 15.5), (122, 13)], 3)
    print('\n'.join(out))
