//! the grazer's rules: the base row with a nose, its herd and its lawn; the plain sounds

const cues = @import("cues.zig");
const kinds = @import("kinds.zig");

pub const row = kinds.kind_row(.{
    .senses = .{ .nose = true },
    .herd = .member,
    .lawn = kinds.Lawn{ .lone_px = 56, .herd_px = 96, .brake = 30, .blind = 60, .turn_ticks = 12 },
});

pub const sound = cues.plain;
