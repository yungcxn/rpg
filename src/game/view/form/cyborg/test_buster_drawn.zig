//! the cyborg's buster drawn in play: its sprites and lights, every key, level and facing

const std = @import("std");
const cull = @import("engine:cull.zig");
const palette = @import("palette");
const layout = @import("engine:shader/layout.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const entity_mob = @import("../../../entity/mob.zig");
const Beat = @import("../../../fight/form/cyborg/buster.zig").Beat;
const load = @import("../../../fight/form/cyborg/load.zig");
const input_control = @import("../../../input/control.zig");
const player_look = @import("../../../player/look.zig");
const test_util = @import("../../../system/test_util.zig");
const test_buster = @import("../../../system/weapon/test_buster.zig");
const test_wheel = @import("../../../system/weapon/test_wheel.zig");
const both_ways = @import("../../../art/form/cyborg/buster/both_ways.zig");
const rammed = @import("../../../art/form/cyborg/buster/rammed.zig");
const Layer = @import("../../fight/Layer.zig");
const turned_pen = @import("../../fight/turned_pen.zig");
const Air = @import("buster/Air.zig");
const Purse = @import("Purse.zig");
const view_form_cyborg_buster = @import("buster.zig");

// what he does with his keys, tick by tick
const Play = enum { heavy, missed, loads, taps };
const top_load = load.at[load.stages - 1];

fn keys_of(play: Play, game: *const Game, tick: usize) input_control.Actions {
    var keys: input_control.Actions = .empty;
    switch (play) {
        .heavy, .missed => {
            const player = &game.player;
            const jaw = if (player.mode == .attack) Beat.jaw_of(player.move) else null;
            const now = if (jaw) |k| player.mode_ticks + 1 == Beat.touches(k) else false;
            const third = jaw != null and jaw.? == 2;
            const lands = now and !(play == .missed and third);
            if (if (jaw == null) tick % 8 == 0 else lands) keys.insert(.heavy);
        },
        // full, then let go; again a middle one
        .loads => if (tick % 520 < top_load + 40 or tick % 520 > 360 and tick % 520 < 510) {
            keys.insert(.attack);
        },
        .taps => if (tick % 4 < 2) keys.insert(.attack),
    }
    return keys;
}

const Most = struct {
    sprites: usize = 0,
    /// sprites wanted past the most
    short: usize = 0,
    lights: usize = 0,
    /// lights that lift the grass by day
    raised: usize = 0,
    scene: [3]usize = .{ 0, 0, 0 },
};

fn played(dir: SheetStrip.Dir, level: u2, play: Play, foes: [6]entity_mob.Kind) !Most {
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(4096, 0) = .{};
    var most: Most = .{};
    var game: Game = Game.init();
    game.mobs.n = 0;
    game.player.form = .cyborg;
    game.skilltree.arms_undrawn = true;
    game.skilltree.set_blade_level(.buster, level);
    game.player.arms.held = .buster;
    game.player.dir = dir;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    const near: [6][2]i32 = .{
        .{ 40, 0 }, .{ 58, 0 }, .{ 44, 14 }, .{ 76, 0 }, .{ 90, 6 }, .{ 100, 0 },
    };
    test_wheel.placed(&game, .crab, 6, near);
    for (foes, 0..) |kind, i| game.mobs.kind[i] = kind;
    for (0..900) |tick| {
        for (0..6) |i| game.mobs.hp[i] = 10_000;
        game.vitals.stamina = 200;
        game.step(keys_of(play, &game, tick));
        const body = player_look.framed(&game.player, player_look.sprite_at(&game.player, 0));
        layer.begin(.{ body.x - 200, body.y - 120 });
        var sorted = buffers.sorted();
        var purse: Purse = .{
            .sorted = &sorted,
            .layer = &layer,
            .left = view_form_cyborg_buster.max_sprites,
        };
        view_form_cyborg_buster.draws(&purse, &game, body, cull.bottom(body));
        most.short = @max(most.short, purse.short);
        if (sorted.n > most.sprites) {
            most.sprites = sorted.n;
            most.scene = .{ tick, @backingInt(game.player.move), game.player.mode_ticks };
        }
        var out: [16]layout.Light = undefined;
        const lit = view_form_cyborg_buster.lights(&game, .{ 0.05, 0.05, 0.1 }, &out);
        most.lights = @max(most.lights, lit);
        // a warm light by day is a mesh of dots on the grass
        const day = view_form_cyborg_buster.lights(&game, .{ 1, 1, 1 }, &out);
        for (out[0..day]) |one| try std.testing.expectEqual(layout.raises, one.color);
        most.raised = @max(most.raised, day);
    }
    return most;
}

test "buster: every key, level and facing within its sprites, its shots and sphere side by side" {
    const t = std.testing;
    var most: usize = 0;
    var glowed: usize = 0;
    var shorts: usize = 0;
    for (std.enums.values(SheetStrip.Dir)) |dir| for (1..4) |level| {
        for (std.enums.values(Play)) |play| {
            const own = try played(dir, @intCast(level), play, @splat(.crab));
            errdefer std.debug.print("M {t} {d} {t} {any}\n", .{ dir, level, play, own });
            shorts += own.short;
            most = @max(most, own.sprites);
            glowed = @max(glowed, own.lights);
            // a tap and the small stages do not reach the grass
            const reaches = play == .heavy or play == .loads and level > 1;
            if (reaches) try t.expect(own.raised > 0);
        }
    };
    try t.expectEqual(0, shorts);
    try t.expect(most * 2 > view_form_cyborg_buster.max_sprites and glowed > 1);
}

// px of a ring's near side by how far they lie past the sphere's own ground
const Under = struct {
    floor: f64,
    px: *usize,

    pub fn put(under: Under, _: f64, y: f64, color: palette.Color) void {
        under.px.* += @intFromBool(color == .orange and @round(y) > under.floor + 2);
    }
    pub fn kept(_: Under, _: f64, _: f64, _: f64) bool {
        return true;
    }
    pub fn in_light(under: Under, _: []const palette.Color) Under {
        return under;
    }
};

test "buster: sent up his rings fly whole behind the sphere, its ground cuts none" {
    const at = [2]f64{ 100, 100 };
    var px: usize = 0;
    const pen: Under = .{ .floor = at[1] + Air.height, .px = &px };
    const To = both_ways.Of(Under, turned_pen.Turned(Under));
    rammed.flies(To{
        .pen = pen,
        .way = turned_pen.turned(pen, at, .up),
        .floor = at[1] + Air.height,
        .under = 1000,
        .ahead = .{ 0, -1 },
    }, .{ .at = at, .far = 80, .speed = 7, .age = 20, .rings = 3, .t = 20 });
    try std.testing.expect(px > 8);
}

// sprites and white ones of this frame
fn shown(game: *const Game) [2]usize {
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(4096, 0) = .{};
    const body = player_look.framed(&game.player, player_look.sprite_at(&game.player, 0));
    layer.begin(.{ body.x - 200, body.y - 120 });
    var sorted = buffers.sorted();
    view_form_cyborg_buster.add(&sorted, &layer, game, body, cull.bottom(body));
    var white: usize = 0;
    for (buffers.items[0..sorted.n]) |item| {
        const size: layout.Size = @bitCast(item.s.size);
        white += @intFromBool(size.tint == @backingInt(palette.Color.snow));
    }
    return .{ sorted.n, white };
}

test "buster: held full he is white as the stage begins, not after" {
    const t = std.testing;
    for (std.enums.values(SheetStrip.Dir)) |dir| for (1..4) |level| {
        var game = test_buster.armed(@intCast(level), dir);
        test_buster.wait(&game, test_util.press(.attack), load.top(@intCast(level)));
        var sums: [3][2]usize = @splat(.{ 0, 0 });
        for (&sums) |*sum| for (0..16) |_| {
            for (sum, shown(&game)) |*all, own| all.* += own;
            game.step(test_util.press(.attack));
        };
        if (level > 1) try t.expect(sums[2][1] < sums[0][1]);
    };
}

test "buster: the hand he shoots with again is dark while his old sphere slams" {
    const t = std.testing;
    var game = test_buster.armed(3, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 70, 0 }});
    const sphere = try test_buster.beats(&game, 3);
    test_buster.wait(&game, test_util.press(.attack), 30);
    while (game.player.move != .light1 or game.player.mode_ticks != 8) game.step(.empty);
    try t.expect(sphere.phase == .sticks and game.runs.buster.mine != null);
    const with = shown(&game);
    game.runs.buster.mine = null;
    try t.expectEqual(with, shown(&game));
}
