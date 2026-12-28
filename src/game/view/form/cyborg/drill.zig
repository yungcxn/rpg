//! the cyborg's drill as drawn on the world: the bit he bores with, his way below, what it leaves

const std = @import("std");
const daylight = @import("engine:daylight.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const Scratch = @import("../../../art/form/cyborg/Scratch.zig");
const player_look = @import("../../../player/look.zig");
const blink = @import("../../blink.zig");
const Purse = @import("Purse.zig");
const Bore = @import("drill/Bore.zig");
const Cover = @import("drill/Cover.zig");
const borne = @import("drill/borne.zig");
const scars = @import("drill/scars.zig");
const underground = @import("drill/underground.zig");

/// the most sprites a frame, what is past it is not drawn
pub const max_sprites = 1000;

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    if (!game.runs.drill.awake) return;
    var purse: Purse = .{ .sorted = sorted, .layer = layer, .left = max_sprites };
    draws(&purse, game, body, feet_key);
}

fn draws(purse: *Purse, game: *const Game, body: layout.Sprite, feet_key: f32) void {
    const state = &game.runs.drill;
    const player = &game.player;
    var scratch: Scratch = undefined;
    var cover: Cover = undefined;
    cover.begin();
    const feet = fixed.px_float(player.feet_middle());
    const bore: Bore = .{
        .game = game,
        .drill = state,
        .purse = purse,
        .scratch = &scratch,
        .cover = &cover,
        .body = body,
        .feet = .{ feet[0], feet[1] },
        .feet_key = feet_key,
        .dir = player.dir,
        .ticks = player.mode_ticks,
        .level = @min(player.gain, 2),
    };
    if (player.in_hand() == .drill and !blink.off(game)) borne.add(bore);
    underground.mound(bore);
    // what costs most first: the earth he bursts out of
    for ([_]bool{ true, false }) |bursts| for (&state.marks) |*mark| {
        const age = scars.frames_of(mark, game.tick) orelse continue;
        if ((mark.kind == .burst) == bursts) scars.draw(bore, mark, age);
    };
    underground.blade(bore);
    scars.flown(bore);
    underground.way(bore);
}

/// a foe thrown up, or up on the coils of its spin, whoever gave it
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    const drill = &game.runs.drill;
    const thrown = if (drill.awake) drill.height_of(i, game.tick) else 0;
    sprite.* = cell.off_ground(sprite.*, thrown + game.statuses.spin.whirls[i + 1].perch);
}

const threads_light = [3]u32{ 0xffb060, 0xff90b0, 0x90c0ff };

/// by night the heart of the bit and every blow; by day a warm light is a mesh of dots, so none:
/// the burst alone lifts the grass round it a step, at any hour
pub fn lights(game: *const Game, sun: [3]f32, out: []layout.Light) usize {
    const drill = &game.runs.drill;
    if (!drill.awake) return 0;
    var shines: Shines = .{ .out = out };
    const player = &game.player;
    if (player.mode == .attack and player.in_hand() == .drill) {
        const feet = fixed.px_float(player.feet_middle());
        const way = player.dir.ahead();
        const far = borne.shines_ahead(player);
        shines.one(.{ feet[0] + way[0] * far, feet[1] + way[1] * far }, .{
            .radius = pool_px,
            .color = daylight.by_night(threads_light[@min(player.gain, 2)], sun),
        });
    }
    for (&drill.marks) |*mark| {
        const age = scars.frames_of(mark, game.tick) orelse continue;
        const at = [2]f32{ mark.at[0], mark.ground };
        shines.one(at, .{
            .radius = scars.flash(mark, age),
            .color = daylight.by_night(threads_light[mark.level], sun),
        });
        if (mark.kind == .burst) shines.one(at, .{
            .radius = scars.lifts_grass(mark, age),
            .color = layout.raises,
        });
    }
    return shines.n;
}

// he stands in it
const pool_px = 38;
const least_px = 4;

const Shine = struct { radius: f32, color: u32 };

const Shines = struct {
    out: []layout.Light,
    n: usize = 0,

    fn one(shines: *Shines, at: [2]f32, how: Shine) void {
        if (how.color == 0 or how.radius < least_px or shines.n == shines.out.len) return;
        shines.out[shines.n] = .{
            .x = at[0],
            .y = at[1],
            .radius = how.radius,
            .color = how.color,
            .height = 10,
        };
        shines.n += 1;
    }
};

