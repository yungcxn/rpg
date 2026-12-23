//! the light's shot: a small burning world, a crust that turns, rings of small bodies round it

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const ease = @import("engine:ease.zig");
const kit = @import("../kit.zig");
const pieces = @import("pieces.zig");
const round = @import("round.zig");

const Color = palette.Color;
const float = form_fx.float;
const noise = form_fx.noise;
const ground = form_fx.ground;
const tau = std.math.tau;

const radius = [round.stages]f64{ 1.7, 3.2, 3.6, 4.8, 6.4, 8.4 };
/// blows of the bodies after the shot's own
const moons = [round.stages]usize{ 0, 0, 1, 1, 2, 3 };
/// it stands pressed on the shell so long before it goes off
const pressed = 2;
const gap = 4;

fn beat_at(_: usize, k: usize, _: bool) usize {
    return if (k == 0) 0 else pressed - 1 + k * gap;
}

pub const take: round.Take = .{
    .front = .{ radius[0], radius[1], radius[2], shard_front, radius[4], radius[5] },
    .back = .{ 1, 2, 3.4, 8, 7, 9 },
    .held = held,
    .birth = birth,
    .fly = fly,
    .behind = behind,
    .hit = hit,
    .beats = .{ 1, 2, 2, 2, 3, 4 },
    .beat_at = beat_at,
    .pass = .{ .blows = 2, .gap = 2, .leave = 2, .far = false },
};

/// a stage's crust: its shadow, its light side, the glow in the cracks, the heart of a crack
const skins = [round.stages][4]Color{
    .{ .wine, .rust, .orange, .sand },
    .{ .wine, .rust, .orange, .sand },
    .{ .navy, .blue, .sky, .snow },
    .{ .wine, .red, .orange, .sand },
    .{ .navy, .blue, .sky, .snow },
    .{ .navy, .purple, .red, .pink },
};

const shard_front = 7;
const shard_tail = 9;
/// charge three: no ball, a splinter of a burst world, longer than high, white hot where it cuts
/// the air, cold crust and jags behind; it rolls about its length, a picture a face
const shards = [3][9]*const [17]u8{
    .{
        ".....kk..........",
        "..kkkmrkkk.......",
        "kkmrkmrroskkkk...",
        ".kmrrkmrroosswkk.",
        "..kmmrrroosswwwwk",
        ".kmrrkmroossswwk.",
        "krrmkkmmroosskk..",
        ".kkk..kkmrkkk....",
        ".........k.......",
    },
    .{
        "..kkk............",
        ".kmrrkkkkkk......",
        "..kmmrroosskkk...",
        "kkkkmrrkroosswkk.",
        "kmrrrkkmroosswwwk",
        ".kkmmrrroossswwk.",
        "...kmmrkrooskkk..",
        "..kmrkkkmrkk.....",
        "...kk....k.......",
    },
    .{
        ".......kkk.......",
        "kkk..kkmrrkkk....",
        "kmrkkmrkroossskk.",
        ".kmmrrkkmroosswwk",
        "..kkmrrrroosswwwk",
        ".kmrrmmkroossskk.",
        "kmrkkkmrrookkk...",
        ".kk...kkmrk......",
        "........kk.......",
    },
};

fn shard(c: Canvas, at: [2]f64, t: usize, grown: f64) void {
    const rows = shards[t / 3 % shards.len];
    var dy: f64 = -4;
    while (dy <= 4) : (dy += 1) {
        var dx: f64 = -shard_tail;
        while (dx <= shard_front) : (dx += 1) {
            const col = @round(dx / grown) + shard_tail;
            const row = @round(dy / grown) + 4;
            if (col < 0 or col > 16 or row < 0 or row > 8) continue;
            const tone: Color = switch (rows[@intFromFloat(row)][@intFromFloat(col)]) {
                'k' => .ink,
                'm' => .wine,
                'r' => .red,
                'o' => .orange,
                's' => .sand,
                'w' => .snow,
                else => continue,
            };
            c.put(at[0] + dx, at[1] + dy, tone);
        }
    }
}

const plates = 9;

