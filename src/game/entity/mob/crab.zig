//! the crab's rules: clamp, jab, the tucked spin and the freewheel; its skitter and clacks

const fixed = @import("engine:fixed.zig");
const Mobs = @import("../Mobs.zig");
const recipe = @import("recipe");
const game_fight_status = @import("../../fight/status.zig");
const cue = @import("cue.zig");
const mob_kind = @import("kind.zig");
const entity_mob = @import("../mob.zig");

pub const chase_ticks = 6;

pub const Move = enum(u8) { clamp, jab, spin };

pub const row = mob_kind.kind_row(.{
    .resist = game_fight_status.resist(.{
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
    .attacks = &[_]mob_kind.Attack{ clamp, jab },
    .guard = mob_kind.Guard{ .ticks = 40, .holds = 4, .then = spin },
    .flip = 75,
    .death = 30,
    .wreck_sound = .crab_ring,
    .clink_sound = .crab_clink,
    .freewheel = mob_kind.Freewheel{
        .speed = 2,
        .ticks = 120,
        .side = fixed.sub(0.7),
        .slam_harm = 20,
        .slam_poise = 2,
        .hit_harm = 30,
        .stun = 30,
    },
});

const clamp: mob_kind.Attack = .{
    .reach = fixed.sub(20),
    .windup = 20,
    .lock = 14,
    .active = 4,
    .gap = 22,
    .again = 6,
    .recover = 30,
    .speed = fixed.sub(0.5),
    .harm = 20,
    .claw = fixed.sub(10),
};

const jab: mob_kind.Attack = .{
    .reach = fixed.sub(32),
    .windup = 18,
    .lock = 12,
    .active = 6,
    .recover = 24,
    .speed = fixed.sub(1),
    .harm = 20,
    .claw = fixed.sub(14),
};

const spin: mob_kind.Attack = .{
    .reach = fixed.sub(0),
    .windup = 14,
    .lock = 10,
    .active = 16,
    .recover = 24,
    .speed = fixed.sub(1.5),
    .harm = 20,
    .claw = fixed.sub(4),
    .parry = false,
};

pub fn sound(mobs: *const Mobs, i: usize, happened: ?entity_mob.Event, tick: u32) ?cue.Heard {
    return cue.heard(recipe_of(mobs, i, happened, tick));
}

fn recipe_of(mobs: *const Mobs, i: usize, happened: ?entity_mob.Event, tick: u32) ?recipe.Id {
    const move: Move = @fromBackingInt(@intCast(mobs.pick[i]));
    const event = happened orelse {
        if (mobs.state[i] != .chase or tick % chase_ticks != 0) return null;
        return if (tick / chase_ticks % 2 == 0) .crab_skitter else .crab_skitter_b;
    };

    return switch (event) {
        .alert => cue.mob_sounds.get(.alert),
        .windup => if (move == .spin) .crab_whirr else cue.mob_sounds.get(.windup),
        .lunge => switch (move) {
            .clamp => if (mobs.state[i] == .again) .crab_clack_b else .crab_clack,
            .jab => cue.mob_sounds.get(.lunge),
            .spin => null,
        },
        .slam, .bump => .slam,
        .hiss, .bang, .vent, .ring, .plant, .burst, .lost, .cool, .fold, .wake => unreachable,
        .brake, .blind, .fetch, .caught, .jammed, .scent => unreachable,
    };
}