test "drill: every key, level and facing within its sprites, foes bored, passed and thrown" {
    const t = std.testing;
    const test_util = @import("../../../system/test_util.zig");
    const test_wheel = @import("../../../system/weapon/test_wheel.zig");
    const input_control = @import("../../../input/control.zig");
    const cull = @import("engine:cull.zig");
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(4096, 0) = .{};
    var most: usize = 0;
    var glowed: usize = 0;
    var short: usize = 0;
    var ticks: usize = 0;
    for (std.enums.values(SheetStrip.Dir)) |dir| for (1..4) |level| for (0..4) |keys_of| {
        var game: Game = Game.init();
        game.mobs.n = 0;
        game.player.form = .cyborg;
        game.skilltree.arms_undrawn = true;
        game.skilltree.put_arm_level(.drill, @intCast(level));
        game.player.arms.held = .drill;
        game.player.dir = dir;
        test_util.feet_at(&game, test_wheel.open_ground(&game));
        game.step(.empty);
        const near: [6][2]i32 = .{
            .{ 30, 0 }, .{ 34, 0 }, .{ 48, 0 }, .{ 54, 0 }, .{ 70, 0 }, .{ 88, 0 },
        };
        test_wheel.placed(&game, .crab, 6, near);
        for (0..360) |tick| {
            for (0..6) |i| game.mobs.hp[i] = 10_000;
            game.vitals.stamina = 200;
            var keys: input_control.Actions = .empty;
            switch (keys_of) {
                // the chain, the held bit and its last blow, the tap, the way below steered round
                0 => if (tick % 16 < 3) keys.insert(.attack),
                1 => if (tick % 150 < 90) keys.insert(.attack),
                2 => if (tick % 100 < 3) keys.insert(.heavy),
                else => if (tick % 180 < 110) {
                    keys.insert(.heavy);
                    const ways = [_]input_control.Action{ .right, .down, .left, .up };
                    if (tick % 180 > 30) keys.insert(ways[tick / 16 % 4]);
                },
            }
            game.step(keys);
            const placed = player_look.sprite_at(&game.player, 0);
            var body = player_look.framed(&game.player, placed);
            body.y -= game.player.hop_lift();
            layer.begin(.{ body.x - 200, body.y - 120 });
            var sorted = buffers.sorted();
            var purse: Purse = .{ .sorted = &sorted, .layer = &layer, .left = max_sprites };
            draws(&purse, &game, body, cull.bottom(placed));
            most = @max(most, sorted.n);
            short += @intFromBool(purse.short > 0);
            ticks += 1;
            var out: [16]layout.Light = undefined;
            glowed = @max(glowed, lights(&game, .{ 0.05, 0.05, 0.1 }, &out));
        }
    };
    errdefer std.debug.print("M most {d} short {d} of {d} lights {d}\n", .{
        most, short, ticks, glowed,
    });
    try t.expect(most * 2 > max_sprites);
    try t.expectEqual(0, short);
    try t.expect(glowed > 1);
}

test "drill: by day no light but the one that lifts the grass, by night he stands in his own" {
    const t = std.testing;
    const input_control = @import("../../../input/control.zig");
    const test_util = @import("../../../system/test_util.zig");
    const test_wheel = @import("../../../system/weapon/test_wheel.zig");
    var out: [16]layout.Light = undefined;
    for (1..4) |level| {
        var game: Game = Game.init();
        game.mobs.n = 0;
        game.player.form = .cyborg;
        game.skilltree.arms_undrawn = true;
        game.skilltree.put_arm_level(.drill, @intCast(level));
        game.player.arms.held = .drill;
        test_util.feet_at(&game, test_wheel.open_ground(&game));
        var lifted: usize = 0;
        for (0..150) |tick| {
            game.vitals.stamina = 200;
            // the way below, the leap, then the chain
            var keys: input_control.Actions = .empty;
            if (tick < 50) keys.insert(.heavy);
            if (tick > 115 and tick % 12 < 3) keys.insert(.attack);
            game.step(keys);
            for (out[0..lights(&game, .{ 1, 1, 1 }, &out)]) |one| {
                try t.expectEqual(layout.raises, one.color);
                lifted += 1;
            }
            const player = &game.player;
            if (player.mode != .attack) continue;
            const dark = out[0..lights(&game, .{ 0.05, 0.05, 0.1 }, &out)];
            errdefer std.debug.print("M {d} t{d} {t}\n", .{ level, tick, player.move });
            const feet = fixed.px_float(player.feet_middle());
            try t.expect(dark.len > 0);
            const thrusts = player.move == .light1 or player.move == .light2;
            const off = @abs(dark[0].x - feet[0]) + @abs(dark[0].y - feet[1]);
            try t.expect(off <= if (thrusts) @as(f32, 12) else 0.5);
            try t.expect(dark[0].radius >= 36 and dark[0].color != layout.raises);
        }
        try t.expect(lifted > 10);
    }
}

