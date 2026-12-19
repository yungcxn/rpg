//! the kite's rules: the wire sweep it rides the wind on; the plain sounds

const fixed = @import("engine:fixed.zig");
const game_fight_status = @import("../../fight/status.zig");
const cue = @import("cue.zig");
const mob_kind = @import("kind.zig");

pub const row = mob_kind.kind_row(.{
    // it rides the wind on its reel line: the mist sinks below it, no joints to foul, a cloth
    // sail catches fire at once, the line runs the charge to the ground, no legs to hamstring
    .resist = game_fight_status.resist(.{
        .slow = .immune,
        .gunk = .immune,
        .hamstrung = .immune,
        .burn = .weak,
        .charge = .immune,
    }),
    .shies_light = false,
    .sound_falls_off = true,
    .hp = 60,
    .poise = 3,
    .senses = .{ .spot = fixed.sub(96), .give_up = fixed.sub(160) },
    .size = 32,
    .body = .{ 9, 9, 14, 18 },
    .base = .{ 9, 23, 14, 6 },
    .attacks = &[_]mob_kind.Attack{sweep},
    .run = fixed.sub(0.4),
    .winding = true,
});

// the wire sweeps the facing's wedge (Reel.sweeps); the reel only leans into it
const sweep: mob_kind.Attack = .{
    .reach = fixed.sub(48),
    .windup = 20,
    .lock = 12,
    .active = 10,
    .recover = 24,
    .speed = fixed.sub(0.1),
    .harm = 20,
};

pub const sound = cue.plain;
