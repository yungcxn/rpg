//! the cyborg's beam saber kit: its review strips

const std = @import("std");
const palette = @import("palette");
const Env = @import("Env.zig");
const Canvas = @import("Canvas.zig");
const Strip = @import("Strip.zig");
const Rig = @import("Rig.zig");
const fx = @import("fx.zig");
const slash = @import("slash.zig");
const art = @import("art");
const engine_vecmath = @import("engine:vecmath.zig");

const floor = fx.ground - 1;
const rad = std.math.pi / 180.0;
const tau = std.math.tau;

pub const Move = enum { chop, thrust };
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
    style: art.blade_saber.Style,
    len: usize,
    stop: usize,
    ignite: usize,
    dash: f64,
    dash_frames: usize,
    ease: Ease,
    bands: []const palette.Color,
    lance: []const palette.Color,
    tip_round: usize,
    ghosts: []const palette.Color,
    glow: ?palette.Color,
    outline: palette.Color,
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
        .bands = &.{ .snow, .sky, .blue },
        .lance = &.{ .blue, .sky, .snow },
        .tip_round = 1,
        .ghosts = &.{ .sky, .blue },
        .glow = null,
        .outline = .blue,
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
        .bands = &.{ .snow, .pink, .pink, .red, .red, .wine },
        .lance = &.{ .wine, .red, .red, .pink, .snow },
        .tip_round = 1,
        .ghosts = &.{ .pink, .red, .wine },
        .glow = null,
        .outline = .wine,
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
        .bands = &.{ .snow, .lime, .lime, .lime, .lime, .navy, .navy },
        .lance = &.{ .navy, .lime, .lime, .lime, .snow, .snow },
        .tip_round = 2,
        .ghosts = &.{ .snow, .lime, .lime, .navy, .navy },
        .glow = .lime,
        .outline = .navy,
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

