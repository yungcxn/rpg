//! the vampire weapon sets' review strips: the stage every move is drawn on, the four sets

const std = @import("std");
const palette = @import("palette");
const art = @import("art");
const Env = @import("Env.zig");
const Canvas = @import("Canvas.zig");
const Rig = @import("Rig.zig");
const FormStrip = @import("Strip.zig");
const form_fx = @import("fx.zig");
const talons = @import("vampire_sets/talons.zig");
const bats = @import("vampire_sets/bats.zig");
const blood = @import("vampire_sets/blood.zig");
const wrong_shadow = @import("vampire_sets/wrong_shadow.zig");

pub const frames = 56;
pub const side_w = 208;
pub const side_h = 96;
pub const side_ground: f64 = 84;
// facing down: the vampire stands high, the crabs in front below it
pub const front_ground: f64 = 46;

const float = form_fx.float;

pub const crab_spec: Rig.Spec = .{
    .frame_w = 64,
    .center = 33,
    .ground = 27,
    .mark_dx = 0,
    .mark_dy = 0,
};

/// the rigs a strip draws: the vampire's move and the crab's idle and hurt
pub const Cast = struct {
    vampire: Rig,
    crab: Rig,
    hurt: Rig,
    walk: Rig,
    jab: Rig,

    pub fn load(env: Env, move: []const u8) !Cast {
        const name = try std.fmt.allocPrint(env.arena, "set_{s}", .{move});
        return .{
            .vampire = try env.rig(name, Env.vampire_spec),
            .crab = try env.rig("crab_idle", crab_spec),
            .hurt = try env.rig("crab_hurt", crab_spec),
            .walk = try env.rig("set_walk", Env.vampire_spec),
            .jab = try env.rig("crab_jab", crab_spec),
        };
    }
};

/// a schedule of rig frames, each held for a count of strip frames, flattened
pub fn timeline(comptime keys: []const [2]u8) [frames]u8 {
    var out: [frames]u8 = undefined;
    var at: usize = 0;
    for (keys) |key| for (0..key[1]) |_| {
        if (at < frames) out[at] = key[0];
        at += 1;
    };
    while (at < frames) : (at += 1) out[at] = keys[keys.len - 1][0];
    return out;
}

/// the strip frames past a moment, or null before it
pub fn since(t: usize, start: usize) ?usize {
    return if (t >= start) t - start else null;
}

pub fn lerp(a: f64, b: f64, t: f64) f64 {
    return a + (b - a) * std.math.clamp(t, 0, 1);
}

pub fn ease_out(t: f64) f64 {
    const u = 1 - std.math.clamp(t, 0, 1);
    return 1 - u * u * u;
}

pub fn ease_in(t: f64) f64 {
    const u = std.math.clamp(t, 0, 1);
    return u * u;
}

/// the blood shield (kb/design/forms.txt): an airy red rim around the body growing with the
/// stacks; the half behind the body first, the half in front after it; a fresh stack pops
pub const Half = enum { back, front };

pub fn shield(c: Canvas, cx: f64, gy: f64, stacks: f64, t: usize, half: Half) void {
    if (stacks <= 0.05) return;
    const rx = 7 + 1.6 * stacks;
    const ry = 3.2 + 0.7 * stacks;
    const mid_y = gy - 12 - 0.4 * stacks;
    const dots: usize = @intFromFloat(@round(34 + 8 * stacks));
    for (0..dots) |i| {
        const a = float(i) / float(dots) * std.math.tau + float(t) * 0.035;
        const front = @sin(a) > 0;
        if (front != (half == .front)) continue;
        if ((i + t / 3) % 2 == 1) continue;
        const x = cx + @cos(a) * rx;
        const y = mid_y + @sin(a) * ry;
        const lit = @cos(a) < -0.3 and @sin(a) < 0;
        c.put(x, y, if (lit) .pink else .red);
    }
    const arc_dots: usize = @intFromFloat(@round(22 + 6 * stacks));
    for (0..arc_dots) |i| {
        const a = float(i) / float(arc_dots) * std.math.pi;
        const x = cx + @cos(a) * rx;
        const y = mid_y - @sin(a) * (12 + 1.3 * stacks);
        if (half == .front and @abs(@cos(a)) < 0.55) continue;
        if (half == .back and @abs(@cos(a)) >= 0.55) continue;
        if ((i + t / 4) % 3 == 0) continue;
        c.put(x, y, if (@cos(a) < -0.2) .pink else .red);
    }
}

