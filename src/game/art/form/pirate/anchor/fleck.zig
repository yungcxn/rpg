//! the light crumbs that come off the anchor and sway as they go: rust, drops, pale lights

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const Color = palette.Color;

/// rust falls and lies, a drop falls, a light leaves the iron, foam rises off black water
pub const Kind = enum { rust, drop, light, foam };

pub const Bit = struct {
    kind: Kind,
    // the ground under it, how high over it
    at: [3]f64,
    // px a frame: across, up
    drift: f64,
    rise: f64,
    life: u32,
    /// where in its sway it begins, 0 to 6
    phase: f64,
    sway: f64,

    /// one off the iron; `goes` px a frame: across, up
    pub fn off(kind: Kind, at: [3]f64, goes: [2]f64, phase: f64) Bit {
        return .{
            .kind = kind,
            .at = at,
            .drift = goes[0],
            .rise = goes[1],
            .life = switch (kind) {
                .rust, .foam => 26,
                .drop => 13,
                .light => 34,
            },
            .phase = phase,
            .sway = switch (kind) {
                .rust => 0.4,
                .drop => 0,
                .light => 0.5,
                .foam => 0.35,
            },
        };
    }
};

const Make = struct {
    colors: []const Color,
    gravity: f64,
    // what it keeps of its speed each frame
    keeps: f64 = 1,
    rest: u32 = 0,
    long: f64 = 0,
    burns: bool = false,
};

const makes: std.enums.EnumArray(Kind, Make) = .init(.{
    .rust = .{ .colors = &.{ .orange, .rust, .rust, .wine }, .gravity = 0.1, .rest = 22 },
    .drop = .{ .colors = &.{ .snow, .sky, .blue }, .gravity = 0.3, .rest = 3, .long = 3 },
    .light = .{
        .colors = &.{ .snow, .snow, .sky, .sky, .blue },
        .gravity = -0.004,
        .keeps = 0.98,
        .burns = true,
    },
    .foam = .{
        .colors = &.{ .snow, .snow, .sky, .blue },
        .gravity = 0,
        .keeps = 0.985,
        .burns = true,
    },
});

const most_steps = 64;
const sway_step = 0.35;
// all of its sway up to a frame, for one that begins at 0 and one a quarter of a round on
const swayed = swayed: {
    var out: [most_steps][2]f64 = undefined;
    var sum: [2]f64 = @splat(0);
    for (&out, 0..) |*own, i| {
        if (i > 0) sum[0] += @sin(sway_step * @as(f64, @floatFromInt(i)));
        if (i > 0) sum[1] += @cos(sway_step * @as(f64, @floatFromInt(i)));
        own.* = sum;
    }
    break :swayed out;
};

/// `steps`: frames since it came off, 1 on that frame
pub fn draw(on: anytype, fleck: Bit, which: crumbs.Which, steps: u32) void {
    const make = makes.getPtrConst(fleck.kind);
    if (steps >= fleck.life + make.rest or steps >= most_steps) return;
    var x = fleck.at[0];
    var up = fleck.at[2];
    var speed: [2]f64 = .{ fleck.drift, fleck.rise };
    var life = fleck.life;
    var flown: u32 = 0;
    var down = false;
    while (flown < steps and !down) {
        flown += 1;
        if (flown > fleck.life) return;
        x += speed[0];
        up += speed[1];
        speed[0] *= make.keeps;
        speed[1] = (speed[1] - make.gravity) * make.keeps;
        if (make.gravity <= 0 or up > 0) continue;
        up = 0;
        if (speed[1] < -1.2) {
            speed[1] *= -0.35;
            speed[0] *= 0.6;
            continue;
        }
        down = true;
        life = flown + make.rest;
    }
    if (steps >= life) return;
    const shown = switch (which) {
        .lying => down,
        .flying => !down,
        .behind => |line| !down and fleck.at[1] + crumbs.nearer < line,
        .before => |line| !down and fleck.at[1] + crumbs.nearer >= line,
    };
    if (!shown) return;
    const sways = swayed[flown];
    x += fleck.sway * (sways[0] * trig.cos(fleck.phase) + sways[1] * trig.sin(fleck.phase));
    const y = number.half_even(fleck.at[1]) - number.half_even(up);
    const pen = if (make.burns) on else cyborg_ink.in_light(on, &.{});
    const colors = make.colors;
    const last = colors[colors.len - 1];
    // floats: no runtime integer divide, exact for every count of steps
    const share = cyborg_ink.float(steps * colors.len) / cyborg_ink.float(life);
    const cooled: usize = @intFromFloat(share);
    const color = if (down) last else colors[@min(cooled, colors.len - 1)];
    if (make.long > 0 and !down)
        return crumbs.streak(pen, .{ x, y }, .{ speed[0], -speed[1] }, make.long, .{ color, last });
    const turn: u32 = @intFromFloat(fleck.phase * @as(f64, if (down) 1 else 2));
    const quarter = if (down) turn % 2 else (steps / 3 + turn) % 4;
    const own = number.half_even(x);
    for (corners[quarter]) |by| pen.put(own + by[0], y + by[1], color);
}

// three px, turned by quarters
const corners = [4][3][2]f64{
    .{ .{ 0, 0 }, .{ 1, 0 }, .{ 0, 1 } },
    .{ .{ 0, 0 }, .{ 0, 1 }, .{ -1, 0 } },
    .{ .{ 0, 0 }, .{ -1, 0 }, .{ 0, -1 } },
    .{ .{ 0, 0 }, .{ 0, -1 }, .{ 1, 0 } },
};

const Foam = struct {
    count: u32 = 1,
    up: f64 = 5,
    // px to each side
    spread: f64 = 8,
    rise: f64 = 0.7,
    life: f64 = 26,
    // the first of them sways so, the rest .35
    sway: f64 = 0.35,
};

/// off black water, over its place at `at`: a wind takes it to the left
pub fn foam(pen: anytype, at: [2]f64, how: Foam, which: crumbs.Which, steps: u32, seed: u32) void {
    var rolls: number.Rolls = .init(seed);
    for (0..how.count) |i| {
        const across = rolls.between(-how.spread, how.spread);
        const down = rolls.between(-1, 1);
        draw(pen, .{
            .kind = .foam,
            .at = .{ at[0] + across, at[1] + down, how.up + rolls.between(-3, 3) },
            .drift = rolls.between(-0.2, 0.2) - 0.12,
            .rise = how.rise * rolls.between(0.6, 1.3),
            .life = @intCast(number.count_of(how.life * rolls.between(0.6, 1.2))),
            .phase = rolls.unit() * 6,
            .sway = if (i == 0) how.sway else 0.35,
        }, which, steps);
    }
}

test "fleck: it keeps the px compared with the picked strips' own, each is gone at its end" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (std.enums.values(Kind)) |kind| {
        const fleck: Bit = .off(kind, .{ 40, 60, 12 }, .{ 0.2, 0.3 }, 2);
        var so_far = sum;
        for (1..53) |steps| for ([_]crumbs.Which{ .lying, .flying }) |which|
            draw(pen, fleck, which, @intCast(steps));
        try t.expect(sum != so_far);
        so_far = sum;
        for (53..100) |steps| draw(pen, fleck, .flying, @intCast(steps));
        try t.expectEqual(so_far, sum);
    }
    const nine: Foam = .{ .count = 9, .up = 6, .spread = 16, .rise = 0.8, .life = 40, .sway = 0.6 };
    for (1..50) |steps| foam(pen, .{ 40, 60 }, nine, .flying, @intCast(steps), 5);
    try t.expectEqual(@as(u64, 8857697132911353717), sum);
}
