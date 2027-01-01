//! the zombie's candelabra as drawn: every part of the pen is asked for, none past its room

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const player_look = @import("../../../player/look.zig");
const Drowning = @import("../../../player/Drowning.zig");
const stored = @import("../../../art/base/stored.zig");
const lighting = @import("../../../world/lighting.zig");
const input_control = @import("../../../input/control.zig");
const test_util = @import("../../../system/test_util.zig");
const fight_form_zombie_candelabra = @import("../../../fight/form/zombie/candelabra.zig");
const candelabra_drawn = @import("candelabra_drawn.zig");
const candelabra_fires = @import("candelabra_fires.zig");

const t = std.testing;
const Room = Sorted.Buffers(
    2 * (candelabra_drawn.max_sprites + candelabra_fires.max_sprites),
    2 * (candelabra_drawn.max_ground + candelabra_fires.max_ground),
);

const Most = struct {
    stand: usize = 0,
    shade: usize = 0,
    fires: usize = 0,
    ground: usize = 0,
    wheel: bool = false,
    flow: bool = false,
    bang: bool = false,

    fn draws(self: *Most, game: *const Game, room: *Room) void {
        const figure = player_look.sprite(&game.player);
        const feet = stored.stand(figure);
        const cam = [2]f32{ feet[0] - 160, feet[1] - 90 };
        const run = &game.runs.candelabra;
        var sorted = room.sorted();
        candelabra_fires.add_marks(&sorted, run);
        candelabra_fires.add(&sorted, run, .of(&game.counters), cam, game.tick);
        self.fires = @max(self.fires, sorted.n);
        self.ground = @max(self.ground, sorted.n_ground);
        sorted = room.sorted();
        candelabra_drawn.add(&sorted, .{
            .game = game,
            .stood = fixed.to_float(game.player.feet_middle()),
            .run = run,
            .feet = feet,
            .key = cull.bottom(figure),
            .cam = cam,
        });
        self.stand = @max(self.stand, sorted.n);
        self.shade = @max(self.shade, sorted.n_ground);
        self.wheel = self.wheel or run.wheel != null;
        self.flow = self.flow or run.flow != null;
        self.bang = self.bang or run.bang != null;
    }
};

fn crowded(level: u2) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 46);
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
    game.skilltree.set_blade_level(.candelabra, level);
    game.player.zombie.held.set = .candelabra;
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

test "candelabra drawn: every blow and all it burns at every level stay within their room" {
    var most: Most = .{};
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = crowded(level);
        plays(&game, &most, &.{
            .{ .ticks = 20 },
            .{ .key = .attack, .ticks = 1 },
            .{ .ticks = 60 },
            .{ .key = .attack, .ticks = 1 },
            .{ .ticks = 60 },
            .{ .key = .attack, .ticks = 1 },
            .{ .ticks = 100 },
            .{ .key = .attack, .ticks = 200 },
            .{ .ticks = 40 },
            .{ .key = .heavy, .ticks = 1 },
            .{ .ticks = 120 },
            .{ .key = .heavy, .ticks = 160 },
            .{ .ticks = 60 },
        });
    }
    errdefer std.debug.print("M {any}\n", .{most});
    try t.expect(most.wheel and most.flow and most.bang);
    try t.expect(most.stand * 5 / 4 <= candelabra_drawn.max_sprites);
    try t.expect(most.stand * 2 >= candelabra_drawn.max_sprites);
    try t.expect(most.fires * 5 / 4 <= candelabra_fires.max_sprites);
    try t.expect(most.fires * 2 >= candelabra_fires.max_sprites);
    try t.expect(most.ground > 1 and most.ground <= candelabra_fires.max_ground);
    try t.expect(most.shade > 1 and most.shade <= candelabra_drawn.max_ground);
}

test "candelabra drawn: by night it lights the grass, dark it does not, fires share a few lights" {
    var game = crowded(2);
    var most: Most = .{};
    var out: [layout.max_lights]layout.Light = undefined;
    const lit = struct {
        fn lit(own: *Game, hour: f32, room: []layout.Light) usize {
            const feet = stored.stand(player_look.sprite(&own.player));
            const cam = [2]f32{ feet[0] - 160, feet[1] - 90 };
            const sun = lighting.sun(hour);
            return candelabra_drawn.lights(own, feet, sun, cam, .{ 320, 180 }, room);
        }
    }.lit;
    plays(&game, &most, &.{.{ .ticks = 10 }});
    try t.expectEqual(0, lit(&game, 12, &out));
    try t.expectEqual(1, lit(&game, 0, &out));
    game.runs.candelabra.out = true;
    try t.expectEqual(0, lit(&game, 0, &out));
    game.runs.candelabra.out = false;
    game.drowning = .{ .at = game.player.pos, .ticks = Drowning.held_ticks + 1 };
    try t.expectEqual(0, lit(&game, 0, &out));
    game.drowning = null;
    plays(&game, &most, &.{
        .{ .key = .attack, .ticks = 1 },
        .{ .ticks = fight_form_zombie_candelabra.falls_at + 20 },
    });
    const all = lit(&game, 0, &out);
    try t.expect(all > 1 and all <= 10);
}