/// charge five: the crust has burst, its plates stand apart, the burning heart is seen between
fn split(c: Canvas, at: [2]f64, turn: f64, grown: f64, apart: f64) void {
    const r = radius[5] * grown;
    c.disc(at[0], at[1], r * 0.72, .red, 1);
    var dy = -@ceil(r) - 1;
    while (dy <= r + 1) : (dy += 1) {
        var dx = -@ceil(r) - 1;
        while (dx <= r + 1) : (dx += 1) {
            const d = std.math.hypot(dx, dy);
            if (d > r + 1.2) continue;
            const nx = dx / (r + 0.4);
            const ny = dy / (r + 0.4);
            const nz = @sqrt(@max(0, 1 - nx * nx - ny * ny));
            const open = parting(.{ nx, ny, nz }, turn, plates);
            if (open < apart) {
                // at the rim a gap is a notch, further in it is light
                if (d > r * 0.74) continue;
                const inner: Color = if (open < apart * 0.6) .pink else .red;
                const heat: Color = if (d < r * 0.4 and inner == .pink) .snow else inner;
                c.put(at[0] + dx, at[1] + dy, heat);
                continue;
            }
            const lit = nx * 0.55 - ny * 0.6 + nz * 0.4;
            const shaded: Color = if (lit > 0.15) .purple else .navy;
            const wall = open < apart + 0.13 or d > r + 0.3;
            c.put(at[0] + dx, at[1] + dy, if (wall) .ink else shaded);
        }
    }
}

/// how far a spot of the ball is from the seam of its plate
fn parting(n: [3]f64, turn: f64, count: usize) f64 {
    var near: f64 = 9;
    var next: f64 = 9;
    for (0..count) |k| {
        const up = 1 - 2 * (float(k) + 0.5) / float(count);
        const wide = @sqrt(1 - up * up);
        const a = float(k) * 2.4 + turn;
        const x = @cos(a) * wide;
        const y = up * 0.94 - @sin(a) * wide * 0.34;
        const z = @sin(a) * wide * 0.94 + up * 0.34;
        const far = std.math.hypot(std.math.hypot(n[0] - x, n[1] - y), n[2] - z);
        if (far < near) {
            next = near;
            near = far;
        } else next = @min(next, far);
    }
    return next - near;
}

/// a ball with a surface: plates of crust, glowing seams between them, all turning
fn globe(c: Canvas, at: [2]f64, stage: usize, turn: f64, grown: f64) void {
    if (stage == 5) return split(c, at, turn, grown, 0.26 + 0.08 * (1 + @sin(turn * 1.7)));
    const r = radius[stage] * grown;
    const skin = skins[stage];
    var dy = -@ceil(r) - 1;
    while (dy <= r + 1) : (dy += 1) {
        var dx = -@ceil(r) - 1;
        while (dx <= r + 1) : (dx += 1) {
            const d = std.math.hypot(dx, dy);
            if (d > r + 1.2) continue;
            if (d > r + 0.3) {
                c.put(at[0] + dx, at[1] + dy, .ink);
                continue;
            }
            const nx = dx / (r + 0.4);
            const ny = dy / (r + 0.4);
            const nz = @sqrt(@max(0, 1 - nx * nx - ny * ny));
            const lit = nx * 0.55 - ny * 0.6 + nz * 0.4;
            const tone = switch (stage) {
                4 => banded(.{ nx, ny, nz }, turn, lit, d > r - 0.9, skin),
                else => cracked(.{ nx, ny, nz }, turn, lit, stage, skin),
            };
            c.put(at[0] + dx, at[1] + dy, tone);
        }
    }
}

fn banded(n: [3]f64, turn: f64, lit: f64, rim: bool, skin: [4]Color) Color {
    const around = std.math.atan2(n[0], n[2]) + turn + n[1] * 0.4;
    const plate = @sin(around * 3 + @sin(n[1] * 4) * 1.6) + @sin(n[1] * 5 + around * 2) * 0.7;
    if (rim and lit > 0.5) return skin[3];
    if (@abs(plate) < 0.34) return if (lit > -0.1) skin[3] else skin[2];
    if (plate > 0.9 and lit > 0.35) return skin[2];
    if (lit < -0.3) return skin[0];
    return if (plate > 0) skin[1] else skin[0];
}

