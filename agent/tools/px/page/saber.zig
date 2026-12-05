const std = @import("std");
const draw = @import("../../draw.zig");
const Grid = @import("../../Grid.zig");
const Env = @import("Env.zig");
const Canvas = @import("Canvas.zig");
const Rig = @import("Rig.zig");
const fx = @import("fx.zig");
const slash = @import("slash.zig");

const f = fx.f;
const noise = fx.noise;
const ground = fx.ground;
const floor = ground - 1;
const rad = std.math.pi / 180.0;
const tau = std.math.tau;

pub const Move = enum { chop, thrust };
pub const Take = enum { a, b };
pub const frames = 26;
pub const width = 150;

pub const Ease = enum { cubic, quart, expo };

pub fn ease_out(ease: Ease, p: f64) f64 {
    const q = std.math.clamp(p, 0, 1);
    return switch (ease) {
        .cubic => 1 - std.math.pow(f64, 1 - q, 3),
        .quart => 1 - std.math.pow(f64, 1 - q, 4),
        .expo => if (q >= 1) 1 else 1 - std.math.pow(f64, 2, -10 * q),
    };
}

const Level = struct {
    style: draw.Style,
    len: usize,
    stop: usize,
    ignite: usize,
    dash: f64,
    dash_frames: usize,
    ease: Ease,
    bands: []const u8,
    lance: []const u8,
    ghosts: []const u8,
    glow: ?u8,
    outline: u8,
    thick: f64,
};

const levels = [3]Level{
    .{
        .style = .beam1,
        .len = 11,
        .stop = 1,
        .ignite = 1,
        .dash = 14,
        .dash_frames = 4,
        .ease = .cubic,
        .bands = "Wyb",
        .lance = "byW",
        .ghosts = "yb",
        .glow = null,
        .outline = 'b',
        .thick = 3,
    },
    .{
        .style = .beam2,
        .len = 14,
        .stop = 2,
        .ignite = 2,
        .dash = 22,
        .dash_frames = 5,
        .ease = .quart,
        .bands = "Wiirrw",
        .lance = "wrriW",
        .ghosts = "irw",
        .glow = null,
        .outline = 'w',
        .thick = 8,
    },
    .{
        .style = .beam3,
        .len = 18,
        .stop = 3,
        .ignite = 3,
        .dash = 32,
        .dash_frames = 6,
        .ease = .expo,
        .bands = "Wllllnn",
        .lance = "nlllWW",
        .ghosts = "Wllnn",
        .glow = 'l',
        .outline = 'n',
        .thick = 14,
    },
};

const idle_angle = [2]f64{ -144, -146 };

const Pose = struct {
    arc: bool = false,
    frame: usize = 0,
    phase: ?usize = null,
    beam: f64 = 0,
    smear: ?usize = null,
    hit: ?usize = null,
    frozen: bool = false,
    dash: f64 = 0,
};

fn timeline(lv: Level, move: Move) [frames]Pose {
    var out: [frames]Pose = @splat(.{});
    var t: usize = 2;
    for (0..lv.ignite) |i| {
        out[t] = .{ .beam = f(i + 1) / f(lv.ignite) };
        t += 1;
    }
    for (0..2) |_| {
        out[t] = .{ .arc = true, .phase = 0, .beam = 1 };
        t += 1;
    }
    var dx: f64 = 0;
    if (move == .thrust) for (1..lv.dash_frames) |i| {
        dx = lv.dash * ease_out(lv.ease, f(i) / f(lv.dash_frames));
        out[t] = .{ .arc = true, .frame = 1, .phase = 1, .beam = 1, .smear = 0, .dash = dx };
        t += 1;
    };
    const struck = t;
    dx = if (move == .thrust) lv.dash else 0;
    out[t] = .{ .arc = true, .frame = 1, .phase = 1, .beam = 1, .smear = 0, .hit = 0, .dash = dx };
    t += 1;
    for (0..lv.stop) |_| {
        out[t] = out[struck];
        out[t].frozen = true;
        out[t].hit = t - struck;
        t += 1;
    }
    const tail = [_][3]usize{ .{ 1, 2, 1 }, .{ 2, 3, 2 }, .{ 3, 4, 3 }, .{ 3, 4, 0 } };
    for (tail) |step| {
        out[t] = .{
            .arc = true,
            .frame = step[0],
            .phase = step[1],
            .beam = 1,
            .smear = if (step[2] > 0) step[2] else null,
            .hit = t - struck,
            .dash = dx,
        };
        t += 1;
    }
    while (t < frames) : (t += 1) {
        const off = t + 2 >= frames;
        out[t] = .{ .beam = if (off) 0 else 1, .hit = t - struck, .dash = dx, .frame = t % 2 };
    }
    return out;
}

