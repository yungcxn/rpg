//! tests: what his crows bear as drawn: where they have hold of it, how much is in the air at once

const std = @import("std");
const form_pack = @import("form_pack");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const stored = @import("../../../art/base/stored.zig");
const base_run = @import("../../../art/base/run.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const fight_form_zombie = @import("../../../fight/form/zombie.zig");
const player_look = @import("../../../player/look.zig");
const bearing = @import("../../../player/form/zombie/bearing.zig");
const test_util = @import("../../../system/test_util.zig");
const view_form_zombie = @import("../zombie.zig");
const HeldSeen = @import("HeldSeen.zig");
const bearers_drawn = @import("bearers_drawn.zig");
const candelabra_drawn = @import("candelabra_drawn.zig");
const TellySeen = @import("TellySeen.zig");

const t = std.testing;
const Set = fight_form_zombie.Set;
const Room = Sorted.Buffers(view_form_zombie.max_sprites, view_form_zombie.max_ground);

fn armed(set: Set, facing: form_pack.Facing, level: u2) Game {
    var game = Game.init_plain();
    test_util.arena(&game, &.{}, &.{});
    game.player.form = .zombie;
    game.skilltree.put_track(.thorn, level);
    for (std.enums.values(Set)) |each| {
        game.skilltree.set_blade_level(fight_form_zombie.weapon_of(each), level);
    }
    game.player.zombie.held.set = set;
    game.player.dir = switch (facing) {
        .right => .right,
        .down => .down,
        .up => .up,
    };
    for (0..40) |_| game.step(.empty);
    return game;
}

fn seen_now(game: *const Game) HeldSeen {
    const feet = stored.stand(player_look.sprite_at(&game.player, 1));
    return .of(game, &game.player, feet, feet[1]);
}

const reach = 140;
/// the highest px of each column round his feet, px up
const Tops = [2 * reach]i32;

fn tops_of(game: *const Game) Tops {
    var tops: Tops = @splat(std.math.minInt(i32));
    var room: Room = .{};
    var sorted = room.sorted();
    const seen: HeldSeen = seen_now(game);
    const cam = [2]f32{ seen.feet[0] - 160, seen.feet[1] - 90 };
    seen.add_pictures(&sorted);
    seen.add_beside(&sorted, cam);
    seen.add_in_hand(&sorted, cam);
    for (sorted.items[0..sorted.n]) |*item| {
        const sprite = &item.s;
        const size: layout.Size = @bitCast(sprite.size);
        if (item.key == TellySeen.on_ground or size.unlit) continue;
        const x: i32 = @intFromFloat(@round(sprite.x - seen.feet[0]));
        const y: i32 = @intFromFloat(@round(sprite.y - seen.feet[1]));
        const own: layout.Cell = @bitCast(sprite.cell);
        if (layout.body_of(sprite.*)) |body| {
            var px: stored.Px = undefined;
            px.read(body, .{ 0, 0 });
            const wide = @as(i32, @intCast(px.tiles_wide)) * layout.tile_px;
            for (0..px.rows) |row| for (0..@intCast(wide)) |column| {
                const over: i32 = @intCast(column);
                const down: i32 = @intCast(row);
                if (px.at(px.left + over, px.top + down) == .clear) continue;
                put(&tops, x + if (own.flip) wide - 1 - over else over, -(y + down));
            };
        } else if (own.ty == base_run.ty and own.tx >= base_run.tx) {
            const long = own.tx - base_run.tx + 1;
            for (0..long) |along| {
                put(&tops, x + @as(i32, @intCast(along)), -(y + base_run.row));
            }
        }
    }
    return tops;
}

fn put(tops: *Tops, x: i32, up: i32) void {
    if (x < -reach or x >= reach) return;
    const top = &tops[@intCast(x + reach)];
    top.* = @max(top.*, up);
}

// its top: the columns that end near its highest px
fn measured(game: *const Game) bearing.Grip {
    const tops = tops_of(game);
    var highest: i32 = std.math.minInt(i32);
    for (tops) |top| highest = @max(highest, top);
    const near = 12;
    var from: i32 = reach;
    var to: i32 = -reach;
    for (tops, 0..) |top, nth| {
        if (top < highest - near) continue;
        const x = @as(i32, @intCast(nth)) - reach;
        from = @min(from, x);
        to = @max(to, x);
    }
    return .{ @intCast(from), @intCast(to), @intCast(highest) };
}

test "bearers drawn: they have hold of the top of each weapon, at every level, from every side" {
    var red = false;
    const most_off = 5;
    for (std.enums.values(Set)) |set| {
        if (set == .sword) continue;
        for (std.enums.values(form_pack.Facing)) |facing| {
            var own: [zombie_pack.levels]bearing.Grip = undefined;
            var off = false;
            for (&own, 1..) |*grip, level| {
                const game = armed(set, facing, @intCast(level));
                grip.* = measured(&game);
                const told = bearing.grip_of(set, facing, @intCast(level));
                inline for (0..3) |axis| {
                    off = off or @abs(@as(i32, grip[axis]) - told[axis]) > most_off;
                }
            }
            if (!off) continue;
            red = true;
            std.debug.print("GRIP .{t} .{t} = .{{", .{ set, facing });
            for (own) |grip| std.debug.print(" .{{ {d}, {d}, {d} }},", grip);
            std.debug.print(" }},\n", .{});
        }
    }
    try t.expect(!red);
}

test "bearers drawn: two at once in the air keep to their room, all of it over the ground" {
    const swap = test_util.press(.swap);
    var most: usize = 0;
    const Does = enum { stands, walks, strikes };
    for (std.enums.values(Set), 0..) |set, nth| for (std.enums.values(Does)) |does| {
        const facing: form_pack.Facing = @fromBackingInt(@intCast((nth + @backingInt(does)) % 3));
        var game = armed(set, facing, zombie_pack.levels);
        game.step(swap);
        for (0..bearing.fetched_ticks + 4) |tick| {
            var room: Room = .{};
            var sorted = room.sorted();
            const figure = player_look.sprite_at(&game.player, 1);
            const feet = stored.stand(figure);
            const cam = [2]f32{ feet[0] - 160, feet[1] - 90 };
            view_form_zombie.add_field(&sorted, &game);
            view_form_zombie.add(&sorted, &game, 1, figure, feet[1]);
            view_form_zombie.add_blade(&sorted, &game, 1, cam);
            try t.expect(sorted.n < sorted.items.len and sorted.n_ground < sorted.ground.len);
            most = @max(most, sorted.n);
            game.step(switch (does) {
                .stands => .empty,
                .walks => test_util.press(.left),
                .strikes => if (tick == 6) test_util.press(.attack) else .empty,
            });
        }
        try t.expect(game.bearers.carried_off() == null);
    };
    const as_measured = 2000;
    if (most > as_measured or most * 2 < as_measured) {
        std.debug.print("two in the air come to {d} sprites\n", .{most});
        return error.RunsMeasured;
    }
}

test "bearers drawn: a raised weapon is so much higher, its shade there only as it lands" {
    var game = armed(.casket, .right, 2);
    var shades: [2]usize = undefined;
    for (&shades, [_]f32{ 60, 10 }) |*count, up| {
        var room: Room = .{};
        var sorted = room.sorted();
        const seen: HeldSeen = seen_now(&game);
        const cam = [2]f32{ seen.feet[0] - 160, seen.feet[1] - 90 };
        seen.add_beside(&sorted, cam);
        const n = sorted.n;
        const was = room.items;
        bearers_drawn.raise(&sorted, .{ .n = 0, .n_ground = 0 }, .{ .back = 20, .up = up }, false);
        try t.expectEqual(n, sorted.n);
        for (was[0..n], sorted.items[0..n]) |before, now| {
            try t.expectEqual(before.s.y - up, now.s.y);
            try t.expectEqual(before.s.x - 20, now.s.x);
            try t.expectEqual(before.key, now.key);
        }
        count.* = sorted.n_ground;
    }
    try t.expectEqual(0, shades[0]);
    try t.expect(shades[1] > 0);
}

test "bearers drawn: by night the light of the candles comes with them and goes with them" {
    const lighting = @import("../../../world/lighting.zig");
    const night = lighting.sun(0);
    var game = armed(.gallows, .right, 2);
    const cam = [2]f32{ 0, 0 };
    var out: [8]layout.Light = undefined;
    game.step(test_util.press(.swap));
    const feet = stored.stand(player_look.sprite_at(&game.player, 1));
    var before: f32 = 0;
    for (0..bearing.comes_ticks) |_| {
        const n = candelabra_drawn.lights(&game, feet, night, cam, .{ 9999, 9999 }, &out);
        try t.expectEqual(1, n);
        // it flickers by a px and a half
        try t.expect(out[0].radius > before - 4);
        before = out[0].radius;
        game.step(.empty);
    }
    try t.expect(before > 30);
    try t.expectEqual(null, bearers_drawn.light(&game, night));
    for (0..bearing.fetched_ticks) |_| game.step(.empty);
    game.step(test_util.press(.swap));
    try t.expectEqual(0, candelabra_drawn.lights(&game, feet, night, cam, .{ 9999, 9999 }, &out));
    try t.expect(bearers_drawn.light(&game, night).?.radius > 25);
    try t.expectEqual(null, bearers_drawn.light(&game, lighting.sun(12)));
    for (0..30) |_| game.step(.empty);
    try t.expectEqual(null, bearers_drawn.light(&game, night));
}

test "bearers drawn: what they carry off hangs at rest and stays where he let go, as he strikes" {
    for (std.enums.values(Set)) |set| {
        if (set == .sword) continue;
        var games = [2]Game{ armed(set, .right, 2), armed(set, .right, 2) };
        var highest: [2][2]f32 = undefined;
        for (&games, 0..) |*game, strikes| {
            game.step(test_util.press(.swap));
            for (0..14) |tick| {
                const blow = strikes == 1 and tick == 1;
                game.step(if (blow) test_util.press(.attack) else .empty);
            }
            try t.expectEqual(strikes == 1, game.player.mode == .attack);
            var room: Room = .{};
            var sorted = room.sorted();
            bearers_drawn.add_fetched(&sorted, game, .{
                @round(game.bearers.carried_off().?.feet[0]) - 160,
                @round(game.bearers.carried_off().?.feet[1]) - 90,
            });
            try t.expect(sorted.n > bearing.birds);
            highest[strikes] = .{ 9999, 9999 };
            for (sorted.items[0..sorted.n]) |*item| {
                if (item.key == TellySeen.on_ground) continue;
                highest[strikes][0] = @min(highest[strikes][0], item.s.x);
                highest[strikes][1] = @min(highest[strikes][1], item.s.y);
            }
        }
        // its flames, its flies and its cable go on
        for (highest[0], highest[1]) |stands, strikes| try t.expect(@abs(stands - strikes) < 9);
    }
}