/// a stack gained: a ring of pink and snow sparks flying out of the rim for a few frames
pub fn pop(c: Canvas, x: f64, y: f64, age: usize) void {
    if (age > 5) return;
    const r = 2 + float(age) * 2.2;
    for (0..8) |k| {
        const a = float(k) / 8 * std.math.tau + 0.3;
        const color: palette.Color = switch (age) {
            0...1 => .snow,
            2...3 => .pink,
            else => .red,
        };
        c.put(x + @cos(a) * r, y + @sin(a) * r * 0.7, color);
    }
    if (age < 2) c.put(x, y, .snow);
}

const bat_rows = [3][]const []const u8{
    Canvas.rows(&.{ "n..k.k..n", "kn.krk.nk", ".nkkkkkn.", "....k...." }),
    Canvas.rows(&.{ "...k.k...", ".nnkrknn.", "nnkkkkknn", "k.n.k.n.k" }),
    Canvas.rows(&.{ "...k.k...", "...krk...", ".nnkkknn.", "nk.n.n.kn" }),
};
const bat_folded = Canvas.rows(&.{ "k.k", "krk", "nkn", ".n." });

/// a bat in flight, its wing beat by phase (0 up, 1 level, 2 down)
pub fn bat(c: Canvas, x: f64, y: f64, phase: usize) void {
    form_fx.stamp(c, bat_rows[phase % 3], x, y, 1);
}

pub fn bat_beat(t: usize, seed: usize) usize {
    return (t + seed) % 4 % 3;
}

pub fn bat_clinging(c: Canvas, x: f64, y: f64) void {
    form_fx.stamp(c, bat_folded, x, y, 1);
}

/// a drop of blood in flight: a round head with a lit side and a tapering trail
pub fn drop(c: Canvas, x: f64, y: f64, dx: f64, dy: f64) void {
    const len = @max(0.001, std.math.hypot(dx, dy));
    const ux = dx / len;
    const uy = dy / len;
    c.put(x - ux * 4, y - uy * 4, .wine);
    c.put(x - ux * 3, y - uy * 3, .wine);
    c.put(x - ux * 2, y - uy * 2, .red);
    c.put(x - ux, y - uy, .red);
    c.put(x, y, .red);
    c.put(x + 1, y, .red);
    c.put(x, y + 1, .wine);
    c.put(x + 1, y + 1, .red);
    c.put(x, y - 1, .pink);
}

/// a drop thrown from `from` landing on `to` along a lifted arc, at its fraction `u`
pub fn arc_drop(c: Canvas, from: [2]f64, to: [2]f64, lift: f64, u: f64) void {
    if (u < 0 or u > 1) return;
    const at = arc_at(from, to, lift, u);
    const ahead = arc_at(from, to, lift, @min(1, u + 0.05));
    drop(c, at[0], at[1], ahead[0] - at[0], ahead[1] - at[1]);
}

pub fn arc_at(from: [2]f64, to: [2]f64, lift: f64, u: f64) [2]f64 {
    const x = lerp(from[0], to[0], u);
    const y = lerp(from[1], to[1], u) - @sin(u * std.math.pi) * lift;
    return .{ x, y };
}

/// blood on the ground: a flat splat that dries from red to wine
pub fn splat(c: Canvas, x: f64, y: f64, size: f64, age: usize) void {
    const fresh = age < 12;
    const n: usize = @intFromFloat(@round(3 + size * 3));
    for (0..n) |k| {
        const a = form_fx.noise(k, @intFromFloat(@round(x * 7 + y))) * std.math.tau;
        const r = form_fx.noise(k + 9, @intFromFloat(@round(x))) * size;
        c.put(
            x + @cos(a) * r * 1.6,
            y + @sin(a) * r * 0.6,
            if (fresh and k % 3 == 0) .red else .wine,
        );
    }
    c.put(x, y, if (fresh) .red else .wine);
}

