//! the zombie's plough as drawn: every field and every blow at every level fits into its room

const std = @import("std");
const cull = @import("engine:cull.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Game = @import("../../../Game.zig");
const player_look = @import("../../../player/look.zig");
const Drowning = @import("../../../player/Drowning.zig");
const stored = @import("../../../art/base/stored.zig");
const lighting = @import("../../../world/lighting.zig");
const input_control = @import("../../../input/control.zig");
const test_util = @import("../../../system/test_util.zig");
const plough_drawn = @import("plough_drawn.zig");
const furrow_drawn = @import("furrow_drawn.zig");

const t = std.testing;
const Room = Sorted.Buffers(
    2 * (plough_drawn.max_sprites + furrow_drawn.max_sprites),
    2 * (plough_drawn.max_ground + furrow_drawn.max_ground),
);

const Most = struct {
    plough: usize = 0,
    shade: usize = 0,
    fields: usize = 0,
    beds: usize = 0,
    streaks: bool = false,
    wheat: bool = false,

    fn draws(self: *Most, game: *const Game, room: *Room) void {
        const figure = player_look.sprite(&game.player);
        const feet = stored.stand(figure);
        const cam = [2]f32{ feet[0] - 160, feet[1] - 90 };
        const run = &game.runs.plough;
        var sorted = room.sorted();
        furrow_drawn.add(&sorted, game, cam);
        self.fields = @max(self.fields, sorted.n);
        self.beds = @max(self.beds, sorted.n_ground);
        sorted = room.sorted();
        const seen: plough_drawn.Seen = .{
            .stood = fixed.to_float(game.player.feet_middle()),
            .game = game,
            .player = &game.player,
            .run = run,
            .feet = feet,
            .key = cull.bottom(figure),
            .cam = cam,
        };
        plough_drawn.add(&sorted, seen);
        plough_drawn.add_strap(&sorted, seen);
        self.plough = @max(self.plough, sorted.n);
        self.shade = @max(self.shade, sorted.n_ground);
        self.streaks = self.streaks or run.share.traces > 1;
        for (&run.fields.all) |*field| {
            self.wheat = self.wheat or (field.live and field.wheat != null);
        }
    }
};

fn alone(level: u2, dir: SheetStrip.Dir) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 46);
    game.mobs.hp[0] = 5000;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.plough, level);
    game.player.zombie.held.set = .plough;
    game.player.dir = dir;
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

test "plough drawn: every blow at every level, turned round between, stays within its room" {
    var most: Most = .{};
    for ([_]u2{ 1, 2, 3 }) |level| for ([_]SheetStrip.Dir{ .right, .down }) |dir| {
        var game = alone(level, dir);
        plays(&game, &most, &.{
            .{ .ticks = 10 },
            .{ .key = .attack, .ticks = 1 },
            .{ .ticks = 60 },
            .{ .key = .attack, .ticks = 200 },
            .{ .ticks = 40 },
            .{ .key = .heavy, .ticks = 110 },
            .{ .ticks = 60 },
            .{ .key = if (dir == .right) .left else .up, .ticks = 2 },
            .{ .ticks = 40 },
            .{ .key = .attack, .ticks = 1 },
            .{ .ticks = 60 },
            .{ .key = .heavy, .ticks = 1 },
            .{ .ticks = 60 },
        });
    };
    try t.expect(most.streaks and most.wheat);
    errdefer std.debug.print("M {any}\n", .{most});
    try t.expect(most.plough * 5 / 4 <= plough_drawn.max_sprites);
    try t.expect(most.plough * 2 >= plough_drawn.max_sprites);
    try t.expect(most.shade > 1 and most.shade * 5 / 4 <= plough_drawn.max_ground);
}

test "plough drawn: eight furrows of three across the view fit, each picture is there" {
    var most: Most = .{};
    var room: Room = .{};
    for ([_]bool{ false, true }) |upright| {
        var game = alone(3, .right);
        plays(&game, &most, &.{.{ .ticks = 10 }});
        const him = fixed.to_float(game.player.feet_middle());
        const run = &game.runs.plough;
        const now: u32 = @truncate(game.tick);
        for (0..run.fields.all.len) |nth| {
            const aside = @as(f64, @floatFromInt(nth)) * 34 - 119;
            const at = if (upright)
                [2]f64{ him[0] + aside, him[1] - 80 }
            else
                [2]f64{ him[0] - 110, him[1] + aside * 0.6 };
            const spot = @TypeOf(run.fields).along_across(upright, at);
            const own = run.fields.opens(.{
                .tick = now,
                .level = 3,
                .upright = upright,
                .at = spot,
                .way = 1,
            });
            const field = &run.fields.all[own];
            _ = field.cut(now, .{ spot[0] + 220, spot[1] }, {}, struct {
                fn tears(_: void, _: [2]f64) bool {
                    return true;
                }
            }.tears);
        }
        for ([_]u32{ 20, 60, 200, 520, 545, 560, 590 }, 0..) |later, nth| {
            game.tick = now + later;
            if (nth == 1) _ = run.fields.sprouts(now + later, .{ him[0], him[1] }, 3);
            if (nth == 4) for (&run.fields.all) |*field| {
                field.dies = now + later;
            };
            most.draws(&game, &room);
        }
    }
    errdefer std.debug.print("M {any}\n", .{most});
    try t.expect(most.fields * 5 / 4 <= furrow_drawn.max_sprites);
    try t.expect(most.fields * 2 >= furrow_drawn.max_sprites);
    try t.expect(most.beds * 5 / 4 <= furrow_drawn.max_ground);
    try t.expect(most.beds * 2 >= furrow_drawn.max_ground);
}

test "plough drawn: only the third one lights the grass, by night, its ribs open, not under water" {
    for ([_]u2{ 2, 3 }) |level| {
        var game = alone(level, .right);
        var most: Most = .{};
        plays(&game, &most, &.{.{ .ticks = 10 }});
        try t.expectEqual(null, plough_drawn.light(&game, lighting.sun(0)));
        plays(&game, &most, &.{.{ .key = .attack, .ticks = 60 }});
        const lit: ?layout.Light = plough_drawn.light(&game, lighting.sun(0));
        try t.expectEqual(level == 3, lit != null);
        try t.expectEqual(null, plough_drawn.light(&game, lighting.sun(12)));
        game.drowning = .{ .at = game.player.pos, .ticks = Drowning.held_ticks + 1 };
        try t.expectEqual(null, plough_drawn.light(&game, lighting.sun(0)));
    }
}
