//! a ring of the drill off its rod: a dark hoop with claws of light, it goes round what it hits

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const twist = @import("twist.zig");

const float = kit.float;
const ground = kit.ground;
const high = 9;

pub const Hoop = struct {
    x: f64,
    // px it went since the last frame
    ran: f64 = 0,
    r: f64,
    turn: f64,
    ramp: [4]kit.Color,
    way: f64 = 1,
    y: f64 = ground - high,
};

const claws = 5;

/// the far half and the near half, so that a foe stands in it as in a hoop
pub fn draw(c: Canvas, layer: Canvas, how: Hoop, side: twist.Side) void {
    wake(layer, how, side);
    const flat = how.r * 0.42;
    var a: f64 = 0;
    while (a < kit.tau) : (a += 0.05) {
        if ((@cos(a) < 0) != (side == .behind)) continue;
        const x = how.x + @cos(a) * flat;
        const y = how.y + @sin(a) * how.r;
        const upper = @sin(a) < -0.2;
        for (0..4) |i| {
            const u = float(i) - 1.5;
            // near: dark metal, its edge lit from above; far: the light on its inner side
            const near: kit.Color = if (i == 0 and upper) .blue else .navy;
            const far = how.ramp[if (i < 2) 1 else 2];
            layer.put(x + u, y, if (side == .front) near else far);
        }
    }
    for (0..claws) |k| claw(layer, how, how.way * how.turn + float(k) * kit.tau / claws, side);
    kit.lay(c, layer, .ink, ground + 1);
}

// a bent claw that leans into the turn: broad at the hoop, white at its point
fn claw(layer: Canvas, how: Hoop, root: f64, side: twist.Side) void {
    var u: f64 = 0;
    while (u <= 1) : (u += 0.12) {
        const a = root + how.way * 0.62 * u;
        if ((@cos(a) < 0) != (side == .behind)) continue;
        const r = how.r - 1 + 5 * u;
        const x = how.x + @cos(a) * r * 0.42 + 1.6 * u;
        const tone = how.ramp[if (side == .behind) 2 else twist.tier(1 - u, &.{ 0.45, 0.85 })];
        twist.blot(layer, x, how.y + @sin(a) * r, 2.6 - 1.4 * u, tone, ground + 1);
    }
}

// what it leaves in the air: one thread, as long as it ran in two frames, thin at its tail
fn wake(layer: Canvas, how: Hoop, side: twist.Side) void {
    if (@abs(how.ran) < 4) return;
    const long = @min(24, @abs(how.ran) * 2);
    twist.helix(layer, .{
        .a = .{ how.x - std.math.copysign(long, how.ran), how.y },
        .b = .{ how.x, how.y },
        .r0 = 1,
        .r1 = how.r * 0.8,
        .turns = long / 26,
        .phase = -how.turn,
        .open = 0.42,
        .thick = 2,
        .ramp = how.ramp,
    }, side);
}