const Phase = struct { hand: [2]f64, deg: f64 };

fn turn(from: f64, to: f64) f64 {
    return @mod(to - from + 540, 360) - 180;
}

fn phases(rig: Rig, cx: f64) [5]Phase {
    var hands: [4]Rig.Mark = undefined;
    for (&hands, 0..) |*h, i| h.* = rig.mark("hand", i, cx, ground);
    const drive = (hands[1].x - hands[0].x) * @cos(hands[1].angle * rad) +
        (hands[1].y - hands[0].y) * @sin(hands[1].angle * rad);
    const stab = @abs(turn(hands[0].angle, hands[1].angle)) < 40 and drive >= 3;
    const body = [5]usize{ 0, 1, 1, 2, 3 };
    var out: [5]Phase = undefined;
    for (&out, body, 0..) |*p, b, i| {
        var deg = @round(hands[b].angle);
        if (i == 2) deg = if (stab)
            @round(hands[1].angle)
        else
            @round(hands[1].angle + turn(hands[1].angle, hands[2].angle) / 2);
        p.* = .{ .hand = .{ @round(hands[b].x), @round(hands[b].y) }, .deg = deg };
    }
    return out;
}

fn reach(lv: Level, len: usize) f64 {
    return draw.tip(.{ .hand = .{ 0, 0 }, .deg = 0, .len = len, .style = lv.style }) + 1;
}

fn floored(hand: [2]f64, deg_in: f64, length: f64) f64 {
    var deg = deg_in;
    for (0..36) |_| {
        if (hand[1] + @sin(deg * rad) * length <= floor - 2) break;
        deg += if (@cos(deg * rad) >= 0) -5 else 5;
    }
    return deg;
}

fn tip_of(hand: [2]f64, deg: f64, length: f64) [2]f64 {
    return .{ hand[0] + @cos(deg * rad) * length, hand[1] + @sin(deg * rad) * length };
}

