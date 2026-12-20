//! set b, the bats: flick and the sent cloud by level, the whirl ward, its hold (round 5 page)

const std = @import("std");
const palette = @import("palette");
const Env = @import("../Env.zig");
const Canvas = @import("../Canvas.zig");
const FormStrip = @import("../Strip.zig");
const form_fx = @import("../fx.zig");
const vampire_sets = @import("../vampire_sets.zig");

const float = form_fx.float;
const noise = form_fx.noise;
const gy = vampire_sets.side_ground;
const tau = std.math.tau;

/// a bat drawn with its flight fx, its step taken from where its path put it a frame before
fn fly(c: Canvas, at: [2]f64, before: [2]f64, t: usize, seed: usize) void {
    vampire_sets.flyer(c, at[0], at[1], at[0] - before[0], at[1] - before[1], t, seed, gy);
}

/// a point on the screen's edge a bat breaks in from (the user 2026-12-20, round 4: every bat
/// comes in from the edges): the left, the top or the right, by seed
fn edge_point(seed: usize) [2]f64 {
    return switch (seed % 3) {
        0 => .{ -4, 6 + noise(seed, 1) * 52 },
        1 => .{ 8 + noise(seed, 1) * 192, -4 },
        else => .{ 212, 6 + noise(seed, 1) * 52 },
    };
}

/// a bat of a group breaking in along one of three streams (left, top, right), a few px
/// apart, so a crowd comes in as a few thick wakes, not a scatter
fn stream_point(b: usize, salt: usize) [2]f64 {
    const from = edge_point(b % 3 + salt * 3);
    const jitter = (noise(b, salt + 20) - 0.5) * 8;
    return if (b % 3 == 1) .{ from[0] + jitter, from[1] } else .{ from[0], from[1] + jitter };
}

/// the dark tear where a bat broke in at the screen's edge: a puff of night that closes, flecks
/// thrown inward
fn edge_tear(c: Canvas, from: [2]f64, age: usize, seed: usize) void {
    const x = std.math.clamp(from[0], 1, float(vampire_sets.side_w - 2));
    const y = std.math.clamp(from[1], 1, float(vampire_sets.side_h - 2));
    const a = float(age);
    vampire_sets.murk(c, x, y, 5 - a * 0.7, 3.5 - a * 0.5, 0.95 - a * 0.15, float(seed));
    for (0..7) |k| {
        const ang = noise(k, seed) * tau;
        const r = 2 + a * (1.2 + noise(k + 2, seed));
        const px = x + @cos(ang) * r;
        const py = y + @sin(ang) * r;
        if (!Canvas.keep_at(px, py, 1 - a / 6)) continue;
        const fleck: palette.Color = if (k % 2 == 0) .purple else .navy;
        c.put(px, py, if (k == 0) .red else fleck);
    }
}

/// the wake of a bat flying in from the edge (the user: "thicker particles and more"): a band
/// of night motes along the path it flew in its first `entry` frames, widening and thinning
/// behind it, red sparks in it, the tear at the edge; `path.at(frame)` is where the bat was
fn edge_wake(c: Canvas, path: anytype, t: usize, born: usize, entry: usize, seed: usize) void {
    const age = vampire_sets.since(t, born) orelse return;
    if (age < 6) if (path.at(born)) |from| edge_tear(c, from, age, seed);
    for (1..11) |k| {
        if (k > age) break;
        const then = t - k;
        if (then >= born + entry) continue;
        const at = path.at(then) orelse continue;
        const next = path.at(then + 1) orelse continue;
        const dx = next[0] - at[0];
        const dy = next[1] - at[1];
        const len = std.math.hypot(dx, dy);
        if (len < 1.5) continue;
        const nx = -dy / len;
        const ny = dx / len;
        const width = 2.2 + float(k) * 0.8;
        const keep = 1.1 - float(k) / 11;
        if (k % 2 == 0) vampire_sets.murk(
            c,
            at[0],
            at[1] + float(k) * 0.25,
            1.5 + float(k) * 0.5,
            1 + float(k) * 0.3,
            0.7 - float(k) * 0.06,
            float(then + seed),
        );
        const count: usize = @intFromFloat(@round(len * (3.2 - float(k) * 0.2)));
        for (0..count) |m| {
            const along = (float(m) + noise(m, then + seed * 13)) / float(count);
            const off = (noise(m + 40, then + seed * 13) - 0.5) * 2 * width;
            const x = at[0] + dx * along + nx * off;
            const y = at[1] + dy * along + ny * off + float(k) * 0.25;
            if (!Canvas.keep_at(x, y, keep)) continue;
            const spark = noise(m + 80, then + seed) > 0.9;
            const core = @abs(off) < width * 0.35;
            const body: palette.Color = if (k < 4) .purple else .navy;
            const band: palette.Color = if (core) body else .ink;
            const color: palette.Color = if (spark) .red else band;
            c.put(x, y, color);
            if (k < 5 and m % 3 == 0) {
                c.put(x + 1, y, color);
                c.put(x, y + 1, .ink);
            }
        }
    }
}

const flick_cycle = 18;
const flick_frames = [flick_cycle]u8{ 0, 0, 1, 1, 1, 2, 2, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5 };
const flick_out = 5;
const come = 5;
const flight = 7;
const nip_frames = 3;
const home = 9;
const hop = 4;

/// a flicked bat: in from the edge to the hand, flung on an arc at the first target, a nip at
/// each target (a hop between: level 3's chain), then off and away
const Flick = struct {
    start: usize,
    edge: [2]f64,
    hand: [2]f64,
    targets: []const [2]f64,
    lift: f64,

    fn nip_at(f: Flick, k: usize) usize {
        return f.start + come + flight + k * (nip_frames + hop);
    }

    fn at(f: Flick, t: usize) ?[2]f64 {
        const age = vampire_sets.since(t, f.start) orelse return null;
        if (age < come) {
            const u = vampire_sets.ease_in(float(age) / come);
            return vampire_sets.arc_at(f.edge, f.hand, -8, u);
        }
        const out = age - come;
        if (out < flight) {
            const u = vampire_sets.ease_out(float(out) / flight);
            return vampire_sets.arc_at(f.hand, f.targets[0], f.lift, u);
        }
        const chain = out - flight;
        const k = chain / (nip_frames + hop);
        const step = chain % (nip_frames + hop);
        if (k < f.targets.len) {
            const target = f.targets[k];
            if (step < nip_frames) {
                const a = float(step) * 2.1;
                return .{ target[0] + @cos(a) * 3, target[1] + 2 + @sin(a) * 2 };
            }
            if (k + 1 < f.targets.len) {
                const u = float(step - nip_frames) / hop;
                return vampire_sets.arc_at(target, f.targets[k + 1], 7, u);
            }
        }
        const last = f.targets[f.targets.len - 1];
        const back = float(t -| f.nip_at(f.targets.len - 1) -| nip_frames);
        if (back > home) return null;
        return .{ last[0] + 6 + back * 3, last[1] - 4 - back * back * 0.5 };
    }
};

