//! the grazer's rules: the base row with a nose, its herd and its lawn; the plain sounds

const cue = @import("cue.zig");
const kind = @import("kind.zig");

pub const row = kind.kind_row(.{
    .senses = .{ .nose = true },
    .herd = .member,
    .lawn = kind.Lawn{ .lone_px = 56, .herd_px = 96, .brake = 30, .blind = 60, .turn_ticks = 12 },
});

pub const sound = cue.plain;
