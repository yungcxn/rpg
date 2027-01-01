//! the zombie's box as drawn: every blow at every level and side fits into its room

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Game = @import("../../../Game.zig");
const player_look = @import("../../../player/look.zig");
const stored = @import("../../../art/base/stored.zig");
const input_control = @import("../../../input/control.zig");
const nailed_box = @import("../../../art/form/zombie/nailed_box.zig");
const game_overworld = @import("../../../overworld.zig");
const test_util = @import("../../../system/test_util.zig");
const view_mob = @import("../../mob.zig");
const casket_drawn = @import("casket_drawn.zig");

const t = std.testing;
const Room = Sorted.Buffers(2 * casket_drawn.max_sprites, 2 * casket_drawn.max_ground);

const Most = struct {
    all: usize = 0,
    guest: usize = 0,
    shade: usize = 0,
    arms: usize = 0,
    marks: bool = false,

    fn draws(self: *Most, game: *const Game, room: *Room) !void {
        const run = &game.runs.casket;
        const feet = stored.stand(player_look.sprite(&game.player));
        var sorted = room.sorted();
        casket_drawn.add_marks(&sorted, run);
        self.marks = self.marks or sorted.n > 0;
        casket_drawn.add(&sorted, .{
            .game = game,
            .player = &game.player,
            .run = run,
            .feet = feet,
            .cam = .{ feet[0] - 160, feet[1] - 90 },
        });
        self.shade = @max(self.shade, sorted.n_ground);
        const others = sorted.n;
        for (0..game.mobs.n) |i| {
            const in = casket_drawn.add_guest(&sorted, game, i, view_mob.sprite(game, i));
            try t.expectEqual(run.held and run.is_in(i), in);
        }
        // it opens to the right: past its hinge nothing of him looks out
        const opens_right = game.player.dir == .right or game.player.dir == .down;
        const hinge = run.chest.at[0] - nailed_box.wide[run.chest.stands.level - 1] - 1;
        if (opens_right) for (sorted.items[others..sorted.n]) |item| {
            try t.expect(item.s.x >= hinge);
        };
        self.guest = @max(self.guest, sorted.n - others);
        self.all = @max(self.all, sorted.n);
        var out: usize = 0;
        for (&run.hands) |*hand| out += @intFromBool(hand.is_out());
        self.arms = @max(self.arms, out);
    }
};

// four stand in the cone he looks at
fn faced(level: u2, dir: SheetStrip.Dir) Game {
    const spots = [_][2]i32{ .{ 30, -8 }, .{ 36, 12 }, .{ 42, -12 }, .{ 48, 14 } };
    var game = Game.init_plain();
    test_util.arena(
        &game,
        game_overworld.built.mob_homes[0..spots.len],
        // the nearest wears what he holds apart from his body
        &.{ .skeleton, .crab, .crab, .crab },
    );
    test_util.feet_at(&game, game.mobs.feet(0));
    const way = dir.way();
    for (spots, 0..) |spot, i| {
        game.mobs.hp[i] = 5000;
        const off = way * @as(@Vector(2, i32), @splat(spot[0])) +
            @Vector(2, i32){ way[1], way[0] } * @as(@Vector(2, i32), @splat(spot[1]));
        const its = game.mobs.feet(i) - game.mobs.pos[i];
        game.mobs.pos[i] = game.player.feet_middle() + fixed.from_px(off) - its;
    }
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.casket, level);
    game.player.zombie.held.set = .casket;
    game.player.dir = dir;
    return game;
}

const Part = struct { key: ?input_control.Action = null, ticks: usize };

fn plays(game: *Game, most: *Most, parts: []const Part) !void {
    var room: Room = .{};
    for (parts) |part| for (0..part.ticks) |_| {
        game.vitals.health = 200;
        game.vitals.stamina = 7000;
        game.crows.reset();
        game.step(if (part.key) |key| .initOne(key) else .empty);
        try most.draws(game, &room);
    };
}

test "casket drawn: every blow at every level, from every side, stays within its room" {
    var most: Most = .{};
    for ([_]u2{ 1, 2, 3 }) |level| for (std.enums.values(SheetStrip.Dir)) |dir| {
        var game = faced(level, dir);
        try plays(&game, &most, &.{
            .{ .ticks = 10 },
            .{ .key = .attack, .ticks = 1 },
            .{ .ticks = 80 },
            .{ .key = .heavy, .ticks = 1 },
            .{ .ticks = 200 },
        });
    };
    errdefer std.debug.print("M {any}\n", .{most});
    try t.expect(most.marks and most.arms == 4 and most.guest > 40);
    try t.expect(most.all * 5 / 4 <= casket_drawn.max_sprites);
    try t.expect(most.all * 2 >= casket_drawn.max_sprites);
    try t.expect(most.shade > 1 and most.shade <= casket_drawn.max_ground);
}
