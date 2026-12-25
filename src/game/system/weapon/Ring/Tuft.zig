//! a tuft of their coat: it drifts up out of the grass and turns

/// px in the world, the last one over the ground, and a tick's way
at: [3]f32 = .{ 0, 0, 0 },
by: [3]f32 = .{ 0, 0, 0 },
age: u16 = gone,
level: u2 = 2,
take: u1 = 0,
flip: bool = false,

const std = @import("std");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const game_fx_particle = @import("../../../fx/particle.zig");

const Tuft = @This();
const Fx = wolf_pack.Of(.ringfx);
const gone = std.math.maxInt(u16);
const takes = [2]Fx.Move{ .tuft0, .tuft1 };

/// off a coat `up` px over `at` that goes `across` px a tick
pub fn shed(
    parts: *game_fx_particle.Pool,
    at: [2]f32,
    up: f32,
    across: f32,
    level: u2,
) Tuft {
    return .{
        .at = .{
            at[0] + parts.range(-6, 6),
            at[1] + parts.range(-2, 2),
            up + parts.range(0, 5),
        },
        .by = .{ -across * 0.18 + parts.range(-0.25, 0.25), 0, parts.range(0.15, 0.45) },
        .age = 0,
        .level = level,
        .take = @intFromBool(parts.range(0, 1) < 0.5),
        .flip = parts.range(0, 1) < 0.5,
    };
}

pub fn step(self: *Tuft) void {
    if (self.age == gone) return;
    self.age += 1;
    if (self.age >= Fx.ticks(takes[self.take], self.level, .right)) self.age = gone;
    for (&self.at, &self.by) |*at, *by| at.* += by.*;
    self.by[0] *= 0.965;
    self.by[2] = self.by[2] * 0.97 - 0.003;
}

/// null: it is gone
pub fn frame(self: *const Tuft) ?*const wolf_pack.Frame {
    if (self.age == gone) return null;
    const strip = Fx.strip(takes[self.take], self.level, .right);
    return &wolf_pack.frames[strip.first + wolf_pack.frame_at(strip, self.age)];
}
