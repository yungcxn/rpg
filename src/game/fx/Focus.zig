//! the dark focus of a full charge: the lit world dithers dark round a point that stays clear

// kb/design/forms.txt round 5 and 6: he and a padding stay clear; held each tick by the move that
// charges, let go it opens again by itself
look: Look = .night,
// the ring's middle, world px, and its half width closed whole
at: [2]f32 = .{ 0, 0 },
clear: f32 = pad_alone,
// 0 open .. 1 closed; held this tick
strength: f32 = 0,
held: bool = false,

const Focus = @This();

const std = @import("std");
const palette = @import("palette");
const layout = @import("engine:shader/layout.zig");
const trig = @import("engine:trig.zig");

/// black, a reddish and a purplish dark; a hollow trunk's, that leaves nothing to see
pub const Look = enum { night, blood, dusk, hollow };

/// the padding round the vampire alone
const pad_alone = 26;
// px the ring stands further out while open
const open_px = 140;
// strength lost a tick once let go
const fade_step = 1.0 / 16.0;
// the breath's turn, radians a tick (a strip frame is two ticks)
const breath_rate = 0.125;

const Dark = struct {
    near: palette.Color,
    far: palette.Color,
    near_to: f32 = 0,
    blend_to: f32 = 0,
    density: f32 = 1,
    most: f32 = 0.95,
};

fn dark(look: Look) Dark {
    return switch (look) {
        .night => .{ .near = .ink, .far = .ink, .density = 1.3 },
        .blood => .{ .near = .red, .far = .wine, .near_to = 0.06, .blend_to = 0.06 },
        .dusk => .{ .near = .navy, .far = .ink, .near_to = 0.35, .blend_to = 0.7 },
        .hollow => .{ .near = .ink, .far = .ink, .density = 1.3, .most = 1 },
    };
}

/// closed to `strength` round `at` this tick
pub fn hold(self: *Focus, look: Look, at: [2]f32, strength: f32) void {
    self.look = look;
    self.at = at;
    self.strength = std.math.clamp(strength, 0, 1);
    self.held = true;
}

pub fn step(self: *Focus) void {
    if (!self.held) self.strength = @max(0, self.strength - fade_step);
    if (self.strength == 0) self.clear = pad_alone;
    self.held = false;
}

/// the ring's half width now, px
pub fn pad(self: *const Focus) f32 {
    return self.clear + (1 - self.strength) * open_px;
}

pub fn veil(self: *const Focus, tick: u32) layout.Veil {
    if (self.strength == 0) return .{};
    const shade = dark(self.look);
    const turn = @as(f64, @floatFromInt(tick)) * breath_rate;
    return .{
        .x = self.at[0],
        .y = self.at[1],
        .pad = self.pad(),
        .keep = self.strength * shade.density,
        .wave_cos = @floatCast(trig.cos(turn)),
        .wave_sin = @floatCast(trig.sin(turn)),
        .near_to = shade.near_to,
        .blend_to = shade.blend_to,
        .near = @backingInt(shade.near),
        .far = @backingInt(shade.far),
        .most = shade.most,
    };
}

test "focus: held it closes to its padding, let go it opens again and leaves no veil" {
    const t = std.testing;
    var focus: Focus = .{};
    try t.expectEqual(layout.Veil{}, focus.veil(0));
    focus.hold(.dusk, .{ 10, 20 }, 1);
    try t.expectEqual(@as(f32, pad_alone), focus.veil(0).pad);
    focus.step();
    try t.expectEqual(@as(f32, 1), focus.strength);
    for (0..16) |_| focus.step();
    try t.expectEqual(layout.Veil{}, focus.veil(0));
}
