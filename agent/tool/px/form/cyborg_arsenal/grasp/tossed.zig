//! the foes that are thrown, the furrows and the smear of a swung thing

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const palm_parts = @import("palm_parts.zig");

const Color = palm_parts.Color;
const Cast = palm_parts.Cast;
const float = palm_parts.float;
const ground = palm_parts.ground;

pub const shell = [_]Color{ .ink, .wine, .rust, .orange, .sand };

/// four furrows where fingertips went, hot at first
pub fn furrows(c: Canvas, from: f64, to: f64, age: usize, lines: usize) void {
    if (age > 52) return;
    const long = (to - from) * @min(1, float(age + 1) / 5);
    for (0..lines) |k| {
        const y = ground - 2 + float(k) * 3;
        var d: f64 = float(k * 5);
        while (d < @abs(long) - float(k * 3)) : (d += 1) {
            const cell: usize = @intFromFloat(d / 3);
            if (palm_parts.noise(cell, k) > @min(0.8, 1.6 - float(age) / 32)) continue;
            const x = from + d * std.math.sign(long);
            const hot = age < 9 + cell / 5;
            const warm: Color = if (hot) .orange else .wine;
            c.put(x, y, if (hot and age < 5) .sand else warm);
            if (cell % 2 == 0) c.put(x, y - 1, if (hot) .rust else .lime);
        }
    }
}

pub const Arc = struct {
    r: [2]f64,
    from: f64,
    to: f64,
    wide: f64,
    ramp: []const Color,
    seed: usize = 1,
};

/// the air behind a swung body: blunt and white where the body is, strands that thin out to the
/// start; eaten from the start as it ages. `half` draws only the part behind or before him
pub fn swing(c: Canvas, about: [2]f64, own: Arc, age: usize, half: enum { all, back, front }) void {
    const gone = float(age) / 9;
    // its last end would be a bare block
    if (gone > 0.7) return;
    const long = @abs(own.to - own.from);
    const steps: usize = @intFromFloat(@max(8, long * (own.r[0] + own.r[1])));
    for (0..steps) |k| {
        const u = float(k) / float(steps);
        if (u < gone) continue;
        const a = own.from + (own.to - own.from) * u;
        if (half != .all and (@sin(a) < 0) != (half == .back)) continue;
        const wide = own.wide * (0.12 + 0.88 * u) * (1 - gone * 0.7);
        var s = -wide / 2;
        while (s <= wide / 2) : (s += 0.5) {
            const lane: usize = @intFromFloat(@floor((s / own.wide + 0.5) * 7));
            if (palm_parts.noise(lane, own.seed) * 0.7 > u + 0.15 - gone * 0.5) continue;
            const edge = @abs(s) / @max(1, own.wide) * 1.7 + (1 - u) * 1.0 + gone * 0.7;
            const tone: usize = @intFromFloat(@min(float(own.ramp.len - 1), edge * 2.1));
            const x = about[0] + @cos(a) * (own.r[0] + s);
            c.put(x, about[1] + @sin(a) * (own.r[1] + s), own.ramp[tone]);
        }
    }
}

/// a small foe with weight: struck it flies, falls, slides, gets up
pub const Foe = struct {
    x: f64,
    lift: f64 = 0,
    vx: f64 = 0,
    vy: f64 = 0,
    angle: f64 = 0,
    turn: f64 = 0,
    flash: usize = 0,
    hurt: usize = 0,
    held: bool = false,
    gone: bool = false,
    thin: f64 = 1,
    scale: f64 = 1,
    ramp: ?[]const Color = null,
    flip: bool = true,

    pub fn hit(foe: *Foe, vx: f64, vy: f64) void {
        if (foe.gone) return;
        foe.* = .{ .x = foe.x, .lift = foe.lift, .angle = foe.angle, .vx = vx, .vy = vy };
        // round once until it lands
        const air = 2 * vy / 0.34;
        if (vy > 2.4) foe.turn = std.math.tau / air * std.math.sign(vx + 0.01);
        foe.flash = 2;
        foe.hurt = 18;
    }

    /// struck so that it comes down at `goal`
    pub fn send(foe: *Foe, goal: f64, vy: f64) void {
        const air = (vy + @sqrt(vy * vy + 0.68 * foe.lift)) / 0.34;
        foe.hit((goal - foe.x) / (air + 1.5), vy);
    }

    /// struck so that it is at `goal` on the ground after `frames`
    pub fn throw_to(foe: *Foe, goal: f64, frames: usize) void {
        const long = float(@max(1, frames));
        foe.hit((goal - foe.x) / long, 0.17 * long - foe.lift / long);
    }

    pub fn jolt(foe: *Foe) void {
        foe.flash = 2;
        foe.hurt = 14;
    }

    pub fn hold(foe: *Foe, x: f64, lift: f64, angle: f64) void {
        foe.x = x;
        foe.lift = lift;
        foe.angle = angle;
        foe.held = true;
        foe.hurt = 12;
    }

    pub fn step(foe: *Foe) void {
        foe.flash -|= 1;
        foe.hurt -|= 1;
        if (foe.held) {
            foe.held = false;
            foe.vx = 0;
            foe.vy = 0;
            foe.turn = 0;
            return;
        }
        foe.x += foe.vx;
        foe.lift += foe.vy;
        foe.angle += foe.turn;
        if (foe.lift > 0) {
            foe.vy -= 0.34;
            return;
        }
        foe.lift = 0;
        foe.vy = if (foe.vy < -2.6) -foe.vy * 0.3 else 0;
        foe.vx *= 0.8;
        foe.turn = 0;
        foe.angle = 0;
    }

    pub fn show(foe: Foe, c: Canvas, cast: Cast, t: usize) void {
        if (foe.gone or foe.x > 188 or foe.x < -12) return;
        palm_parts.mob(c, cast, t, .{
            .x = @round(foe.x),
            .lift = @round(foe.lift),
            .angle = @round(foe.angle / 0.2) * 0.2,
            .thin = foe.thin,
            .scale = foe.scale,
            .ramp = foe.ramp,
            .flip = foe.flip,
            .solid = if (foe.flash > 0) .snow else null,
            .hurt = if (foe.hurt > 0) (18 - @min(18, foe.hurt)) / 6 else null,
        });
    }
};

/// a heavy foe: it takes the blow and is shoved
pub const Big = struct {
    x: f64,
    vx: f64 = 0,
    flash: usize = 0,
    hurt: usize = 0,

    pub fn hit(big: *Big, shove: f64) void {
        big.* = .{ .x = big.x, .vx = shove, .flash = 2, .hurt = 12 };
    }

    pub fn step(big: *Big) void {
        big.x += big.vx;
        big.vx *= 0.7;
        big.flash -|= 1;
        big.hurt -|= 1;
    }

    pub fn show(big: Big, c: Canvas, cast: Cast, t: usize, walks: bool) !void {
        try kit.banger(c, cast, t, @round(big.x), .{
            .walks = walks,
            .flash = big.flash > 0,
            .hurt = if (big.hurt > 0) (12 - big.hurt) / 4 else null,
        });
    }
};