/// the flick by level (the user 2026-12-20: the light must differ far more by level): level 1
/// one bat a flick; level 2 three bats from three edges fanned onto the crab; level 3 one blood
/// bat, bigger, red eyed, chaining through three crabs; every bat comes in from the screen's
/// edge to the hand, is flung, nips, its drop flies home in the heal style
fn flick_strip(env: Env, comptime level: u2) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "flick");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    const crabs: []const f64 = if (level == 3) &.{ 104, 138, 172 } else &.{134};
    const flicks: usize = if (level == 3) 2 else 3;
    const cycle: usize = if (level == 3) 28 else flick_cycle;
    const per_flick: usize = if (level == 2) 3 else 1;
    var targets: [3][2]f64 = undefined;
    for (crabs, 0..) |mx, k| targets[k] = .{ mx - 6, gy - 14 };
    const hand_mark = cast.vampire.mark("hand", 2, cx, gy);
    const hand = [2]f64{ hand_mark.x + 2, hand_mark.y };
    const chest = [2]f64{ cx + 2, gy - 13 };
    var bats_out: [9]Flick = undefined;
    var spread: [9][1][2]f64 = undefined;
    for (0..flicks) |k| for (0..per_flick) |p| {
        const i = k * per_flick + p;
        const fan = (float(p) - float(per_flick - 1) / 2) * 3;
        spread[i][0] = .{ targets[0][0] + fan, targets[0][1] + fan * 0.6 };
        bats_out[i] = .{
            .start = k * cycle + flick_out - come + p,
            .edge = edge_point(k * 3 + p + level),
            .hand = hand,
            .targets = if (level == 3) targets[0..3] else spread[i][0..1],
            .lift = if (level == 2) 4 + float(p) * 7 else 10,
        };
    };
    const live = bats_out[0 .. flicks * per_flick];
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(21);
        const k_cycle: usize = @min(t / cycle, flicks - 1);
        const local = t - k_cycle * cycle;
        const frame: usize = if (local < flick_cycle) flick_frames[local] else 5;
        var caught: f64 = 0;
        for (live) |b| for (0..b.targets.len) |k| if (t >= b.nip_at(k) + 12) {
            caught += 1.0 / 3.0;
        };
        vampire_sets.shield(c.*, cx, gy, caught, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (crabs, 0..) |mx, ci| {
            var struck: ?usize = null;
            for (live) |b| if (ci < b.targets.len) if (vampire_sets.since(t, b.nip_at(ci))) |a| {
                if (a < nip_frames + 2) struck = a;
            };
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx,
                .gy = gy,
                .hurt = if (struck) |a| (if (a < 4) a / 2 else null) else null,
                .flash = struck == 0,
                .dark = @min(0.4, 0.1 * caught),
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (level == 3) {
            const face = cast.vampire.mark("face", frame, cx, gy);
            vampire_sets.eyes_flare(c.*, face, t);
        }
        for (live, 0..) |b, i| {
            edge_wake(c.*, b, t, b.start, come, i + 3);
            if (vampire_sets.since(t, b.start + come)) |age| if (age < 5) {
                vampire_sets.coat_burst(c.*, hand[0], hand[1], age, i + 1);
            };
            const at = b.at(t) orelse continue;
            const before = b.at(t -| 1) orelse at;
            if (level == 3) blood_bat(c.*, at, before, t, i) else fly(c.*, at, before, t, i);
        }
        for (live, 0..) |b, i| for (b.targets, 0..) |target, k| {
            const bit = vampire_sets.since(t, b.nip_at(k)) orelse continue;
            if (bit < 12) vampire_sets.nip(c.*, target[0] + 1, target[1] + 5, gy, bit, i * 5 + k);
            vampire_sets.drop_home(
                c.*,
                .{ target[0], target[1] + 6 },
                chest,
                vampire_sets.ease_in(float(bit) / 12),
                12 + float(k) * 4,
            );
            if (vampire_sets.since(bit, 12)) |p| vampire_sets.pop(c.*, chest[0], chest[1], p);
        };
        vampire_sets.shield(c.*, cx, gy, caught, t, .front);
    }
    return out;
}

const blood_bat_rows = [3][]const []const u8{
    Canvas.rows(&.{
        "w....k.k....w", "rw...krk...wr", ".rww.kkk.wwr.", "..rwwkkkwwr..", "......k......",
    }),
    Canvas.rows(&.{
        ".....k.k.....", "..wwwkrkwww..", "rrwwwkkkwwwrr", "r..w..k..w..r", ".............",
    }),
    Canvas.rows(&.{
        ".....k.k.....", ".....krk.....", "...wwkkkww...", ".rww.kkk.wwr.", "rw....k....wr",
    }),
};

/// level 3's flicked bat: twice a bat's span, blood red wings, burning eyes, a red wake
fn blood_bat(c: Canvas, at: [2]f64, before: [2]f64, t: usize, seed: usize) void {
    const dx = at[0] - before[0];
    const dy = at[1] - before[1];
    const len = std.math.hypot(dx, dy);
    if (len > 1) {
        var d: f64 = 4;
        while (d < 4 + @min(12, len * 2)) : (d += 1) {
            const x = at[0] - dx / len * d;
            const y = at[1] - dy / len * d + @sin(d + float(t)) * 0.8;
            if (Canvas.keep_at(x, y, 1.1 - d / 15)) c.put(x, y, if (d < 7) .red else .wine);
            if (Canvas.keep_at(x, y + 1, 0.6 - d / 20)) c.put(x, y + 1, .wine);
        }
    }
    form_fx.stamp(c, blood_bat_rows[vampire_sets.bat_beat(t, seed)], at[0], at[1], 1);
    c.put(at[0] - 1, at[1] - 1, .pink);
    c.put(at[0] + 1, at[1] - 1, .pink);
}

fn flick(env: Env) ![]Canvas {
    return flick_strip(env, 1);
}

fn flick2(env: Env) ![]Canvas {
    return flick_strip(env, 2);
}

fn flick3(env: Env) ![]Canvas {
    return flick_strip(env, 3);
}

const cloud_keys = vampire_sets.timeline(&.{
    .{ 0, 2 }, .{ 1, 8 }, .{ 2, 10 }, .{ 3, 2 }, .{ 4, 4 },
    .{ 5, 6 }, .{ 6, 4 }, .{ 7, 4 },  .{ 8, 1 },
});
const gather_from = 2;
const stage_two = 10;
const release = 20;
const sweep = 18;
const gather_flight = 7;