/// a gout of blood from a wound: drops thrown up and out, falling back to the ground
pub fn gout(c: Canvas, x: f64, y: f64, gy: f64, age: usize, seed: usize, power: f64) void {
    for (0..9) |k| {
        const spread = (form_fx.noise(k, seed) - 0.5) * 1.6;
        const up = 1.2 + form_fx.noise(k + 3, seed) * 1.4 * power;
        const tt = float(age) * 0.9;
        const px = x + spread * tt * 1.6;
        const py = y - up * tt + 0.09 * tt * tt * 2;
        if (py > gy) continue;
        const dark: palette.Color = if (k % 3 == 0) .wine else .red;
        const color: palette.Color = if (k % 4 == 0) .pink else dark;
        c.put(px, py, color);
        if (age < 3) c.put(px, py + 1, .red);
    }
}

/// talon cuts side by side along a bowed path: fresh a snow edge with pink under it, then
/// red, then dark and broken, then gone
pub const Ramp = struct {
    edge: palette.Color,
    tail: palette.Color,
    under: palette.Color,
    mid: palette.Color,
    mid_lit: palette.Color,
    old: palette.Color,
};

pub const blood_ramp: Ramp = .{
    .edge = .snow,
    .tail = .peach,
    .under = .pink,
    .mid = .red,
    .mid_lit = .pink,
    .old = .wine,
};

pub const night_ramp: Ramp = .{
    .edge = .purple,
    .tail = .navy,
    .under = .ink,
    .mid = .navy,
    .mid_lit = .purple,
    .old = .ink,
};

pub fn claws(
    c: Canvas,
    from: [2]f64,
    to: [2]f64,
    bow: f64,
    age: usize,
    count: usize,
    gap: f64,
    ramp: Ramp,
) void {
    if (age > 4) return;
    const dx = to[0] - from[0];
    const dy = to[1] - from[1];
    const len = std.math.hypot(dx, dy);
    const nx = -dy / len;
    const ny = dx / len;
    const steps: usize = @intFromFloat(@round(len * 2));
    for (0..count) |k| {
        const off = (float(k) - float(count - 1) / 2) * gap;
        const shorter = 0.12 * float(k % 2);
        for (0..steps + 1) |s| {
            const u = float(s) / float(steps);
            if (u < shorter or u > 1 - shorter * 0.5) continue;
            const swell = @sin(u * std.math.pi);
            const x = from[0] + dx * u + nx * (off + bow * swell);
            const y = from[1] + dy * u + ny * (off + bow * swell);
            switch (age) {
                0 => {
                    c.put(x + nx, y + ny, ramp.under);
                    c.put(x, y, if (swell > 0.4) ramp.edge else ramp.tail);
                },
                1 => {
                    c.put(x + nx, y + ny, ramp.old);
                    c.put(x, y, if (swell > 0.75) ramp.mid_lit else ramp.mid);
                },
                2 => c.put(x, y, if (swell > 0.3) ramp.mid else ramp.old),
                else => if (Canvas.keep_at(
                    x,
                    y,
                    0.75 - float(age - 3) * 0.35,
                )) c.put(x, y, ramp.old),
            }
        }
    }
}

/// a cut left on a mob: an inked red slash with a bright edge, a drop falling now and then
/// into a small pool under it
pub fn wound(c: Canvas, x: f64, y: f64, gy: f64, t: usize, seed: usize) void {
    c.put(x - 2, y + 2, .ink);
    c.put(x - 1, y + 2, .wine);
    c.put(x - 1, y + 1, .red);
    c.put(x, y, .red);
    c.put(x + 1, y - 1, .pink);
    c.put(x + 2, y - 2, .ink);
    c.put(x, y + 1, .ink);
    const period = 10 + seed % 4;
    const fall = (t + seed * 5) % period;
    const dy = float(fall) * float(fall) * 0.3;
    if (y + 2 + dy < gy) c.put(x - 1, y + 2 + dy, .red) else c.put(x - 1, gy + 1, .red);
    c.put(x - 1 + float(seed % 2), gy + 1, .wine);
}

