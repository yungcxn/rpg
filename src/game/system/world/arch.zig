//! the way over an arched bridge climbs up the screen and takes him along, or he ends at its rail

const std = @import("std");
const Player = @import("../../Player.zig");
const world_grid = @import("../../world/grid.zig");
const span = @import("../../art/land/pack.zig").span;
const fixed = @import("engine:fixed.zig");

const Way = struct {
    west: i32,
    /// the middle line at its ends, and how far he may stand off it
    middle: i32,
    north: i32,
    south: i32,
    /// subpixels the way has climbed, by px from the west end
    climbs: []const i32,

    fn climb(way: Way, x: i32) i32 {
        const in = x - way.west;
        return if (in < 0 or in >= way.climbs.len) 0 else way.climbs[@intCast(in)];
    }

    /// px off the middle line; null: not on this bridge
    fn off_middle(way: Way, feet: @Vector(2, i32)) ?i32 {
        const at = fixed.px(feet);
        if (at[0] < way.west or at[0] >= way.west + @as(i32, @intCast(way.climbs.len))) return null;
        const off = fixed.px(feet + @Vector(2, i32){ 0, way.climb(at[0]) })[1] - way.middle;
        return if (off < way.north or off >= way.south) null else off;
    }
};

// the tiles that carry him lie up to half a tile off the drawn way, his feet reach as far again
const rail = 14;

const ways = blk: {
    @setEvalBranchQuota(10_000);
    var out: []const Way = &.{};
    for (span.all) |one| {
        const arch = switch (one.kind) {
            .arch => |arch| arch,
            .planks => continue,
        };
        if (arch.deck.rise == 0) continue;
        const at = one.stand();
        var climbs: [at.east - at.west + 1]i32 = undefined;
        for (&climbs, 0..) |*climb, in| {
            const end: f32 = @floatFromInt(@min(in, climbs.len - 1 - in));
            climb.* = fixed.from_float(arch.deck.high(end) - arch.deck.base);
        }
        const kept = climbs;
        out = out ++ .{Way{
            .west = at.west,
            .middle = at.point[1],
            .north = arch.deck.north,
            .south = arch.deck.south,
            .climbs = &kept,
        }};
    }
    break :blk out;
};

/// what moved him along the bridge this tick moves him as far up or down as the way goes there,
/// and off a rail he walks beside
pub fn follow(player: *Player, solid: *const world_grid.Tiles.Solid) void {
    const now = player.feet_middle();
    const was = now + player.prev_pos - player.pos;
    const along = fixed.px(now)[0] - fixed.px(was)[0];
    if (along == 0) return;
    for (ways) |way| {
        const off = way.off_middle(was) orelse way.off_middle(now) orelse continue;
        const most: i32 = @intCast(@abs(along));
        const inward = std.math.clamp(
            std.math.clamp(off, way.north + rail, way.south - rail) - off,
            -most,
            most,
        );
        const climbed = way.climb(fixed.px(now)[0]) - way.climb(fixed.px(was)[0]);
        player.move_to(player.pos + @Vector(2, i32){ 0, inward * fixed.one - climbed }, solid);
        return;
    }
}

const t = std.testing;
const game_overworld = @import("../../overworld.zig");
const layout = @import("engine:shader/layout.zig");
const run_up = 12;

fn walked(way: Way, y: i32, side: i32, pace: i32) @Vector(2, i32) {
    const solid = &game_overworld.grids.solid;
    const long: i32 = @intCast(way.climbs.len);
    const begin = if (side > 0) way.west - run_up else way.west + long + run_up;
    var player: Player = .init(.{ 0, 0 });
    player.place(fixed.from_px(.{ begin, y }) - player.feet_middle());
    for (0..@intCast(@divTrunc((long + 2 * run_up) * fixed.one, pace) + 1)) |_| {
        player.prev_pos = player.pos;
        player.move_by(.{ side * pace, 0 }, solid);
        follow(&player, solid);
    }
    const end = fixed.px(player.feet_middle());
    return .{ (end[0] - begin) * side - long - 2 * run_up, end[1] };
}

test "from any row of the road, at any pace, he crosses every arch and leaves on that row" {
    const road_reach = layout.tile_px;
    for (ways) |way| for ([_]i32{ 1, -1 }) |side| {
        for ([_]i32{ fixed.one, 2 * fixed.one + 5, 7 * fixed.one }) |pace| {
            var y = way.middle - road_reach;
            while (y <= way.middle + road_reach) : (y += 1) {
                const over, const end = walked(way, y, side, pace);
                try t.expect(over >= 0);
                try t.expect(@abs(end - y) <= 1);
            }
        }
    };
}