// where a bat clings on the coat while the cloud gathers (dx, dy from the feet)
const perches = [_][2]f64{
    .{ -5, -14 }, .{ 4, -12 }, .{ -3, -6 }, .{ 5, -5 },  .{ -6, -9 },
    .{ 2, -17 },  .{ 6, -9 },  .{ -1, -3 }, .{ 0, -10 },
};

const Cloud = struct { level: u2, cx: f64 };

fn cloud_count(level: u2) usize {
    return switch (level) {
        0, 1 => 9,
        2 => 14,
        3 => 22,
    };
}

/// the frame bat `b` breaks in at the edge: four in the first stage, the rest in the second
fn arrival(b: usize, level: u2) usize {
    if (b < 4) return gather_from + b * 2;
    return stage_two + (b - 4) * 4 / (cloud_count(level) - 4);
}

/// how far the cloud's front flies: 5 tiles, level 3 7 and more
fn front_at(t: usize, how: Cloud) f64 {
    const reach: f64 = if (how.level == 3) 150 else 92;
    return how.cx + 10 + vampire_sets.ease_out(float(t -| release) / sweep) * reach;
}

/// where bat `b` of the cloud is at frame t: flying in from the edge, clinging (null: drawn
/// folded), out on the sweep, flying off (level 1) or looping home (levels 2 and 3, level 3
/// churning as a column); gone is null too
fn cloud_at(t: usize, b: usize, how: Cloud) ?[2]f64 {
    const cx = how.cx;
    const arrive = arrival(b, how.level);
    if (t < arrive) return null;
    if (t < release) {
        const perch = perches[b % perches.len];
        const settle = vampire_sets.ease_out(float(t - arrive) / gather_flight);
        if (settle >= 1) return null;
        const from = stream_point(b, 1);
        const sway = @sin(settle * std.math.pi) * 10;
        return .{
            vampire_sets.lerp(from[0], cx + perch[0], settle) + sway * (noise(b, 9) - 0.5),
            vampire_sets.lerp(from[1], gy + perch[1], settle) - sway,
        };
    }
    const lead = vampire_sets.ease_out(float(t - release) / sweep);
    const spread = switch (how.level) {
        0, 1 => 6.0,
        2 => 6.0 + lead * 10,
        3 => 9.0 + lead * 10,
    };
    var x = front_at(t, how) - noise(b, 7) * (if (how.level == 3) @as(f64, 28) else 18);
    const wobble = @sin(float(t) * 0.7 + float(b) * 1.9) * 2;
    var y = gy - 14 + (noise(b, 3) - 0.5) * 2 * spread + wobble;
    if (how.level == 3) {
        const churn = float(t) * 0.55 + float(b) * 2.4;
        x += @cos(churn) * 6;
        y += @sin(churn) * 4 - 3;
    }
    if (how.level == 1 and t > release + sweep) {
        const away = float(t - release - sweep);
        return .{ x + away * (1.5 + noise(b, 4)), y - away * away * 0.18 * (0.6 + noise(b, 5)) };
    }
    if (how.level >= 2 and t > release + sweep - 2) {
        const back = vampire_sets.ease_in(float(t - release - sweep + 2) / 14);
        if (back >= 1) return null;
        const loop = back * std.math.pi;
        return .{
            vampire_sets.lerp(x, cx + 2, back) + @sin(loop) * 10,
            vampire_sets.lerp(y, gy - 12, back) - @sin(loop) * (16 + noise(b, 6) * 8),
        };
    }
    return .{ x, y };
}

const CloudPath = struct {
    b: usize,
    how: Cloud,

    fn at(p: CloudPath, t: usize) ?[2]f64 {
        return cloud_at(t, p.b, p.how);
    }
};

