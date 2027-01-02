//! what each mob teaches the Shard: a kind added without its answer here does not compile

const std = @import("std");
const entity_mob = @import("../../../entity/mob.zig");
const shapes = @import("../../../fight/form/alien/shard.zig").shapes;

/// the shape the metal takes off a mob, null: there is none to take, the reason beside it
pub fn shape_of(kind: entity_mob.Kind) ?shapes.Shape {
    return switch (kind) {
        .grazer => .grazer,
        .crab => .crab,
        .collie => .collie,
        .banger => .banger,
        .tripod => .tripod,
        .kite => .kite,
        .pigeonhole => .pigeonhole,
        .ogre => .ogre,
        .cobra => .cobra,
        .suit => .suit,
        .demon => .demon,
        .berserker => .berserker,
        .butcher => .butcher,
        .sackman => .sackman,
        .lumberjack => .lumberjack,
        .headless => .headless,
        .imp => .imp,
        .hellhound => .hellhound,
        .gunslinger => .gunslinger,
        .wolves => .wolf,
        .vultures => .vulture,
        .beekeeper => .beekeeper,
        .skeleton => .skeleton,
        .hag => .hag,
        .cursed => .cursed,
        .mecha => .mecha,
        .cowboy => .cowboy,
        // it came after the picked pages: no shape of it is drawn (a question for the user)
        .gargoyle => null,
    };
}

test "shard: every shape is taught by one mob" {
    var taught: std.EnumSet(shapes.Shape) = .empty;
    for (std.enums.values(entity_mob.Kind)) |kind| {
        const shape = shape_of(kind) orelse continue;
        try std.testing.expect(!taught.contains(shape));
        taught.insert(shape);
    }
    try std.testing.expectEqual(std.enums.values(shapes.Shape).len, taught.count());
}
