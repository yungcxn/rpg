//! the statuses a hit can leave and how each mob kind stands against them (entity/Status.zig)

const std = @import("std");

pub const Kind = enum(u4) {
    // the moon sword's mist: 25% of move and attack speed a stack
    slow,
    // Slowheal: a half heart as each stack runs out
    mend,
    // a spear's hook or the bait: the mobs in reach swing at the carrier, not the player
    annoying,
    // Fallow's poison: each stack drains hp by the distance the carrier moves
    poison,
    // Dreck's gunk in the joints: no clock, the carrier's next attacks spend it, each misfiring
    gunk,
    // the fire scroll's flames: hp drains every tick, the faster the more stacks
    burn,
    // the thunder scroll's charge: the carrier zaps the nearest other mob, the stacks set how
    // often and how far
    charge,
    // the hands scroll's glove: every hit a stack; a full stack is pinned and brings the double
    // clap (system/weapon/Glove.zig)
    clap,
    // Shears' Snap shut: a back cut puts the lamp out, the carrier stands still Stun.ticks a
    // stack held; no stack is added while it stands stunned
    stun,
    // Dreck's hamstring: no clock, the carrier's next wind ups spend it, each running long
    hamstrung,
    // the vampire's rake: look only (kb/design/forms.txt), each stack a cut that drips its
    // blood or oil and darkens the carrier
    wound,
    // slow's reverse, a mob's own: 25% quicker in moving and attacking a stack
    agility,
    // the werewolf's claws left in it: no clock, the fifth tears them all out
    // (system/weapon/Claws.zig)
    clawed,
    // the howl's and whatever else frightens: the carrier stands frozen as long as a stack is
    // left, one runs out after the other (entity/Status/Fearshock.zig)
    fearshock,
    // the pirate's cutlass: no clock, a part a light, two are the whole x, the heavy's coin
    // shoots it (system/weapon/Cutlass.zig)
    x_mark,
};

/// the kind whose landing stack takes one off instead of adding: slow and agility never stand
/// together
pub fn reverse(kind: Kind) ?Kind {
    return switch (kind) {
        .slow => .agility,
        .agility => .slow,
        .mend, .annoying, .poison, .gunk, .burn, .charge, .clap => null,
        .stun, .hamstrung, .wound, .clawed, .fearshock, .x_mark => null,
    };
}

/// the kinds with no clock: the carrier's own attacks spend them (`Status.spend`), clawed the
/// claws themselves
pub fn clockless(kind: Kind) bool {
    return switch (kind) {
        .gunk, .hamstrung, .clawed, .x_mark => true,
        .slow, .mend, .annoying, .poison, .burn, .charge, .clap, .stun => false,
        .wound, .agility, .fearshock => false,
    };
}

/// a mob's standing against a status, from what it is
pub const Affinity = enum {
    immune,
    normal,
    weak,
    // it lives by it (a demon by burn): its stacks keep no clock and take no hp, its own attacks
    // spend them (entity/Status.zig armed)
    armed,
};

pub const Resist = std.EnumArray(Kind, Affinity);

/// normal to every status but mend (the player's own), with the given ones changed
pub fn resist(comptime changed: anytype) Resist {
    var out: Resist = .initFill(.normal);
    out.set(.mend, .immune);
    for (std.meta.fieldNames(@TypeOf(changed))) |name| {
        out.set(@field(Kind, name), @field(changed, name));
    }
    return out;
}