/// the sent cloud by level: the bats break in from the screen's edges and gather on the coat
/// in two stages, the coat bursts as they leave, they sweep kicking dust, nipping every crab
/// they pass; level 1 9 bats fly off, level 2 14 in a wider fan turn and dive home into the
/// coat, healing; level 3 22 churn as a column 7 tiles out, throwing the crabs back
fn cloud_strip(env: Env, comptime level: u2) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "cloud");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 34;
    const crabs = [_]f64{ 86, 118, 150 };
    const count = cloud_count(level);
    const how: Cloud = .{ .level = level, .cx = cx };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(22);
        const frame = cloud_keys[t];
        const front_x = front_at(t, how);
        const passed = [3]?usize{
            passing(t, crabs[0], how),
            passing(t, crabs[1], how),
            passing(t, crabs[2], how),
        };
        var stacks: f64 = 0;
        for (passed) |age| if (age) |a| {
            stacks += if (a >= 12) float(level) / 3.0 else 0;
        };
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        if (t >= release and t < release + sweep) {
            const kicks: usize = 5 * @as(usize, level);
            for (0..kicks) |k| {
                const kick = float((t + k * 3) % 6);
                const fx = front_x - 4 - float(k) * 4 - kick;
                c.put(fx, gy - kick * 0.8 + 0.1 * kick * kick, if (k % 2 == 0) .lime else .green);
            }
        }
        for (crabs, passed) |mx, age| {
            const hurt: ?usize = if (age) |a| (if (a < 6) a / 2 else null) else null;
            const thrown = if (level == 3) if (age) |a| vampire_sets.ease_out(
                float(a) / 8,
            ) * 10 else 0 else 0;
            const lift = if (level == 3) if (age) |a| (if (a < 8)
                @sin(float(a) / 8 * std.math.pi) * 5
            else
                0) else 0 else 0;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + thrown,
                .gy = gy,
                .lift = lift,
                .hurt = hurt,
                .flash = age == 0,
                .dark = if (age != null) 0.15 * float(level) else 0,
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (t >= gather_from and t < release) {
            const face = cast.vampire.mark("face", frame, cx, gy);
            vampire_sets.eyes_flare(c.*, face, t);
        }
        if (vampire_sets.since(t, release)) |age| {
            vampire_sets.coat_burst(c.*, cx + 4, gy - 14, age, 3);
            vampire_sets.coat_burst(c.*, cx - 2, gy - 8, age -| 1, 4);
            if (level == 3) vampire_sets.coat_burst(c.*, cx + 8, gy - 10, age -| 2, 5);
        }
        for (0..count) |b| {
            edge_wake(c.*, CloudPath{ .b = b, .how = how }, t, arrival(b, level), 6, b);
            if (cloud_at(t, b, how)) |at| {
                fly(c.*, at, cloud_at(t -| 1, b, how) orelse at, t, b);
            } else if (t < release) {
                if (t < arrival(b, level)) continue;
                const perch = perches[b % perches.len];
                vampire_sets.bat_clinging(c.*, cx + perch[0] + float(t % 3 / 2), gy + perch[1]);
            } else if (level >= 2 and t < release + sweep + 14) {
                const back = t - (release + sweep + 12);
                vampire_sets.coat_burst(c.*, cx + 2 + (noise(b, 8) - 0.5) * 8, gy - 12, back, b);
            }
        }
        if (level == 3 and t >= release and t < release + sweep + 4) {
            const core = front_x - 12;
            for (0..3) |k| {
                const a = float(t) * 0.55 + float(k) * tau / 3;
                c.put(core + @cos(a) * 5, gy - 17 + @sin(a) * 3, .red);
                c.put(core + @cos(a) * 5 + 1, gy - 17 + @sin(a) * 3, .red);
            }
        }
        for (crabs, passed, 0..) |mx, age, k| {
            const a = age orelse continue;
            if (a < 12) vampire_sets.nip(c.*, mx - 5, gy - 9, gy, a, k * 3 + 1);
            if (level == 3 and a < 12) vampire_sets.nip(c.*, mx + 1, gy - 12, gy, a, k * 3 + 2);
            vampire_sets.drop_home(
                c.*,
                .{ mx - 4, gy - 8 },
                .{ cx + 2, gy - 13 },
                vampire_sets.ease_in(float(a) / 12),
                14,
            );
            if (a >= 12) vampire_sets.pop(c.*, cx + 2, gy - 13, a - 12);
        }
        if (level >= 2 and t > release + sweep + 8) {
            const heal = t - release - sweep - 8;
            for (0..4) |k| {
                const y = gy - 18 - float((heal + k * 3) % 10);
                const x = cx - 6 + float(k) * 4;
                if ((heal + k) % 2 == 0) form_fx.hoop(c.*, x, y, .pink);
                c.put(x, y, .snow);
            }
        }
        if (t >= gather_from and t < release) gather_motes(c.*, t, cx);
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

fn passing(t: usize, mob_x: f64, how: Cloud) ?usize {
    var k: usize = release;
    while (k <= t) : (k += 1) {
        if (front_at(k, how) > mob_x - 4) return t - k;
    }
    return null;
}

fn cloud(env: Env) ![]Canvas {
    return cloud_strip(env, 1);
}

fn cloud2(env: Env) ![]Canvas {
    return cloud_strip(env, 2);
}

fn cloud3(env: Env) ![]Canvas {
    return cloud_strip(env, 3);
}

/// charge motes while the cloud gathers: specks of night drawn in to the coat from all round
fn gather_motes(c: Canvas, t: usize, cx: f64) void {
    for (0..10) |k| {
        const life = (t + k * 3) % 9;
        const a = noise(k, t / 9) * tau;
        const r = 26 * (1 - float(life) / 9) + 4;
        const x = cx + @cos(a) * r;
        const y = gy - 12 + @sin(a) * r * 0.6;
        const color: palette.Color = switch (k % 4) {
            0 => .red,
            1 => .purple,
            else => .navy,
        };
        c.put(x, y, color);
        if (life < 3) c.put(x + @cos(a), y + @sin(a) * 0.6, .ink);
    }
}

const ward_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 4 }, .{ 2, 4 }, .{ 3, 4 }, .{ 2, 4 }, .{ 3, 4 }, .{ 2, 4 }, .{ 3, 4 },
    .{ 2, 4 }, .{ 3, 4 }, .{ 2, 4 }, .{ 3, 4 }, .{ 5, 4 }, .{ 6, 1 },
});
const ward_out = 5;
const ward_ring = 13;
const ward_bats = 10;
const ward_entry = 7;
const ward_reach: f64 = 80;

/// where ward bat `b` is: in from the screen's edge to its slot, then whirling on the ring
fn slot_at(t: usize, b: usize, center: [2]f64) ?[2]f64 {
    const born = ward_out + b / 2;
    if (t < born) return null;
    const spin = float(t) * 0.32 + float(b) * tau / ward_bats;
    const bob = @sin(float(t) * 0.5 + float(b)) * 1.5;
    const ring = [2]f64{ center[0] + @cos(spin) * 18, center[1] + @sin(spin) * 6 + bob };
    const age = t - born;
    if (age >= ward_entry) return ring;
    const u = vampire_sets.ease_out(float(age) / ward_entry);
    const from = stream_point(b, 2);
    return .{
        vampire_sets.lerp(from[0], ring[0], u),
        vampire_sets.lerp(from[1], ring[1], u) - @sin(u * std.math.pi) * 8,
    };
}

/// how a ward bat strikes and is spent (the user 2026-12-20: a bat that strikes does not come
/// back, the ring is a one time cost): darting out at a mob in reach, nipping one that walks
/// into the ring, or throwing itself on a shot
const Strike = enum { dart, contact, shot };
const WardEvent = struct { t: usize, kind: Strike, mob: usize };
// the mobs: 0 walks into the ring from the left, 1 and 2 stand in reach, 3 shoots from afar
const ward_events = [_]WardEvent{
    .{ .t = 17, .kind = .dart, .mob = 1 },
    .{ .t = 24, .kind = .shot, .mob = 3 },
    .{ .t = 27, .kind = .dart, .mob = 2 },
    .{ .t = 32, .kind = .contact, .mob = 0 },
    .{ .t = 37, .kind = .dart, .mob = 1 },
    .{ .t = 43, .kind = .dart, .mob = 2 },
};
const ward_mobs = [_]f64{ 0, 112, 142, 180 };
const shot_from = 12;

fn strike_len(kind: Strike) usize {
    return switch (kind) {
        .dart => 5,
        .contact => 3,
        .shot => 2,
    };
}

/// the walker: in toward the ring, thrown back when nipped
fn walker_x(t: usize) f64 {
    const touch = ward_events[3].t + strike_len(.contact);
    if (t < touch) return vampire_sets.lerp(10, 36, float(t) / float(touch));
    return vampire_sets.lerp(36, 18, vampire_sets.ease_out(float(t - touch) / 6));
}

fn shot_at(t: usize, center: [2]f64) ?[2]f64 {
    const caught = ward_events[1].t + strike_len(.shot);
    if (t < shot_from or t >= caught) return null;
    const u = float(t - shot_from) / float(caught - shot_from);
    const sx = vampire_sets.lerp(ward_mobs[3] - 10, center[0] + 24, u);
    return .{ sx, gy - 10 - @sin(u * std.math.pi) * 6 };
}

/// where a strike lands
fn strike_goal(e: WardEvent, center: [2]f64) [2]f64 {
    return switch (e.kind) {
        .dart => .{ ward_mobs[e.mob] - 6, gy - 12 },
        .contact => .{ walker_x(e.t + strike_len(.contact)) + 6, gy - 10 },
        .shot => .{ center[0] + 24, gy - 10 },
    };
}