/// a thread of blood between two points, sagging, a pulse running along it toward `to`
pub fn thread(c: Canvas, from: [2]f64, to: [2]f64, sag: f64, t: usize, bright: bool) void {
    const len = std.math.hypot(to[0] - from[0], to[1] - from[1]);
    const steps: usize = @intFromFloat(@round(len * 1.5) + 1);
    const pulse = @mod(float(t) * 0.09, 1.0);
    for (0..steps + 1) |s| {
        const u = float(s) / float(steps);
        const x = lerp(from[0], to[0], u);
        const y = lerp(from[1], to[1], u) + @sin(u * std.math.pi) * sag;
        const near = @abs(u - pulse) < 0.06;
        const lit: palette.Color = if (bright) .snow else .pink;
        const body: palette.Color = if (bright) .red else .wine;
        const color = if (near) lit else body;
        if (!bright and !near and s % 2 == 1) {
            c.put(x, y, .red);
            continue;
        }
        c.put(x, y, color);
    }
}

/// a ring of dust kicked up off the ground
pub fn dust(c: Canvas, x: f64, gy: f64, age: usize, size: f64) void {
    if (age > 9) return;
    const r = size * (0.4 + ease_out(float(age) / 9) * 1.2);
    const keep = 1 - float(age) / 10;
    for (0..18) |k| {
        const a = float(k) / 18 * std.math.tau;
        const px = x + @cos(a) * r;
        const py = gy + @sin(a) * r * 0.32 - float(age) * 0.25 * @max(0, -@sin(a));
        if (!Canvas.keep_at(px, py, keep)) continue;
        c.put(px, py, if (k % 3 == 0) .snow else .sand);
    }
    if (age < 5) for (0..5) |k| {
        const a = std.math.pi + float(k) / 4 * std.math.pi;
        c.put(x + @cos(a) * r * 0.6, gy - 2 - float(age) * 0.8 + @sin(a), .sand);
    };
}

