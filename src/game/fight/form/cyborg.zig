//! the cyborg's arms: the roster of their files, the swap key's cycle, their levels

const std = @import("std");
const combat = @import("../combat.zig");
const Shown = @import("cyborg/Shown.zig");
const Body = @import("../../art/form/cyborg/Body.zig");
const arm_band = @import("../../art/form/cyborg/arm_band.zig");
const load = @import("cyborg/load.zig");

const arms = std.enums.values(arm_band.Arm);

pub const files = std.EnumArray(arm_band.Arm, type).init(.{
    .saber = @import("cyborg/saber.zig"),
    .buster = @import("cyborg/buster.zig"),
    .punch = @import("cyborg/punch.zig"),
    .staff = @import("cyborg/staff.zig"),
    .fangs = @import("cyborg/fangs.zig"),
    .iron = @import("cyborg/iron.zig"),
    .wheel = @import("cyborg/wheel.zig"),
    .umbrella = @import("cyborg/umbrella.zig"),
    .thrower = @import("cyborg/thrower.zig"),
    .pipe = @import("cyborg/pipe.zig"),
    .drill = @import("cyborg/drill.zig"),
    .fork = @import("cyborg/fork.zig"),
});

pub const levels_most = 3;
/// each arm's weapon level, 0: not owned
pub const Levels = std.enums.EnumArray(arm_band.Arm, u2);
pub const full: Levels = .initFill(levels_most);
pub const base: Levels = .initFill(1);

pub fn weapon(arm: arm_band.Arm) combat.Weapon {
    return switch (arm) {
        inline else => |each| @field(combat.Weapon, @tagName(each)),
    };
}

/// null: no arm of his
pub fn arm_of(held: combat.Weapon) ?arm_band.Arm {
    for (arms) |arm| if (weapon(arm) == held) return arm;
    return null;
}

/// back round (`arm` itself when it is the only one owned); null when none is owned
pub fn next(arm: arm_band.Arm, levels: Levels) ?arm_band.Arm {
    var at = arm;
    for (0..arms.len) |_| {
        at = @fromBackingInt(@intCast((@backingInt(at) + 1) % arms.len));
        if (levels.get(at) > 0) return at;
    }
    return null;
}

/// the arm in hand: `arm` when owned, else the next owned one; null: the form is unarmed
pub fn owned(arm: arm_band.Arm, levels: Levels) ?arm_band.Arm {
    return if (levels.get(arm) > 0) arm else next(arm, levels);
}

/// the body `move` shows at `gain` levels over the first; null: none drawn yet
pub fn shown(arm: arm_band.Arm, move: combat.Move, gain: u2) ?*const Shown {
    const rows = bodies.getPtrConst(arm).*;
    var found: ?*const Shown = null;
    for (rows) |*row| if (row.move == move and row.gain <= gain) {
        found = row;
    };
    return found;
}

const bodies = blk: {
    var out: std.EnumArray(arm_band.Arm, []const Shown) = undefined;
    for (arms) |arm| out.set(arm, files.get(arm).bodies);
    break :blk out;
};

/// how he stands by his arm: leading the wheel's cable, driving it in place, backwards, along the
/// field, having caught it; behind the open umbrella, thrown back on his heels by a blow on it;
/// under the tower of foes, against its sway back, after it as it leans ahead
pub const Stance = enum {
    none,
    leads,
    stands,
    backs,
    sidles,
    caught,
    braced,
    heels,
    bears,
    leans_back,
    leans_ahead,
};

/// the body of a stance, null: the move's own
pub fn stance_body(arm: arm_band.Arm, stance: Stance) ?*const Body {
    return switch (arm) {
        inline else => |each| if (@hasDecl(files.get(each), "stances"))
            files.get(each).stances.get(stance)
        else
            null,
    };
}

/// the bodies each arm shows under its load, where he stands, walks or runs; null: his own
pub const loads = blk: {
    var out: std.EnumArray(arm_band.Arm, ?load.Bodies) = .initFill(null);
    for (arms) |arm| if (@hasDecl(files.get(arm), "loads")) out.set(arm, files.get(arm).loads);
    break :blk out;
};

test "the cycle, every owned set walked whole: each owned arm once in order, then the start" {
    const t = std.testing;
    for (0..1 << arms.len) |mask| {
        var levels: Levels = .initFill(0);
        for (arms, 0..) |arm, i| levels.set(arm, @intCast(mask >> @intCast(i) & 1));
        for (arms) |from| {
            var at = owned(from, levels) orelse {
                try t.expectEqual(@as(usize, 0), mask);
                continue;
            };
            const start = at;
            var seen: std.EnumSet(arm_band.Arm) = .empty;
            for (0..@popCount(mask)) |_| {
                try t.expect(levels.get(at) > 0 and !seen.contains(at));
                seen.insert(at);
                at = next(at, levels).?;
            }
            try t.expectEqual(start, at);
        }
    }
}

test "every arm is a weapon of its own and back; each opens with a key that does something" {
    const class = @import("../class.zig");
    for (arms) |arm| {
        try std.testing.expectEqual(@as(?arm_band.Arm, arm), arm_of(weapon(arm)));
        const keys = class.by_weapon.getPtrConst(weapon(arm)).keys.?;
        try std.testing.expect(keys.light.starts() != null);
    }
    try std.testing.expectEqual(@as(?arm_band.Arm, null), arm_of(.moon));
}

test "a level of an arm never hits softer than the one before" {
    const class = @import("../class.zig");
    for (arms) |arm| for (std.enums.values(combat.Move)) |move| for (1..levels_most) |gain| {
        const weaker = class.spec_at(weapon(arm), move, @intCast(gain - 1));
        const stronger = class.spec_at(weapon(arm), move, @intCast(gain));
        try std.testing.expect(stronger.damage >= weaker.damage);
    };
}

test "what an arm drains as it is held empties the first bar within half a minute" {
    const class = @import("../class.zig");
    const health = @import("../../player/health.zig");
    const bar = (health.Vitals{}).stamina;
    for (arms) |arm| for (std.enums.values(combat.Move)) |move| for (0..levels_most) |gain| {
        const cost = class.spec_at(weapon(arm), move, @intCast(gain)).niche.drain;
        if (cost > 0) try std.testing.expect(bar / cost <= 30 * 60);
    };
}

test {
    _ = load;
}
