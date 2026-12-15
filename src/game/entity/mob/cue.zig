//! what the mobs sound like: one sound per event, by kind and move

const std = @import("std");
const Mobs = @import("../Mobs.zig");
const recipe = @import("recipe");
const kind = @import("kind.zig");
const mob = @import("../mob.zig");

pub const mob_sounds = std.EnumArray(mob.Event, recipe.Id).init(.{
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

pub fn wreck_sound(mob_kind: mob.Kind) recipe.Id {
    return kind.table.get(mob_kind).wreck_sound;
}

/// a mob's sound and the pitch it plays at
pub const Heard = struct { sound: recipe.Id, pitch: i8 = 0 };

pub fn heard(sound: ?recipe.Id) ?Heard {
    return .{ .sound = sound orelse return null };
}

/// the sound of each event and none between them, for a kind with no sounds of its own
pub fn plain(_: *const Mobs, _: usize, event: ?mob.Event, _: u32) ?Heard {
    return .{ .sound = mob_sounds.get(event orelse return null) };
}

pub fn mob_sound(mobs: *const Mobs, i: usize, event: ?mob.Event, tick: u32) ?Heard {
    return switch (mobs.kind[i]) {
        inline else => |mob_kind| mob.kind_file(mob_kind).sound(mobs, i, event, tick),
    };
}
