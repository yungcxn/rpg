//! the banger's rules: the shove, the blast it braces for, the turnabout; its kick and stomp

const fixed = @import("engine:fixed.zig");
const Mobs = @import("../Mobs.zig");
const game_fight_status = @import("../../fight/status.zig");
const cue = @import("cue.zig");
const mob_kind = @import("kind.zig");
const entity_mob = @import("../mob.zig");

pub const row = mob_kind.kind_row(.{
    // a boiler built to hold fire inside it
    .resist = game_fight_status.resist(.{ .burn = .immune }),
    .heft = .big,
    .shies_light = false,
    .sound_falls_off = true,
    .hp = 100,
    .poise = 8,
    .size = 32,
    .body = .{ 10, 8, 12, 20 },
    .base = .{ 9, 25, 14, 6 },
    .attacks = &[_]mob_kind.Attack{shove},
    .flip = 60,
    .death = 60,
    .blast = blast,
    .turnabout = mob_kind.Turnabout{ .side = fixed.sub(0.7) },
});

const shove: mob_kind.Attack = .{
    .reach = fixed.sub(22),
    .windup = 16,
    .lock = 10,
    .active = 5,
    .recover = 22,
    .speed = fixed.sub(0.5),
    .harm = 10,
    .claw = fixed.sub(6),
};

const blast: mob_kind.Blast = .{
    .wait = 174,
    .jitter = 60,
    .hiss = 60,
    .active = 6,
    .vent = 40,
    .turn = 20,
    .cone = 90,
    .depth = fixed.sub(72),
    .harm = 20,
    .soft = 4,
    .hush = fixed.sub(160),
    .hush_ticks = 1200,
    .ring = fixed.sub(48),
    .ring_harm = 10,
};

pub fn sound(_: *const Mobs, _: usize, happened: ?entity_mob.Event, _: u32) ?cue.Heard {
    const event = happened orelse return null;
    return .{ .sound = switch (event) {
        .windup => .banger_kick,
        .lunge => .banger_stomp,
        else => cue.mob_sounds.get(event),
    } };
}
