//! the vampire weapon sets' review strips: the stage every move is drawn on, the five sets

const std = @import("std");
const palette = @import("palette");
const art = @import("art");
const Env = @import("Env.zig");
const Canvas = @import("Canvas.zig");
const Rig = @import("Rig.zig");
const FormStrip = @import("Strip.zig");
const form_fx = @import("fx.zig");
const ink = @import("vampire_ink");
const vampire_sets_talons = @import("vampire_sets/talons.zig");
const bats = @import("vampire_sets/bats.zig");
const blood = @import("vampire_sets/blood.zig");
const vampire_sets_shadow = @import("vampire_sets/shadow.zig");
const magic = @import("vampire_sets/magic.zig");
const drain3 = @import("vampire_sets/drain3.zig");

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

/// a thread of blood between two points, sagging, a pulse running along it toward `to`
pub fn thread(c: Canvas, from: [2]f64, to: [2]f64, sag: f64, t: usize, bright: bool) void {
    const len = std.math.hypot(to[0] - from[0], to[1] - from[1]);
    const steps: usize = @intFromFloat(@round(len * 1.5) + 1);
    const pulse = @mod(float(t) * 0.09, 1.0);
    for (0..steps + 1) |s| {
        const u = float(s) / float(steps);
        const x = ink.lerp(from[0], to[0], u);
        const y = ink.lerp(from[1], to[1], u) + @sin(u * std.math.pi) * sag;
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
        const sx = ink.noise(k, 71) * float(c.w);
        const sy = ink.noise(k, 72) * float(c.h) * 0.7;
        const dx = (sx - center[0]) / pad;
        const dy = (sy - center[1]) / (pad * 0.8);
        if (dx * dx + dy * dy < 1.4 or (t + k * 5) % 23 == 0) continue;
        if (ink.noise(k, 73) < 1 - strength) continue;
        c.put(sx, sy, if (k % 3 == 0) .sky else .navy);
    };
    for (0..10) |k| {
        const a = float(k) / 10 * std.math.tau + float(t) * 0.05 + ink.noise(k, t / 8);
        const life = float((t + k * 3) % 8) / 8;
        const r = pad * (1.02 + life * 0.15);
        if (!Canvas.keep_at(float(k), float(t), strength * (1 - life))) continue;
        c.put(center[0] + @cos(a) * r, center[1] + @sin(a) * r * 0.8, look.rim());
    }
}

pub const strips = vampire_sets_talons.strips ++ bats.strips ++ blood.strips ++
    vampire_sets_shadow.strips ++ magic.strips ++ drain3.strips;

/// how far round the face mark (2 px in front of the eyes) the rig's eye pixels are looked for
const eye_reach_back: f64 = 5;
const eye_reach_up: f64 = 3;

/// the vampire's eyes flaring while it feeds, lit on the rig's own eye pixels where they show
/// (round 8: the glow drawn at the face mark stuck out of the head as a red bar: "the eyes
/// look weird"): their pink turns a peach core, steady (round 4: "the eyes flicker weird"),
/// no spark off them (round 9); none while a wing or the ground hides them
pub fn eyes_flare(c: Canvas, rig: Rig, frame: usize, cx: f64, gy: f64) void {
    const face = rig.mark("face", frame, cx, gy);
    const rows = rig.frames[frame];
    const origin_x: f64 = @floatFromInt(art.Grid.half_even(cx - rig.spec.center));
    const origin_y: f64 = @floatFromInt(art.Grid.half_even(gy - rig.spec.ground));
    const pink = @backingInt(palette.Color.pink);
    for (rows, 0..) |row, j| for (row, 0..) |index, i| {
        if (index != pink) continue;
        const x = origin_x + float(i);
        const y = origin_y + float(j);
        if (x < face.x - eye_reach_back or x > face.x or @abs(y - face.y) > eye_reach_up) continue;
        if (c.index_at(x, y) == pink) c.put(x, y, .peach);
    };
}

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
        echoes(c, .{ x, y }, back, reach, t, seed);
    }
    bat(c, x, y, bat_beat(t, seed));
}

/// the bat's trail (round 7 pick, echoes): its own shape left behind twice, a purple and a navy
/// silhouette, no line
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

/// a puff of dark mist, size 0 (the biggest, lit purple) to 2 (a speck)
pub fn puff(c: Canvas, x: f64, y: f64, size: usize) void {
    form_fx.stamp(c, puff_rows[@min(size, 2)], x, y, 1);
}

/// the coat letting bats out (or taking them back): a puff of dark mist and membrane flecks
/// thrown off it, falling and fading
pub fn coat_burst(c: Canvas, x: f64, y: f64, age: usize, seed: usize) void {
    if (age > 9) return;
    const t = float(age);
    ink.murk(c, x, y, 4 + t * 1.2, 2 + t * 0.6, 0.9 - t * 0.08, float(seed));
    for (0..10) |k| {
        const a = ink.noise(k, seed) * std.math.tau;
        const v = 1.0 + ink.noise(k + 3, seed) * 1.6;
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
    ink.spray(c, x, y, gy, age, seed, 4, -1.4 - ink.noise(seed, 1) * 0.6, 1.3);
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
        const x = ink.lerp(from[0], to[0], u) + nx * writhe;
        const y = ink.lerp(from[1], to[1], u) + @sin(u * std.math.pi) * sag + ny * writhe;
        c.put(x, y + 1, .wine);
        c.put(x, y, .red);
        if (s % 5 == 2) c.put(x, y - 1, .wine);
    }
    for (0..3) |k| {
        const pulse = 1 - @mod(float(t) * 0.07 + float(k) / 3, 1.0);
        if (pulse > grown) continue;
        const x = ink.lerp(from[0], to[0], pulse);
        const y = ink.lerp(from[1], to[1], pulse) + @sin(pulse * std.math.pi) * sag;
        c.disc(x, y, 1.3, .red, 1);
        c.put(x, y, .pink);
        c.put(x, y - 1, .snow);
    }
    if (grown >= 1 and sag > 1.5) {
        const low = [2]f64{ ink.lerp(from[0], to[0], 0.5), ink.lerp(from[1], to[1], 0.5) + sag };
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
        const a = std.math.pi * (0.5 + float(k) * 0.33) + (ink.noise(k, seed) - 0.5) * 0.6;
        const reach = (3 + ink.noise(k + 4, seed) * 3) * spread;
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
    ink.hit(c, x, y, age, true);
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
    ink.spray(c, x, y, gy, age, seed, 7, -1.2, 1.7);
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
        const x = cx + (ink.noise(k, t / 14) - 0.5) * rx * 1.4;
        c.put(x, ground - 1 - float(life) * 0.8, if (life < 7) .purple else .navy);
    }
}
