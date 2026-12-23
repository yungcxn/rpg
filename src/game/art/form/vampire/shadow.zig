//! the vampire's Shadow as drawn, through a pen as ink.zig's fx (frames of two ticks)

// the shared night: motes, pools, the shadow running over the ground, the jaw, the splashes; the
// coat wings and their crescent in shadow/wings.zig, the dive, the beast and its hole in
// shadow/abyss.zig; the mockups drew him from the side; `View` names the way he faces

const std = @import("std");
const palette = @import("palette");
const vampire_ink = @import("ink.zig");
const swarm = @import("swarm.zig");
const trig = @import("engine:trig.zig");

const float = vampire_ink.float;
const noise = vampire_ink.noise;
const tau = std.math.tau;

/// side: facing right (left is the pen's mirror), front: toward the viewer (down the screen),
/// back: away (up)
pub const View = enum { side, front, back };

/// a pose or shape's step `ahead` along the way he faces and `across` it, on the screen
pub fn turned(view: View, ahead: f64, across: f64) [2]f64 {
    return switch (view) {
        .side => .{ ahead, across },
        .front => .{ across, ahead },
        .back => .{ across, -ahead },
    };
}

/// the remainder of a positive or negative `v` by a positive `by`, 0 up to `by`
pub fn wrapped(v: f64, by: f64) f64 {
    return v - @floor(v / by) * by;
}

/// a filled ellipse, `keep` of it kept by the dither (1 all)
pub fn oval(
    pen: anytype,
    cx: f64,
    cy: f64,
    rx: f64,
    ry: f64,
    color: palette.Color,
    keep: f64,
) void {
    if (rx <= 0 or ry <= 0) return;
    var y = @floor(cy - ry - 1);
    while (y <= cy + ry + 1) : (y += 1) {
        var x = @floor(cx - rx - 1);
        while (x <= cx + rx + 1) : (x += 1) {
            const dx = (x - cx) / rx;
            const dy = (y - cy) / ry;
            if (dx * dx + dy * dy > 1) continue;
            if (keep >= 1 or pen.kept(x, y, keep)) pen.put(x, y, color);
        }
    }
}

/// a spark: a dot of light in a hoop
fn twinkle(pen: anytype, x: f64, y: f64, color: palette.Color) void {
    pen.put(x - 1, y, color);
    pen.put(x + 1, y, color);
    pen.put(x, y - 1, color);
    pen.put(x, y + 1, color);
    pen.put(x, y, .snow);
}

/// a soft ground shadow under what is in the air
pub fn shade(pen: anytype, cx: f64, ground: f64, half: f64) void {
    var x = -half;
    while (x <= half) : (x += 1) {
        if (pen.kept(cx + x, ground + 1, 0.6)) pen.put(cx + x, ground + 1, .navy);
        const inner = @abs(x) < half - 2;
        if (inner and pen.kept(cx + x, ground + 2, 0.3)) pen.put(cx + x, ground + 2, .navy);
    }
}

/// motes of night lifting off a patch of ground and drifting up into the sky, fading
pub fn motes(
    pen: anytype,
    cx: f64,
    ground: f64,
    rx: f64,
    t: usize,
    count: usize,
    seed: usize,
) void {
    for (0..count) |k| {
        // a mote lives 18 to 24 frames by its place (constant periods: no divide)
        const at = t + k * 7 + seed;
        const life = 18 + k % 7;
        const round, const age = switch (k % 7) {
            inline 0...6 => |extra| .{ at / (18 + extra), at % (18 + extra) },
            else => unreachable,
        };
        const sway = trig.sin(float(age) * 0.4 + float(k)) * 1.5;
        const x = cx + (noise(k, round + seed) - 0.5) * 2 * rx + sway;
        const y = ground - float(age) * (1.2 + noise(k + 3, round) * 1.4);
        const keep = 1 - float(age) / float(life);
        if (!pen.kept(x, y, keep + 0.2)) continue;
        const color: palette.Color = switch (age) {
            0...4 => .purple,
            5...10 => .navy,
            else => .ink,
        };
        pen.put(x, y, color);
        if (k % 4 == 0 and age < 8) pen.put(x, y + 1, .navy);
    }
}

