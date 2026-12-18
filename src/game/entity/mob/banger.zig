//! the banger's rules: the shove, the blast it braces for, the turnabout; its kick and stomp

const engine_fixed = @import("engine:fixed.zig");
const Mobs = @import("../Mobs.zig");
const fight_status = @import("../../fight/status.zig");
const cue = @import("cue.zig");
const kind = @import("kind.zig");
const mob = @import("../mob.zig");

pub const row = kind.kind_row(.{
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
    .attacks = &[_]kind.Attack{shove},
    .flip = 60,
    .death = 60,
    .blast = blast,
    .turnabout = kind.Turnabout{ .side = 0.7 },
});

const shove: kind.Attack = .{
    .reach = engine_fixed.sub(22),
    .windup = 16,
    .lock = 10,
    .active = 5,
    .recover = 22,
    .speed = engine_fixed.sub(0.5),
    .harm = 10,
    .claw = engine_fixed.sub(6),
};

const blast: kind.Blast = .{
    .wait = 174,
    .jitter = 60,
    .hiss = 60,
    .active = 6,
    .vent = 40,
    .turn = 20,
    .cone = 90,
    .depth = engine_fixed.sub(72),
    .harm = 20,
    .soft = 4,
    .hush = engine_fixed.sub(160),
    .hush_ticks = 1200,
    .ring = engine_fixed.sub(48),
    .ring_harm = 10,
};

pub fn sound(_: *const Mobs, _: usize, happened: ?mob.Event, _: u32) ?cue.Heard {
    const event = happened orelse return null;
    return .{ .sound = switch (event) {
        .windup => .banger_kick,
        .lunge => .banger_stomp,
        else => cue.mob_sounds.get(event),
    } };
}
