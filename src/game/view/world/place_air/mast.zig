//! the air round the mast: golden leaves the gust tears out of the tree and carries past the rings

const std = @import("std");
const quick = @import("engine:quick.zig");
const wind = @import("engine:shader/wind.zig");
const ease = @import("engine:ease.zig");
const Rng = @import("engine:Rng.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const game_overworld = @import("../../../overworld.zig");
const place_mast = @import("../../../world/ambience/place/mast.zig");
const prop = @import("../../../art/prop.zig");
const AirMark = @import("AirMark.zig");

pub const max_sprites = 64;

const middle = place_mast.foot[0];
const ground = place_mast.foot[1];
const top = ground - place_mast.high;
const key = ground + 0.75;
// what falls comes to lie before the stone the mast stands on, never on its upright front
const lies_from = ground + 28;

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    var mark: AirMark = .{ .sorted = sorted, .room = max_sprites, .cam = cam, .view = view };
    if (!mark.sees(middle, ground - place_mast.high / 2, place_mast.high)) return;
    add_leaves(&mark, game.tick, game.weather_now().gusts());
}

// the tree in the mast: its crown round this row, so far to a side
const crown_row = top + 118;
const crown_half = 38.0;
const crown_low = 24.0;
const leaf_slot = 22;
const leaf_rises = 170;
const leaf_sinks = 400;
const leaf_lies = 150;
// it shakes on its twig before it goes
const leaf_shakes = 24;
const leaf_oldest = leaf_shakes + leaf_rises + leaf_sinks + leaf_lies;
const leaf_salt = 0x1eaf;
// in quiet air one slot in so many still lets a leaf go, off the crown's lower rim
const lone_every = 13;
const lone_pull = 0.3;

fn add_leaves(mark: *AirMark, tick: u32, strength: f32) void {
    const now = tick / leaf_slot;
    for (0..leaf_oldest / leaf_slot + 1) |back| {
        const slot = now -% @as(u32, @intCast(back));
        const bits = Rng.hash(slot, leaf_salt);
        const starts = slot *% leaf_slot +% bits % leaf_slot;
        if (starts > tick) continue;
        const pull = -wind.blow(starts, middle, top, strength);
        const share: f32 = @as(f32, @floatFromInt(bits >> 8 & 127)) / 127;
        const is_torn = pull >= 0.22 + 0.35 * share;
        const is_lone = pull < lone_pull and Rng.hash(bits, leaf_salt) % lone_every == 0;
        if (!is_torn and !is_lone) continue;
        add_leaf(mark, bits, @floatFromInt(tick - starts), if (is_torn) @min(1, pull) else 0);
    }
}

/// where a leaf is, from its twig: up past the rings with the gust (none: `pull` 0), then down in
/// wide swings
fn leaf_way(since: f32, own: f32, pull: f32, down: f32) struct { off: [2]f32, lies: bool } {
    const flies = @max(0, since - leaf_shakes);
    const rise = ease.smoothstep(@min(1, flies / leaf_rises));
    const sink = std.math.clamp((flies - leaf_rises * 0.8) / leaf_sinks, 0, 1);
    const up = if (pull == 0) 0 else (85 + 95 * pull + 45 * own) * rise;
    const fall = sink * sink * (1.6 - 0.6 * sink);
    const wide = 9 * rise * (1 - sink * sink);
    const carried = if (pull == 0) 25 * sink else (60 + 50 * pull) * rise;
    const west = carried + 70 * pull * sink * (2 - sink);
    return .{
        .off = .{
            -west + wide * quick.sin(flies * 0.055 + own * 6) + quick.sin(since * 0.9) * (1 - rise),
            -up * (1 - fall) + down * fall,
        },
        .lies = sink == 1,
    };
}

fn add_leaf(mark: *AirMark, bits: u32, since: f32, pull: f32) void {
    const across: f32 = @as(f32, @floatFromInt(bits >> 15 & 63)) / 31.5 - 1;
    const own: f32 = @as(f32, @floatFromInt(bits >> 21 & 31)) / 31;
    const down: f32 = if (pull == 0) crown_low else -18;
    const from = [2]f32{ middle + across * crown_half, crown_row + down * (1 - @abs(across)) };
    const lands: f32 = lies_from + 24 * own;
    const way = leaf_way(since, own, pull, lands - from[1]);
    if (way.lies and since > leaf_oldest - 50 * own) return;
    const at = [2]f32{ from[0] + way.off[0], from[1] + way.off[1] };
    const turn: usize = if (way.lies) bits >> 28 & 3 else @intFromFloat(since / 9 + 8 * own);
    const row = if (way.lies) at[1] else @max(key, lands);
    mark.stamp(.{
        .cell = leaf_turns[turn % leaf_turns.len],
        .middle = .{ 8, 8 },
        .flip = turn / leaf_turns.len & 1 == 1,
    }, at, row);
}

const gold_leaf = prop.things.gold_leaf;
const leaf_turns = [4]u32{ gold_leaf[0], gold_leaf[1], gold_leaf[2], gold_leaf[1] };

test "the leaves do not come to their cap where he sees the rings" {
    var buffers: Sorted.Buffers(max_sprites, 1) = .{};
    var most: usize = 0;
    for (0..4000) |i| {
        var sorted = buffers.sorted();
        var mark: AirMark = .{
            .sorted = &sorted,
            .room = max_sprites,
            .cam = .{ middle - 200, top - 90 },
            .view = .{ 320, 180 },
        };
        add_leaves(&mark, @intCast(i * 17), 1);
        most = @max(most, sorted.n);
    }
    try std.testing.expect(most > 0 and most < max_sprites);
}

// px over the mast's top to its lowest ring (view/world/moving.zig rings)
const lowest_ring_up = 12;

test "a leaf leaves its twig, passes the rings and comes to lie" {
    try std.testing.expectApproxEqAbs(0, leaf_way(0, 0, 0.7, 200).off[1], 1e-5);
    const high = leaf_way(leaf_shakes + leaf_rises, 0.5, 0.7, 200);
    try std.testing.expect(crown_row + high.off[1] < top - lowest_ring_up and !high.lies);
    const lone = leaf_way(leaf_shakes + leaf_rises, 0.5, 0, 200);
    try std.testing.expect(lone.off[1] >= 0 and leaf_way(leaf_oldest, 0.5, 0, 200).lies);
    var last = high.off[1];
    for (leaf_shakes + leaf_rises..leaf_oldest) |tick| {
        const now = leaf_way(@floatFromInt(tick), 0.5, 0.7, 200);
        try std.testing.expect(now.off[1] >= last - 1e-3 and now.off[1] - last < 1.6);
        last = now.off[1];
    }
    try std.testing.expectApproxEqAbs(200, last, 1e-3);
}

test "its foot and height are the map's mast" {
    const x, const crown_line, const row = game_overworld.built.moving.mast;
    try std.testing.expectEqual(place_mast.foot, [2]f32{ @floatFromInt(x), @floatFromInt(row) });
    try std.testing.expectEqual(place_mast.high, @as(f32, @floatFromInt(row - crown_line)));
}