/// a pool of night on the ground: an inked dark oval, a purple rim dithered at its edge, a
/// ring rippling out now and then, motes lifting off it
pub fn pool(pen: anytype, cx: f64, ground: f64, rx: f64, t: usize) void {
    if (rx < 1) return;
    const ry = @max(1.5, rx * 0.3);
    oval(pen, cx, ground, rx + 1, ry + 0.6, .purple, 0.45);
    oval(pen, cx, ground, rx, ry, .navy, 1);
    oval(pen, cx, ground, rx * 0.75, ry * 0.7, .ink, 1);
    const ripple = float(t % 10) / 10;
    const wide = 0.4 + ripple * 0.5;
    if (rx > 6) {
        vampire_ink.loop(pen, cx, ground, rx * wide, ry * wide, .purple, 4, float(t) * 0.1);
    }
    for (0..3) |k| {
        const life = (t + k * 5) % 14;
        const x = cx + (noise(k, t / 14) - 0.5) * rx * 1.4;
        pen.put(x, ground - 1 - float(life) * 0.8, if (life < 7) .purple else .navy);
    }
}

/// a pool eating its ground: a ragged dark edge that keeps spreading, grass flecks at its rim
/// dragged in and darkened, motes streaming up into the sky
pub fn hungry_pool(pen: anytype, cx: f64, ground: f64, rx: f64, t: usize) void {
    if (rx < 1) return;
    pool(pen, cx, ground + 1, rx, t);
    const ry = @max(1.5, rx * 0.3);
    for (0..24) |k| {
        const a = float(k) / 24 * tau;
        const bite = noise(k, t / 3) * 3;
        const x = cx + trig.cos(a) * (rx + 1 + bite);
        const y = ground + 1 + trig.sin(a) * (ry + 0.6 + bite * 0.3);
        pen.put(x, y, if ((k + t) % 3 == 0) .purple else .navy);
    }
    for (0..8) |k| {
        const age = (t + k * 4) % 10;
        const a = float(k) / 8 * tau + 0.4;
        const d = rx + 8 - float(age) * 0.9;
        const color: palette.Color = switch (age) {
            0...3 => .lime,
            4...6 => .green,
            else => .navy,
        };
        const y = ground + 1 + trig.sin(a) * d * 0.3 - float(age % 3);
        pen.put(cx + trig.cos(a) * d, y, color);
    }
    motes(pen, cx, ground, rx * 0.8, t, @intFromFloat(@min(28, 6 + rx * 0.6)), 31);
}

/// his shadow running along the ground from `tail` to its front at `head`: a band of night swelling
/// from a thread to a round front, navy at its edges and rimmed purple where it leads, flecks
/// thrown off it (points on the ground line); `broad` px either side at its front as seen down the
/// screen
pub fn streak(pen: anytype, tail: [2]f64, head: [2]f64, broad: f64, t: usize) void {
    const run = [2]f64{ head[0] - tail[0], head[1] - tail[1] };
    const steep = @abs(run[1]) > @abs(run[0]);
    const long: usize = if (steep) 1 else 0;
    // the ground lies flat: a band down the screen shows its whole width, one across it less
    const widest: f64 = if (steep) broad else broad * 0.75;
    const px: usize = @intFromFloat(@round(@abs(run[long])));
    const onward: f64 = if (run[long] > 0) 1 else -1;
    for (0..px + 1) |k| {
        const u = float(k) / @max(1, float(px));
        const nose = float(px - k);
        const round = if (nose < widest) @sqrt(1 - square((widest - nose) / (widest + 1))) else 1;
        const half = (0.5 + (widest - 0.5) * u) * round;
        const waver = trig.sin(float(k) * 0.35 - float(t) * 0.9) * 0.6 * u;
        const middle = tail[1 - long] + run[1 - long] * u + waver;
        const along = tail[long] + onward * float(k);
        var off = -@round(half);
        while (off <= half) : (off += 1) {
            const edge = @abs(off) > half - 1;
            const rim = edge and u > 0.7;
            const inner: palette.Color = if (edge) .navy else .ink;
            const color: palette.Color = if (rim) .purple else inner;
            const x = if (steep) middle + off else along;
            const y = if (steep) along else middle + off;
            if (u < 0.35 and !pen.kept(x, y, 0.35 + u * 1.8)) continue;
            pen.put(x, y, color);
        }
    }
    // not away yet its flecks spring out ahead
    const len = trig.hypot(run[0], run[1]);
    const way: [2]f64 = if (len > 0) .{ run[0] / len, run[1] / len } else .{ -1, 0 };
    for (0..4) |k| {
        const age = (t + k * 3) % 6;
        const back = float(age) * 2;
        const x = head[0] - way[0] * back;
        const y = head[1] - way[1] * back;
        pen.put(x, y - 1 - float(age), if (age < 3) .purple else .navy);
    }
}