const WardBat = struct {
    b: usize,
    center: [2]f64,
    event: ?WardEvent,

    /// on the ring until its strike, then out to the goal, a nip, and gone
    fn at(bat: WardBat, t: usize) ?[2]f64 {
        const e = bat.event orelse return slot_at(t, bat.b, bat.center);
        if (t < e.t) return slot_at(t, bat.b, bat.center);
        const goal = strike_goal(e, bat.center);
        const len = strike_len(e.kind);
        const age = t - e.t;
        if (age < len) {
            const from = slot_at(e.t, bat.b, bat.center) orelse goal;
            return vampire_sets.arc_at(
                from,
                goal,
                6,
                vampire_sets.ease_in(float(age) / float(len)),
            );
        }
        if (e.kind != .shot and age < len + 2) {
            return .{ goal[0] + @cos(float(age) * 2) * 2, goal[1] + 1 };
        }
        return null;
    }
};

/// a spent bat bursting where it struck: a puff of night, two wing flakes spinning down, a red
/// fleck
fn spent(c: Canvas, at: [2]f64, age: usize, seed: usize) void {
    if (age > 10) return;
    vampire_sets.coat_burst(c, at[0], at[1], age, seed + 30);
    const a = float(age);
    for (0..2) |k| {
        const side: f64 = if (k == 0) -1 else 1;
        const x = at[0] + side * (2 + a * 0.8) + @sin(a * 1.3 + side) * 1.5;
        const y = at[1] + a * 1.1 + 0.05 * a * a;
        if (y > gy + 1) continue;
        c.put(x, y, if ((age + k) % 3 == 0) .purple else .navy);
        c.put(x + side, y - float((age + k) % 2), .ink);
    }
    if (age < 4) c.put(at[0], at[1] - a, .red);
}

/// the whirl ward, heavy (the user 2026-12-20: a AND b): the bats break in from the screen's
/// edges into a ring round the body; a bat darts out at a mob inside the reach (dotted), one
/// nips the mob that walks into the ring and throws it back, one throws itself on a shot; every
/// bat that strikes bursts and is gone, so the ring thins from ten to four
fn ward(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "ward");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 64;
    const center = [2]f64{ cx, gy - 12 };
    var by_bat: [ward_bats]?WardEvent = @splat(null);
    for (ward_events) |e| {
        const goal = strike_goal(e, center);
        var best: usize = 0;
        var best_d: f64 = 1e9;
        for (0..ward_bats) |b| {
            if (by_bat[b] != null) continue;
            const at = slot_at(e.t, b, center) orelse continue;
            const d = std.math.hypot(at[0] - goal[0], at[1] - goal[1]);
            if (d < best_d) {
                best = b;
                best_d = d;
            }
        }
        by_bat[best] = e;
    }
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(23);
        const frame = ward_keys[t];
        var fed: f64 = 0;
        for (ward_events) |e| if (e.kind != .shot and t >= e.t + strike_len(e.kind) + 12) {
            fed += 0.5;
        };
        vampire_sets.shield(c.*, cx, gy, fed, t, .back);
        if (t >= ward_ring) {
            const steps: usize = 90;
            for (0..steps) |k| {
                if ((k + t / 2) % 4 != 0) continue;
                const a = float(k) / float(steps) * tau;
                const x = cx + @cos(a) * ward_reach;
                c.put(x, gy + 1 + @sin(a) * ward_reach * 0.22, .navy);
            }
        }
        var bats: [ward_bats]WardBat = undefined;
        for (&bats, by_bat, 0..) |*bat, e, b| bat.* = .{ .b = b, .center = center, .event = e };
        for (bats) |bat| {
            const at = bat.at(t) orelse continue;
            if (at[1] < center[1]) fly(c.*, at, bat.at(t -| 1) orelse at, t, bat.b);
        }
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (ward_mobs, 0..) |mob_x, m| {
            var struck: ?usize = null;
            for (ward_events) |e| if (e.mob == m and e.kind != .shot) {
                if (vampire_sets.since(t, e.t + strike_len(e.kind))) |a| {
                    if (a < 6) struck = a;
                }
            };
            const x = if (m == 0) walker_x(t) else mob_x;
            const shooting = m == 3 and t + 2 >= shot_from and t < shot_from + 2;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = x,
                .gy = gy,
                .flip = m != 0,
                .hurt = if (struck) |a| a / 2 else @as(?usize, if (shooting) 1 else null),
                .flash = struck == 0,
                .frame = if (m == 0 and struck == null) (t / 3) % 2 else null,
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (t >= ward_out) vampire_sets.eyes_flare(
            c.*,
            cast.vampire.mark("face", frame, cx, gy),
            t,
        );
        for (bats) |bat| {
            edge_wake(c.*, bat, t, ward_out + bat.b / 2, ward_entry, bat.b + 40);
            const at = bat.at(t) orelse continue;
            if (at[1] >= center[1]) fly(c.*, at, bat.at(t -| 1) orelse at, t, bat.b);
        }
        if (t >= ward_ring) {
            for (0..18) |k| {
                const a = float(k) / 18 * tau + float(t) * 0.32;
                if ((k + t) % 3 != 0) continue;
                c.put(center[0] + @cos(a) * 17, center[1] + @sin(a) * 5.5, .navy);
            }
        }
        if (shot_at(t, center)) |s| {
            c.disc(s[0], s[1], 1.5, .orange, 1);
            c.put(s[0], s[1], .sand);
            c.put(s[0] + 2, s[1], .rust);
            c.put(s[0] + 4, s[1] + 1, .rust);
        }
        for (ward_events, 0..) |e, i| {
            const age = vampire_sets.since(t, e.t + strike_len(e.kind)) orelse continue;
            const goal = strike_goal(e, center);
            switch (e.kind) {
                .shot => {
                    spent(c.*, goal, age, i);
                    if (age < 8) for (0..8) |k| {
                        const a = float(k) / 8 * tau;
                        const r = 1 + float(age) * 1.6;
                        c.put(
                            goal[0] + @cos(a) * r,
                            goal[1] + @sin(a) * r * 0.8 + float(age) * 0.3,
                            if (k % 2 == 0) .orange else .sand,
                        );
                    };
                    vampire_sets.hit(c.*, goal[0], goal[1], age, false);
                },
                .dart, .contact => {
                    if (age >= 2) spent(c.*, goal, age - 2, i);
                    if (age < 12) vampire_sets.nip(c.*, goal[0], goal[1] + 3, gy, age, i * 7 + 2);
                    vampire_sets.drop_home(
                        c.*,
                        .{ goal[0], goal[1] + 3 },
                        .{ cx + 2, gy - 13 },
                        vampire_sets.ease_in(float(age) / 12),
                        10,
                    );
                    if (vampire_sets.since(age, 12)) |p| vampire_sets.pop(c.*, cx + 2, gy - 13, p);
                },
            }
        }
        vampire_sets.shield(c.*, cx, gy, fed, t, .front);
    }
    return out;
}

