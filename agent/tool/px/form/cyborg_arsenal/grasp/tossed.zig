//! the foes that are thrown

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const cyborg_drawn = @import("cyborg_drawn");
const kit = @import("../kit.zig");
const palm_parts = @import("palm_parts.zig");

const Color = palm_parts.Color;
const Cast = palm_parts.Cast;
const float = palm_parts.float;
const ground = palm_parts.ground;

pub const Arc = cyborg_drawn.swept.Arc;
pub const swing = cyborg_drawn.swept.swing;

pub fn furrows(c: Canvas, from: f64, to: f64, age: usize, lines: usize) void {
    cyborg_drawn.swept.furrows(c, from, to, ground, .{ .age = age, .lines = lines });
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
    rim: ?Color = null,
    jab: ?usize = null,
    walks: bool = false,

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
            .angle = foe.angle,
            .rim = foe.rim,
            .jab = foe.jab,
            .walk = if (foe.walks and foe.lift == 0) t / 3 else null,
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
