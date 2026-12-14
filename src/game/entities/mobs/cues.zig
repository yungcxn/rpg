//! what the mobs sound like: one sound per event, by kind and move

const std = @import("std");
const Mobs = @import("../Mobs.zig");
const tripod = @import("tripod.zig");
const recipes = @import("recipes");
const kinds = @import("kinds.zig");
const types = @import("types.zig");

pub const crab_chase_ticks = 6;
pub const collie_run_ticks = 4;

pub const mob_sounds = std.EnumArray(types.Event, recipes.Id).init(.{
    .alert = .mob_beep,
    .windup = .mob_whine,
    .lunge = .mob_lunge,
    .hiss = .banger_hiss,
    .bang = .banger_bang,
    .vent = .banger_vent,
    .ring = .banger_ring,
    .plant = .tripod_plant,
    .burst = .tripod_crack,
    .lost = .tripod_lost,
    .cool = .tripod_cool,
    .fold = .tripod_fold,
    .wake = .tripod_unfold,
    .brake = .grazer_skid,
    .blind = .grazer_lost,
    .slam = .slam,
    .bump = .slam,
    .fetch = .collie_gallop,
    .caught = .pigeon_catch,
    .jammed = .pigeon_jam,
    .scent = .sniff,
});

pub fn wreck_sound(kind: types.Kind) recipes.Id {
    return switch (kind) {
        .crab => .crab_ring,
        .tripod => .tripod_death,
        .grazer, .collie, .banger, .kite, .pigeonhole => .scrap,
    };
}

pub fn crab_sound(
    mobs: *const Mobs,
    i: usize,
    happened: ?types.Event,
    tick: u32,
) ?recipes.Id {
    const move: kinds.CrabMove = @fromBackingInt(@intCast(mobs.pick[i]));
    const event = happened orelse {
        if (mobs.state[i] != .chase or tick % crab_chase_ticks != 0) return null;
        return if (tick / crab_chase_ticks % 2 == 0) .crab_skitter else .crab_skitter_b;
    };

    return switch (event) {
        .alert => mob_sounds.get(.alert),
        .windup => if (move == .spin) .crab_whirr else mob_sounds.get(.windup),
        .lunge => switch (move) {
            .clamp => if (mobs.state[i] == .again) .crab_clack_b else .crab_clack,
            .jab => mob_sounds.get(.lunge),
            .spin => null,
        },
        .slam, .bump => .slam,
        .hiss, .bang, .vent, .ring, .plant, .burst, .lost, .cool, .fold, .wake => unreachable,
        .brake, .blind, .fetch, .caught, .jammed, .scent => unreachable,
    };
}

pub fn collie_sound(
    mobs: *const Mobs,
    i: usize,
    happened: ?types.Event,
    tick: u32,
) ?recipes.Id {
    const move: kinds.CollieMove = @fromBackingInt(@intCast(mobs.pick[i]));
    const foot_ticks = 2 * collie_run_ticks;
    const event = happened orelse {
        if (mobs.state[i] != .chase or tick % foot_ticks != 0) return null;
        return if (tick / foot_ticks % 2 == 0) .collie_trot else .collie_trot_b;
    };

    return switch (event) {
        .alert => .collie_whistle,
        .windup => if (move == .nip) .collie_tell else .collie_gather,
        .lunge => if (move == .nip) .collie_snap else .collie_gallop,
        .fetch => .collie_gallop,
        .bump => .collie_bump,
        .hiss, .bang, .vent, .ring, .plant, .burst, .lost, .cool, .fold, .wake => unreachable,
        .brake, .blind, .slam, .caught, .jammed, .scent => unreachable,
    };
}

pub fn banger_sound(happened: ?types.Event) ?recipes.Id {
    const event = happened orelse return null;
    return switch (event) {
        .windup => .banger_kick,
        .lunge => .banger_stomp,
        else => mob_sounds.get(event),
    };
}

// the filing shuffle sounds halfway through the filing, when the thing goes into its slot
pub fn pigeon_sound(mobs: *const Mobs, i: usize, event: ?types.Event) ?recipes.Id {
    if (event) |happened| return mob_sounds.get(happened);
    const filed_at = mobs.row(i).decoy.?.file / 2;
    return if (mobs.state[i] == .file and mobs.timer[i] == filed_at) .pigeon_file else null;
}

pub fn mob_sound(
    mobs: *const Mobs,
    i: usize,
    event: ?types.Event,
    tick: u32,
) ?tripod.Heard {
    const sound = switch (mobs.kind[i]) {
        .tripod => return tripod.sound(mobs, i, event, tick),
        .crab => crab_sound(mobs, i, event, tick),
        .collie => collie_sound(mobs, i, event, tick),
        .banger => banger_sound(event),
        .grazer, .kite => if (event) |happened| mob_sounds.get(happened) else null,
        .pigeonhole => pigeon_sound(mobs, i, event),
    } orelse return null;
    return .{ .sound = sound };
}