test "drill: by night the heart of the bit burns, its shell and the earth are as dark as the hour" {
    const t = std.testing;
    const test_util = @import("../../../system/test_util.zig");
    const test_wheel = @import("../../../system/weapon/test_wheel.zig");
    const cull = @import("engine:cull.zig");
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(2048, 0) = .{};
    for (std.enums.values(SheetStrip.Dir)) |dir| for (1..4) |level| {
        var game: Game = Game.init();
        game.mobs.n = 0;
        game.player.form = .cyborg;
        game.skilltree.arms_undrawn = true;
        game.skilltree.put_arm_level(.drill, @intCast(level));
        game.player.arms.held = .drill;
        game.player.dir = dir;
        test_util.feet_at(&game, test_wheel.open_ground(&game));
        for (0..12) |tick| game.step(if (tick == 0) test_util.press(.attack) else .empty);
        const placed = player_look.sprite_at(&game.player, 0);
        const body = player_look.framed(&game.player, placed);
        layer.begin(.{ body.x - 200, body.y - 120 });
        var sorted = buffers.sorted();
        add(&sorted, &layer, &game, body, cull.bottom(placed));
        var burns: usize = 0;
        for (sorted.items[0..sorted.n]) |item| {
            burns += @intFromBool(@as(layout.Size, @bitCast(item.s.size)).unlit);
        }
        errdefer std.debug.print("M {t} {d}: {d} of {d} burn\n", .{ dir, level, burns, sorted.n });
        try t.expect(burns > 10 and sorted.n - burns > 20);
    };
}

test "drill: crouched before the dive he holds the bit over the grass, all of it shows" {
    const t = std.testing;
    const test_util = @import("../../../system/test_util.zig");
    const test_wheel = @import("../../../system/weapon/test_wheel.zig");
    const drill_bit = @import("../../../art/form/cyborg/drill/bit.zig");
    const fight_form_cyborg_drill = @import("../../../fight/form/cyborg/drill.zig");
    const palette = @import("palette");
    const Tally = struct {
        n: usize = 0,
        pub fn put(tally: *@This(), _: f64, _: f64, _: palette.Color) void {
            tally.n += 1;
        }
    };
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(2048, 0) = .{};
    for ([_]SheetStrip.Dir{ .left, .right }) |dir| for (1..4) |level| {
        var game: Game = Game.init();
        game.mobs.n = 0;
        game.player.form = .cyborg;
        game.skilltree.arms_undrawn = true;
        game.skilltree.put_arm_level(.drill, @intCast(level));
        game.player.arms.held = .drill;
        game.player.dir = dir;
        test_util.feet_at(&game, test_wheel.open_ground(&game));
        for (0..fight_form_cyborg_drill.jumps) |tick| {
            game.step(if (tick == 0) test_util.press(.heavy) else .empty);
            const player = &game.player;
            const body = player_look.framed(player, player_look.sprite_at(player, 0));
            layer.begin(.{ body.x - 200, body.y - 120 });
            var sorted = buffers.sorted();
            var purse: Purse = .{ .sorted = &sorted, .layer = &layer, .left = max_sprites };
            var scratch: Scratch = undefined;
            var cover: Cover = undefined;
            cover.begin();
            const feet = fixed.px_float(player.feet_middle());
            const bore: Bore = .{
                .game = &game,
                .drill = &game.runs.drill,
                .purse = &purse,
                .scratch = &scratch,
                .cover = &cover,
                .body = body,
                .feet = .{ feet[0], feet[1] },
                .feet_key = 0,
                .dir = dir,
                .ticks = player.mode_ticks,
                .level = @min(player.gain, 2),
            };
            const grip = borne.grip_of(bore) orelse return error.NoBit;
            var drawn: [2]Tally = @splat(.{});
            for (&drawn, [_]f64{ 0, 40 }) |*tally, deeper| {
                var bit = grip.bit;
                bit.floor += deeper;
                drill_bit.draw(tally, bore.apart(bore.feet), grip.hand, bit);
            }
            errdefer std.debug.print("M {t} {d} t{d}\n", .{ dir, level, tick });
            try t.expect(drawn[1].n > 40);
            try t.expectEqual(drawn[1].n, drawn[0].n);
        }
    };
}
