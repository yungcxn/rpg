//! the view_form_zombie as drawn: no more sprites than there is room for

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../Game.zig");
const player_look = @import("../../player/look.zig");
const view_form_zombie = @import("zombie.zig");
const blink = @import("../blink.zig");
const fight = @import("../fight.zig");
const view_player = @import("../player.zig");
const Crows = @import("../../system/form/zombie/Crows.zig");

const t = std.testing;

fn drawn(game: *const Game) [2]usize {
    var room: Sorted.Buffers(
        view_form_zombie.max_sprites + 64,
        view_form_zombie.max_ground + 8,
    ) = .{};
    var sorted = room.sorted();
    const figure = player_look.sprite(&game.player);
    view_form_zombie.add_field(&sorted, game);
    view_form_zombie.add(&sorted, game, 0, player_look.drawn(&game.player, figure), 0);
    return .{ sorted.n, sorted.n_ground };
}

test "nothing of him is drawn while he is another" {
    const game = Game.init_plain();
    try t.expectEqual([2]usize{ 0, 0 }, drawn(&game));
}

test "two crows in the longest dive, all loaded, all marks: within the room there is" {
    var game = Game.init_plain();
    game.player.form = .zombie;
    game.player.zombie.body = 3;
    game.crows.level = 3;
    game.crows.gone = 0;
    for (&game.crows.birds, 0..) |*bird, nth| {
        bird.load = 0;
        if (nth > 1) continue;
        bird.state = .stoops;
        bird.pose = .stoop;
        bird.trail_n = Crows.Bird.trail_most;
        for (&bird.trail, 0..) |*at, i| {
            const back: f32 = @floatFromInt(i);
            at.* = .{ 100 - 24 * back, 100, 30 + 24 * back };
        }
    }
    for (&game.crows.fallen) |*piece| piece.lain = 0;
    for (&game.lurch.marks, 0..) |*mark, i| {
        mark.age = 0;
        mark.move = if (i % 2 == 0) .furrow2 else .blot;
    }
    const most = drawn(&game);
    try t.expect(most[0] > 60 and most[0] <= view_form_zombie.max_sprites);
    try t.expect(most[1] > 0 and most[1] <= view_form_zombie.max_ground);
}

test "a blow turns all of him white between his lines, for a few ticks" {
    const layout = @import("engine:shader/layout.zig");
    const palette = @import("palette");
    var game = Game.init_plain();
    game.player.form = .zombie;
    for ([_]u16{ 0, 200 }, [_]palette.Tint{ .flash, .none }) |since, tint| {
        game.player.zombie.since_struck = since;
        var room: Sorted.Buffers(view_form_zombie.max_sprites, view_form_zombie.max_ground) = .{};
        var sorted = room.sorted();
        const figure = player_look.sprite(&game.player);
        view_form_zombie.add(&sorted, &game, 0, figure, 0);
        try t.expect(sorted.n > 0);
        for (sorted.items[0..sorted.n]) |item| {
            const cell: layout.Cell = @bitCast(item.s.cell);
            try t.expectEqual(@backingInt(tint), cell.tint);
        }
    }
}

test "his crows fly on while he blinks after a blow" {
    var game = Game.init_plain();
    game.player.form = .zombie;
    game.crows.level = 3;
    game.crows.gone = 0;
    var seen: [2]usize = undefined;
    for (&seen, [_]u8{ 0, 4 }) |*count, cool| {
        game.vitals.hurt_cool = cool;
        try t.expectEqual(cool > 0, blink.off(&game));
        var room: Sorted.Buffers(2048, 64) = .{};
        var sorted = room.sorted();
        _ = view_player.add(&sorted, &game, .{}, fight.seen(&game, .{ 0, 0 }, .{ 320, 180 }));
        count.* = sorted.n;
    }
    // his body is gone, they are not
    const crows = 5;
    try t.expect(seen[1] >= crows and seen[1] < seen[0]);
}