fn square(v: f64) f64 {
    return v * v;
}

/// a jaw of night snapping up out of the ground round a mob's legs: two fanged arcs closing,
/// ink with a purple rim, snow fangs, `half` px either side; `bite` 0 open .. 1 shut
pub fn jaw(pen: anytype, x: f64, ground: f64, half: f64, bite: f64, t: usize) void {
    const gap = half * (1 - bite) + 2;
    for (0..2) |side| {
        const upper = side == 0;
        var dx: f64 = -half;
        while (dx <= half) : (dx += 1) {
            const arc = (1 - (dx / half) * (dx / half)) * gap;
            const y = ground - 2 - arc * 0.6 + (if (upper) -arc * 0.4 else 0);
            const px = x + dx * (if (upper) @as(f64, -1) else 1) * 0.95;
            pen.put(px, y, .ink);
            pen.put(px, y + 1, if (pen.kept(px, y + 1, 0.6)) .navy else .ink);
            pen.put(px, y - 1, .purple);
            const fang = wrapped(dx + float(side) * 2, 4) < 1;
            if (fang) pen.put(px, y + (if (upper) @as(f64, 2) else -2), .snow);
        }
    }
    if (bite > 0.9 and t % 2 == 0) pen.put(x, ground - 4, .snow);
}

/// the teeth of the held pool standing round a sunk mob's legs, chewing in turn
pub fn held_teeth(pen: anytype, x: f64, ground: f64, t: usize) void {
    for (0..6) |k| {
        const dx = (float(k) - 2.5) * 3.4;
        const up = 2 + float((k + t / 3) % 3);
        pen.put(x + dx, ground + 1 - up, .ink);
        pen.put(x + dx, ground - up, .snow);
    }
}

/// the charge before a heavy, `u` of it done: the ground darkening under the feet into a small
/// pool, motes drawn to the hand, purple sparks off it
pub fn heavy_charge(pen: anytype, cx: f64, ground: f64, hand: [2]f64, t: usize, u: f64) void {
    oval(pen, cx, ground + 1, 5 + 8 * u, 1.5 + 2 * u, .ink, 0.3 + 0.4 * u);
    for (0..@as(usize, @intFromFloat(6 + u * 10))) |k| {
        const life = (t + k * 3) % 8;
        const a = noise(k, (t + k * 3) / 8) * tau;
        const r = 22 * (1 - float(life) / 8) + 2;
        const color: palette.Color = if (k % 3 == 0) .purple else .navy;
        pen.put(hand[0] + trig.cos(a) * r, hand[1] + trig.sin(a) * r * 0.6, color);
    }
    if (t % 3 == 0) twinkle(pen, hand[0] + 2, hand[1] - 3, .purple);
}

/// the ring as a charge comes full (or a stage up): snow, thrown open round his shoulders
pub fn full_ring(pen: anytype, at: [2]f64, age: usize) void {
    if (age > 1) return;
    const wide = 6 + float(age) * 5;
    vampire_ink.loop(pen, at[0], at[1] - 4, wide, 4 + float(age) * 3, .snow, 0, 0);
}