/// a hit: a short white star with a pink rim
pub fn hit(c: Canvas, x: f64, y: f64, age: usize, big: bool) void {
    if (age > 2) return;
    const arm: f64 = if (big) 4 else 2.5;
    const grow: f64 = if (age == 0) 1.0 else 1.4;
    const reach = arm * grow;
    const color: palette.Color = if (age == 0) .snow else .pink;
    var d: f64 = 1;
    while (d <= reach) : (d += 1) {
        for ([4][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |o| {
            c.put(x + o[0] * d, y + o[1] * d, if (d > reach - 1) .pink else color);
        }
    }
    if (big and age == 0) for ([4][2]f64{ .{ 1, 1 }, .{ -1, 1 }, .{ 1, -1 }, .{ -1, -1 } }) |o| {
        c.put(x + o[0] * 2, y + o[1] * 2, .snow);
    };
    c.put(x, y, .snow);
}

pub const Mob = struct {
    x: f64,
    gy: f64,
    hurt: ?usize = null,
    flash: bool = false,
    pale: f64 = 0,
    lift: f64 = 0,
    flip: bool = true,
};

/// a crab facing the vampire (left), its shadow, hurt frames while struck, paling while drained
pub fn crab(c: Canvas, arena: std.mem.Allocator, cast: Cast, t: usize, m: Mob) !void {
    fx_shadow(c, m.x, m.gy, 7 - @min(4, m.lift / 6));
    const gy = m.gy - m.lift;
    if (m.hurt) |frame| {
        try cast.hurt.put(
            arena,
            c,
            @min(2, frame),
            m.x,
            gy,
            .{ .flip = m.flip, .recolor = flashed(m) },
        );
    } else {
        try cast.crab.put(
            arena,
            c,
            (t / 6) % 2,
            m.x,
            gy,
            .{ .flip = m.flip, .recolor = flashed(m) },
        );
    }
    if (m.pale > 0) try cast.crab.put(arena, c, 0, m.x, gy, .{
        .flip = m.flip,
        .keep = m.pale,
        .recolor = .wine,
    });
}

fn flashed(m: Mob) ?palette.Color {
    return if (m.flash) .snow else null;
}

/// a soft ground shadow
pub fn fx_shadow(c: Canvas, cx: f64, gy: f64, half: f64) void {
    form_fx.shade(c, cx, gy + 1, half);
}

/// the vampire's body cut off below a line (sinking into the ground or a pool), as drawn or
/// as a flat silhouette with an ink rim and red eyes (its shadow standing up)
pub fn body_above(
    c: Canvas,
    rig: Rig,
    frame: usize,
    cx: f64,
    gy: f64,
    cut: f64,
    fill: ?palette.Color,
) void {
    const rows = rig.frames[frame];
    const ox = @round(cx - rig.spec.center);
    const oy = @round(gy - rig.spec.ground);
    const solid = struct {
        fn at(r: []const []const u8, i: i64, j: i64) bool {
            if (i < 0 or j < 0 or j >= r.len or i >= r[0].len) return false;
            const g = r[@intCast(j)][@intCast(i)];
            return g != @backingInt(palette.Color.clear) and g != art.Grid.hole;
        }
    }.at;
    for (rows, 0..) |row, j| for (row, 0..) |g, i| {
        const y = oy + float(j);
        if (y >= cut) continue;
        const x = ox + float(i);
        if (g != @backingInt(palette.Color.clear) and g != art.Grid.hole) {
            if (fill) |color| {
                const ii: i64 = @intCast(i);
                const jj: i64 = @intCast(j);
                const front = !solid(rows, ii + 1, jj) or !solid(rows, ii, jj - 1);
                const back = !solid(rows, ii - 1, jj);
                const edge: palette.Color = if (back) .ink else color;
                c.put(x, y, if (front) .purple else edge);
            } else c.put_raw(x, y, g);
        }
    };
    if (fill != null) {
        const face = rig.mark("face", frame, cx, gy);
        if (face.y < cut) {
            c.put(face.x + 1, face.y, .red);
            c.put(face.x - 1, face.y, .red);
        }
    }
}

/// the body laid flat on the ground away from a low sun: each px moved along the ground by
/// its height times `length`, the body's width spread across the ground's depth; dithered
/// dark with an ink rim
pub fn long_shadow(
    c: Canvas,
    rig: Rig,
    frame: usize,
    cx: f64,
    gy: f64,
    length: f64,
    color: palette.Color,
) void {
    const rows = rig.frames[frame];
    const ox = @round(cx - rig.spec.center);
    const oy = @round(gy - rig.spec.ground);
    for (rows, 0..) |row, j| for (row, 0..) |g, i| {
        if (g == @backingInt(palette.Color.clear) or g == art.Grid.hole) continue;
        const height = gy - (oy + float(j));
        if (height < 0) continue;
        const across = (ox + float(i) - cx) * 0.45;
        const sx = cx + height * length;
        const sy = gy + 1 + across;
        for (0..@as(usize, @intFromFloat(@ceil(length)))) |k| {
            const px = sx - float(k);
            c.put(px, sy, if (Canvas.keep_at(px, sy, 0.7)) color else .navy);
        }
    };
}

pub const strips = talons.strips ++ bats.strips ++ blood.strips ++ wrong_shadow.strips;

/// drops caught but not yet a stack (3 make one): beads circling the chest
pub fn pending(c: Canvas, cx: f64, gy: f64, count: usize, t: usize) void {
    for (0..count) |k| {
        const a = float(t) * 0.22 + float(k) * std.math.tau / 3;
        const x = cx + @cos(a) * 9;
        const y = gy - 13 + @sin(a) * 3;
        c.put(x, y, .red);
        c.put(x + 1, y, .red);
        c.put(x, y + 1, .wine);
        c.put(x, y - 1, .pink);
    }
}
