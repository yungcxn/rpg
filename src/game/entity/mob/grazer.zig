//! the grazer's rules: the base row with a nose, its herd and its lawn; the plain sounds

const fixed = @import("engine:fixed.zig");
const cue = @import("cue.zig");
const mob_kind = @import("kind.zig");

pub const row = mob_kind.kind_row(.{
    .senses = .{ .nose = true },
    .herd = .member,
    .lawn = mob_kind.Lawn{
        .lone = fixed.sub(56),
        .herd = fixed.sub(96),
        .brake = 30,
        .blind = 60,
        .turn_ticks = 12,
    },
});

pub const sound = cue.plain;