/// an ink burst where shadow strikes: a ragged blot growing, purple flecks flung, smoke
pub fn ink_burst(pen: anytype, x: f64, y: f64, age: usize, seed: usize) void {
    if (age > 9) return;
    const t = float(age);
    vampire_ink.murk(pen, x, y, 3 + t * 1.3, 2 + t * 0.9, 0.95 - t * 0.09, float(seed));
    for (0..8) |k| {
        const a = noise(k, seed) * tau;
        const v = 1.2 + noise(k + 2, seed) * 1.5;
        const color: palette.Color = if (k % 2 == 0) .purple else .ink;
        pen.put(x + trig.cos(a) * v * t, y + trig.sin(a) * v * t * 0.7 + 0.1 * t * t, color);
    }
}

/// shadow clouds (round 7: "smaller particles not baked to the player"): specks and little
/// puffs of night born loose in the air behind and above him, each at its own spot, rising and
/// drifting back as they fade, more as the charge grows; at the stroke they are swept ahead
/// into the throw and thin out (`swept`: frames since)
pub fn clouds(
    pen: anytype,
    view: View,
    cx: f64,
    ground: f64,
    charge: f64,
    swept: ?usize,
    t: usize,
) void {
    const count: usize = @intFromFloat(@round(charge * 26));
    for (0..count) |k| {
        const at = t + k * 5;
        const life = 12 + k % 6;
        const round, const age = switch (k % 6) {
            inline 0...5 => |extra| .{ at / (12 + extra), at % (12 + extra) },
            else => unreachable,
        };
        const u = float(age) / float(life);
        var place = born(view, noise(k, round), noise(k + 11, round), float(age));
        place = .{ cx + place[0], ground + place[1] };
        var keep = 1 - u * 0.8;
        if (swept) |a| {
            const s = float(a);
            const rush = turned(view, s * s * 0.9 + s * 2, 0);
            place[0] += rush[0];
            place[1] += rush[1] + (ground - 14 - place[1]) * @min(1, s / 5);
            keep *= 1 - std.math.clamp(s / 6, 0, 1);
        }
        if (keep <= 0.05 or !pen.kept(float(k), float(round), keep + 0.1)) continue;
        const x, const y = place;
        if (k % 4 == 0 and u < 0.5) {
            swarm.puff(pen, x, y, 1 + @as(usize, @intFromBool(u > 0.25)));
            continue;
        }
        const shades = [_]palette.Color{ .purple, .navy, .ink };
        const color = shades[@as(usize, @intFromBool(u >= 0.3)) + @intFromBool(u >= 0.65)];
        pen.put(x, y, color);
        if (k % 3 == 0 and u < 0.6) pen.put(x + 1, y, .ink);
    }
}

// where a cloud hangs off his feet: behind him from the side, over both shoulders from the
// front and from behind
fn born(view: View, a: f64, b: f64, age: f64) [2]f64 {
    const y = -3 - b * 30 - age * 0.5;
    if (view == .side) return .{ -6 - a * 34 - age * 0.35, y };
    const side: f64 = if (a < 0.5) -1 else 1;
    const out = 4 + @abs(a - 0.5) * 52 + age * 0.35;
    return .{ side * out, if (view == .front) y - 4 else y + 6 };
}

/// liquid night thrown up where something breaks the ground: a crown of spikes round the rim, a
/// jet rising in the middle and breaking into drops, drops flying out and falling, ripple rings
/// on the ground
pub fn splash(pen: anytype, x: f64, ground: f64, age: usize, seed: usize, size: f64) void {
    if (age > 16) return;
    const a = float(age);
    if (age < 7) for (0..12) |k| {
        const ang = float(k) / 12 * tau + noise(k, seed) * 0.4;
        const lean = trig.cos(ang) * 0.35;
        const rim = [2]f64{
            x + trig.cos(ang) * 8 * size,
            ground + 1 + trig.sin(ang) * 2.2 * size,
        };
        const tall = trig.sin(std.math.pi * a / 7) * (5 + noise(k + 5, seed) * 6) * size;
        var d: f64 = 0;
        while (d < tall) : (d += 1) {
            pen.put(rim[0] + lean * d, rim[1] - d, if (d + 1 >= tall) .purple else .ink);
        }
    };
    if (age >= 2 and age < 11) {
        const rise = trig.sin(std.math.pi * (a - 2) / 9) * 15 * size;
        var d: f64 = 0;
        while (d < rise) : (d += 1) {
            pen.put(x, ground - d, if (d + 2 >= rise) .purple else .ink);
            if (d < rise * 0.6) pen.put(x + 1, ground - d, .navy);
        }
        if (age > 6) for (0..3) |k| {
            pen.put(x + float(k) - 1, ground - rise - 2 - float(k % 2) * 2, .purple);
        };
    }
    for (0..16) |k| {
        const ang = std.math.pi * (0.1 + 0.8 * noise(k, seed));
        const v = (1.2 + noise(k + 3, seed) * 1.4) * size;
        const px = x + trig.cos(ang) * v * a * 1.4;
        const py = ground - trig.sin(ang) * v * a * 1.9 + 0.3 * a * a;
        if (py > ground + 1 or a < 2) continue;
        pen.put(px, py, if (k % 3 == 0) .purple else .ink);
        pen.put(px + 1, py, .ink);
        pen.put(px, py + 1, .navy);
    }
    if (age < 12) for (0..2) |k| {
        const r = (5 + a * 2.6 - float(k) * 5) * size;
        const color: palette.Color = if (k == 0) .purple else .navy;
        if (r > 1) vampire_ink.loop(pen, x, ground + 1, r, r * 0.25, color, 2, 0);
    };
}

