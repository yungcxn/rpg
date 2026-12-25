//! a rag of night or a star let go: it drifts by itself, thins and is out

const Mote = @This();

/// px: across, down, over the ground, and px a tick of the first and the last
at: [3]f32 = .{ 0, 0, 0 },
drift: [2]f32 = .{ 0, 0 },
strip: Fx.Move = .wisp0,
level: u2 = 1,
age: u16 = std.math.maxInt(u16),

const std = @import("std");
const trig = @import("engine:trig.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");

const Fx = wolf_pack.Of(.nightfx);
// a rag sways as it goes, px a tick and turns a tick
const sway = 0.15;
const sway_rate = 0.15;
const slows = 0.975;

pub fn live(self: *const Mote) bool {
    return self.age < Fx.ticks(self.strip, self.level, .right);
}

pub fn step(self: *Mote) void {
    if (!self.live()) return;
    self.age += 1;
    const sways: f32 = @floatCast(trig.sin(@as(f64, @floatFromInt(self.age)) * sway_rate));
    self.at[0] += self.drift[0] + sways * sway;
    self.at[2] = @max(0, self.at[2] + self.drift[1]);
    self.drift[0] *= slows;
}

pub fn frame(self: *const Mote) *const wolf_pack.Frame {
    const strip = Fx.strip(self.strip, self.level, .right);
    return &wolf_pack.frames[strip.first + wolf_pack.frame_at(strip, self.age)];
}