const hold_frames = 132;
const hold_start = 5;
const charge_full = 74;
const gather_in = 80;
const burst_at = 81;
const rush_end = 97;
const reform_at = 99;
const hold_bats = 30;
const hold_cx: f64 = 30;
const hold_entry = 8;
const rush_land: f64 = 186;

/// the frame ward bat `b` is born out of the coat while the heavy is held
fn hold_born(b: usize) usize {
    return hold_start + 2 + b * (charge_full - hold_start - 10) / hold_bats;
}

/// the colony's front while it rushes (slow, then a rip through the crowd, then a brake)
fn hold_front(t: usize) f64 {
    const u = std.math.clamp(float(t -| burst_at) / float(rush_end - burst_at), 0, 1);
    const eased = u * u * (3 - 2 * u);
    return vampire_sets.lerp(hold_cx + 6, rush_land + 8, eased);
}

/// where held bat `b` is: born out of the coat into its ring (inner rings first, each ring
/// wider, higher, turning the other way), drawn in tight at full charge, the arrowhead of the
/// rush, then the spiral it reforms the body in
fn hold_at(t: usize, b: usize) ?[2]f64 {
    const born = hold_born(b);
    if (t < born) return null;
    const ring = b / 10;
    const rx = 14 + 6 * float(ring);
    const ry = 4.5 + 1.8 * float(ring);
    const cy = gy - 11 - 2.5 * float(ring);
    const turn: f64 = if (ring % 2 == 0) 1 else -1;
    const a = float(t) * (0.3 - 0.05 * float(ring)) * turn + float(b % 10) * tau / 10 + float(ring);
    if (t < gather_in) {
        var tight: f64 = 1;
        if (t >= charge_full) {
            const drawn = float(t - charge_full) / float(gather_in - charge_full);
            tight = 1 - vampire_sets.ease_in(drawn);
        }
        const bob = @sin(float(t) * 0.5 + float(b)) * 1.2;
        const slot = [2]f64{
            hold_cx + @cos(a) * rx * tight,
            vampire_sets.lerp(gy - 12, cy, tight) + @sin(a) * ry * tight + bob,
        };
        const age = t - born;
        if (age >= hold_entry) return slot;
        const u = vampire_sets.ease_out(float(age) / hold_entry);
        const from = stream_point(b, 4);
        return .{
            vampire_sets.lerp(from[0], slot[0], u),
            vampire_sets.lerp(from[1], slot[1], u) - @sin(u * std.math.pi) * 10,
        };
    }
    if (t < burst_at) return null;
    const row = float(b / 6);
    const col = float(b % 6) - 2.5;
    const front = hold_front(t);
    if (t < reform_at) {
        const wobble = @sin(float(t) * 0.8 + float(b) * 1.7) * 1.5;
        return .{ front - row * 4 - @abs(col) * 3.5, gy - 13 + col * 2.6 + wobble };
    }
    const u = vampire_sets.ease_in(float(t - reform_at) / 10);
    if (u >= 1) return null;
    const spin = float(t) * 0.7 + float(b) * tau / 7;
    const r = (1 - u) * (8 + float(b % 5) * 2);
    const rise = float(b % 7) * 2 * (1 - u);
    return .{ rush_land + @cos(spin) * r, gy - 11 - rise + @sin(spin) * r * 0.35 };
}

const HoldPath = struct {
    b: usize,

    fn at(p: HoldPath, t: usize) ?[2]f64 {
        return hold_at(t, p.b);
    }
};

/// the charge's ground sigil: a rune ring turning under the feet, its ticks lit red one by one
/// as the charge fills
fn sigil(c: Canvas, cx: f64, r: f64, t: usize, charge: f64) void {
    const steps: usize = @intFromFloat(@round(r * 5));
    for (0..steps) |k| {
        if ((k + t / 2) % 5 == 0) continue;
        const a = float(k) / float(steps) * tau - float(t) * 0.06;
        c.put(cx + @cos(a) * r, gy + 1 + @sin(a) * r * 0.24, .wine);
    }
    const ticks: usize = 8;
    const lit: usize = @intFromFloat(@floor(charge * ticks));
    for (0..ticks) |k| {
        const a = float(k) / ticks * tau - float(t) * 0.06;
        const x = cx + @cos(a) * r;
        const y = gy + 1 + @sin(a) * r * 0.24;
        const color: palette.Color = if (k < lit) .red else .navy;
        c.put(x, y, color);
        c.put(x, y - 1, color);
        if (k < lit and (t + k) % 6 == 0) c.put(x, y - 2, .pink);
    }
}

/// the night closing in at full charge: ink creeping in from every screen edge, then pulled
/// back as the colony bursts out
fn night_closing(c: Canvas, age: usize) void {
    const peak: f64 = 6;
    const a = float(age);
    const depth = if (a < peak) a * 2.2 else @max(0, (peak * 2 - a) * 2.2);
    if (depth <= 0) return;
    const width = float(vampire_sets.side_w);
    const height = float(vampire_sets.side_h);
    var y: f64 = 0;
    while (y < height) : (y += 1) {
        var x: f64 = 0;
        while (x < width) : (x += 1) {
            const edge = @min(@min(x, width - 1 - x), @min(y, height - 1 - y) * 1.6);
            const ragged = 0.4 + 1.2 * noise(@intFromFloat(x / 3), @intFromFloat(y / 3 + 50));
            if (edge > depth * ragged) continue;
            if (Canvas.keep_at(x, y, 0.9 - edge / (depth + 1))) c.put(x, y, .ink);
        }
    }
}

/// the rush's scar: a furrow torn in the grass along the path, dark at the edges, drying
fn rush_scar(c: Canvas, front: f64, t: usize) void {
    const fade = 1 - std.math.clamp(float(t -| rush_end) / 26, 0, 1);
    var x = hold_cx + 6;
    while (x < front - 4) : (x += 1) {
        const seed: usize = @intFromFloat(x);
        const wobble = noise(seed, 3) * 1.5;
        if (Canvas.keep_at(x, gy + 2, 0.9 * fade)) c.put(x, gy + 2 + wobble * 0.3, .ink);
        if (Canvas.keep_at(x, gy + 3, 0.5 * fade)) c.put(x, gy + 3 + wobble * 0.3, .wine);
        if (seed % 5 == 0 and Canvas.keep_at(x, gy, 0.6 * fade)) c.put(x, gy + 1, .navy);
    }
}