test "his arm: all he does with it at the last level stays within the room there is" {
    const arm_drawn = @import("zombie/arm_drawn.zig");
    const test_util = @import("../../system/test_util.zig");
    const input_control = @import("../../input/control.zig");
    const stored = @import("../../art/base/stored.zig");
    const cull = @import("engine:cull.zig");
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 20);
    game.mobs.hp[0] = 5000;
    game.player.form = .zombie;
    game.player.zombie.body = 3;
    game.skilltree.set_blade_level(.arm, 3);
    game.player.zombie.held.set = .arm;
    var most = [2]usize{ 0, 0 };
    var room: Sorted.Buffers(2 * arm_drawn.max_sprites, 2 * arm_drawn.max_ground) = .{};
    const Part = struct { key: ?input_control.Action, ticks: usize };
    for ([_]Part{
        .{ .key = null, .ticks = 100 }, .{ .key = .attack, .ticks = 1 },
        .{ .key = null, .ticks = 50 },  .{ .key = .attack, .ticks = 100 },
        .{ .key = null, .ticks = 100 }, .{ .key = .heavy, .ticks = 1 },
        .{ .key = null, .ticks = 200 }, .{ .key = .attack, .ticks = 1 },
        .{ .key = null, .ticks = 40 },  .{ .key = .heavy, .ticks = 1 },
        .{ .key = null, .ticks = 160 },
    }) |part| for (0..part.ticks) |_| {
        game.vitals.health = 200;
        game.step(if (part.key) |key| input_control.Actions.initOne(key) else .empty);
        var sorted = room.sorted();
        const figure = player_look.sprite(&game.player);
        const feet = stored.stand(figure);
        arm_drawn.add_marks(&sorted, &game.runs.arm);
        arm_drawn.add(&sorted, &game.player, feet, 0);
        arm_drawn.add_arm(&sorted, .{
            .stood = fixed.to_float(game.player.feet_middle()),
            .player = &game.player,
            .run = &game.runs.arm,
            .feet = feet,
            .key = cull.bottom(figure),
            .cam = .{ feet[0] - 160, feet[1] - 90 },
            .tick = game.tick,
        });
        most = .{ @max(most[0], sorted.n), @max(most[1], sorted.n_ground) };
    };
    errdefer std.debug.print("M arm: {d} sprites, {d} on the ground\n", .{ most[0], most[1] });
    try t.expect(most[0] > 150 and most[0] * 5 / 4 <= arm_drawn.max_sprites);
    try t.expect(most[1] > 2 and most[1] <= arm_drawn.max_ground);
}

test "his irons: thrown, dragged, turned with and slammed they stay within the room there is" {
    const irons_drawn = @import("zombie/irons_drawn.zig");
    const test_util = @import("../../system/test_util.zig");
    const input_control = @import("../../input/control.zig");
    const stored = @import("../../art/base/stored.zig");
    const cull = @import("engine:cull.zig");
    var most = [2]usize{ 0, 0 };
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = Game.init_plain();
        _ = test_util.mob_target(&game, 30);
        game.mobs.hp[0] = 5000;
        game.player.form = .zombie;
        game.player.zombie.body = level;
        game.skilltree.set_blade_level(.irons, level);
        game.player.zombie.held.set = .irons;
        var room: Sorted.Buffers(2 * irons_drawn.max_sprites, 2 * irons_drawn.max_ground) = .{};
        const Part = struct { key: ?input_control.Action, ticks: usize };
        for ([_]Part{
            .{ .key = null, .ticks = 20 },  .{ .key = .attack, .ticks = 1 },
            .{ .key = null, .ticks = 40 },  .{ .key = .attack, .ticks = 1 },
            .{ .key = null, .ticks = 40 },  .{ .key = .attack, .ticks = 90 },
            .{ .key = null, .ticks = 100 }, .{ .key = .heavy, .ticks = 120 },
            .{ .key = null, .ticks = 100 }, .{ .key = .heavy, .ticks = 1 },
            .{ .key = null, .ticks = 100 },
        }) |part| for (0..part.ticks) |_| {
            game.vitals.health = 200;
            game.step(if (part.key) |key| input_control.Actions.initOne(key) else .empty);
            var sorted = room.sorted();
            const figure = player_look.sprite(&game.player);
            const feet = stored.stand(figure);
            const cam = [2]f32{ feet[0] - 160, feet[1] - 90 };
            const seen: irons_drawn.Seen = .{
                .stood = fixed.to_float(game.player.feet_middle()),
                .player = &game.player,
                .run = &game.runs.irons,
                .feet = feet,
                .key = cull.bottom(figure),
                .cam = cam,
                .tick = game.tick,
            };
            irons_drawn.add_marks(&sorted, &game.runs.irons);
            irons_drawn.add_furrow(&sorted, &game.runs.irons, cam);
            irons_drawn.add_irons(&sorted, seen);
            irons_drawn.add_cuffs(&sorted, seen);
            most = .{ @max(most[0], sorted.n), @max(most[1], sorted.n_ground) };
        };
    }
    errdefer std.debug.print("M irons: {d} sprites, {d} on the ground\n", .{ most[0], most[1] });
    try t.expect(most[0] > 100 and most[0] * 5 / 4 <= irons_drawn.max_sprites);
    try t.expect(most[1] > 0 and most[1] <= irons_drawn.max_ground);
}

