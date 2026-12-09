//! what the machines sound like: one sound per event, by kind and move

const std = @import("std");
const robots_mod = @import("../robots.zig");
const sfx = @import("../../audio/sfx.zig");
const tripod = @import("../tripod.zig");

pub const crab_chase_ticks = 6;
pub const CrabMove = enum(u8) { clamp, jab, spin };
pub const collie_run_ticks = 4;
pub const CollieMove = enum(u8) { nip, drive };

pub const robot_sounds = std.EnumArray(robots_mod.Event, sfx.Sfx).init(.{
    .alert = .robot_beep,
    .windup = .robot_whine,
    .lunge = .robot_lunge,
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

pub fn wreck_sound(kind: robots_mod.Kind) sfx.Sfx {
    return switch (kind) {
        .crab => .crab_ring,
        .tripod => .tripod_death,
        .grazer, .collie, .banger, .kite, .pigeonhole => .scrap,
    };
}

pub fn crab_sound(
    robots: *const robots_mod.Robots,
    i: usize,
    e: ?robots_mod.Event,
    tick: u32,
) ?sfx.Sfx {
    const move: CrabMove = @fromBackingInt(@intCast(robots.pick[i]));
    const event = e orelse {
        if (robots.state[i] != .chase or tick % crab_chase_ticks != 0) return null;
        return if (tick / crab_chase_ticks % 2 == 0) .crab_skitter else .crab_skitter_b;
    };

    return switch (event) {
        .alert => robot_sounds.get(.alert),
        .windup => if (move == .spin) .crab_whirr else robot_sounds.get(.windup),
        .lunge => switch (move) {
            .clamp => if (robots.state[i] == .again) .crab_clack_b else .crab_clack,
            .jab => robot_sounds.get(.lunge),
            .spin => null,
        },
        .slam, .bump => .slam,
        .hiss, .bang, .vent, .ring, .plant, .burst, .lost, .cool, .fold, .wake => unreachable,
        .brake, .blind, .fetch, .caught, .jammed, .scent => unreachable,
    };
}

pub fn collie_sound(
    robots: *const robots_mod.Robots,
    i: usize,
    e: ?robots_mod.Event,
    tick: u32,
) ?sfx.Sfx {
    const move: CollieMove = @fromBackingInt(@intCast(robots.pick[i]));
    const foot_ticks = 2 * collie_run_ticks;
    const event = e orelse {
        if (robots.state[i] != .chase or tick % foot_ticks != 0) return null;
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

pub fn banger_sound(e: ?robots_mod.Event) ?sfx.Sfx {
    const event = e orelse return null;
    return switch (event) {
        .windup => .banger_kick,
        .lunge => .banger_stomp,
        else => robot_sounds.get(event),
    };
}

// the filing shuffle sounds halfway through the filing, when the thing goes into its slot
pub fn pigeon_sound(r: *const robots_mod.Robots, i: usize, e: ?robots_mod.Event) ?sfx.Sfx {
    if (e) |ev| return robot_sounds.get(ev);
    const filed_at = r.row(i).decoy.?.file / 2;
    return if (r.state[i] == .file and r.timer[i] == filed_at) .pigeon_file else null;
}

pub fn machine_sound(
    r: *const robots_mod.Robots,
    i: usize,
    e: ?robots_mod.Event,
    tick: u32,
) ?tripod.Heard {
    const s = switch (r.kind[i]) {
        .tripod => return tripod.sound(r, i, e, tick),
        .crab => crab_sound(r, i, e, tick),
        .collie => collie_sound(r, i, e, tick),
        .banger => banger_sound(e),
        .grazer, .kite => if (e) |ev| robot_sounds.get(ev) else null,
        .pigeonhole => pigeon_sound(r, i, e),
    } orelse return null;
    return .{ .s = s };
}
