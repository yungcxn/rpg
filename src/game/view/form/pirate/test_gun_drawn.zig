//! tests: the gun drawn: within its sprites, lit, blinking with him, its marks in their layers

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const Ground = @import("Ground.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const blink = @import("../../blink.zig");
const Marks = @import("../../../system/weapon/Gun/Marks.zig");
const fight_form_pirate_gun = @import("../../../fight/form/pirate/gun.zig");
const player_form_pirate = @import("../../../player/form/pirate.zig");
const view_form_pirate_gun = @import("gun.zig");
const test_util = @import("../../../system/test_util.zig");
const test_gun = @import("../../../system/weapon/test_gun.zig");
const test_wheel = @import("../../../system/weapon/test_wheel.zig");

test "gun: he blinks after a hit and what he holds with him" {
    const t = std.testing;
    var buffers: Sorted.Buffers(view_form_pirate_gun.max_sprites * 2, Ground.max_shades) = .{};
    var game = test_gun.gunner(2);
    test_gun.ticks(&game, .empty, 3);
    var drawn: [2]usize = undefined;
    for (&drawn, [2]u8{ 0, 4 }) |*n, cool| {
        game.vitals.hurt_cool = cool;
        try t.expectEqual(cool > 0, blink.off(&game));
        n.* = seen_now(&buffers, &game);
    }
    try t.expect(drawn[0] > 40 and drawn[1] * 4 < drawn[0]);
}

fn seen_now(buffers: anytype, game: *const Game) usize {
    const at = fixed.px_float(game.player.pos);
    var sorted = buffers.sorted();
    view_form_pirate_gun.add(&sorted, game, .{ .draw_t = 1 }, .{ at[0] - 160, at[1] - 90 });
    return sorted.n;
}

test "gun: every move and level to the right among foes, within its sprites" {
    try expect_room(.right);
}

test "gun: every move and level to the left among foes, within its sprites" {
    try expect_room(.left);
}

test "gun: every move and level down among foes, within its sprites" {
    try expect_room(.down);
}

test "gun: every move and level up among foes, within its sprites" {
    try expect_room(.up);
}

fn expect_room(dir: SheetStrip.Dir) !void {
    const t = std.testing;
    var buffers: Sorted.Buffers(view_form_pirate_gun.max_sprites * 3, Ground.max_shades) = .{};
    var most: usize = 0;
    for (1..4) |level| {
        var game = test_gun.gunner(@intCast(level));
        game.player.dir = dir;
        test_wheel.placed(&game, .crab, 4, .{ .{ 24, 0 }, .{ -24, 4 }, .{ 0, 20 }, .{ 0, -20 } });
        for (0..4) |i| game.mobs.hp[i] = 60_000;
        for (0..600) |tick| {
            // the chain tapped through, then dug in, a leap, the ride and its burst
            const pressed: @TypeOf(test_gun.heavy) = switch (tick) {
                0...259 => if (tick % 8 < 3) test_util.press(.attack) else .empty,
                260...359 => test_util.press(.attack),
                420...422, 500...569 => test_gun.heavy,
                else => .empty,
            };
            // a blow of theirs would throw him off before the burst is due
            for (0..4) |i| test_util.still(&game, i);
            test_gun.ticks(&game, pressed, 1);
            most = @max(most, seen_now(&buffers, &game));
        }
    }
    errdefer std.debug.print("most {d}\n", .{most});
    // up and down the field its fire is seen end on: half of what a side shows
    const room = view_form_pirate_gun.max_sprites;
    try t.expect(most <= room and most * 3 > room);
}

test "gun: only the third stage's burst whitens the screen, the butt holds it for two frames" {
    const t = std.testing;
    const Ride = fight_form_pirate_gun.Ride;
    // the hold is known for one after eight ticks
    const to_first = 8 + Ride.least + 2;
    const to_second = to_first + Ride.stage[1];
    const held = [_]usize{ 1, to_first, to_second, to_second + Ride.stage[2] };
    for (held, 0..) |down, stage| {
        var game = test_gun.gunner(3);
        test_wheel.placed(&game, .crab, 1, .{.{ 24, 0 }});
        game.mobs.hp[0] = 60_000;
        for (0..down) |_| {
            test_util.still(&game, 0);
            test_gun.ticks(&game, test_gun.heavy, 1);
        }
        var white = false;
        var stands_still: u8 = 0;
        for (0..60) |_| {
            test_gun.ticks(&game, .empty, 1);
            white = white or game.juice.impact > 0;
            stands_still = @max(stands_still, game.juice.hit_stop);
        }
        try t.expectEqual(stage == 3, white);
        const most: u8 = if (stage == 0) 4 else 2 * @as(u8, @intCast(stage)) + 1;
        try t.expect(stands_still > 0 and stands_still <= most);
    }
}

test "gun: his fires light the night about him, nothing by day" {
    const t = std.testing;
    const lighting = @import("../../../world/lighting.zig");
    var game = test_gun.gunner(3);
    var out: [layout.max_lights]layout.Light = undefined;
    const night = lighting.sun(23);
    try t.expectEqual(0, view_form_pirate_gun.lights(&game, night, &out));
    test_gun.ticks(&game, test_gun.heavy, 1);
    test_gun.ticks(&game, .empty, 27);
    try t.expectEqual(1, view_form_pirate_gun.lights(&game, night, &out));
    const feet = player_form_pirate.ground(game.player.pos);
    try t.expect(@abs(out[0].x - feet[0]) < out[0].radius);
    try t.expectEqual(0, view_form_pirate_gun.lights(&game, lighting.sun(12), &out));
    try t.expectEqual(0, view_form_pirate_gun.lights(&game, night, out[0..0]));
}

test "gun: a mark that lies flat takes no layer among what stands" {
    const t = std.testing;
    var buffers: Sorted.Buffers(view_form_pirate_gun.max_sprites, Ground.max_shades) = .{};
    var layer: Layer = undefined;
    var sorted = buffers.sorted();
    const game = test_gun.gunner(3);
    layer.begin(.{ 0, 0 });
    layer.pen().put(3, 3, .red);
    const seen: view_form_pirate_gun.Seen = .{
        .sorted = &sorted,
        .layer = &layer,
        .game = &game,
        .gun = &game.runs.gun,
        .player = &game.player,
        .ground = .of(&game, .{ 0, 0 }),
        .bodied = true,
        .held = null,
        .cam = .{ 0, 0 },
        .tick = 0,
    };
    for ([_]Marks.Mark{
        .{ .kind = .scorch, .at = .{ 0, 0 } },
        .{ .kind = .plough, .at = .{ 0, 0 } },
        .{ .kind = .scar, .at = .{ 0, 0 }, .level = 2 },
        .{ .kind = .furrow, .at = .{ 0, 0 }, .level = 3 },
    }) |mark| view_form_pirate_gun.standing(seen, &mark, 0);
    // a layer begun would have wiped the px
    layer.put(&sorted, 0);
    try t.expectEqual(1, sorted.n);
}

test "gun: what he holds is lit where he stands" {
    const t = std.testing;
    var buffers: Sorted.Buffers(view_form_pirate_gun.max_sprites, Ground.max_shades) = .{};
    var game = test_gun.gunner(3);
    const feet = player_form_pirate.ground(game.player.pos);
    const n = seen_now(&buffers, &game);
    var lit: usize = 0;
    for (buffers.items[0..n]) |item| {
        const size: layout.Size = @bitCast(item.s.size);
        const bottom = item.s.y + layout.tile_px;
        lit += @intFromBool(bottom - @as(f32, @floatFromInt(size.feet_up)) == feet[1]);
    }
    try t.expect(lit * 2 > n);
}
