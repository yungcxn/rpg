//! the vampire weapon sets' review strips: the stage every move is drawn on, the five sets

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
const vampire_sets_shadow = @import("vampire_sets/shadow.zig");
const magic = @import("vampire_sets/magic.zig");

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

/// the blood shield as agreed 2026-12-04/05 (kb/design/forms.txt): a faint sphere of light
/// round the vampire, its circle in perspective on the ground, a green heart going red to the
/// rim, airy and transparent; its size the stacks (the armor), thinning as it fades; the back
/// pass draws the ground circle's far half, the front pass the sphere and the near half
pub const Half = enum { back, front };

const Zone = struct { color: palette.Color, keep: f64 };

/// the sphere's ramp by the distance from its middle (0..1): a dense red rim lit pink at the
/// top left, a thin red band, sparse pink, the green heart
fn shield_zone(d: f64, lit: bool) Zone {
    if (d > 0.88) return .{ .color = if (lit) .pink else .red, .keep = 0.3 };
    if (d > 0.7) return .{ .color = .red, .keep = 0.1 };
    if (d > 0.42) return .{ .color = .pink, .keep = 0.05 };
    return .{ .color = .lime, .keep = 0.07 };
}

pub fn shield(c: Canvas, cx: f64, gy: f64, stacks: f64, t: usize, half: Half) void {
    if (stacks <= 0.05) return;
    const fade = std.math.clamp(stacks, 0, 1);
    const r = 9 + 1.5 * stacks;
    const vr = r * 1.08;
    const mid_y = gy - 11 - 0.3 * stacks;
    const shimmer = float(t / 3 % 4);
    const ring_ry = r * 0.34;
    const steps: usize = @intFromFloat(@round(r * 7));
    for (0..steps) |i| {
        const a = float(i) / float(steps) * std.math.tau + float(t) * 0.02;
        const near = @sin(a) > 0;
        if (near != (half == .front)) continue;
        const x = cx + @cos(a) * r;
        const y = gy + @sin(a) * ring_ry;
        const density: f64 = if (near) 0.75 else 0.45;
        if (!Canvas.keep_at(x + shimmer, y, density * fade)) continue;
        c.put(x, y, if (near and @cos(a) < -0.4) .pink else .red);
    }
    if (half == .back) return;
    var y = @floor(mid_y - vr);
    while (y <= mid_y + vr) : (y += 1) {
        var x = @floor(cx - r);
        while (x <= cx + r) : (x += 1) {
            const dx = (x - cx) / r;
            const dy = (y - mid_y) / vr;
            const d = @sqrt(dx * dx + dy * dy);
            if (d > 1) continue;
            const lit = dx < -0.2 and dy < -0.2;
            const zone = shield_zone(d, lit);
            if (Canvas.keep_at(x + shimmer, y + float(t / 5 % 4), zone.keep * fade)) {
                c.put(x, y, zone.color);
            }
        }
    }
    const glint_a = 3.75 + @sin(float(t) * 0.15) * 0.1;
    c.put(cx + @cos(glint_a) * r * 0.78, mid_y + @sin(glint_a) * vr * 0.78, .snow);
    if (stacks >= 3) c.put(cx + @cos(glint_a) * r * 0.66, mid_y + @sin(glint_a) * vr * 0.7, .snow);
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
    dark: f64 = 0,
    lift: f64 = 0,
    flip: bool = true,
    frame: ?usize = null,
    shadow: bool = true,
};