pub fn capsule(x: f64, y: f64, a: [2]f64, b: [2]f64, r: f64) bool {
    const vx = b[0] - a[0];
    const vy = b[1] - a[1];
    const wx = x - a[0];
    const wy = y - a[1];
    const u = std.math.clamp((wx * vx + wy * vy) / @max(0.001, vx * vx + vy * vy), 0, 1);
    const ex = wx - vx * u;
    const ey = wy - vy * u;
    return ex * ex + ey * ey <= r * r;
}

/// inside a triangle; a flat one (its corners on a line) holds nothing, else every point of
/// that line, far past its corners, would count as inside
pub fn triangle(p: [2]f64, a: [2]f64, b: [2]f64, c: [2]f64) bool {
    const area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]);
    if (@abs(area) < 1e-9) return false;
    const d1 = (p[0] - b[0]) * (a[1] - b[1]) - (a[0] - b[0]) * (p[1] - b[1]);
    const d2 = (p[0] - c[0]) * (b[1] - c[1]) - (b[0] - c[0]) * (p[1] - c[1]);
    const d3 = (p[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (p[1] - a[1]);
    const neg = d1 < 0 or d2 < 0 or d3 < 0;
    const pos = d1 > 0 or d2 > 0 or d3 > 0;
    return !(neg and pos);
}

/// a shape's px found once, then read for its rims: a window of px from a top left corner
pub const Mask = struct {
    from: [2]f64,
    size: [2]usize,
    // the rows drawn in, a bit each: the others are stale, so nothing is ever cleared
    drawn: u128,
    // a bit a column
    lines: [side]u128,

    const side = 112;

    /// clear over the px from `from` to `to`, a margin round it for the rims
    pub fn over(self: *Mask, from: [2]f64, to: [2]f64) void {
        const margin = 2;
        self.from = .{ @floor(from[0]) - margin, @floor(from[1]) - margin };
        inline for (0..2) |axis| {
            const span = @ceil(to[axis]) + margin + 1 - self.from[axis];
            self.size[axis] = @intFromFloat(std.math.clamp(span, 0, side));
        }
        self.drawn = 0;
    }

    /// the px between two corners as columns and rows of the window
    fn window(self: *const Mask, from: [2]f64, to: [2]f64) [2][2]usize {
        var out: [2][2]usize = undefined;
        inline for (0..2) |axis| {
            const most = float(self.size[axis]);
            const lo = std.math.clamp(@floor(from[axis]) - self.from[axis], 0, most);
            const hi = std.math.clamp(@ceil(to[axis]) + 1 - self.from[axis], lo, most);
            out[axis] = .{ @intFromFloat(lo), @intFromFloat(hi) };
        }
        return out;
    }

    pub fn has(self: *const Mask, x: f64, y: f64) bool {
        const column = x - self.from[0];
        const row = y - self.from[1];
        const inside = column >= 0 and row >= 0 and
            column < float(self.size[0]) and row < float(self.size[1]);
        return inside and self.holds(@intFromFloat(row), @intFromFloat(column));
    }

    pub fn holds(self: *const Mask, row: usize, column: usize) bool {
        if (self.drawn & bit(row) == 0) return false;
        return self.lines[row] & bit(column) != 0;
    }

    fn bit(place: usize) u128 {
        return @as(u128, 1) << @intCast(place);
    }

    fn set(self: *Mask, row: usize, column: usize) void {
        const before = if (self.drawn & bit(row) == 0) 0 else self.lines[row];
        self.lines[row] = before | bit(column);
        self.drawn |= bit(row);
    }

    /// adds the px of `shape.in(x, y)` between two corners
    pub fn add(self: *Mask, from: [2]f64, to: [2]f64, shape: anytype) void {
        const columns, const rows = self.window(from, to);
        for (rows[0]..rows[1]) |row| for (columns[0]..columns[1]) |column| {
            if (self.holds(row, column)) continue;
            const inside = shape.in(self.from[0] + float(column), self.from[1] + float(row));
            if (inside) self.set(row, column);
        };
    }

    pub fn add_capsule(self: *Mask, a: [2]f64, b: [2]f64, r: f64) void {
        const from = [2]f64{ @min(a[0], b[0]) - r, @min(a[1], b[1]) - r };
        const to = [2]f64{ @max(a[0], b[0]) + r, @max(a[1], b[1]) + r };
        self.add(from, to, Capsule{ .a = a, .b = b, .r = r });
    }

    pub fn add_triangle(self: *Mask, a: [2]f64, b: [2]f64, c: [2]f64) void {
        const from = [2]f64{ @min(a[0], b[0], c[0]), @min(a[1], b[1], c[1]) };
        const to = [2]f64{ @max(a[0], b[0], c[0]), @max(a[1], b[1], c[1]) };
        self.add(from, to, Triangle{ .a = a, .b = b, .c = c });
    }

    /// what is under a line on the screen stays unseen
    pub fn cut_below(self: *Mask, y: f64) void {
        for (0..self.size[1]) |row| {
            if (self.from[1] + float(row) > y) self.drawn &= ~bit(row);
        }
    }

    /// the shape in ink, a purple rim on top, navy at the other edges, a navy dither inside
    pub fn draw(self: *const Mask, pen: anytype, share: f64) void {
        for (0..self.size[1]) |row| for (0..self.size[0]) |column| {
            if (!self.holds(row, column)) continue;
            const x = self.from[0] + float(column);
            const y = self.from[1] + float(row);
            const top = !self.has(x, y - 1);
            const rim = !self.has(x, y + 1) or !self.has(x + 1, y) or !self.has(x - 1, y);
            const inner: palette.Color = if (pen.kept(x, y, share)) .navy else .ink;
            const edge: palette.Color = if (rim) .navy else inner;
            pen.put(x, y, if (top) .purple else edge);
        };
    }
};

const Capsule = struct {
    a: [2]f64,
    b: [2]f64,
    r: f64,

    pub fn in(self: Capsule, x: f64, y: f64) bool {
        return capsule(x, y, self.a, self.b, self.r);
    }
};

const Triangle = struct {
    a: [2]f64,
    b: [2]f64,
    c: [2]f64,

    pub fn in(self: Triangle, x: f64, y: f64) bool {
        return triangle(.{ x, y }, self.a, self.b, self.c);
    }
};

test "a flat triangle holds nothing" {
    try std.testing.expect(!triangle(.{ 40, 0 }, .{ 0, 0 }, .{ 2, 0 }, .{ 5, 0 }));
    try std.testing.expect(triangle(.{ 1, 1 }, .{ 0, 0 }, .{ 4, 0 }, .{ 0, 4 }));
}

test "mask: the px of its shapes, none outside its window or under the cut" {
    var mask: Mask = undefined;
    mask.over(.{ 10, 10 }, .{ 30, 30 });
    mask.add_capsule(.{ 12, 20 }, .{ 28, 20 }, 3);
    try std.testing.expect(mask.has(20, 22) and !mask.has(20, 25) and !mask.has(500, 20));
    mask.cut_below(20);
    try std.testing.expect(mask.has(20, 20) and !mask.has(20, 21));
}
