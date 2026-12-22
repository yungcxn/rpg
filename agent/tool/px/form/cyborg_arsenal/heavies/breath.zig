//! one breath: the light drawn in, then let out to five blades' length for one slow sweep

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const hew = @import("hew.zig");

const float = hew.float;
const since = hew.since;
const ground = hew.ground;

const beats = hew.rest(1) ++ [_]hew.Beat{
    .{ .move = "hv_breath", .frame = 0, .hold = 7, .lean = -3 },
    .{ .move = "hv_breath", .frame = 1, .hold = 13, .lean = -6 },
    .{ .move = "hv_breath", .frame = 2, .hold = 10, .lean = 5, .face = -1 },
    .{ .move = "hv_back", .frame = 1, .hold = 9, .lean = 2, .face = -1 },
    .{ .move = "hv_back", .frame = 1, .hold = 6, .lean = 3 },
    .{ .move = "hv_breath", .frame = 4, .hold = 8, .go = 5, .lean = 7, .out = .cubic },
    .{ .move = "hv_breath", .frame = 5, .hold = 13, .go = 2, .lean = 9, .out = .cubic },
    .{ .move = "hv_breath", .frame = 6, .hold = 9, .go = -4, .lean = -6, .out = .cubic },
} ++ hew.rest(4);

const drawn_in = hew.start_of(&beats, 1);
const let_out = hew.start_of(&beats, 3);
const sweep_from = let_out + 6;
const sweep_long = 30;
const snap = hew.start_of(&beats, 8);
const reach = 72.0;
const flat = 0.36;
const from_deg = 158.0;
const to_deg = 385.0;
const start_x = 82.0;
const middle = [2]f64{ start_x + 2, ground - 8 };
const crabs = [3]f64{ 24, 128, 156 };

// slow off, slow out: the weight of a mast
fn swung(at: f64) f64 {
    const u = std.math.clamp((at - sweep_from) / sweep_long, 0, 1);
    const smooth = u * u * u * (u * (u * 6 - 15) + 10);
    return from_deg + (to_deg - from_deg) * (smooth * 0.8 + u * 0.2);
}

const lag = 5.5;

fn place(root: [2]f64, far: f64, at: f64) [2]f64 {
    const deg = swung(at - lag * far * far);
    return .{
        root[0] + (middle[0] - root[0]) * far + @cos(deg * hew.rad) * far * reach,
        root[1] + (middle[1] - root[1]) * far + @sin(deg * hew.rad) * far * reach * flat,
    };
}

fn long_at(t: usize) f64 {
    const grown = hew.eased(.quart, t, let_out, 9);
    const back = hew.part(t, snap, 5);
    return grown * (1 - back * back);
}

fn passes(x: f64) usize {
    const deg: f64 = if (x < middle[0]) 178 else 362;
    const far = @abs(x - middle[0]) / reach;
    for (sweep_from..snap) |t| if (swung(float(t) - lag * far * far) >= deg) return t;
    return snap;
}

pub fn draw(cast: hew.Cast, out: []Canvas) !void {
    const poses = hew.plan(start_x, &beats);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const at = hew.hand(cast, pose, "hand");
        const long = long_at(t);
        stubble(c, t);
        if (t >= let_out and t < snap) {
            const p = place(at, 0.7 * long, float(t));
            hew.glow(c, p[0], 40, 0.8 * long);
        }
        const behind = long > 0 and @sin(swung(float(t)) * hew.rad) < 0;
        if (long > 0 and behind) try light(cast, c, at, long, t);
        for (crabs, 0..) |x, k| {
            const hit = passes(x);
            const way: f64 = if (x < middle[0]) -1 else 1;
            const age = since(t, hit);
            const fly = hew.part(t, hit, 13);
            const far: f64 = if (k == 1) 9 else 13;
            hew.crab(c, cast, t, .{
                .x = x + way * far * hew.eased(.cubic, t, hit, 14),
                .lift = 17 * 4 * fly * (1 - fly),
                .turn = way * fly * hew.tau * @as(f64, if (k == 1) 0 else 1),
                .hurt = if (age) |a| (if (a < 26) @min(2, a / 4) else null) else null,
                .solid = if (age) |a| (if (a < 3) .snow else null) else null,
                .face = -way,
            });
            if (age) |a| {
                hew.splinters(c, .{ x, ground - 8 }, a, -90, 11, k);
                hew.spray(c, .{
                    .x = x,
                    .y = ground - 8,
                    .age = a,
                    .count = 9,
                    .deg = -90 + way * 30,
                    .fan = 60,
                    .speed = 3.6,
                    .life = 20,
                    .seed = k + 7,
                });
                if (since(t, hit + 13)) |down| hew.dust(c, x + way * far, down, 0, 2.4, k);
            }
        }
        hew.body(c, cast, pose, if (t == snap + 4) .snow else null);
        if (long > 0) {
            if (!behind) try light(cast, c, at, long, t);
        } else {
            const held = 1 - hew.eased(.cubic, t, drawn_in + 2, 12) * 0.75;
            const deg: f64 = if (t < drawn_in + 3 or t > snap) hew.over_shoulder else -96;
            try hew.blade(c, cast, at, deg, 14 * (if (t > snap) 1 else held));
        }
        inhale(c, t, at);
        cut_grass(c, t);
        if (since(t, snap + 4)) |age| {
            if (age < 5) form_fx.star(c, at[0], at[1] - 3, 7 - float(age), 7 - float(age), &.{
                .snow,
                .pink,
            });
            hew.spray(c, .{
                .x = at[0],
                .y = at[1],
                .age = age,
                .count = 8,
                .deg = 0,
                .fan = 40,
                .speed = 4,
                .life = 14,
                .seed = 31,
            });
        }
        if (since(t, snap + 9)) |age| exhale(c, pose.x + 8, ground - 13, age);
    }
}