/// a crab facing the vampire (left), its shadow, hurt frames while struck, paled (wine) and
/// blackened (ink) by dithers over the frame drawn, none on a flash
pub fn crab(c: Canvas, arena: std.mem.Allocator, cast: Cast, t: usize, m: Mob) !void {
    if (m.shadow) fx_shadow(c, m.x, m.gy, 7 - @min(4, m.lift / 6));
    const gy = m.gy - m.lift;
    const rig = if (m.hurt != null) cast.hurt else cast.crab;
    const frame = if (m.hurt) |hurt| @min(2, hurt) else m.frame orelse (t / 6) % 2;
    try rig.put(arena, c, frame, m.x, gy, .{ .flip = m.flip, .recolor = flashed(m) });
    if (m.flash) return;
    if (m.pale > 0) try rig.put(arena, c, frame, m.x, gy, .{
        .flip = m.flip,
        .keep = m.pale,
        .recolor = .wine,
    });
    if (m.dark > 0) try rig.put(arena, c, frame, m.x, gy, .{
        .flip = m.flip,
        .keep = m.dark,
        .recolor = .ink,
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
    flip: bool,
) void {
    const rows = rig.frames[frame];
    const w = rows[0].len;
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
        const x = ox + float(if (flip) w - 1 - i else i);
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

/// the dark focus's three looks (round 5: black, a reddish and a purplish one; round 6: dusk
/// for the bats' rush, night and blood read the same as dusk, so each now owns its field):
/// which colours the dither lays near the clear ring, in the middle and far out
pub const Focus = enum {
    night,
    blood,
    dusk,

    fn colors(look: Focus) [3]palette.Color {
        return switch (look) {
            .night => .{ .ink, .ink, .ink },
            .blood => .{ .red, .wine, .wine },
            .dusk => .{ .navy, .navy, .ink },
        };
    }

    fn density(look: Focus) f64 {
        return switch (look) {
            .night => 1.3,
            .blood => 1.0,
            .dusk => 1.0,
        };
    }

    fn rim(look: Focus) palette.Color {
        return switch (look) {
            .night => .snow,
            .blood => .red,
            .dusk => .purple,
        };
    }
};

pub const focus_pad: f64 = 26;

/// the dark focus of a full charge (round 5): the whole screen dithers dark round the vampire,
/// he and a padding (`clear`; focus_pad round the vampire alone) stay clear; `strength` (0..1)
/// both thickens the dither and pulls its edge in from past the screen to the padding, so the
/// dark closes in as the charge fills; the clear ring's edge breathes and sparks a few motes;
/// night lays still stars in its black
pub fn focus(c: Canvas, center: [2]f64, clear: f64, strength: f64, look: Focus, t: usize) void {
    if (strength <= 0.01) return;
    const pad = clear + (1 - strength) * 140;
    const colors = look.colors();
    for (0..c.h) |row| for (0..c.w) |col| {
        const x = float(col);
        const y = float(row);
        const dx = (x - center[0]) / pad;
        const dy = (y - center[1]) / (pad * 0.8);
        const angle = std.math.atan2(dy, dx);
        const breathe = 0.05 * @sin(angle * 5 + float(t) * 0.25);
        const d = @sqrt(dx * dx + dy * dy) + breathe;
        if (d < 1) continue;
        const depth = std.math.clamp((d - 1) / 0.9, 0, 1);
        const keep = @min(0.95, strength * (0.3 + 0.5 * depth) * look.density());
        if (!Canvas.keep_at(x, y, keep)) continue;
        const dusk_near = depth < 0.35 or (depth < 0.7 and Canvas.keep_at(x + 2, y + 1, 0.5));
        const band: usize = switch (look) {
            .dusk => if (dusk_near) 0 else 2,
            .night, .blood => @as(usize, @intFromBool(depth >= 0.06)) + @intFromBool(depth >= 0.55),
        };
        c.set(col, row, colors[band]);
    };
    if (look == .night) for (0..14) |k| {
        const sx = form_fx.noise(k, 71) * float(c.w);
        const sy = form_fx.noise(k, 72) * float(c.h) * 0.7;
        const dx = (sx - center[0]) / pad;
        const dy = (sy - center[1]) / (pad * 0.8);
        if (dx * dx + dy * dy < 1.4 or (t + k * 5) % 23 == 0) continue;
        if (form_fx.noise(k, 73) < 1 - strength) continue;
        c.put(sx, sy, if (k % 3 == 0) .sky else .navy);
    };
    for (0..10) |k| {
        const a = float(k) / 10 * std.math.tau + float(t) * 0.05 + form_fx.noise(k, t / 8);
        const life = float((t + k * 3) % 8) / 8;
        const r = pad * (1.02 + life * 0.15);
        if (!Canvas.keep_at(float(k), float(t), strength * (1 - life))) continue;
        c.put(center[0] + @cos(a) * r, center[1] + @sin(a) * r * 0.8, look.rim());
    }
}

pub const strips = talons.strips ++ bats.strips ++ blood.strips ++
    vampire_sets_shadow.strips ++ magic.strips;

/// a drop flying home in the heal hit's style, a size smaller: a red head with a pink heart and
/// a snow glint, its trail thinning to wine along the bowed path
pub fn drop_home(c: Canvas, from: [2]f64, to: [2]f64, u: f64, lift: f64) void {
    if (u < 0 or u > 1) return;
    const lags = [_]f64{ 0.24, 0.17, 0.1, 0.05 };
    for (lags, 0..) |lag, k| {
        if (u - lag < 0) continue;
        const at = arc_at(from, to, lift, u - lag);
        switch (k) {
            0 => c.put(at[0], at[1], .wine),
            1 => c.put(at[0], at[1], .red),
            else => c.disc(at[0], at[1], 1.0, .red, 1.0),
        }
    }
    const at = arc_at(from, to, lift, u);
    c.disc(at[0], at[1], 1.7, .red, 1.0);
    c.put(at[0], at[1], .pink);
    c.put(at[0] + 1, at[1], .pink);
    c.put(at[0], at[1] - 1, .snow);
}

/// blood thrown off a cut: drops fly out along `dir` (radians, y down) with spread, fall under
/// gravity and lie on the ground as specks, red while fresh, then wine
pub fn spray(
    c: Canvas,
    x: f64,
    y: f64,
    gy: f64,
    age: usize,
    seed: usize,
    count: usize,
    dir: f64,
    speed: f64,
) void {
    const gravity = 0.24;
    const t = float(age);
    for (0..count) |k| {
        const a = dir + (form_fx.noise(k, seed) - 0.5) * 1.3;
        const v = speed * (0.45 + form_fx.noise(k + 17, seed));
        const vx = @cos(a) * v;
        const vy = @sin(a) * v;
        const floor = gy + form_fx.noise(k + 5, seed) * 3 - 1;
        const land = (-vy + @sqrt(vy * vy + 2 * gravity * @max(0, floor - y))) / gravity;
        if (t >= land) {
            const fresh = t - land < 12;
            const lx = x + vx * land;
            c.put(lx, floor, if (fresh) .red else .wine);
            c.put(lx + 1, floor, .wine);
            if (k % 3 == 0) c.put(lx - 1, floor, if (fresh) .red else .wine);
            continue;
        }
        const px = x + vx * t;
        const py = y + vy * t + 0.5 * gravity * t * t;
        const fall = vy + gravity * t;
        const len = @max(0.001, std.math.hypot(vx, fall));
        const ux = vx / len;
        const uy = fall / len;
        if (k % 3 == 0) {
            drop(c, px, py, vx, fall);
            continue;
        }
        c.put(px, py, .red);
        c.put(px + 1, py, .red);
        c.put(px, py - 1, .pink);
        c.put(px - ux * 1.5, py - uy * 1.5, .wine);
    }
}

/// the hand's sweep behind a strike: a band through the hand's last marks, purple at the
/// newest end, navy behind, thinning as it ages
pub fn smear(c: Canvas, points: []const [2]f64, age: usize) void {
    if (age > 2 or points.len < 2) return;
    const keep = 1 - float(age) * 0.35;
    for (points[0 .. points.len - 1], points[1..], 0..) |a, b, i| {
        const newest = i + 2 == points.len;
        const steps: usize = @intFromFloat(@ceil(std.math.hypot(b[0] - a[0], b[1] - a[1]) * 2));
        for (0..steps + 1) |s| {
            const u = float(s) / float(@max(1, steps));
            const x = lerp(a[0], b[0], u);
            const y = lerp(a[1], b[1], u);
            if (!Canvas.keep_at(x, y, keep)) continue;
            c.put(x, y + 1, .navy);
            c.put(x, y, if (newest and age == 0) .purple else .navy);
            if (newest and age == 0) c.put(x, y - 1, .pink);
        }
    }
}

/// the vampire's eyes flaring while it feeds: a pink glint on the eye, steady (the round 4
/// halo blinked every 2 frames off the face: "the eyes flicker weird"), a slow red trail
/// drifting off it
pub fn eyes_flare(c: Canvas, face: Rig.Mark, t: usize) void {
    c.put(face.x, face.y, .red);
    c.put(face.x + 1, face.y, .pink);
    const drift = float(t % 12) / 4;
    if (drift < 2) c.put(face.x + 2 + drift, face.y - drift * 0.5, .red);
}

/// talon cuts for the exaggerated rake: lines a gap apart with clear grass between, fresh a
/// snow core fading to peach at the ends, then red with pink glints, then broken wine
pub fn talon_cuts(c: Canvas, from: [2]f64, to: [2]f64, bow: f64, age: usize, count: usize) void {
    if (age > 5) return;
    const dx = to[0] - from[0];
    const dy = to[1] - from[1];
    const len = std.math.hypot(dx, dy);
    const nx = -dy / len;
    const ny = dx / len;
    const steps: usize = @intFromFloat(@round(len * 2));
    for (0..count) |k| {
        const off = (float(k) - float(count - 1) / 2) * 3;
        const shorter = 0.1 * float(k % 2);
        for (0..steps + 1) |s| {
            const u = float(s) / float(steps);
            if (u < shorter or u > 1 - shorter * 0.5) continue;
            const swell = @sin(u * std.math.pi);
            const x = from[0] + dx * u + nx * (off + bow * swell);
            const y = from[1] + dy * u + ny * (off + bow * swell);
            const color: ?palette.Color = switch (age) {
                0, 1 => if (swell > 0.45) .snow else .peach,
                2 => if (swell > 0.8) .pink else .red,
                3 => if (swell > 0.3) .red else .wine,
                else => if (Canvas.keep_at(x, y, 0.8 - float(age - 4) * 0.4)) .wine else null,
            };
            if (color) |shown| c.put(x, y, shown);
            if (age < 2 and swell > 0.6) c.put(x + nx, y + ny, .pink);
        }
    }
}

/// the bat trail's look (round 6: the thread of single motes read sandy; round 7 asks a b c)
pub const Trail = enum { ribbon, echoes, wisps };
pub var trail: Trail = .ribbon;

const trail_reach: f64 = 22;

/// a bat with its flight fx: its shadow on the ground below and its trail back along its move
/// (dx, dy: this frame's step), solid shapes only, no scattered motes
pub fn flyer(c: Canvas, x: f64, y: f64, dx: f64, dy: f64, t: usize, seed: usize, ground: f64) void {
    const height = ground - y;
    if (height > 3 and height < 48) {
        const half: f64 = if (height < 16) 2 else 1;
        var sx = -half;
        while (sx <= half) : (sx += 1) {
            if (Canvas.keep_at(x + sx, ground + 1, 0.7)) c.put(x + sx, ground + 1, .navy);
        }
    }
    const len = std.math.hypot(dx, dy);
    if (len > 1.2) {
        const back = [2]f64{ -dx / len, -dy / len };
        const reach = @min(trail_reach, len * 5);
        switch (trail) {
            .ribbon => ribbon(c, .{ x, y }, back, reach, t, seed),
            .echoes => echoes(c, .{ x, y }, back, reach, t, seed),
            .wisps => wisps(c, .{ x, y }, back, reach, t, seed),
        }
    }
    bat(c, x, y, bat_beat(t, seed));
}

/// a: one unbroken line of night out of the bat's back, purple to navy to ink, its tail
/// swaying with the wing beat
fn ribbon(c: Canvas, at: [2]f64, back: [2]f64, reach: f64, t: usize, seed: usize) void {
    const normal = [2]f64{ -back[1], back[0] };
    var d: f64 = 3;
    while (d < 3 + reach) : (d += 0.5) {
        const u = (d - 3) / reach;
        const sway = @sin(d * 0.45 - float(t + seed) * 1.6) * u * 1.6;
        const shades = [_]palette.Color{ .purple, .navy, .ink };
        const color = shades[@as(usize, @intFromBool(u >= 0.3)) + @intFromBool(u >= 0.7)];
        const off = [2]f64{ back[0] * d + normal[0] * sway, back[1] * d + normal[1] * sway };
        c.put(at[0] + off[0], at[1] + off[1], color);
    }
}

/// b: the bat's own shape left behind twice, a purple and a navy silhouette, no line
fn echoes(c: Canvas, at: [2]f64, back: [2]f64, reach: f64, t: usize, seed: usize) void {
    const colors = [_]palette.Color{ .purple, .navy };
    for (colors, 0..) |color, k| {
        const d = reach * (0.4 + 0.45 * float(k));
        if (d < 5) continue;
        const rows = bat_rows[bat_beat(t + 4 - k * 2, seed)];
        const left = @round(at[0] + back[0] * d - float(rows[0].len) / 2);
        const top = @round(at[1] + back[1] * d - float(rows.len) / 2);
        for (rows, 0..) |row, j| for (row, 0..) |g, i| {
            if (g == @backingInt(palette.Color.clear)) continue;
            c.put(left + float(i), top + float(j), color);
        };
    }
}

const puff_rows = [3][]const []const u8{
    Canvas.rows(&.{ ".pn.", "pnnn", "nnnk", ".nk." }),
    Canvas.rows(&.{ ".n.", "nnk", ".k." }),
    Canvas.rows(&.{ "nk", "k." }),
};

/// c: puffs of dark mist shed behind, shrinking and rising as they age, a purple lit edge on
/// the newest
fn wisps(c: Canvas, at: [2]f64, back: [2]f64, reach: f64, t: usize, seed: usize) void {
    const normal = [2]f64{ -back[1], back[0] };
    for (0..4) |k| {
        const u = (float(k) + float((t + seed) % 2) * 0.5) / 4;
        const d = 6 + u * reach;
        const side = (form_fx.noise(k + seed, t / 2) - 0.5) * 2.5;
        const px = at[0] + back[0] * d + normal[0] * side;
        const py = at[1] + back[1] * d + normal[1] * side - u * 3;
        puff(c, px, py, @as(usize, @intFromBool(u >= 0.3)) + @intFromBool(u >= 0.7));
    }
}

/// a puff of dark mist, size 0 (the biggest, lit purple) to 2 (a speck)
pub fn puff(c: Canvas, x: f64, y: f64, size: usize) void {
    form_fx.stamp(c, puff_rows[@min(size, 2)], x, y, 1);
}

/// the coat letting bats out (or taking them back): a puff of dark mist and membrane flecks
/// thrown off it, falling and fading
pub fn coat_burst(c: Canvas, x: f64, y: f64, age: usize, seed: usize) void {
    if (age > 9) return;
    const t = float(age);
    murk(c, x, y, 4 + t * 1.2, 2 + t * 0.6, 0.9 - t * 0.08, float(seed));
    for (0..10) |k| {
        const a = form_fx.noise(k, seed) * std.math.tau;
        const v = 1.0 + form_fx.noise(k + 3, seed) * 1.6;
        const px = x + @cos(a) * v * t;
        const py = y + @sin(a) * v * t * 0.7 + 0.08 * t * t;
        if (!Canvas.keep_at(px, py, 1 - t / 10)) continue;
        const color: palette.Color = switch (k % 3) {
            0 => .purple,
            1 => .navy,
            else => .ink,
        };
        c.put(px, py, color);
    }
    if (age < 2) c.put(x, y, .purple);
}

/// a bat's nip: a small bite mark (two pink fang px) and a few drops thrown off
pub fn nip(c: Canvas, x: f64, y: f64, gy: f64, age: usize, seed: usize) void {
    if (age < 3) {
        c.put(x - 1, y, if (age == 0) .snow else .pink);
        c.put(x + 1, y, if (age == 0) .snow else .pink);
        c.put(x, y + 1, .red);
    }
    spray(c, x, y, gy, age, seed, 4, -1.4 - form_fx.noise(seed, 1) * 0.6, 1.3);
}

/// the vampire's dark mist: Canvas.mist's soft blob in purple at the heart, navy, an ink rim,
/// airier than the light mist
pub fn murk(c: Canvas, cx: f64, cy: f64, w: f64, h: f64, keep: f64, seed: f64) void {
    var y = @floor(cy - h);
    while (y <= cy + h) : (y += 1) {
        var x = @floor(cx - w);
        while (x <= cx + w) : (x += 1) {
            const ex = (x - cx) / w;
            const ey = (y - cy) / h;
            const e = ex * ex + ey * ey + 0.2 * @sin(x * 0.9 + seed) * @cos(y * 1.3 + seed * 2);
            if (e > 1) continue;
            if (!Canvas.keep_at(x, y, keep * (0.95 - 0.5 * e))) continue;
            const outer: palette.Color = if (e < 0.75) .navy else .ink;
            const color: palette.Color = if (e < 0.3) .purple else outer;
            c.put(x, y, color);
        }
    }
}

/// a vein of blood from a mob to the hand (`from` the mob end): a thick red cord, wine under
/// it, sagging; bulges pump along it toward the hand, drops bead at its low point and fall,
/// capillaries fan into the mob; `grown` (0..1) grows it from the mob end, `wave` makes it
/// writhe while it settles out of the lash
pub fn vein(c: Canvas, from: [2]f64, to: [2]f64, sag: f64, t: usize, grown: f64, wave: f64) void {
    if (grown <= 0) return;
    const len = std.math.hypot(to[0] - from[0], to[1] - from[1]);
    const steps: usize = @intFromFloat(@round(len * 1.5) + 2);
    const nx = -(to[1] - from[1]) / len;
    const ny = (to[0] - from[0]) / len;
    for (0..steps + 1) |s| {
        const u = float(s) / float(steps);
        if (u > grown) break;
        const writhe = @sin(u * 9 - float(t) * 1.3) * wave * (1 - u * 0.5);
        const x = lerp(from[0], to[0], u) + nx * writhe;
        const y = lerp(from[1], to[1], u) + @sin(u * std.math.pi) * sag + ny * writhe;
        c.put(x, y + 1, .wine);
        c.put(x, y, .red);
        if (s % 5 == 2) c.put(x, y - 1, .wine);
    }
    for (0..3) |k| {
        const pulse = 1 - @mod(float(t) * 0.07 + float(k) / 3, 1.0);
        if (pulse > grown) continue;
        const x = lerp(from[0], to[0], pulse);
        const y = lerp(from[1], to[1], pulse) + @sin(pulse * std.math.pi) * sag;
        c.disc(x, y, 1.3, .red, 1);
        c.put(x, y, .pink);
        c.put(x, y - 1, .snow);
    }
    if (grown >= 1 and sag > 1.5) {
        const low = [2]f64{ lerp(from[0], to[0], 0.5), lerp(from[1], to[1], 0.5) + sag };
        const fall = (t * 2 + @as(usize, @intFromFloat(@abs(from[0])))) % 16;
        if (fall < 9) {
            const fy = low[1] + 2 + float(fall * fall) * 0.25;
            c.put(low[0], fy, .red);
            c.put(low[0], fy - 1, .wine);
        }
    }
    const seed: usize = @intFromFloat(@abs(from[0] * 3 + from[1]));
    const spread = @min(1, grown * 1.5);
    for (0..4) |k| {
        const a = std.math.pi * (0.5 + float(k) * 0.33) + (form_fx.noise(k, seed) - 0.5) * 0.6;
        const reach = (3 + form_fx.noise(k + 4, seed) * 3) * spread;
        var d: f64 = 1;
        while (d <= reach) : (d += 1) {
            const bend = @sin(d * 0.9 + float(k)) * 0.6;
            const x = from[0] - @cos(a) * d + bend;
            const y = from[1] - @sin(a) * d * 0.6;
            c.put(x, y, if (d < 2) .red else .wine);
        }
        if ((t / 2 + k) % 4 == 0 and reach > 2) c.put(
            from[0] - @cos(a) * 2,
            from[1] - @sin(a) * 1.2,
            .pink,
        );
    }
}

/// a lash's crack on a mob: a snow star, a crescent splash of blood flung up both sides and a
/// spray thrown off
pub fn crack(c: Canvas, x: f64, y: f64, gy: f64, age: usize, seed: usize) void {
    hit(c, x, y, age, true);
    if (age < 5) {
        const r = 3 + float(age) * 2.4;
        var a: f64 = -2.6;
        while (a <= -0.5) : (a += 0.18) {
            const color: palette.Color = switch (age) {
                0, 1 => .pink,
                2, 3 => .red,
                else => .wine,
            };
            c.put(x + @cos(a) * r, y + @sin(a) * r * 0.8, color);
            c.put(x - @cos(a) * r * 0.6, y + @sin(a) * r * 0.5 + 1, .red);
        }
    }
    spray(c, x, y, gy, age, seed, 7, -1.2, 1.7);
}

/// a pool of night on the ground: an inked dark oval, a purple rim dithered at its edge, a
/// ring rippling out now and then, motes lifting off it
pub fn pool_of_night(c: Canvas, cx: f64, ground: f64, rx: f64, t: usize) void {
    if (rx < 1) return;
    const ry = @max(1.5, rx * 0.3);
    form_fx.oval(c, cx, ground, rx + 1, ry + 0.6, .purple, 0.45);
    form_fx.oval(c, cx, ground, rx, ry, .navy, 1);
    form_fx.oval(c, cx, ground, rx * 0.75, ry * 0.7, .ink, 1);
    const ripple = float(t % 10) / 10;
    if (rx > 6) form_fx.loop(
        c,
        cx,
        ground,
        rx * (0.4 + ripple * 0.5),
        ry * (0.4 + ripple * 0.5),
        .purple,
        4,
        float(t) * 0.1,
    );
    for (0..3) |k| {
        const life = (t + k * 5) % 14;
        const x = cx + (form_fx.noise(k, t / 14) - 0.5) * rx * 1.4;
        c.put(x, ground - 1 - float(life) * 0.8, if (life < 7) .purple else .navy);
    }
}