test "his chains: every link is there, run, turned and lurched with, within the room there is" {
    const chains_drawn = @import("zombie/chains_drawn.zig");
    const test_util = @import("../../system/test_util.zig");
    const input_control = @import("../../input/control.zig");
    const stored = @import("../../art/base/stored.zig");
    const cull = @import("engine:cull.zig");
    var game = Game.init_plain();
    test_util.arena(&game, &.{}, &.{});
    game.player.form = .zombie;
    game.skilltree.put_track(.thorn, 3);
    game.player.zombie.body = 3;
    var room: Sorted.Buffers(2 * chains_drawn.max_sprites, 2 * chains_drawn.max_ground) = .{};
    var most: usize = 0;
    for ([_]input_control.Action{ .right, .up, .left, .down, .roll }) |key| for (0..60) |_| {
        game.step(.initMany(&.{ key, .run }));
        var sorted = room.sorted();
        const figure = player_look.sprite(&game.player);
        const feet = stored.stand(figure);
        chains_drawn.add(&sorted, .{
            .chains = &game.zombie_chains,
            .feet = feet,
            .key = cull.bottom(figure),
            .cam = .{ feet[0] - 160, feet[1] - 90 },
        });
        // 8 and 9 links, the iron at the end of each
        try t.expectEqual(8 + 9 + 2, sorted.n);
        most = @max(most, sorted.n_ground);
    };
    errdefer std.debug.print("M chains: {d} on the ground\n", .{most});
    try t.expect(most > 4 and most <= chains_drawn.max_ground);
}

test "his chains stay as he blinks after a blow, the flood takes them down with him" {
    const Drowning = @import("../../player/Drowning.zig");
    var game = Game.init_plain();
    game.player.form = .zombie;
    game.skilltree.put_track(.thorn, 2);
    game.player.zombie.body = 2;
    game.zombie_chains.step(&game.player);
    try t.expectEqual(1, game.zombie_chains.of().len);
    const links = 8 + 1;
    game.vitals.hurt_cool = 4;
    try t.expect(blink.off(&game));
    try t.expectEqual(links, blade_drawn(&game));
    game.drowning = .{ .at = game.player.pos, .ticks = Drowning.held_ticks + 1 };
    try t.expectEqual(0, blade_drawn(&game));
}

test "whatever he fights with, the flood takes it under with him" {
    const Drowning = @import("../../player/Drowning.zig");
    const fight_form_zombie = @import("../../fight/form/zombie.zig");
    const test_util = @import("../../system/test_util.zig");
    for (std.enums.values(@FieldType(fight_form_zombie.Held, "set"))) |set| for (1..4) |level| {
        errdefer std.debug.print("{t} {d}\n", .{ set, level });
        var game = Game.init_plain();
        test_util.arena(&game, &.{}, &.{});
        game.player.form = .zombie;
        game.player.zombie.body = @intCast(level);
        game.player.zombie.held.set = set;
        game.skilltree.set_blade_level(fight_form_zombie.weapon_of(set), @intCast(level));
        for (0..20) |_| game.step(.empty);
        const seen_dry = switch (set) {
            .irons, .gallows, .candelabra, .plough, .casket => true,
            // drawn with his body, or in his fist only as he strikes
            .sword, .door, .shovel, .telly, .arm => false,
        };
        if (seen_dry) try t.expect(blade_drawn(&game) > 0);
        game.drowning = .{ .at = game.player.pos, .ticks = Drowning.held_ticks + 1 };
        try t.expectEqual(0, blade_drawn(&game));
    };
}

fn blade_drawn(game: *const Game) usize {
    const stored = @import("../../art/base/stored.zig");
    var room: Sorted.Buffers(4096, 256) = .{};
    var sorted = room.sorted();
    const feet = stored.stand(player_look.sprite(&game.player));
    view_form_zombie.add_blade(&sorted, game, 0, .{ feet[0] - 160, feet[1] - 90 });
    return sorted.n;
}
