//! what felled light mobs leave for the Colony: a bead a mob, in the grass until he walks over it

const Parts = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const entity_mob = @import("../../../entity/mob.zig");
const BeadLine = @import("../../../fight/form/alien/BeadLine.zig");

/// so many lie there; one more: the one that lies longest goes
pub const most = 16;

pub const Part = struct {
    kind: BeadLine.Kind = .sting,
    at: @Vector(2, i32) = .{ 0, 0 },
    age: u32 = 0,
    live: bool = false,
};

all: [most]Part = @splat(.{}),

/// the trade of a mob's part: null, a heavy one has none
pub fn trade_of(kind: entity_mob.Kind) ?BeadLine.Kind {
    return switch (kind) {
        .grazer => .grazer,
        .crab => .crab,
        .collie => .collie,
        .kite => .kite,
        .imp => .imp,
        .wolves => .wolf,
        .vultures => .vulture,
        .skeleton => .skeleton,
        // shortcut: no bead of its own is drawn, it takes the flame's, until the user picks one
        .banger => .imp,
        // shortcut: no bead of its own is drawn, it takes the wolf's jaw, until the user picks one
        .cobra => .wolf,
        .tripod,
        .pigeonhole,
        .ogre,
        .suit,
        .demon,
        .berserker,
        .butcher,
        .sackman,
        .lumberjack,
        .headless,
        .hellhound,
        .gunslinger,
        .beekeeper,
        .hag,
        .cursed,
        .mecha,
        .cowboy,
        .gargoyle,
        => null,
    };
}

comptime {
    for (std.enums.values(entity_mob.Kind)) |kind| {
        const light = entity_mob.kind_file(kind).row.heft == .small;
        if (light and trade_of(kind) == null)
            @compileError("the Colony has no trade for the light " ++ @tagName(kind));
        if (!light and trade_of(kind) != null)
            @compileError("the Colony takes nothing of the heavy " ++ @tagName(kind));
    }
}

/// a pack hunts as one: only its last leaves a part
fn in_packs(kind: entity_mob.Kind) bool {
    return kind == .wolves or kind == .vultures;
}

/// what mob i leaves as it falls, null: nothing
pub fn left_by(mobs: *const Mobs, i: usize) ?BeadLine.Kind {
    const kind = mobs.kind[i];
    if (in_packs(kind) and mobs.has_mate(i)) return null;
    return trade_of(kind);
}

pub fn lay(self: *Parts, kind: BeadLine.Kind, at: @Vector(2, i32)) void {
    var slot = &self.all[0];
    for (&self.all) |*part| {
        if (!part.live) {
            slot = part;
            break;
        }
        if (part.age > slot.age) slot = part;
    }
    slot.* = .{ .kind = kind, .at = at, .live = true };
}

pub fn any(self: *const Parts) bool {
    return for (&self.all) |*part| {
        if (part.live) break true;
    } else false;
}

pub fn step(self: *Parts) void {
    for (&self.all) |*part| part.age +|= 1;
}

/// the part he walks over, no longer there
pub fn walked_over(self: *Parts, feet: @Vector(2, i32)) ?Part {
    for (&self.all) |*part| {
        if (!part.live or part.age < lies_least) continue;
        const off = fixed.px(part.at - feet);
        if (@abs(off[0]) > takes_across or @abs(off[1]) > takes_down) continue;
        part.live = false;
        return part.*;
    }
    return null;
}
/// px from his feet: his skirts sweep that far
const takes_across = 14;
const takes_down = 13;
// seen before it is taken
const lies_least = 16;

test "a part waits for ever, one too many takes the place of the oldest" {
    const t = std.testing;
    var parts: Parts = .{};
    for (0..most + 1) |i| {
        parts.lay(.crab, fixed.from_px(.{ @intCast(100 * i), 0 }));
        parts.step();
    }
    try t.expectEqual(null, parts.walked_over(.{ 0, 0 }));
    for (0..lies_least) |_| parts.step();
    for (1..most + 1) |i| {
        const at = fixed.from_px(.{ @intCast(100 * i + 8), -9 });
        try t.expectEqual(BeadLine.Kind.crab, parts.walked_over(at).?.kind);
        try t.expectEqual(null, parts.walked_over(at));
    }
}
