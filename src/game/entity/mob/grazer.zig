//! the grazer's rules: the base row with a nose, its herd and its lawn; the plain sounds

const engine_fixed = @import("engine:fixed.zig");
const cue = @import("cue.zig");
const kind = @import("kind.zig");

pub const row = kind.kind_row(.{
    .senses = .{ .nose = true },
    .herd = .member,
    .lawn = kind.Lawn{
        .lone = engine_fixed.sub(56),
        .herd = engine_fixed.sub(96),
        .brake = 30,
        .blind = 60,
        .turn_ticks = 12,
    },
});

pub const sound = cue.plain;
