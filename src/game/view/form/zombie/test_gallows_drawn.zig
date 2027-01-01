//! the zombie's gallows as drawn: every part of the pen is asked for, none past the room there is

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const cull = @import("engine:cull.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const player_look = @import("../../../player/look.zig");
const stored = @import("../../../art/base/stored.zig");
const input_control = @import("../../../input/control.zig");
const test_util = @import("../../../system/test_util.zig");
const gallows_drawn = @import("gallows_drawn.zig");
const sods_drawn = @import("sods_drawn.zig");

const t = std.testing;

const Room = Sorted.Buffers(2 * gallows_drawn.max_sprites, 2 * gallows_drawn.max_ground);

const Most = struct {
    sprites: usize = 0,
    ground: usize = 0,
    torn: usize = 0,
    hair: bool = false,
    tied: bool = false,
    claws: bool = false,

    fn draws(self: *Most, game: *const Game, room: *Room) void {
        var sorted = room.sorted();
        const figure = player_look.sprite(&game.player);
        const feet = stored.stand(figure);
        const cam = [2]f32{ feet[0] - 160, feet[1] - 90 };
        const run = &game.runs.gallows;
        gallows_drawn.add_marks(&sorted, run);
        sods_drawn.add(&sorted, &run.crawl.sods, cam);
        self.torn = @max(self.torn, sorted.n);
        gallows_drawn.add_all(&sorted, .{
            .stood = fixed.to_float(game.player.feet_middle()),
            .game = game,
            .player = &game.player,
            .run = run,
            .feet = feet,
            .key = cull.bottom(figure),
            .cam = cam,
            .tick = game.tick,
        });
        self.sprites = @max(self.sprites, sorted.n);
        self.ground = @max(self.ground, sorted.n_ground);
        self.hair = self.hair or run.crawl.locks[0].grown >= 1;
        self.tied = self.tied or run.crawl.tied != null;
        for (&run.crawl.claws) |*claw| self.claws = self.claws or claw.live;
    }
};

fn crowded(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    const home = @import("engine:fixed.zig").px(game.mobs.pos[0]);
    const kind = game.mobs.kind[0];
    test_util.arena(&game, &.{
        home,
        home + @Vector(2, i32){ 14, -8 },
        home + @Vector(2, i32){ 16, 9 },
    }, &.{ kind, kind, kind });
    for (0..3) |i| {
        test_util.still(&game, i);
        game.mobs.hp[i] = 5000;
    }
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.gallows, level);
    game.player.zombie.held.set = .gallows;
    return game;
}

const Part = struct { key: ?input_control.Action = null, ticks: usize };

fn plays(game: *Game, most: *Most, parts: []const Part) void {
    var room: Room = .{};
    for (parts) |part| for (0..part.ticks) |_| {
        game.vitals.health = 200;
        game.vitals.stamina = 200;
        game.step(if (part.key) |key| .initOne(key) else .empty);
        most.draws(game, &room);
    };
}

test "gallows drawn: nooses, swing, throw and the runs at every level stay within their room" {
    var most: Most = .{};
    for ([_]u2{ 1, 2, 3 }) |level| {
        var hangs = crowded(level, 50);
        plays(&hangs, &most, &.{.{ .ticks = 130 }});
        for (0..level) |_| plays(&hangs, &most, &.{
            .{ .key = .attack, .ticks = 1 }, .{ .ticks = 100 },
        });
        plays(&hangs, &most, &.{
            .{ .key = .attack, .ticks = 90 }, .{ .ticks = 60 },
            .{ .key = .heavy, .ticks = 1 },   .{ .ticks = 120 },
        });
        var runs = crowded(level, 84);
        plays(&runs, &most, &.{.{ .key = .heavy, .ticks = 900 }});
    }
    errdefer std.debug.print("M {any}\n", .{most});
    try t.expect(most.torn > 0 and most.hair and most.tied and most.claws);
    try t.expect(most.sprites * 5 / 4 <= gallows_drawn.max_sprites);
    try t.expect(most.sprites * 2 >= gallows_drawn.max_sprites);
    try t.expect(most.ground > 1 and most.ground <= gallows_drawn.max_ground);
}