// what the light is made of comes to the hilt in streaks along the grass, longer the nearer
fn inhale(c: Canvas, t: usize, at: [2]f64) void {
    const age = since(t, drawn_in + 3) orelse return;
    if (t >= let_out - 1) return;
    for (0..18) |k| {
        const life = 9;
        const born = k * 4 / 5;
        if (age < born or age >= born + life) continue;
        const u = float(age - born) / life;
        const a = (hew.noise(k, 3) * 300 + 120) * hew.rad;
        const far = (30 + 26 * hew.noise(k, 8)) * (1 - u * u);
        const bend = a + (1 - u) * 0.9;
        const next = @max(0, far - 3 - u * 7);
        const x = at[0] + @cos(bend) * far;
        const y = at[1] - 2 + @sin(bend) * far * 0.6;
        const nx = at[0] + @cos(a + (1 - u) * 0.7) * next;
        const ny = at[1] - 2 + @sin(a + (1 - u) * 0.7) * next * 0.6;
        c.line(x, y, nx, ny, &.{if (u < 0.4) .wine else .red});
        c.line((x + nx) / 2, (y + ny) / 2, nx, ny, &.{if (u < 0.5) .pink else .snow});
    }
    const held = hew.part(t, drawn_in + 12, 6);
    if (held > 0) form_fx.star(c, at[0], at[1] - 4, 1 + held * 3 + float(t % 2), 1 + held * 3, &.{
        .snow,
        .pink,
    });
}

fn light(cast: hew.Cast, c: Canvas, at: [2]f64, long: f64, t: usize) !void {
    const top = try hew.sheet(cast, c);
    const now = float(t);
    const quick = @min(1, @abs(swung(now) - swung(now - 1)) / 9);
    // the smear hangs on the far half: older light is thinner and darker
    var back: f64 = 9 * quick;
    while (back > 0) : (back -= 0.2) {
        const old = back / 9;
        var far = 0.42 + 0.5 * old + 0.05 * hew.noise(@intFromFloat(back * 1.5), 2);
        while (far <= 1 - old * 0.04) : (far += 0.007) {
            const p = place(at, far * long, now - back);
            const strand = @mod(far * 14, 1) < 0.22;
            const step: usize = @intFromFloat(@min(3, old * 3.2 + (1 - far) * 1.4));
            const color = hew.red_light[@min(3, step + 1 - @intFromBool(strand))];
            top.put(p[0], p[1], color);
        }
    }
    const count = 170;
    var points: [count][3]f64 = undefined;
    for (&points, 0..) |*p, i| {
        const far = float(i) / count;
        const q = place(at, far * long, now);
        const nose = @min(1, (1 - far) * 9);
        p.* = .{ q[0], q[1], (1.5 + 2.1 * far) * nose };
    }
    hew.stroke(top, &points, &hew.red_light);
    hew.lay(c, top, .wine);
}

const band = 0.74;

// the grass lies cut where the light has been
fn stubble(c: Canvas, t: usize) void {
    if (t < sweep_from) return;
    const healed = hew.part(t, 116, 15);
    for (0..c.h) |row| for (0..c.w) |col| {
        const dx = (float(col) - middle[0]) / reach;
        const dy = (float(row) - middle[1] - 5) / reach / flat;
        const far = std.math.hypot(dx, dy);
        const wobble = (hew.noise(col / 3, row) - 0.5) * 0.08;
        if (far > 1.02 + wobble or far < band + wobble) continue;
        var deg = std.math.atan2(dy, dx) / hew.rad;
        if (deg < from_deg - 30) deg += 360;
        if (deg < from_deg or deg > swung(float(t) - lag * far * far)) continue;
        if (!Canvas.keep_at(float(col), float(row), 1.05 - healed)) continue;
        const grain = (col + row * 2) % 5;
        if (far > 1 + wobble or far < band + 0.025 + wobble) {
            c.set(col, row, .navy);
        } else if (grain == 0) c.set(col, row, .sand) else if (grain < 3) c.set(col, row, .lime);
    };
}

fn cut_grass(c: Canvas, t: usize) void {
    for (0..15) |k| {
        const born = sweep_from + 3 + k * 2;
        const age = since(t, born) orelse return;
        const p = place(middle, 0.9, float(born));
        hew.spray(c, .{
            .x = p[0],
            .y = p[1] + 4,
            .age = age,
            .count = 4,
            .deg = -90,
            .fan = 50,
            .speed = 2.5,
            .fall = 0.11,
            .life = 30,
            .bit = .grass,
            .seed = k,
            .floor = p[1] + 9,
        });
    }
}

fn exhale(c: Canvas, x: f64, y: f64, age: usize) void {
    if (age > 18) return;
    const u = float(age) / 18;
    for (0..4) |k| {
        const d = float(k) * 2.4;
        const r = (1 + 1.6 * @sqrt(u)) * (1 - u * 0.7) - float(k) * 0.12;
        const px = x + (3 + d) * @sqrt(u) * 1.7;
        const py = y - u * u * (3 + d) + @sin(d + u * 4) * 0.8;
        form_fx.ragged(c, px, py, r, 0.5, if (k % 2 == 0) .snow else .sky, k + age / 4, 1.2 - u);
    }
}