/// speed lines while the colony rips through: streaks of night along rows ahead and behind
fn speed_lines(c: Canvas, front: f64, t: usize) void {
    for (0..7) |k| {
        const y = gy - 26 + float(k) * 4 + noise(k, t) * 2;
        const start = front - 70 + noise(k + 7, t) * 50;
        const len = 8 + noise(k + 3, t) * 16;
        var x = start;
        while (x < start + len) : (x += 1) {
            if (Canvas.keep_at(x, y, 0.8)) c.put(x, y, if (k % 3 == 0) .purple else .navy);
        }
    }
}

/// the heavy held (the bats' heavy hold, the user 2026-12-20): the ward grows while held, a
/// bat born out of the coat every few frames (each one costs), the ring thickening into three;
/// no bat leaves the ring while charging; charge particles drawn in, grass swirling; full: a
/// flash, every bat drawn in tight into the body, the body bursts into the colony in an
/// arrowhead that tears through the crowd (wing streaks, a ribbon of night, shed motes, blood)
/// and reforms at the far end in a spiral, the body growing out of a silhouette
fn ward_hold(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "ward");
    const rush_rig = try env.rig("set_rush", Env.vampire_spec);
    const out = try env.arena.alloc(Canvas, hold_frames);
    const crabs = [_]f64{ 100, 126, 152 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(27);
        const charging = t >= hold_start and t < charge_full;
        const charge = std.math.clamp(
            float(t -| hold_start) / float(charge_full - hold_start),
            0,
            1,
        );
        var fed: f64 = 0;
        const front = hold_front(t);
        var hit_at: [3]?usize = .{ null, null, null };
        for (crabs, 0..) |mx, k| {
            if (t < burst_at or front < mx - 4) continue;
            var at: usize = burst_at;
            while (hold_front(at) < mx - 4) at += 1;
            hit_at[k] = t - at;
            if (t - at > 16) fed += 1;
        }
        const here = if (t < burst_at) hold_cx else rush_land;
        vampire_sets.shield(c.*, here, gy, fed, t, .back);

        // the charge: grass swirling round the feet, the glow under them, the rings' wind lines
        if (charging) {
            for (0..14) |k| {
                const a = float(t) * 0.35 + float(k) * tau / 14;
                const r = 10 + 12 * charge + float(k % 3) * 2;
                const lift = float((t + k * 2) % 5) * charge;
                const color: palette.Color = if (k % 3 == 0) .lime else .green;
                c.put(hold_cx + @cos(a) * r, gy + 1 + @sin(a) * r * 0.25 - lift, color);
            }
            form_fx.oval(
                c.*,
                hold_cx,
                gy + 1,
                6 + 10 * charge,
                1.5 + 2 * charge,
                .wine,
                0.12 + 0.2 * charge,
            );
            sigil(c.*, hold_cx, 12 + 16 * charge, t, charge);
        }
        for (0..hold_bats) |b| {
            const at = hold_at(t, b) orelse continue;
            if (t < gather_in and at[1] < gy - 12 - 2.5 * float(b / 10)) fly(
                c.*,
                at,
                hold_at(t -| 1, b) orelse at,
                t,
                b,
            );
        }
        if (t >= hold_start + 6 and t < charge_full) for (0..3) |ring| {
            const filled = charge * 3 - float(ring);
            if (filled <= 0) continue;
            const rx = 14 + 6 * float(ring);
            const ry = 4.5 + 1.8 * float(ring);
            const cy = gy - 11 - 2.5 * float(ring);
            const turn: f64 = if (ring % 2 == 0) 1 else -1;
            for (0..24) |k| {
                if ((k + t) % 3 != 0) continue;
                const a = float(k) / 24 * tau + float(t) * 0.3 * turn;
                if (@sin(a) < 0) continue;
                c.put(
                    hold_cx + @cos(a) * rx,
                    cy + @sin(a) * ry,
                    if (k % 6 == 0) .purple else .navy,
                );
            }
        };

        // the crabs wait outside; the rush tears through them
        for (crabs, hit_at, 0..) |mx, struck, k| {
            const knock = if (struck) |a| vampire_sets.ease_out(float(a) / 6) * 8 else 0;
            const tossed = if (struck) |a| a < 8 else false;
            const lift = if (tossed) @sin(float(struck.?) / 8 * std.math.pi) * 6 else 0;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + knock,
                .gy = gy,
                .lift = lift,
                .hurt = if (struck) |a| (if (a < 9) a / 3 else null) else null,
                .flash = struck == 0,
                .dark = if (struck != null) 0.25 else 0,
            });
            if (struck) |a| {
                if (a < 14) vampire_sets.spray(
                    c.*,
                    mx + knock - 2,
                    gy - 10 - lift,
                    gy,
                    a,
                    k * 9 + 5,
                    9,
                    -2.2,
                    1.9,
                );
                if (a < 3) vampire_sets.hit(c.*, mx - 3, gy - 11, a, true);
                vampire_sets.drop_home(
                    c.*,
                    .{ mx + knock - 3, gy - 9 },
                    .{ rush_land - 2, gy - 13 },
                    vampire_sets.ease_in(float(a -| 8) / 12),
                    12,
                );
            }
        }

        // the body: the ward pose trembling as it fills, crouched and darkening at full,
        // gone in the burst, then grown back out of a silhouette in the spiral
        if (t < gather_in) {
            const frame: usize = switch (t) {
                0...1 => 0,
                2...hold_start - 1 => 1,
                hold_start...charge_full - 1 => 2 + (t / 4) % 2,
                else => 1,
            };
            const shake: f64 = if (t > 56 and t < charge_full and t % 2 == 0) 1 else 0;
            vampire_sets.fx_shadow(c.*, hold_cx, gy, 6);
            if (t < charge_full) {
                try cast.vampire.put(env.arena, c.*, frame, hold_cx + shake, gy, .{});
            } else {
                try rush_rig.put(env.arena, c.*, 1, hold_cx, gy, .{});
                form_fx.ghost(c.*, rush_rig, 1, hold_cx, gy, .navy, float(t - charge_full) / 6);
            }
            if (t >= hold_start) vampire_sets.eyes_flare(
                c.*,
                cast.vampire.mark("face", @min(frame, 3), hold_cx, gy),
                t,
            );
        } else if (t < burst_at + 3) {
            const age = t - gather_in;
            form_fx.ghost(c.*, rush_rig, 2, hold_cx, gy, .ink, 0.8 - float(age) * 0.25);
            vampire_sets.coat_burst(c.*, hold_cx, gy - 12, age, 11);
            vampire_sets.coat_burst(c.*, hold_cx + 4, gy - 6, age, 12);
        } else if (vampire_sets.since(t, reform_at + 4)) |age| {
            vampire_sets.fx_shadow(c.*, rush_land, gy, @min(6, 2 + float(age) * 0.6));
            const frame: usize = switch (age) {
                0...5 => 3,
                6...13 => 4,
                else => 5,
            };
            if (age < 4) {
                vampire_sets.body_above(c.*, rush_rig, 3, rush_land, gy, gy + 2, .navy, true);
                try rush_rig.put(
                    env.arena,
                    c.*,
                    3,
                    rush_land,
                    gy,
                    .{ .flip = true, .keep = float(age) / 4 },
                );
            } else try rush_rig.put(env.arena, c.*, frame, rush_land, gy, .{ .flip = true });
            if (age < 9) vampire_sets.coat_burst(c.*, rush_land, gy - 12, age, 14);
            if (age < 7) form_fx.loop(
                c.*,
                rush_land,
                gy - 11,
                4 + float(age) * 3,
                3 + float(age) * 2,
                if (age < 3) .pink else .purple,
                3,
                float(t),
            );
            if (age < 5) vampire_sets.dust(c.*, rush_land, gy, age, 12);
            const face = rush_rig.mark("face", frame, rush_land, gy);
            const eye_x = rush_land - (face.x - rush_land);
            if (age < 10 and age % 3 != 2) {
                c.put(eye_x - 1, face.y, .red);
                c.put(eye_x - 2, face.y - 1, .pink);
            }
        }

        // the full charge flash: a ring of light out of the body and a star
        if (vampire_sets.since(t, charge_full)) |age| if (age < 6) {
            form_fx.loop(
                c.*,
                hold_cx,
                gy - 12,
                6 + float(age) * 6,
                4 + float(age) * 3,
                if (age < 2) .snow else .pink,
                if (age < 2) 0 else 4,
                0,
            );
            if (age < 3) vampire_sets.hit(c.*, hold_cx, gy - 14, age, true);
        };

        if (t >= burst_at and t < reform_at + 24) rush_scar(c.*, @min(front, rush_land), t);
        if (t >= burst_at and t < rush_end + 2) speed_lines(c.*, front, t);

        // the rush trail: a ribbon of night along the path, its ground shadow, motes shed
        if (t >= burst_at and t < reform_at + 16) {
            const fade = 1 - std.math.clamp(float(t -| rush_end) / 14, 0, 1);
            var x = hold_cx + 4;
            const tail_end = @min(front - 6, rush_land);
            while (x < tail_end) : (x += 1) {
                const behind = (front - x) / 60;
                const keep = (0.75 - behind * 0.6) * fade;
                if (keep <= 0) continue;
                const y = gy - 13 + @sin(x * 0.18 - float(t) * 0.6) * 2.5;
                if (Canvas.keep_at(x, y, keep)) c.put(x, y, .navy);
                if (Canvas.keep_at(x, y - 1, keep * 0.6)) c.put(x, y - 1, .purple);
                if (Canvas.keep_at(x, y + 2, keep * 0.5)) c.put(x, y + 2, .ink);
                if (Canvas.keep_at(x + 1, gy + 1, keep * 0.6)) c.put(x, gy + 1, .navy);
                const seed: usize = @intFromFloat(x);
                if (seed % 6 == 0) {
                    const fall = (front - x) * 0.25;
                    if (fall < 12) c.put(
                        x - fall * 0.3,
                        y + 2 + fall,
                        if (seed % 12 == 0) .red else .purple,
                    );
                }
            }
        }
        for (0..hold_bats) |b| {
            const at = hold_at(t, b) orelse continue;
            if (t >= gather_in or at[1] >= gy - 12 - 2.5 * float(b / 10)) {
                const before = hold_at(t -| 1, b) orelse .{ at[0] - 5, at[1] };
                if (t >= burst_at and t < reform_at) {
                    var d: f64 = 3;
                    while (d < 11) : (d += 1) {
                        const color: palette.Color = if (d < 6) .purple else .navy;
                        if (Canvas.keep_at(
                            at[0] - d,
                            at[1],
                            1.1 - d / 11,
                        )) c.put(at[0] - d, at[1], color);
                    }
                }
                fly(c.*, at, before, t, b);
            }
        }
        for (0..hold_bats) |b| edge_wake(
            c.*,
            HoldPath{ .b = b },
            t,
            hold_born(b),
            hold_entry,
            b + 60,
        );
        if (t >= charge_full and t < burst_at + 8) night_closing(c.*, t - charge_full);

        // charge motes drawn in from far out, more and faster as it fills
        if (charging) {
            const count: usize = 6 + @as(usize, @intFromFloat(charge * 14));
            for (0..count) |k| {
                const life = (t + k * 5) % 10;
                const a = noise(k, (t + k * 5) / 10) * tau;
                const r = (44 - 10 * charge) * (1 - float(life) / 10) + 3;
                const x = hold_cx + @cos(a) * r;
                const y = gy - 12 + @sin(a) * r * 0.55;
                const color: palette.Color = switch (k % 5) {
                    0 => .red,
                    1 => .pink,
                    2 => .purple,
                    else => .navy,
                };
                c.put(x, y, color);
                if (life < 4) c.put(x + @cos(a), y + @sin(a) * 0.55, .ink);
            }
            for (0..3) |k| {
                const rise = float((t + k * 4) % 12);
                c.put(
                    hold_cx - 4 + float(k) * 4,
                    gy - 6 - rise * 1.5,
                    if (rise < 6) .red else .wine,
                );
            }
        }
        if (vampire_sets.since(t, reform_at + 4)) |age| {
            var p: usize = 10;
            while (p < 40) : (p += 8) if (vampire_sets.since(age, p)) |pa| vampire_sets.pop(
                c.*,
                rush_land - 2,
                gy - 13,
                pa,
            );
        }
        vampire_sets.shield(c.*, here, gy, fed, t, .front);
    }
    return out;
}

const w = vampire_sets.side_w;
const h = vampire_sets.side_h;
const n = vampire_sets.frames;

pub const strips = [_]FormStrip{
    .{ .name = "set_flick", .frames = n, .make = flick, .w = w, .h = h },
    .{ .name = "set_flick2", .frames = n, .make = flick2, .w = w, .h = h },
    .{ .name = "set_flick3", .frames = n, .make = flick3, .w = w, .h = h },
    .{ .name = "set_cloud", .frames = n, .make = cloud, .w = w, .h = h },
    .{ .name = "set_cloud2", .frames = n, .make = cloud2, .w = w, .h = h },
    .{ .name = "set_cloud3", .frames = n, .make = cloud3, .w = w, .h = h },
    .{ .name = "set_ward", .frames = n, .make = ward, .w = w, .h = h },
    .{ .name = "set_ward_hold", .frames = hold_frames, .make = ward_hold, .w = w, .h = h },
};