/// broken like cold lava: the light is only where two plates part
fn cracked(n: [3]f64, turn: f64, lit: f64, stage: usize, skin: [4]Color) Color {
    const open = parting(n, turn, 5 + stage * 2);
    if (open < 0.07) return if (lit > -0.2) skin[3] else skin[2];
    if (open < 0.17) return skin[2];
    return if (lit > 0.25) skin[1] else skin[0];
}

/// the ring a shot wears as saturn does; the clock is one from the load to the hit
const Girdle = struct {
    at: [2]f64,
    stage: usize,
    t: usize,
    /// frames since the stage before
    grown: usize = 9,
};

const Body = struct { at: [2]f64, near: bool };

/// from the middle to the ring's end; the grass is seen between it and the ball
const wide_of = [round.stages]f64{ 0, 8, 10, 13, 14, 16.5 };
/// how far it opens to the eye: before the ball its line runs well inside the outline
const flat_of = [round.stages]f64{ 0, 0.29, 0.26, 0.27, 0.2, 0.25 };
const tilt = -0.24;

fn on_girdle(g: Girdle, a: f64) Body {
    const opened = ease.out(.cubic, @min(1, float(g.grown + 1) / 6));
    const before = if (g.stage < 2) 2 else wide_of[g.stage - 1];
    const wide = before + (wide_of[g.stage] - before) * opened;
    const x = @cos(a) * wide;
    const y = @sin(a) * wide * flat_of[g.stage];
    // the splinter's middle lies behind its point
    const middle: f64 = if (g.stage == 3) -1 else 0;
    return .{ .at = .{
        @round(g.at[0]) + middle + x * @cos(tilt) - y * @sin(tilt),
        @min(ground, @round(g.at[1]) + x * @sin(tilt) + y * @cos(tilt)),
    }, .near = @sin(a) > 0 };
}

/// the newest body parts from the first, then all stand evenly
fn spacing(g: Girdle) f64 {
    const count = float(g.stage);
    if (g.stage < 2) return tau;
    const spread = ease.out(.cubic, @min(1, float(g.grown + 1) / 6));
    return tau / (count - 1) + (tau / count - tau / (count - 1)) * spread;
}

fn angle_of(g: Girdle, k: usize) f64 {
    return float(g.t) * 0.45 + float(k) * spacing(g);
}

/// a ring's light, before the ball, at its near ends and behind; and its bodies'
const lights = [round.stages][3]Color{
    .{ .snow, .sand, .orange },
    .{ .snow, .sand, .orange },
    .{ .snow, .sky, .blue },
    .{ .snow, .sand, .orange },
    .{ .snow, .sky, .blue },
    .{ .snow, .peach, .pink },
};

const bead_rows = [_][]const []const u8{
    &.{ ".kk.", "kwbk", "kbdk", ".kk." },
    &.{ ".kkk.", "kwwbk", "kwbbk", "kbbdk", ".kkk." },
    &.{ "..kk..", ".kwwk.", "kwwbbk", "kwbbdk", ".kbdk.", "..kk.." },
};
const bead_of = [round.stages]usize{ 0, 0, 0, 1, 1, 2 };

fn bead(c: Canvas, at: [2]f64, stage: usize) void {
    const light = lights[stage];
    for (bead_rows[bead_of[stage]], 0..) |row, j| for (row, 0..) |cell, i| {
        const tone: Color = switch (cell) {
            'k' => .ink,
            'w' => light[0],
            'b' => light[1],
            'd' => light[2],
            else => continue,
        };
        c.put(at[0] + float(i) - 2, at[1] + float(j) - 2, tone);
    };
}

fn on_ball(g: Girdle, px: [2]f64) bool {
    const r = radius[g.stage] + 0.3;
    return std.math.hypot(px[0] - @round(g.at[0]), px[1] - @round(g.at[1])) < r;
}

