//! what each foe's x goes through, by mob; how many parts it has is its status, x_mark

const std = @import("std");
const entity_mob = @import("../../../entity/mob.zig");
const Status = @import("../../../entity/Status.zig");
const mark = @import("../../../art/form/pirate/pistol/mark.zig");

const Brands = @This();

const frame_ticks = 2;
/// the tick of what has not come to pass
pub const never = std.math.maxInt(u32);

/// ticks; `init` as a foe takes its first part, so nothing of the one before is left
pub const Brand = struct {
    /// its last part was struck
    struck_at: u32 = never,
    /// a blow on the whole x
    beaten_at: u32 = never,
    /// it is about to be shot, it stands stiff and shakes
    hot_at: u32 = never,
    /// it lived through the last ball under the skull: from then on it burns
    kept_at: u32 = never,
};

/// what `mark.Brand` asks for but the place and the size of the foe
pub const Shown = struct {
    parts: u2,
    since: u32,
    hot: ?u32,
    kept: ?u32,
    beat: ?u32,
    burns: bool,
};

of: [entity_mob.max]Brand = @splat(.{}),

/// null: nothing on it to draw; a part shows `mark.lands_after` strip frames after its blow
pub fn shown(brands: *const Brands, statuses: *const Status, i: usize, tick: u32) ?Shown {
    const parts = statuses.stacks(.mob(i), .x_mark);
    if (parts == 0) return null;
    const brand = &brands.of[i];
    const struck = frames(brand.struck_at, tick) orelse return null;
    const falls = struck < mark.lands_after;
    if (falls and parts == 1) return null;
    return .{
        .parts = @intCast(if (falls) parts - 1 else parts),
        // the part before the falling one lies still
        .since = if (falls) mark.lands_life else struck - mark.lands_after,
        .hot = frames(brand.hot_at, tick),
        .kept = frames(brand.kept_at, tick),
        .beat = frames(brand.beaten_at, tick),
        .burns = brand.kept_at != never,
    };
}

/// strip frames since `at`, null: not yet or never
pub fn frames(at: u32, tick: u32) ?u32 {
    return if (at > tick) null else (tick - at) / frame_ticks;
}

test "brands: a part shows after its fall, the one before it lies still meanwhile" {
    const t = std.testing;
    var statuses: Status = .{};
    var brands: Brands = .{};
    try t.expectEqual(null, brands.shown(&statuses, 3, 100));
    statuses.add(.mob(3), .x_mark, 1, 2);
    brands.of[3] = .{ .struck_at = 100 };
    const lands = 100 + mark.lands_after * frame_ticks;
    try t.expectEqual(null, brands.shown(&statuses, 3, lands - 1));
    try t.expectEqual(0, brands.shown(&statuses, 3, lands).?.since);
    statuses.add(.mob(3), .x_mark, 1, 2);
    brands.of[3].struck_at = 200;
    const falls = brands.shown(&statuses, 3, 200).?;
    try t.expectEqual(1, falls.parts);
    try t.expectEqual(mark.lands_life, falls.since);
    try t.expectEqual(2, brands.shown(&statuses, 3, 200 + mark.lands_after * frame_ticks).?.parts);
    try t.expect(!falls.burns and falls.hot == null and falls.kept == null);
}
