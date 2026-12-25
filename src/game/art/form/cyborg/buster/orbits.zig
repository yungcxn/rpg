//! small bodies that go with a shot, each on an orbit of its own: they cross, no line is drawn

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");

const Color = palette.Color;
const float = cyborg_ink.float;

pub const most = 5;

/// `wide` against the swarm's own reach, `flat` how far it opens to the eye, `tilt` its cosine and
/// sine, `speed` in radians a frame, under 0 the other way round
const Orbit = struct { wide: f64, flat: f64, tilt: [2]f64, phase: f64, speed: f64 };

fn tilted(angle: f64) [2]f64 {
    return .{ @cos(angle), @sin(angle) };
}

/// the steep ones are narrow: they run close over the shot and stay off the ground. no two turn
/// at one speed, so the bodies never fall into step
const orbits = [most]Orbit{
    .{ .wide = 1, .flat = 0.3, .tilt = tilted(-0.36), .phase = 0.4, .speed = 0.4 },
    .{ .wide = 0.8, .flat = 0.36, .tilt = tilted(1.02), .phase = 2.9, .speed = -0.47 },
    .{ .wide = 0.86, .flat = 0.42, .tilt = tilted(-1.12), .phase = 4.4, .speed = 0.53 },
    .{ .wide = 1.08, .flat = 0.2, .tilt = tilted(0.3), .phase = 1.2, .speed = -0.35 },
    .{ .wide = 0.94, .flat = 0.62, .tilt = tilted(-0.7), .phase = 5.6, .speed = 0.44 },
};

pub const Swarm = struct {
    at: [2]f64,
    count: usize,
    /// one clock from the load to the hit
    t: f64,
    wide: f64,
    /// frames since the newest came out of the shot
    newest: usize = 9,
    /// px a frame the shot flies along `ahead`: the tails are drawn out along its way
    speed: f64 = 0,
    ahead: [2]f64 = .{ 1, 0 },
    /// white, light, shade; what the far side is lit with
    light: [3]Color,
    dim: Color,
    size: usize,
    floor: f64,
};

pub const Body = struct { at: [2]f64, near: bool };

const comes_out = 6;

/// body k, `back` frames ago
pub fn place(s: Swarm, k: usize, back: f64) Body {
    const orbit = orbits[k];
    const a = orbit.phase + orbit.speed * (s.t - back);
    const out = if (k + 1 == s.count)
        ease.out(.cubic, @min(1, float(s.newest + 1) / comes_out))
    else
        1;
    const wide = s.wide * orbit.wide * out;
    const x = trig.cos(a) * wide;
    const y = trig.sin(a) * wide * orbit.flat;
    const far = s.speed * back;
    return .{ .at = .{
        s.at[0] + x * orbit.tilt[0] - y * orbit.tilt[1] - far * s.ahead[0],
        @min(
            s.floor - 1,
            s.at[1] + x * orbit.tilt[1] + y * orbit.tilt[0] - far * s.ahead[1],
        ),
    }, .near = trig.sin(a) > 0 };
}

const rows = [_][]const []const u8{
    &.{ ".kk.", "kwbk", "kbdk", ".kk." },
    &.{ ".kkk.", "kwwbk", "kwbbk", "kbbdk", ".kkk." },
    &.{ "..kk..", ".kwwk.", "kwwbbk", "kwbbdk", ".kbdk.", "..kk.." },
};

pub fn bead(pen: anytype, at: [2]f64, light: [3]Color, size: usize) void {
    const half = @floor(float(rows[size].len) / 2);
    for (rows[size], 0..) |row, j| for (row, 0..) |cell, i| {
        const tone: Color = switch (cell) {
            'k' => .ink,
            'w' => light[0],
            'b' => light[1],
            'd' => light[2],
            else => continue,
        };
        pen.put(@round(at[0]) + float(i) - half, @round(at[1]) + float(j) - half, tone);
    };
}

/// the bodies on one side of the shot, each with its tail; behind it they are smaller and dimmer
pub fn draw(pen: anytype, s: Swarm, near: bool) void {
    const thick = 0.8 + float(s.size) * 0.3;
    const long: f64 = if (s.speed > 2) 1.5 else 2.4;
    const steps = 8;
    for (0..s.count) |k| {
        for (0..steps) |j| {
            const u = 1 - float(j) / steps;
            const was = place(s, k, u * long);
            if (was.near != near) continue;
            const cool = if (u < 0.8) s.light[2] else s.dim;
            const tone = if (near and u < 0.5) s.light[1] else cool;
            cyborg_ink.disc(pen, was.at[0], was.at[1], thick * (1 - u * 0.7), tone, 1);
        }
        const body = place(s, k, 0);
        if (body.near != near) continue;
        const lit = if (near) s.light else [3]Color{ s.light[1], s.light[2], s.dim };
        bead(pen, body.at, lit, s.size -| @intFromBool(!near));
    }
}

test "orbits: no body leaves its swarm's reach or the ground, the newest comes out of the shot" {
    const t = std.testing;
    var swarm: Swarm = .{
        .at = .{ 0, 0 },
        .count = most,
        .t = 0,
        .wide = 16,
        .light = .{ .snow, .sky, .blue },
        .dim = .navy,
        .size = 2,
        .floor = 11,
    };
    for (0..400) |frame| {
        swarm.t = float(frame);
        for (0..most) |k| {
            const at = place(swarm, k, 0).at;
            try t.expect(trig.hypot(at[0], at[1]) <= 16 * 1.08 + 0.01 and at[1] <= 10);
        }
    }
    swarm.newest = 0;
    const out = place(swarm, most - 1, 0).at;
    try t.expect(trig.hypot(out[0], out[1]) < 8);
}