/// one half of the ring: a thin flat ellipse, white where it runs before the ball, with its shadow
/// on it
fn girdle(c: Canvas, g: Girdle, near: bool) void {
    const light = lights[g.stage];
    const dark = skins[g.stage][0];
    const steps = 160;
    var line: [steps][2]f64 = undefined;
    var angles: [steps]f64 = undefined;
    var n: usize = 0;
    for (0..steps) |j| {
        const a = float(j) / steps * tau;
        const on = on_girdle(g, a).at;
        const px = [2]f64{ @round(on[0]), @round(on[1]) };
        if (n > 0 and px[0] == line[n - 1][0] and px[1] == line[n - 1][1]) continue;
        // no corners: a px that only turns the line is left out
        if (n > 1 and @abs(px[0] - line[n - 2][0]) == 1 and
            @abs(px[1] - line[n - 2][1]) == 1) n -= 1;
        line[n] = px;
        angles[n] = a;
        n += 1;
    }
    for (line[0..n], angles[0..n]) |px, a| {
        if ((@sin(a) > 0) != near) continue;
        const before = near and on_ball(g, px);
        // small balls have no room for a shadow; the crusts of the last two hold white of their
        // own, so theirs is broader
        if (before and g.stage > 2) {
            c.put(px[0], px[1] + 1, .ink);
            if (g.stage > 3) for ([2]f64{ -1, 2 }) |off| {
                if (on_ball(g, .{ px[0], px[1] + off })) c.put(px[0], px[1] + off, dark);
            };
        }
        c.put(px[0], px[1], light[2 - @as(usize, @intFromBool(near)) - @intFromBool(before)]);
    }
    for (0..g.stage) |k| {
        const body = on_girdle(g, angle_of(g, k));
        if (body.near != near) continue;
        bead(c, .{ @round(body.at[0]), @round(body.at[1]) }, g.stage);
    }
}

fn held(c: Canvas, h: round.Held) void {
    const ramp = round.ramps[h.stage];
    const grown = 0.7 + 0.3 * @min(1, float(h.age) / 4);
    const r = radius[h.stage] * grown;
    // crumbs of earth drawn in and pressed on
    for (0..h.stage + 1) |k| {
        const age = @mod(float(h.t) * 0.09 + float(k) * 0.37, 1);
        const a = float(k) * 2.4 + age * 2.6;
        const d = r + 2 + (1 - age) * 13;
        const at = [2]f64{ h.at[0] + @cos(a) * d, h.at[1] + @sin(a) * d * 0.8 };
        if (at[1] < ground) pieces.sliver(c, at, a + 1.4, 2 + float(k % 2), &.{ ramp[0], ramp[1] });
    }
    const g: Girdle = .{ .at = h.at, .stage = h.stage, .t = h.t, .grown = h.age };
    girdle(c, g, false);
    if (h.stage == 3) {
        shard(c, h.at, h.t, grown);
    } else globe(c, h.at, h.stage, float(h.t) * 0.22, grown);
    girdle(c, g, true);
}

fn birth(c: Canvas, f: round.Fly) void {
    if (f.age > 6) return;
    const ramp = round.ramps[f.stage];
    const size = 3 + float(f.stage) * 1.7;
    // the crust it leaves in the muzzle: a torn collar that opens and falls
    for (0..f.stage + 3) |k| {
        const side: f64 = if (k % 2 == 0) -1 else 1;
        const a = side * (1.1 + 0.8 * noise(k, f.stage));
        const go = pieces.flung(.{ f.at[0] - 1, f.at[1] }, a, size * 0.42, 0.2, float(f.age));
        const long = size * 0.6 * (1 - float(f.age) / 8);
        const hot: usize = if (f.age < 2) 1 else 0;
        const lanes = [_]Color{ ramp[2 + hot], ramp[1 + hot] };
        pieces.sliver(c, go.at, a, long, &lanes);
    }
    if (f.age < 2) form_fx.star(c, f.at[0], f.at[1], size * 1.2, size, &.{
        .snow, ramp[2], ramp[1],
    });
}

