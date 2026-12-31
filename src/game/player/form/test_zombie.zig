//! the player_form_zombie's body: every gait at every level and side, the lurch's way

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Player = @import("../../Player.zig");
const player_form_zombie = @import("zombie.zig");
const zombie_pack = @import("../../art/form/zombie/pack.zig");
const world_grid = @import("../../world/grid.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const fight_form_zombie = @import("../../fight/form/zombie.zig");

const t = std.testing;
const Tables = zombie_pack.Tables;
const open: world_grid.Tiles.Solid = .empty;
const lurch = fight_form_zombie.lurch;

fn at_rest() Player {
    const spot = fixed.from_px(.{ 400, 400 });
    var player: Player = .{ .pos = spot, .prev_pos = spot };
    player.form = .zombie;
    return player;
}

test "every gait at every level and side shows his body, and goes on through its frames" {
    for (1..zombie_pack.levels + 1) |level| for (std.enums.values(SheetStrip.Dir)) |dir| {
        var player = at_rest();
        player.zombie.body = @intCast(level);
        player.dir = dir;
        for ([_]Player.Mode{ .idle, .walk, .run, .roll }) |mode| {
            player.mode = mode;
            var seen: std.StaticBitSet(256) = .empty;
            for (0..if (mode == .roll) lurch.ticks else 180) |tick| {
                player.mode_ticks = @intCast(tick);
                const now = player_form_zombie.shown(&player);
                var bodies: usize = 0;
                for (Tables.pieces(now.frame())) |piece| {
                    const own = piece.layer == @backingInt(player_form_zombie.Him.Layer.body);
                    bodies += @intFromBool(own);
                }
                try t.expectEqual(1, bodies);
                seen.set(now.at);
            }
            try t.expect(seen.count() >= 5);
        }
    };
}

test "the sword in his back is there at every tick of every move, of any level" {
    for (std.enums.values(player_form_zombie.Him.Move)) |move| for (0..3) |level| {
        var player = at_rest();
        const strip = player_form_zombie.Him.strip(move, 1, .right);
        const ticks = player_form_zombie.Him.ticks(move, 1, .right);
        for (0..ticks) |tick| {
            var now = player_form_zombie.shown(&player);
            now.move = move;
            now.tick = @intCast(tick);
            now.strip = strip;
            try t.expect(Tables.pieces(now.at_rest(@intCast(level + 1)).?).len > 0);
        }
    };
}

fn goes(player: *Player, input: Player.Input, ticks: usize) f32 {
    const from = player.pos;
    for (0..ticks) |_| player.update(input, &open);
    return fixed.float_of(player.pos[0] - from[0]);
}

test "a round of the limp and of the run goes as far as it is drawn" {
    var player = at_rest();
    player.dir = .right;
    _ = goes(&player, .{ .x = 1 }, 1);
    try t.expectApproxEqAbs(20, goes(&player, .{ .x = 1 }, 24), 0.2);
    _ = goes(&player, .{ .x = 1, .run = true }, 1);
    try t.expectApproxEqAbs(28, goes(&player, .{ .x = 1, .run = true }, 18), 0.2);
}

test "the lurch leans back, falls ahead, lies, and nothing cuts it till he is up" {
    var player = at_rest();
    player.dir = .right;
    player.update(.{ .x = 1, .press = .roll }, &open);
    try t.expectEqual(.roll, player.mode);
    const from = player.pos[0];
    _ = goes(&player, .{}, 12);
    try t.expect(player.pos[0] <= from);
    const fell = goes(&player, .{ .x = -1 }, lurch.falls - 13);
    try t.expect(fell > 34 and fell < 44);
    try t.expectEqual(0, goes(&player, .{ .x = -1 }, lurch.rises - 1));
    try t.expectEqual(.roll, player.mode);
    _ = goes(&player, .{}, 4);
    try t.expectEqual(.idle, player.mode);
    try t.expectEqual(player_form_zombie.Him.Move.land, player_form_zombie.shown(&player).move);
    _ = goes(&player, .{ .x = -1 }, 1);
    try t.expectEqual(.walk, player.mode);
}

test "he can be struck all through the lurch, and in no tick of it he flinches" {
    var player = at_rest();
    player.update(.{ .x = 1, .press = .roll }, &open);
    while (player.mode == .roll) {
        try t.expect(!player.invulnerable() and !player.flinching());
        player.update(.{}, &open);
    }
}

test "a run ends in his halt, a step of it does not" {
    var player = at_rest();
    _ = goes(&player, .{ .x = 1, .run = true }, 40);
    _ = goes(&player, .{}, 2);
    try t.expectEqual(player_form_zombie.Him.Move.halt, player_form_zombie.shown(&player).move);
    _ = goes(&player, .{}, 60);
    try t.expectEqual(player_form_zombie.Him.Move.idle, player_form_zombie.shown(&player).move);
    _ = goes(&player, .{ .x = 1, .run = true }, 4);
    _ = goes(&player, .{}, 2);
    try t.expectEqual(player_form_zombie.Him.Move.idle, player_form_zombie.shown(&player).move);
}