fn beam(env: Env, cv: Canvas, lv: Level, hand: [2]f64, deg: f64, len: usize) !void {
    const px = try env.arena.alloc(u8, cv.w * cv.h);
    @memset(px, 0);
    const grid: Grid = .{ .w = cv.w, .h = cv.h, .px = px };
    draw.blade(grid, .{ .hand = hand, .deg = deg, .len = len, .style = lv.style });
    for (0..cv.h) |y| for (0..cv.w) |x| {
        const v = px[y * cv.w + x];
        if (f(y) > floor) continue;
        if (v != 0) {
            cv.put_raw(f(x), f(y), Grid.glyphs[v]);
            continue;
        }
        const g = lv.glow orelse continue;
        if (len < 4) continue;
        var near = false;
        for ([4][2]i64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |o| {
            const nx = @as(i64, @intCast(x)) + o[0];
            const ny = @as(i64, @intCast(y)) + o[1];
            if (nx < 0 or ny < 0 or nx >= cv.w or ny >= cv.h) continue;
            const n = px[@as(usize, @intCast(ny)) * cv.w + @as(usize, @intCast(nx))];
            if (Grid.glyphs[n] == lv.outline) near = true;
        }
        if (near) cv.put_raw(f(x), f(y), g);
    };
}

fn edge_ghost(cv: Canvas, rig: Rig, frame: usize, cx: f64, g: u8) void {
    const rows = rig.frames[frame];
    const ox = @round(cx - rig.spec.center);
    const oy = @round(ground - rig.spec.ground);
    for (rows, 0..) |row, j| for (row, 0..) |src, i| {
        if (src == '.' or src == '?') continue;
        var edge = i == 0 or j == 0 or i + 1 == row.len or j + 1 == rows.len;
        if (!edge) {
            edge = row[i - 1] == '.' or row[i + 1] == '.' or
                rows[j - 1][i] == '.' or rows[j + 1][i] == '.';
        }
        if (edge) cv.put(ox + f(i), oy + f(j), g);
    };
}

fn spark(cv: Canvas, li: usize, k: usize, x: f64, y: f64) void {
    const kf = f(k);
    switch (li) {
        0 => switch (k) {
            0 => fx.star(cv, x, y, 3, 3, "Wy"),
            1, 2 => for (0..4) |q| {
                const a = f(q) * tau / 4 + 0.785;
                cv.put(x + @cos(a) * (2 + kf), y + @sin(a) * (2 + kf), if (k == 1) 'y' else 'b');
            },
            else => {},
        },
        1 => {
            switch (k) {
                0 => {
                    cv.line(x - 4, y - 4, x + 4, y + 4, "W");
                    cv.line(x - 4, y + 4, x + 4, y - 4, "W");
                    cv.disc(x, y, 1.5, 'W', 1.0);
                },
                1 => {
                    fx.loop(cv, x, y, 3.5, 3.5, 'i', 0, 0);
                    for (0..4) |q| fx.ray(cv, x, y, f(q) * tau / 4 + 0.785, 6, "Wi");
                },
                2, 3 => fx.loop(cv, x, y, 3 + kf, 3 + kf, 'r', 4, kf),
                else => {},
            }
            if (k >= 1 and k < 7) for (0..6) |e| {
                const a = -std.math.pi * (0.1 + 0.8 * noise(e, 21));
                const v = 1.6 + noise(21, e);
                const ex = x + @cos(a) * v * kf;
                const ey = y + @sin(a) * v * kf + 0.3 * kf * kf;
                if (ey < floor) cv.put(ex, ey, if (k < 4) 'i' else 'r');
            };
        },
        else => {
            switch (k) {
                0 => {
                    cv.disc(x, y, 3, 'W', 1.0);
                    for (0..8) |q| fx.ray(cv, x, y, f(q) * tau / 8 + 0.2, 10, "WWl");
                },
                1 => {
                    fx.loop(cv, x, y, 6, 6, 'W', 0, 0);
                    fx.loop(cv, x, y, 5, 5, 'l', 0, 0);
                    cv.line(x - 7, y, x + 7, y, "W");
                    cv.line(x, y - 7, x, y + 7, "W");
                },
                2, 3, 4 => fx.loop(
                    cv,
                    x,
                    y,
                    6 + kf * 2,
                    6 + kf * 2,
                    if (k < 3) 'W' else 'l',
                    6,
                    kf,
                ),
                else => {},
            }
            if (k >= 1 and k < 10) for (0..8) |e| {
                const a = f(e) * tau / 8 + kf * 0.35;
                const d = 3 + kf * 1.8;
                const ex = x + @cos(a) * d;
                const ey = y + @sin(a) * d * 0.8 + 0.18 * kf * kf;
                if (ey >= floor) continue;
                cv.put(ex, ey, if (e % 2 == 0) 'W' else 'l');
                if (k < 6) cv.put(ex + 1, ey, 'l');
            };
        },
    }
}

fn cut_mark(cv: Canvas, k: usize, x: f64, y: f64) void {
    if (k > 8) return;
    const g: []const u8 = if (k < 3) "W" else if (k < 6) "l" else "n";
    cv.line(x - 5, y - 4, x + 5, y + 3, g);
}

const Swing = struct { ph: [5]Phase, r: f64, a0: f64 };

fn chop_smear(cv: Canvas, lv: Level, li: usize, take: Take, sw: Swing, age: usize) void {
    const c = sw.ph[1];
    const head = [4]f64{ sw.ph[1].deg + 12, sw.ph[2].deg, sw.ph[3].deg, sw.ph[3].deg };
    const eats = [4]f64{ 0, 0.4, 0.72, 0.9 };
    const base: slash.Sweep = .{
        .cx = c.hand[0],
        .cy = c.hand[1],
        .r0 = sw.r * 0.86,
        .r1 = sw.r * (1 + 0.07 * f(li)),
        .a0 = sw.a0,
        .a1 = head[age],
        .thick = lv.thick * (1 - f(age) * 0.22),
        .bands = lv.bands,
        .eat = eats[age],
        .floor = floor,
    };
    switch (take) {
        .a => {
            var s = base;
            s.breaks = if (li == 0) @as(usize, @min(age, 1)) else 1;
            s.feather = if (li == 0) 0 else 4 - li;
            if (li == 0) s.bands = if (age == 0) "Wyb" else "yb";
            slash.sweep(cv, s);
            if (li >= 1) {
                var inner = base;
                inner.r0 = base.r0 - 5;
                inner.r1 = base.r1 - lv.thick - 2;
                inner.thick = 1.5;
                inner.bands = if (li == 1) "i" else "W";
                inner.eat = @min(0.95, base.eat + 0.3);
                slash.sweep(cv, inner);
            }
            if (li == 2) {
                var line2 = base;
                line2.r0 = base.r0 - 2;
                line2.r1 = base.r1 - 4;
                line2.thick = 1;
                line2.bands = "W";
                line2.eat = @min(0.95, base.eat + 0.15);
                slash.sweep(cv, line2);
                for ([2]f64{ 0.38, 0.66 }, 0..) |t, q| {
                    if (t < base.eat) continue;
                    const deg = sw.a0 + (head[age] - sw.a0) * t;
                    slash.ghost_line(
                        cv,
                        c.hand[0],
                        c.hand[1],
                        deg,
                        6,
                        sw.r * (0.75 + t * 0.2),
                        if (q == 0) 'n' else 'l',
                        floor,
                    );
                }
            }
            slash.speed_lines(cv, base, li * 2 + 1, if (li == 0) 'y' else 'W');
        },
        .b => {
            const count = ([3]usize{ 2, 3, 5 })[li];
            for (0..count) |q| {
                const t = 0.25 + 0.7 * f(q) / f(count);
                if (t < base.eat) continue;
                const deg = sw.a0 + (head[age] - sw.a0) * t;
                const g = lv.ghosts[@min(lv.ghosts.len - 1, count - 1 - q)];
                const len = sw.r * (0.8 + 0.2 * t);
                slash.ghost_line(cv, c.hand[0], c.hand[1], deg, 5, len, g, floor);
                if (li >= 1) slash.ghost_line(
                    cv,
                    c.hand[0],
                    c.hand[1],
                    deg + 2.5,
                    7,
                    len - 1,
                    g,
                    floor,
                );
                if (li == 2) slash.ghost_line(
                    cv,
                    c.hand[0],
                    c.hand[1],
                    deg - 2.5,
                    7,
                    len - 1,
                    g,
                    floor,
                );
            }
            var s = base;
            s.r0 = sw.r * 0.9;
            s.thick = ([3]f64{ 2, 4, 6 })[li] * (1 - f(age) * 0.25);
            s.breaks = count;
            s.bands = ([3][]const u8{ "Wy", "Wiir", "WWlln" })[li];
            slash.sweep(cv, s);
            if (li == 2) {
                var shards = base;
                shards.r0 = sw.r * 0.95 + 3;
                shards.r1 = sw.r + 3;
                shards.thick = 1;
                shards.breaks = 6;
                shards.bands = "W";
                slash.sweep(cv, shards);
                slash.speed_lines(cv, base, 4, 'W');
            }
        },
    }
}

const Layer = enum { behind, front };

fn thrust_smear(
    cv: Canvas,
    lv: Level,
    li: usize,
    take: Take,
    path: [3]f64,
    age: usize,
    layer: Layer,
) void {
    const eat = ([4]f64{ 0, 0.45, 0.75, 0.9 })[age];
    const back = path[0];
    const tip = [2]f64{ path[1], path[2] };
    const lead = ([3]f64{ 4, 8, 13 })[li];
    if (layer == .behind) {
        const lines = li + 2;
        for (0..lines) |q| {
            const y = tip[1] - 12 + f(q) * 18 / f(lines) + f(q % 2);
            const end = tip[0] - 24 - f(q % 3) * 3;
            const from = back + (end - back) * eat;
            if (end - from < 2) continue;
            const g = lv.ghosts[@min(lv.ghosts.len - 1, q % 2 + age)];
            if (take == .a) cv.line(from, y, end, y, &.{g}) else {
                var x = from;
                while (x < end) : (x += 6) cv.line(x, y, @min(end, x + 3), y, &.{g});
            }
        }
        return;
    }
    switch (take) {
        .a => slash.lance(cv, .{
            .x0 = tip[0] - 14 - f(li) * 4,
            .x1 = tip[0] + lead * (1 - f(age) * 0.3),
            .y = tip[1],
            .thick = lv.thick * 0.75 * (1 - f(age) * 0.2),
            .bands = lv.lance,
            .eat = eat,
            .breaks = @min(age, 1),
            .floor = floor,
        }),
        .b => {
            if (age < 2) cv.line(
                tip[0] - 10,
                tip[1],
                tip[0] + lead,
                tip[1],
                lv.lance[lv.lance.len - 1 ..],
            );
            for (0..li + 1) |q| {
                const at = tip[0] + lead - 2 - f(q) * 7 - f(age) * 3;
                const ry = (4 + f(li) * 2.5) * (1 - f(q) * 0.2) + f(age);
                const g = lv.ghosts[@min(lv.ghosts.len - 1, q + age)];
                fx.loop(cv, at, tip[1], 1.5 + f(li) * 0.5, ry, g, 0, 0);
            }
            if (age == 0) {
                var a: f64 = -1.1;
                while (a <= 1.1) : (a += 0.1) {
                    const r = 4 + f(li) * 2.5;
                    const g = if (@abs(a) < 0.5) 'W' else lv.lance[1];
                    cv.put(tip[0] + lead + @cos(a) * r * 0.6, tip[1] + @sin(a) * r, g);
                }
            }
        },
    }
}

pub fn level(env: Env, lv_n: usize, take: Take, move: Move) ![]Canvas {
    const lv = levels[lv_n - 1];
    const li = lv_n - 1;
    const arc = try env.rig(if (move == .chop) "sab_chop" else "sab_thrust", Env.cyborg_spec);
    const idle = try env.rig("sab_idle", Env.cyborg_spec);
    const cx: f64 = if (move == .chop) 44 else 30;
    const ph = phases(arc, cx);
    const full = reach(lv, lv.len);
    const sw: Swing = .{ .ph = ph, .r = full, .a0 = ph[0].deg - 10 };
    const plan = timeline(lv, move);
    const contact = blk: {
        const tip = tip_of(ph[1].hand, ph[1].deg, full);
        break :blk if (move == .chop) tip else .{ tip[0] + lv.dash, tip[1] };
    };
    const dummy_x = if (move == .chop) contact[0] - 4 else contact[0] - 2;
    const out = try env.arena.alloc(Canvas, frames);
    var history: [frames]f64 = @splat(0);
    for (out, plan, 0..) |*cv, pose, t| {
        cv.* = try env.canvas(3);
        history[t] = pose.dash;
        const k = pose.hit;
        const struck = k != null and k.? <= lv.stop;
        if (li == 2 and k != null and k.? == 0) fx.dim(cv.*);
        const shake: f64 = if (pose.frozen and t % 2 == 0) 1 else 0;
        try env.dummy(cv.*, dummy_x + shake, ground - 11, .{ .flash = struck });
        if (li == 2 and move == .chop and k != null) cut_mark(cv.*, k.?, dummy_x + 6, ground - 6);
        const bx = cx + pose.dash;
        fx.shade(cv.*, bx, ground + 1, 7);
        const fading = if (k) |kk| kk else 0;
        if (move == .thrust and pose.arc and pose.dash > 0 and fading < 3) {
            const count = ([3]usize{ 2, 3, 5 })[li] -| fading;
            var drawn: usize = 0;
            var back = t;
            while (back > 0 and drawn < count) {
                back -= 1;
                if (!plan[back].arc) break;
                if (history[back] >= pose.dash - 0.5) continue;
                const g = lv.ghosts[@min(lv.ghosts.len - 1, drawn)];
                const gx = cx + history[back];
                const fr = plan[back].frame;
                if (take == .a) fx.ghost(
                    cv.*,
                    arc,
                    fr,
                    gx,
                    ground,
                    g,
                    1.0,
                ) else edge_ghost(cv.*, arc, fr, gx, g);
                drawn += 1;
            }
        }
        const tip = tip_of(ph[1].hand, ph[1].deg, full);
        const path = [3]f64{ ph[0].hand[0] - 10, tip[0] + pose.dash, tip[1] };
        const smear = if (pose.phase != null) pose.smear else null;
        if (smear) |age| {
            if (move == .chop) chop_smear(cv.*, lv, li, take, sw, age) else {
                thrust_smear(cv.*, lv, li, take, path, age, .behind);
            }
        }
        const rig = if (pose.arc) arc else idle;
        fx.body(cv.*, rig, pose.frame, bx, ground, null);
        if (smear) |age| if (move == .thrust) thrust_smear(cv.*, lv, li, take, path, age, .front);
        const len: usize = @intFromFloat(@round(f(lv.len) * pose.beam));
        if (pose.phase) |p| {
            const hand = [2]f64{ ph[p].hand[0] + pose.dash, ph[p].hand[1] };
            const deg = floored(hand, ph[p].deg, reach(lv, len));
            try beam(env, cv.*, lv, hand, deg, len);
        } else {
            const m = idle.mark("hand", pose.frame, bx, ground);
            try beam(env, cv.*, lv, .{ @round(m.x), @round(m.y) }, idle_angle[pose.frame], len);
            if (pose.beam > 0 and pose.beam < 1.01 and t >= 2 and t < 2 + lv.ignite) {
                ignite(cv.*, li, t - 2, .{ @round(m.x), @round(m.y) }, idle_angle[pose.frame]);
            }
        }
        if (k) |kk| spark(cv.*, li, kk, contact[0], contact[1]);
    }
    return out;
}

fn ignite(cv: Canvas, li: usize, i: usize, hand: [2]f64, deg: f64) void {
    const at = tip_of(hand, deg, 4);
    switch (li) {
        0 => cv.put(at[0], at[1], 'W'),
        1 => fx.star(cv, at[0], at[1], 3 - f(i), 3 - f(i), "Wi"),
        else => {
            fx.loop(cv, at[0], at[1], 3 + f(i) * 2, 3 + f(i) * 2, if (i < 2) 'W' else 'l', 0, 0);
            fx.star(cv, at[0], at[1], 4, 4, "Wl");
        },
    }
}

test "the dash eases out: fast first, slower after, ends at its distance" {
    for ([_]Ease{ .cubic, .quart, .expo }) |e| {
        try std.testing.expectApproxEqAbs(@as(f64, 1), ease_out(e, 1), 1e-9);
        const first = ease_out(e, 0.25) - ease_out(e, 0);
        const last = ease_out(e, 1) - ease_out(e, 0.75);
        try std.testing.expect(first > 3 * last);
    }
}

test "the strip: ignite, a hit stop as long as the level, the beam off at the loop" {
    for (levels) |lv| {
        const plan = timeline(lv, .thrust);
        var frozen: usize = 0;
        for (plan) |p| frozen += @intFromBool(p.frozen);
        try std.testing.expectEqual(lv.stop, frozen);
        try std.testing.expectEqual(@as(f64, 0), plan[0].beam);
        try std.testing.expectEqual(@as(f64, 0), plan[frames - 1].beam);
        try std.testing.expectEqual(lv.dash, plan[frames - 1].dash);
    }
}