/// strands of fire that wave, thin out and let go of flakes: a dark skin, then the light in it
fn wisps(c: Canvas, at: [2]f64, r: f64, long: f64, f: round.Fly) void {
    const ramp = round.ramps[f.stage];
    const count: usize = @min(5, f.stage + 1);
    // the big ball hides the roots of its strands
    const full = f.stage == 5;
    const spread: f64 = if (full) 0.3 else 0.5;
    const hottest: usize = if (full or f.stage == 3) 2 else 3;
    for (0..2) |pass| for (0..count) |k| {
        const lane = float(k) - float(count - 1) / 2;
        const reach = long * (0.62 + 0.38 * noise(k, f.stage + 4)) *
            (if ((f.t / 2 + k) % 2 == 0) @as(f64, 1) else 0.84);
        var d: f64 = 0;
        while (d < reach) : (d += 0.5) {
            const u = d / reach;
            const sway = @sin(d * 0.24 - float(f.t) * 0.9 + float(k) * 2.1) * (0.6 + u * r * 0.42);
            const y = at[1] + lane * r * spread * (1 - u * 0.4) + sway;
            const w = r * 0.42 * (1 - u) + 0.2;
            if (pass == 0) {
                c.disc(at[0] - d, y, w + 1, if (u < 0.75) ramp[0] else ramp[1], 1);
            } else if (u < 0.78) {
                const cooler: usize = if (u < 0.5) 2 else 1;
                const tone = ramp[if (u < 0.22) hottest else cooler];
                c.disc(at[0] - d, y, w * 0.72, tone, 1);
            }
        }
        const flake = @mod(float(f.t) * 1.7 + float(k) * 5, 12);
        if (pass == 1) pieces.sliver(c, .{
            at[0] - reach - flake,
            at[1] + lane * r * 0.6 + @sin(flake) * 1.4,
        }, 0.5 * @sin(flake + float(k)), 3 - flake * 0.16, &.{ ramp[1], ramp[0] });
    };
}

fn fly(c: Canvas, f: round.Fly) void {
    const ramp = round.ramps[f.stage];
    const r = radius[f.stage];
    const long = @min(f.at[0] - f.from[0] + r + 3, 5 + float(f.stage) * 7);
    if (f.stage >= 3) kit.glow(c, f.at[0] - 3, 6 + float(f.stage) * 3, ramp[1]);
    const g: Girdle = .{ .at = f.at, .stage = f.stage, .t = f.t };
    // the shard's outline stays free of its flame
    const root: f64 = if (f.stage == 3) 6 else 0;
    wisps(c, .{ f.at[0] - root, f.at[1] }, r, @max(2, long - root), f);
    shed(c, f);
    girdle(c, g, false);
    if (f.stage == 3) {
        shard(c, f.at, f.t, 1);
    } else globe(c, f.at, f.stage, float(f.t) * 0.4, 1);
    // the air pressed white before it; where a ring runs its ends stand free on the grass
    if (f.stage == 0) {
        const press = @min(1.2, f.speed / 7);
        var a: f64 = -press;
        while (a <= press) : (a += 0.12) {
            c.put(f.at[0] + @cos(a) * (r + 2), f.at[1] + @sin(a) * (r + 2), .snow);
        }
    }
    girdle(c, g, true);
}

/// what a stage loses on its way, its own matter each: grit, ice, sparks, vapour, plates
fn shed(c: Canvas, f: round.Fly) void {
    if (f.stage == 0) return;
    const ramp = round.ramps[f.stage];
    const far = f.at[0] - f.from[0];
    for (0..3 + f.stage) |k| {
        const back = radius[f.stage] + 3 + @mod(float(f.t) * 2.6 + float(k) * 8.3, 32);
        if (back > far) continue;
        const u = back / 36;
        const side = pieces.jitter(k, f.stage + 30);
        const wide = radius[f.stage] + 2 + u * 5;
        const at = [2]f64{ f.at[0] - back, f.at[1] + side * wide };
        switch (f.stage) {
            1 => {
                const y = @min(ground, at[1] + u * u * 12);
                c.put(at[0], y, if (u < 0.4) .sand else .orange);
                c.put(at[0] + 1, y, .rust);
                c.put(at[0], y + 1, .wine);
            },
            2 => pieces.sliver(c, at, float(k) + u * 5, 4 - u * 2, &.{ .snow, .blue }),
            3 => {
                const tip = [2]f64{ at[0] + 4, at[1] - side * 2 };
                c.line(
                    at[0],
                    at[1] + side * u * 6,
                    tip[0],
                    tip[1],
                    &.{if (u < 0.5) .sand else .red},
                );
            },
            4 => pieces.puff(c, at[0], at[1], 2.6 - u, 0.3 + u * 0.7, pieces.steam),
            else => if (k % 2 == 0) {
                const y = @min(ground, at[1] + u * u * 16);
                pieces.sliver(c, .{ at[0], y + 1 }, float(k) + u * 6, 4, &.{.ink});
                pieces.sliver(c, .{ at[0], y }, float(k) + u * 6, 4, &.{ ramp[0], .navy });
            } else {
                const to = [2]f64{ at[0] + 9, at[1] - side * 4 };
                pieces.bolt(c, at, to, f.t / 2 + k, 3, &.{ .pink, .purple });
            },
        }
    }
}

