//! what the mobs sound like: one sound per event, by kind and move

const std = @import("std");
const Mobs = @import("../Mobs.zig");
const recipe = @import("recipe");
const mob_kind = @import("kind.zig");
const entity_mob = @import("../mob.zig");

pub const mob_sounds = std.EnumArray(entity_mob.Event, recipe.Id).init(.{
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

pub fn wreck_sound(kind_of_mob: entity_mob.Kind) recipe.Id {
    return mob_kind.table.get(kind_of_mob).wreck_sound;
}

/// what mob `i` ends with: one of a pack may say it for all, or say another thing when it is the
/// last; null: it ends without a sound
pub fn last_word(mobs: *const Mobs, i: usize) ?recipe.Id {
    return switch (mobs.kind[i]) {
        inline else => |kind_of_mob| {
            const file = entity_mob.kind_file(kind_of_mob);
            if (@hasDecl(file, "last_word")) return file.last_word(mobs, i);
            return wreck_sound(kind_of_mob);
        },
    };
}

pub const Heard = struct { sound: recipe.Id, pitch: i8 = 0 };

pub fn heard(sound: ?recipe.Id) ?Heard {
    return .{ .sound = sound orelse return null };
}

/// the sound of each event and none between them, for a kind with no sounds of its own
pub fn plain(_: *const Mobs, _: usize, event: ?entity_mob.Event, _: u32) ?Heard {
    return .{ .sound = mob_sounds.get(event orelse return null) };
}

/// none here: a flesh mob's sounds follow its moves (system/fight/mob/voice.zig)
pub fn voiced(_: *const Mobs, _: usize, _: ?entity_mob.Event, _: u32) ?Heard {
    return null;
}

pub fn mob_sound(mobs: *const Mobs, i: usize, event: ?entity_mob.Event, tick: u32) ?Heard {
    return switch (mobs.kind[i]) {
        inline else => |kind_of_mob| entity_mob.kind_file(kind_of_mob).sound(mobs, i, event, tick),
    };
}
