//! the dragon's body: every gait at every level and side, how far and long his glide goes, his hide

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Player = @import("../../Player.zig");
const dragon_pack = @import("../../art/form/dragon/pack.zig");
const world_grid = @import("../../world/grid.zig");
const player_form_dragon = @import("dragon.zig");

const t = std.testing;
const open: world_grid.Tiles.Solid = .empty;

fn at_rest(level: usize) Player {
    const spot = fixed.from_px(.{ 400, 400 });
    var player: Player = .{ .pos = spot, .prev_pos = spot };
    player.form = .dragon;
    player.scariness = @intCast(level);
    return player;
}

test "every gait at every level and side goes on through its frames" {
    for (1..dragon_pack.levels + 1) |level| for (std.enums.values(SheetStrip.Dir)) |dir| {
        var player = at_rest(level);
        player.dir = dir;
        for ([_]Player.Mode{ .idle, .walk, .run, .roll }) |mode| {
            player.mode = mode;
            var seen: std.StaticBitSet(256) = .empty;
            for (0..200) |tick| {
                player.mode_ticks = @intCast(tick);
                seen.set(player_form_dragon.shown(&player).at);
            }
            try t.expect(seen.count() >= 8);
        }
    };
}

test "two knuckles a round come down, in the walk and in the run" {
    for (1..dragon_pack.levels + 1) |level| for ([_]Player.Mode{ .walk, .run }) |mode| {
        for (std.enums.values(SheetStrip.Dir)) |dir| {
            var player = at_rest(level);
            player.dir = dir;
            player.mode = mode;
            const first, const second = player_form_dragon.contacts(&player);
            try t.expect(first < second);
        }
    };
}

test "his glide goes as far and takes as long as the user picked it, on every side" {
    const picked = [dragon_pack.levels][2]f32{ .{ 74, 56 }, .{ 90, 58 }, .{ 106, 62 } };
    for (picked, 1..) |goes, level| {
        const ways = [_][2]i2{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };
        for (ways) |way| {
            var player = at_rest(level);
            const from = player.pos;
            player.update(.{ .x = way[0], .y = way[1], .press = .roll }, &open);
            var ticks: f32 = 1;
            while (player.mode == .roll) : (ticks += 1) player.update(.{}, &open);
            const gone = fixed.px(player.pos - from);
            const far: f32 = @floatFromInt(@reduce(.Add, @abs(gone)));
            try t.expectApproxEqAbs(goes[0], far, 3);
            try t.expectApproxEqAbs(goes[1], ticks, 2);
        }
    }
}

test "a long run ends with his wings thrown open, a short one does not" {
    for ([_]struct { usize, player_form_dragon.Him.Move }{ .{ 40, .halt }, .{ 4, .idle } }) |ran| {
        var player = at_rest(3);
        for (0..ran[0]) |_| player.update(.{ .x = 1, .run = true }, &open);
        const stops = player.pos[0];
        for (0..2) |_| player.update(.{}, &open);
        try t.expectEqual(ran[1], player_form_dragon.shown(&player).move);
        try t.expectEqual(ran[1] == .halt, player.pos[0] > stops);
        for (0..60) |_| player.update(.{}, &open);
        try t.expectEqual(.idle, player_form_dragon.shown(&player).move);
    }
}

test "his hide keeps a tenth of a blow off a body level, a scratch still lands" {
    for ([_]u16{ 20, 18, 16 }, 1..) |left, level| {
        const player = at_rest(level);
        try t.expectEqual(left, player_form_dragon.through_hide(&player, 20));
        try t.expectEqual(1, player_form_dragon.through_hide(&player, 1));
        try t.expectEqual(0, player_form_dragon.through_hide(&player, 0));
    }
}