/// the scorched dish it leaves in the grass and the ring of dust pushed out of it
fn behind(c: Canvas, h: round.Hit) void {
    if (h.stage < 3 or h.age > 34 or !h.last) return;
    const ramp = round.ramps[h.stage];
    const half = 5 + float(h.stage) * 2.4;
    if (h.age < 9) kit.glow(c, h.at[0], half * 2 * (1 - float(h.age) / 10), ramp[2]);
    var d = -half;
    while (d <= half) : (d += 1) {
        const w = 1 - @abs(d) / half;
        const seed: usize = @intFromFloat(d + half);
        if (noise(seed, 7) + w * 0.7 < float(h.age) / 26) continue;
        c.put(h.at[0] + d, ground, if (h.age < 7 and w > 0.4) ramp[2] else .wine);
        if (w > 0.35) c.put(h.at[0] + d, ground + 1, .wine);
    }
}

fn hit(c: Canvas, h: round.Hit) void {
    const ramp = round.ramps[h.stage];
    const size = float(h.stage);
    const stands: usize = if (h.stage == 0) 0 else pressed;
    const touch = [2]f64{ h.at[0] + radius[h.stage], h.at[1] };
    const colors = [_]Color{ .snow, ramp[2], ramp[1], ramp[0] };
    const g: Girdle = .{ .at = .{ h.at[0] + 1, h.at[1] }, .stage = h.stage, .t = h.t };
    if (h.age < stands) {
        girdle(c, g, false);
        // stopped by the shell, squeezed against it, the grit flies back off the touch
        if (h.stage == 3) {
            shard(c, .{ h.at[0] + 1, h.at[1] }, h.t, 1);
        } else globe(c, .{ h.at[0] + 1, h.at[1] }, h.stage, float(h.t) * 0.4, 1);
        girdle(c, g, true);
        form_fx.star(c, touch[0] + 1, touch[1], 3, 5 + size, &.{ .snow, ramp[2] });
    }
    kit.sparks(c, touch, h.age, h.stage + 2, .{
        .n = 3 + h.stage * 2,
        .aim = 235,
        .fan = 40,
        .speed = 2.6 + size * 0.5,
        .colors = &colors,
    });
    if (!h.last or h.age < stands) return;
    const age = h.age - stands;
    const at = [2]f64{ h.mob - h.half + 4, h.at[1] };
    // the core goes off: unequal tongues, then the crust in plates
    if (age < 7) kit.burst(c, at, age, h.stage * 3, 5 + size * 3.6, &colors);
    if (h.stage >= 3 and age >= 2) smoke(c, at, age, h.stage);
    crust(c, at, age, h.stage);
    if (h.stage == 1) grit(c, h, at);
    // its bodies did not stop with it: they leave the ring, swing in round the foe and land,
    // two at a time off the last rings
    const mid = [2]f64{ h.mob, ground - 8 };
    for (0..moons[h.stage]) |beat| {
        const lands = beat_at(h.stage, beat + 1, h.heavy);
        const over = since_landed(h.age, lands) orelse continue;
        if (over >= 6) continue;
        const long = 8 + size * 0.8 + float(beat) * 2;
        kit.burst(c, moon_in(mid, float(beat), 0, size), over, beat + 40, long, &colors);
    }
    if (moons[h.stage] == 0) return;
    for (0..h.stage) |k| {
        const beat = k % moons[h.stage];
        const lands = beat_at(h.stage, beat + 1, h.heavy);
        if (h.age >= lands) continue;
        const mate = float(k / moons[h.stage]) * @as(f64, if (h.stage < 4) 0.9 else 1.36);
        for (0..5) |j| {
            const late = float(4 - j) * 0.6;
            const u = 1 - (float(lands - h.age) + late) / float(lands - stands + 1);
            const off = on_girdle(g, angle_of(g, k)).at;
            const to = moon_in(mid, float(beat) + mate, 1 - u, size);
            const spot = kit.mix(off, to, @floatCast(ease.smoothstep(@floatCast(u * 1.7))));
            if (j == 4) bead(c, .{ @round(spot[0]), @round(spot[1]) }, h.stage) else {
                c.disc(spot[0], spot[1], 1.8 - late * 0.5, ramp[2 - (3 - j) / 2], 1);
            }
        }
    }
}

