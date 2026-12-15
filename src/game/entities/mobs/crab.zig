//! the crab's rules: clamp, jab, the tucked spin and the freewheel; its skitter and clacks

const Mobs = @import("../Mobs.zig");
const recipes = @import("recipes");
const fight_status = @import("../../fight/status.zig");
const cues = @import("cues.zig");
const kinds = @import("kinds.zig");
const types = @import("types.zig");

pub const chase_ticks = 6;

pub const Move = enum(u8) { clamp, jab, spin };

pub const row = kinds.kind_row(.{
    .resist = fight_status.resist(.{
        // many little sprung legs: the cold mist stiffens the springs
        .slow = .weak,
        // the shell seals the cuts: the poison never gets in
        .poison = .immune,
        // one whole metal shell: the charge runs all over it
        .charge = .weak,
    }),
    .heft = .big,
    .hp = 100,
    .poise = 6,
    .back = 2,
    .size = 32,
    .body = .{ 6, 12, 20, 14 },
    .base = .{ 7, 19, 18, 8 },
    .attacks = &[_]kinds.Attack{ clamp, jab },
    .guard = kinds.Guard{ .ticks = 40, .holds = 4, .then = spin },
    .flip = 75,
    .death = 30,
    .wreck_sound = .crab_ring,
    .freewheel = kinds.Freewheel{
        .speed = 2,
        .ticks = 120,
        .side = 0.7,
        .slam_harm = 20,
        .slam_poise = 2,
        .hit_harm = 30,
        .stun = 30,
    },
});

const clamp: kinds.Attack = .{
    .reach = 20,
    .windup = 20,
    .lock = 14,
    .active = 4,
    .gap = 22,
    .again = 6,
    .recover = 30,
    .speed = 0.5,
    .harm = 20,
    .claw = 10,
};

const jab: kinds.Attack = .{
    .reach = 32,
    .windup = 18,
    .lock = 12,
    .active = 6,
    .recover = 24,
    .speed = 1,
    .harm = 20,
    .claw = 14,
};

const spin: kinds.Attack = .{
    .reach = 0,
    .windup = 14,
    .lock = 10,
    .active = 16,
    .recover = 24,
    .speed = 1.5,
    .harm = 20,
    .claw = 4,
    .parry = false,
};

pub fn sound(mobs: *const Mobs, i: usize, happened: ?types.Event, tick: u32) ?cues.Heard {
    return cues.heard(cue(mobs, i, happened, tick));
}

fn cue(mobs: *const Mobs, i: usize, happened: ?types.Event, tick: u32) ?recipes.Id {
    const move: Move = @fromBackingInt(@intCast(mobs.pick[i]));
    const event = happened orelse {
        if (mobs.state[i] != .chase or tick % chase_ticks != 0) return null;
        return if (tick / chase_ticks % 2 == 0) .crab_skitter else .crab_skitter_b;
    };

    return switch (event) {
        .alert => cues.mob_sounds.get(.alert),
        .windup => if (move == .spin) .crab_whirr else cues.mob_sounds.get(.windup),
        .lunge => switch (move) {
            .clamp => if (mobs.state[i] == .again) .crab_clack_b else .crab_clack,
            .jab => cues.mob_sounds.get(.lunge),
            .spin => null,
        },
        .slam, .bump => .slam,
        .hiss, .bang, .vent, .ring, .plant, .burst, .lost, .cool, .fold, .wake => unreachable,
        .brake, .blind, .fetch, .caught, .jammed, .scent => unreachable,
    };
}
