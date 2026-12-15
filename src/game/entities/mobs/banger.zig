//! the banger's rules: the shove, the blast it braces for, the turnabout; its kick and stomp

const Mobs = @import("../Mobs.zig");
const fight_status = @import("../../fight/status.zig");
const cues = @import("cues.zig");
const kinds = @import("kinds.zig");
const types = @import("types.zig");

pub const row = kinds.kind_row(.{
    // a boiler built to hold fire inside it
    .resist = fight_status.resist(.{ .burn = .immune }),
    .heft = .big,
    .shies_light = false,
    .sound_falls_off = true,
    .hp = 100,
    .poise = 8,
    .size = 32,
    .body = .{ 10, 8, 12, 20 },
    .base = .{ 9, 25, 14, 6 },
    .attacks = &[_]kinds.Attack{shove},
    .flip = 60,
    .death = 60,
    .blast = blast,
    .turnabout = kinds.Turnabout{ .side = 0.7 },
});

const shove: kinds.Attack = .{
    .reach = 22,
    .windup = 16,
    .lock = 10,
    .active = 5,
    .recover = 22,
    .speed = 0.5,
    .harm = 10,
    .claw = 6,
};

const blast: kinds.Blast = .{
    .wait = 174,
    .jitter = 60,
    .hiss = 60,
    .active = 6,
    .vent = 40,
    .turn = 20,
    .cone = 90,
    .depth = 72,
    .harm = 20,
    .soft = 4,
    .hush_px = 160,
    .hush_ticks = 1200,
    .ring = 48,
    .ring_harm = 10,
};

pub fn sound(_: *const Mobs, _: usize, happened: ?types.Event, _: u32) ?cues.Heard {
    const event = happened orelse return null;
    return .{ .sound = switch (event) {
        .windup => .banger_kick,
        .lunge => .banger_stomp,
        else => cues.mob_sounds.get(event),
    } };
}