fn since_landed(age: usize, lands: usize) ?usize {
    return if (age < lands) null else age - lands;
}

/// the first stage lands no body: its crust breaks in glowing crumbs that rain on the foe
fn grit(c: Canvas, h: round.Hit, at: [2]f64) void {
    const lands = beat_at(1, 1, h.heavy) + 4;
    const age = h.age - pressed;
    for (0..4) |k| {
        const to = [2]f64{ h.mob - 5 + float(k) * 4, ground - 9 };
        const u = float(age) / float(lands - pressed + k);
        if (u >= 1) continue;
        const via = [2]f64{ (at[0] + to[0]) / 2 - 3, at[1] - 24 - float(k % 2) * 7 };
        const on = kit.bend(at, via, to, u);
        const was = kit.bend(at, via, to, @max(0, u - 0.14));
        kit.bar(c, on, was, 2.4, 0.8, &.{ .sand, .rust });
        c.put(on[0], on[1], .snow);
    }
}

/// thin dark curls that climb out of the hole it left
fn smoke(c: Canvas, at: [2]f64, age: usize, stage: usize) void {
    const life = 12 + float(stage) * 2;
    for (0..stage - 1) |k| {
        const born = k * 2;
        if (age < born) continue;
        const now = float(age - born);
        if (now >= life) continue;
        const side = pieces.jitter(k, stage) * (4 + float(stage));
        for (0..7) |j| {
            const u = (now - float(j) * 0.8) / life;
            if (u < 0) break;
            const y = at[1] + 2 - u * (14 + float(stage) * 2);
            const x = at[0] + side + @sin(u * 7 + float(k) * 2) * (1 + u * 4) + u * 4;
            const w = (1.7 - float(j) * 0.18) * (1 - u * 0.6);
            c.disc(x, y, w, if (j < 2 and u < 0.5) .purple else .navy, 1);
        }
    }
}

fn crust(c: Canvas, at: [2]f64, age: usize, stage: usize) void {
    const ramp = round.ramps[stage];
    const skin = skins[stage];
    const size = float(stage);
    if (stage == 0 or age < 1 or age > 40) return;
    for (0..stage * 2 - 1) |k| {
        const a = -2.5 + 2.2 * noise(k, stage + 11);
        const speed = (1.4 + size * 0.42) * (0.6 + noise(3, k));
        const go = pieces.flung(at, a, speed, 0.24, float(age));
        if (go.lies and age > 20 + k * 2) continue;
        const long = if (k % 2 == 0) 2 + size * 0.5 else 2;
        const turn = if (go.lies) 0.1 else float(age) * 0.5 + float(k);
        const cold = age > 7 + k;
        const lanes: []const Color = if (cold) &.{ skin[1], skin[0] } else &.{ ramp[2], ramp[1] };
        const y = if (go.lies) ground - 1 else go.at[1];
        pieces.sliver(c, .{ go.at[0], y + 1 }, turn, long, &.{.ink});
        pieces.sliver(c, .{ go.at[0], y }, turn, long, lanes);
    }
}

fn moon_in(mid: [2]f64, k: f64, left: f64, size: f64) [2]f64 {
    const a = -1.9 + k * 2.3 + left * 4.6;
    const d = 4 + left * (13 + size * 1.6);
    return .{ mid[0] + @cos(a) * d, @min(ground - 2, mid[1] + @sin(a) * d * 0.8) };
}
