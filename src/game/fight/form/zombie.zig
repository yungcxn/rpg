//! the zombie's own numbers: the lurch, how a blow moves him, what his crows take

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const hp = @import("../hp.zig");
const combat = @import("../combat.zig");
const held_sets = @import("held_sets.zig");
const driven = @import("zombie/driven.zig");
const fight_form_zombie_door = @import("zombie/door.zig");
const fight_form_zombie_shovel = @import("zombie/shovel.zig");
const fight_form_zombie_telly = @import("zombie/telly.zig");
const fight_form_zombie_arm = @import("zombie/arm.zig");
const fight_form_zombie_irons = @import("zombie/irons.zig");
const fight_form_zombie_gallows = @import("zombie/gallows.zig");
const fight_form_zombie_candelabra = @import("zombie/candelabra.zig");
const fight_form_zombie_plough = @import("zombie/plough.zig");
const fight_form_zombie_casket = @import("zombie/casket.zig");

pub const levels = 3;

/// the weapons he changes between; sword: Driven Through, in him from the start; door: Between Us;
/// shovel: The Load; telly: On its Cable; arm: It Holds On; irons: It Keeps Coming;
/// gallows: Room on the Rope; candelabra: Burning Down;
/// plough: Turned Under; casket: The Nails
pub const Set = enum {
    sword,
    door,
    shovel,
    telly,
    arm,
    irons,
    gallows,
    candelabra,
    plough,
    casket,
};
pub const Held = held_sets.Held(Set, .sword, weapon_of);
pub const Levels = held_sets.Levels(Set);
pub const set_of = Held.id_of;

pub fn weapon_of(set: Set) combat.Weapon {
    return switch (set) {
        .sword => .driven,
        .door => .door,
        .shovel => .shovel,
        .telly => .telly,
        .arm => .arm,
        .irons => .irons,
        .gallows => .gallows,
        .candelabra => .candelabra,
        .plough => .plough,
        .casket => .casket,
    };
}

/// a weapon's file besides its class: pose (what he shows)
pub const files = std.EnumArray(Set, type).init(.{
    .sword = driven,
    .door = fight_form_zombie_door,
    .shovel = fight_form_zombie_shovel,
    .telly = fight_form_zombie_telly,
    .arm = fight_form_zombie_arm,
    .irons = fight_form_zombie_irons,
    .gallows = fight_form_zombie_gallows,
    .candelabra = fight_form_zombie_candelabra,
    .plough = fight_form_zombie_plough,
    .casket = fight_form_zombie_casket,
});

/// the lurch: he leans back, falls ahead, lies, and is on his feet again
pub const lurch = struct {
    /// ticks till he lies, as drawn; it falls onto who is there from `meets_from` on
    pub const falls = 48;
    pub const meets_from = 20;
    /// ticks of getting up he can do nothing in; the rest of it a step or a press cuts
    pub const rises = 24;
    pub const ticks = falls + rises;

    pub const harm = [levels]u16{ hp.heart, hp.heart + hp.half_heart, 2 * hp.heart };
    /// px a small foe goes, and from the last level on a big one
    pub const throws = [levels]i32{ 30, 40, 50 };
    pub const heaves = 42;
    /// poise it takes off a big foe that does not give way
    pub const poise = 4;
};

/// subpixels a tick a blow pushes him, fading: it moves him a little and stops nothing
pub const sways = fixed.sub(0.55);

pub const crows = struct {
    /// pecks of a dive, hp each takes
    pub const pecks = [levels]u8{ 1, 2, 3 };
    pub const harm = hp.half_heart / 2;
    /// frames from one dive to the next, frames a full beak keeps what it took
    pub const rests = [levels]u16{ 90, 62, 84 };
    pub const carries = 92;
    /// px from him a foe is dived at: nearer it is his, further off it is nobody's yet
    pub const near = 30;
    pub const far = 100;
};

test "holding a weapon costs him no stamina, but the lid of his box" {
    const t = std.testing;
    inline for (comptime std.enums.values(Set)) |set| {
        const file = files.get(set);
        inline for (.{ file.moves, file.raised[0], file.raised[1] }) |table| {
            inline for (@typeInfo(@TypeOf(table)).@"struct".field_names) |name| {
                const chews = set == .casket and @field(combat.Move, name) == file.chews;
                try t.expectEqual(chews, @field(table, name).niche.drain > 0);
            }
        }
    }
}