fn timeline(level: Level, move: Move) [frames]Pose {
    var out: [frames]Pose = @splat(.{});
    var t: usize = 2;
    for (0..level.ignite) |i| {
        out[t] = .{ .beam = fx.float(i + 1) / fx.float(level.ignite) };
        t += 1;
    }
    for (0..2) |_| {
        out[t] = .{ .arc = true, .phase = 0, .beam = 1 };
        t += 1;
    }
    var dx: f64 = 0;
    if (move == .thrust) for (1..level.dash_frames) |i| {
        dx = level.dash * ease_out(level.ease, fx.float(i) / fx.float(level.dash_frames));
        out[t] = .{ .arc = true, .frame = 1, .phase = 1, .beam = 1, .smear = 0, .dash = dx };
        t += 1;
    };
    const struck = t;
    dx = if (move == .thrust) level.dash else 0;
    out[t] = .{ .arc = true, .frame = 1, .phase = 1, .beam = 1, .smear = 0, .hit = 0, .dash = dx };
    t += 1;
    for (0..level.stop) |_| {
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

fn phases(rig: Rig, cx: f64) [5]Phase {
    var hands: [4]Rig.Mark = undefined;
    for (&hands, 0..) |*h, i| h.* = rig.mark("hand", i, cx, fx.ground);
    const drive = (hands[1].x - hands[0].x) * @cos(hands[1].angle * rad) +
        (hands[1].y - hands[0].y) * @sin(hands[1].angle * rad);
    const stab = @abs(engine_vecmath.turn(hands[0].angle, hands[1].angle)) < 40 and drive >= 3;
    const body = [5]usize{ 0, 1, 1, 2, 3 };
    var out: [5]Phase = undefined;
    for (&out, body, 0..) |*p, b, i| {
        var deg = @round(hands[b].angle);
        if (i == 2) deg = if (stab)
            @round(hands[1].angle)
        else
            @round(hands[1].angle + engine_vecmath.turn(hands[1].angle, hands[2].angle) / 2);
        p.* = .{ .hand = .{ @round(hands[b].x), @round(hands[b].y) }, .deg = deg };
    }
    return out;
}

fn reach(level: Level, len: usize) f64 {
    return art.blade_saber.tip(.{
        .hand = .{ 0, 0 },
        .deg = 0,
        .len = len,
        .style = level.style,
    }) + 1;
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

// the beam drawn alone first: its glow rings only the beam's own outline px, and nothing shows
// below the floor
fn beam(env: Env, canvas: Canvas, level: Level, hand: [2]f64, deg: f64, len: usize) !void {
    const grid = try art.Grid.init(env.arena, canvas.w, canvas.h);
    const px = grid.px;
    art.blade_saber.blade(grid, .{ .hand = hand, .deg = deg, .len = len, .style = level.style });
    for (0..canvas.h) |y| for (0..canvas.w) |x| {
        const v = px[y * canvas.w + x];
        if (fx.float(y) > floor) continue;
        if (v != 0) {
            canvas.put_raw(fx.float(x), fx.float(y), v);
            continue;
        }
        const g = level.glow orelse continue;
        if (len < 4) continue;
        var near = false;
        for ([4][2]i64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |o| {
            const nx = @as(i64, @intCast(x)) + o[0];
            const ny = @as(i64, @intCast(y)) + o[1];
            if (nx < 0 or ny < 0 or nx >= canvas.w or ny >= canvas.h) continue;
            const n = px[@as(usize, @intCast(ny)) * canvas.w + @as(usize, @intCast(nx))];
            if (n == @backingInt(level.outline)) near = true;
        }
        if (near) canvas.put_raw(fx.float(x), fx.float(y), @backingInt(g));
    };
}

fn spark(canvas: Canvas, level_index: usize, k: usize, x: f64, y: f64) void {
    const kf = fx.float(k);
    switch (level_index) {
        0 => switch (k) {
            0 => fx.star(canvas, x, y, 3, 3, &.{ .snow, .sky }),
            1, 2 => for (0..4) |q| {
                const a = fx.float(q) * tau / 4 + 0.785;
                const color: palette.Color = if (k == 1) .sky else .blue;
                canvas.put(x + @cos(a) * (2 + kf), y + @sin(a) * (2 + kf), color);
            },
            else => {},
        },
        1 => {
            switch (k) {
                0 => {
                    canvas.line(x - 4, y - 4, x + 4, y + 4, &.{.snow});
                    canvas.line(x - 4, y + 4, x + 4, y - 4, &.{.snow});
                    canvas.disc(x, y, 1.5, .snow, 1.0);
                },
                1 => {
                    fx.loop(canvas, x, y, 3.5, 3.5, .pink, 0, 0);
                    for (0..4) |q| fx.ray(
                        canvas,
                        x,
                        y,
                        fx.float(q) * tau / 4 + 0.785,
                        6,
                        &.{ .snow, .pink },
                    );
                },
                2, 3 => fx.loop(canvas, x, y, 3 + kf, 3 + kf, .red, 4, kf),
                else => {},
            }
            if (k >= 1 and k < 7) for (0..6) |e| {
                const a = -std.math.pi * (0.1 + 0.8 * fx.noise(e, 21));
                const v = 1.6 + fx.noise(21, e);
                const ex = x + @cos(a) * v * kf;
                const ey = y + @sin(a) * v * kf + 0.3 * kf * kf;
                if (ey < floor) canvas.put(ex, ey, if (k < 4) .pink else .red);
            };
        },
        else => {
            switch (k) {
                0 => {
                    canvas.disc(x, y, 3, .snow, 1.0);
                    for (0..8) |q| fx.ray(
                        canvas,
                        x,
                        y,
                        fx.float(q) * tau / 8 + 0.2,
                        10,
                        &.{ .snow, .snow, .lime },
                    );
                },
                1 => {
                    fx.loop(canvas, x, y, 6, 6, .snow, 0, 0);
                    fx.loop(canvas, x, y, 5, 5, .lime, 0, 0);
                    canvas.line(x - 7, y, x + 7, y, &.{.snow});
                    canvas.line(x, y - 7, x, y + 7, &.{.snow});
                },
                2, 3, 4 => fx.loop(
                    canvas,
                    x,
                    y,
                    6 + kf * 2,
                    6 + kf * 2,
                    if (k < 3) .snow else .lime,
                    6,
                    kf,
                ),
                else => {},
            }
            if (k >= 1 and k < 10) for (0..8) |e| {
                const a = fx.float(e) * tau / 8 + kf * 0.35;
                const d = 3 + kf * 1.8;
                const ex = x + @cos(a) * d;
                const ey = y + @sin(a) * d * 0.8 + 0.18 * kf * kf;
                if (ey >= floor) continue;
                canvas.put(ex, ey, if (e % 2 == 0) .snow else .lime);
                if (k < 6) canvas.put(ex + 1, ey, .lime);
            };
        },
    }
}

fn cut_mark(canvas: Canvas, k: usize, x: f64, y: f64) void {
    if (k > 8) return;
    const g: []const palette.Color = switch (k) {
        0...2 => &.{.snow},
        3...5 => &.{.lime},
        else => &.{.navy},
    };
    canvas.line(x - 5, y - 4, x + 5, y + 3, g);
}

const Swing = struct { ph: [5]Phase, r: f64, a0: f64 };

fn chop_smear(canvas: Canvas, level: Level, level_index: usize, sw: Swing, age: usize) void {
    const c = sw.ph[1];
    const head = [4]f64{ sw.ph[1].deg + 12, sw.ph[2].deg, sw.ph[3].deg, sw.ph[3].deg };
    const eats = [4]f64{ 0, 0.4, 0.72, 0.9 };
    const base: slash.Sweep = .{
        .cx = c.hand[0],
        .cy = c.hand[1],
        .r0 = sw.r * 0.86,
        .r1 = sw.r * (1 + 0.07 * fx.float(level_index)),
        .a0 = sw.a0,
        .a1 = head[age],
        .thick = level.thick * (1 - fx.float(age) * 0.22),
        .bands = level.bands,
        .eat = eats[age],
        .floor = floor,
    };
    var s = base;
    s.breaks = if (level_index == 0) @as(usize, @min(age, 1)) else 1;
    s.feather = if (level_index == 0) 0 else 4 - level_index;
    if (level_index == 0) s.bands = if (age == 0) &.{ .snow, .sky, .blue } else &.{ .sky, .blue };
    slash.sweep(canvas, s);
    if (level_index >= 1) {
        var inner = base;
        inner.r0 = base.r0 - 5;
        inner.r1 = base.r1 - level.thick - 2;
        inner.thick = 1.5;
        inner.bands = if (level_index == 1) &.{.pink} else &.{.snow};
        inner.eat = @min(0.95, base.eat + 0.3);
        slash.sweep(canvas, inner);
    }
    if (level_index == 2) {
        var line2 = base;
        line2.r0 = base.r0 - 2;
        line2.r1 = base.r1 - 4;
        line2.thick = 1;
        line2.bands = &.{.snow};
        line2.eat = @min(0.95, base.eat + 0.15);
        slash.sweep(canvas, line2);
        for ([2]f64{ 0.38, 0.66 }, 0..) |t, q| {
            if (t < base.eat) continue;
            const deg = sw.a0 + (head[age] - sw.a0) * t;
            slash.ghost_line(
                canvas,
                c.hand[0],
                c.hand[1],
                deg,
                6,
                sw.r * (0.75 + t * 0.2),
                if (q == 0) .navy else .lime,
                floor,
            );
        }
    }
    slash.speed_lines(canvas, base, level_index * 2 + 1, if (level_index == 0) .sky else .snow);
}

const Layer = enum { behind, front };

fn thrust_smear(
    canvas: Canvas,
    level: Level,
    level_index: usize,
    path: [3]f64,
    age: usize,
    layer: Layer,
) void {
    const eat = ([4]f64{ 0, 0.45, 0.75, 0.9 })[age];
    const back = path[0];
    const tip = [2]f64{ path[1], path[2] };
    const lead = ([3]f64{ 4, 8, 13 })[level_index];
    if (layer == .behind) {
        const lines = level_index + 2;
        for (0..lines) |q| {
            const y = tip[1] - 12 + fx.float(q) * 18 / fx.float(lines) + fx.float(q % 2);
            const end = tip[0] - 24 - fx.float(q % 3) * 3;
            const from = back + (end - back) * eat;
            if (end - from < 2) continue;
            const g = level.ghosts[@min(level.ghosts.len - 1, q % 2 + age)];
            canvas.line(from, y, end, y, &.{g});
        }
        return;
    }
    slash.lance(canvas, .{
        .x0 = tip[0] - 14 - fx.float(level_index) * 4,
        .x1 = tip[0] + lead * (1 - fx.float(age) * 0.3),
        .y = tip[1],
        .thick = level.thick * 0.75 * (1 - fx.float(age) * 0.2),
        .bands = level.lance,
        .eat = eat,
        .breaks = @min(age, 1),
        .round = level.tip_round,
        .floor = floor,
    });
}

pub fn level_frames(env: Env, level_number: usize, move: Move) ![]Canvas {
    const level = levels[level_number - 1];
    const level_index = level_number - 1;
    const arc = try env.rig(if (move == .chop) "sab_chop" else "sab_thrust", Env.cyborg_spec);
    const idle = try env.rig("sab_idle", Env.cyborg_spec);
    const cx: f64 = if (move == .chop) 44 else 30;
    const ph = phases(arc, cx);
    const full = reach(level, level.len);
    const sw: Swing = .{ .ph = ph, .r = full, .a0 = ph[0].deg - 10 };
    const plan = timeline(level, move);
    const contact = blk: {
        const tip = tip_of(ph[1].hand, ph[1].deg, full);
        break :blk if (move == .chop) tip else .{ tip[0] + level.dash, tip[1] };
    };
    const dummy_x = if (move == .chop) contact[0] - 4 else contact[0] - 2;
    const out = try env.arena.alloc(Canvas, frames);
    var history: [frames]f64 = @splat(0);
    for (out, plan, 0..) |*canvas, pose, t| {
        canvas.* = try env.canvas(3);
        history[t] = pose.dash;
        const k = pose.hit;
        const struck = k != null and k.? <= level.stop;
        if (level_index == 2 and k != null and k.? == 0) fx.dim(canvas.*);
        const shake: f64 = if (pose.frozen and t % 2 == 0) 1 else 0;
        try canvas.dummy(env.arena, dummy_x + shake, fx.ground - 11, .{ .flash = struck });
        if (level_index == 2 and move == .chop and k != null) cut_mark(
            canvas.*,
            k.?,
            dummy_x + 6,
            fx.ground - 6,
        );
        const bx = cx + pose.dash;
        fx.shade(canvas.*, bx, fx.ground + 1, 7);
        const fading = if (k) |kk| kk else 0;
        if (move == .thrust and pose.arc and pose.dash > 0 and fading < 3) {
            const count = ([3]usize{ 2, 3, 5 })[level_index] -| fading;
            var drawn: usize = 0;
            var back = t;
            while (back > 0 and drawn < count) {
                back -= 1;
                if (!plan[back].arc) break;
                if (history[back] >= pose.dash - 0.5) continue;
                const g = level.ghosts[@min(level.ghosts.len - 1, drawn)];
                const gx = cx + history[back];
                const fr = plan[back].frame;
                fx.ghost(canvas.*, arc, fr, gx, fx.ground, g, 1.0);
                drawn += 1;
            }
        }
        const tip = tip_of(ph[1].hand, ph[1].deg, full);
        const path = [3]f64{ ph[0].hand[0] - 10, tip[0] + pose.dash, tip[1] };
        const smear = if (pose.phase != null) pose.smear else null;
        if (smear) |age| {
            if (move == .chop) chop_smear(canvas.*, level, level_index, sw, age) else {
                thrust_smear(canvas.*, level, level_index, path, age, .behind);
            }
        }
        const rig = if (pose.arc) arc else idle;
        fx.body(canvas.*, rig, pose.frame, bx, fx.ground, null);
        if (smear) |age| if (move == .thrust) {
            thrust_smear(canvas.*, level, level_index, path, age, .front);
        };
        const len: usize = @intFromFloat(@round(fx.float(level.len) * pose.beam));
        if (pose.phase) |p| {
            const hand = [2]f64{ ph[p].hand[0] + pose.dash, ph[p].hand[1] };
            const deg = floored(hand, ph[p].deg, reach(level, len));
            try beam(env, canvas.*, level, hand, deg, len);
        } else {
            const m = idle.mark("hand", pose.frame, bx, fx.ground);
            const hand = .{ @round(m.x), @round(m.y) };
            try beam(env, canvas.*, level, hand, idle_angle[pose.frame], len);
            if (pose.beam > 0 and pose.beam < 1.01 and t >= 2 and t < 2 + level.ignite) {
                ignite(canvas.*, level_index, t - 2, hand, idle_angle[pose.frame]);
            }
        }
        if (k) |kk| spark(canvas.*, level_index, kk, contact[0], contact[1]);
    }
    return out;
}

fn ignite(canvas: Canvas, level_index: usize, i: usize, hand: [2]f64, deg: f64) void {
    const at = tip_of(hand, deg, 4);
    switch (level_index) {
        0 => canvas.put(at[0], at[1], .snow),
        1 => fx.star(canvas, at[0], at[1], 3 - fx.float(i), 3 - fx.float(i), &.{ .snow, .pink }),
        else => {
            fx.loop(
                canvas,
                at[0],
                at[1],
                3 + fx.float(i) * 2,
                3 + fx.float(i) * 2,
                if (i < 2) .snow else .lime,
                0,
                0,
            );
            fx.star(canvas, at[0], at[1], 4, 4, &.{ .snow, .lime });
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
    for (levels) |level| {
        const plan = timeline(level, .thrust);
        var frozen: usize = 0;
        for (plan) |p| frozen += @intFromBool(p.frozen);
        try std.testing.expectEqual(level.stop, frozen);
        try std.testing.expectEqual(@as(f64, 0), plan[0].beam);
        try std.testing.expectEqual(@as(f64, 0), plan[frames - 1].beam);
        try std.testing.expectEqual(level.dash, plan[frames - 1].dash);
    }
}

fn strip(comptime level: usize, comptime move: Move) Strip {
    const make = struct {
        fn make(env: Env) anyerror![]Canvas {
            return level_frames(env, level, move);
        }
    }.make;
    const name = std.fmt.comptimePrint("saber_{d}_{t}", .{ level, move });
    return .{ .name = name, .frames = frames, .make = make, .w = width };
}

pub const strips = [_]Strip{
    strip(1, .chop),   strip(2, .chop),   strip(3, .chop),
    strip(1, .thrust), strip(2, .thrust), strip(3, .thrust),
};
