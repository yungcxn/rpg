//! tests: Boulderhead: the drag, the knock, the crush, the crack

const Boulderhead = @import("Boulderhead.zig");
const engine_fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const Knocks = @import("Knocks.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_class = @import("../../fight/class.zig");
const fight_weapon_boulderhead = @import("../../fight/weapon/boulderhead.zig");
const recipe = @import("recipe");
const std = @import("std");
const test_util = @import("../test_util.zig");
const overworld = @import("../../overworld.zig");

const t = std.testing;

// Boulderhead in hand on open ground, mob 0 `dx` px right of the player, facing left at it
fn boulderhead_at(game: *Game, dx: f32) void {
    game.solid = @splat(false);
    _ = test_util.mob_target(game, dx);
    game.player.weapon = .boulderhead;
    game.mobs.hp[0] = 2000;
    game.mobs.face[0] = .{ -engine_fixed.one, 0 };
}

fn run(game: *Game, ticks: usize) void {
    for (0..ticks) |_| game.step(.empty);
}

// a row of wall tiles just above mob 0's base, the gap under a tile
fn wall_above(game: *Game) void {
    const base = engine_fixed.box_to_float(game.mobs.base_of(0));
    const row = @floor(base[1] / engine_shader_layout.tile_px) - 1;
    for ([_]f32{ -1, 0, 1, 2 }) |k| {
        const x = base[0] + k * engine_shader_layout.tile_px;
        game.solid[overworld.tile_index(.{ x, row * engine_shader_layout.tile_px })] = true;
    }
}

// steps until the swing is over; true when mob 0 stood open on some tick
fn swing_opens(game: *Game) bool {
    game.step(test_util.press(.attack));
    var opened = false;
    for (0..40) |_| {
        game.step(.empty);
        opened = opened or game.mobs.open(0);
    }
    return opened;
}

// steps `ticks` empty ticks; true when `sound` played on one of them
fn heard(game: *Game, ticks: usize, sound: recipe.Id) bool {
    var played = false;
    for (0..ticks) |_| {
        game.step(.empty);
        played = played or game.sounds.contains(sound);
    }
    return played;
}

test "boulderhead: the forehand swing throws a mob sideways and drags the player with it" {
    var game = Game.init_plain();
    boulderhead_at(&game, 30);
    const at = engine_fixed.to_float(game.mobs.middle(0));
    const feet = engine_fixed.to_float(game.player.feet_middle());
    game.step(test_util.press(.attack));
    run(&game, 40);
    try t.expect(game.mobs.hp[0] < 2000);
    const moved = engine_fixed.to_float(game.mobs.middle(0)) - at;
    try t.expect(moved[1] < -10 and @abs(moved[1]) > @abs(moved[0]));
    const half_drag = engine_fixed.float_of(fight_weapon_boulderhead.drag) / 2;
    try t.expect(engine_fixed.to_float(game.player.feet_middle())[1] < feet[1] - half_drag);
}

test "boulderhead: a mob thrown into a wall takes the slam and stands open" {
    var hit_only = Game.init_plain();
    boulderhead_at(&hit_only, 30);
    var walled = Game.init_plain();
    boulderhead_at(&walled, 30);
    wall_above(&walled);
    _ = swing_opens(&hit_only);
    walled.step(test_util.press(.attack));
    var opened = false;
    var crunched = false;
    for (0..40) |_| {
        walled.step(.empty);
        opened = opened or walled.mobs.open(0);
        crunched = crunched or walled.sounds.contains(.wall_slam);
    }
    try t.expect(opened and crunched);
    const slam = Knocks.slam_harm(fight_class.spec(.boulderhead, .light1).damage);
    try t.expectEqual(hit_only.mobs.hp[0] - slam, walled.mobs.hp[0]);
}

test "boulderhead: the crush shoves a mob near its impact outward, unhurt outside the blow" {
    var game = Game.init_plain();
    boulderhead_at(&game, 60);
    const spec = fight_class.spec(.boulderhead, .heavy);
    const reach: f32 = @floatFromInt(spec.reach);
    const impact_x = engine_fixed.to_float(game.player.feet_middle())[0] + reach;
    const crush_edge = impact_x + engine_fixed.float_of(fight_weapon_boulderhead.crush_radius) - 4;
    const shift = crush_edge - engine_fixed.to_float(game.mobs.middle(0))[0];
    game.mobs.pos[0][0] += engine_fixed.from_float(shift);
    const at = engine_fixed.to_float(game.mobs.middle(0));
    game.step(test_util.press(.heavy));
    try t.expect(heard(&game, spec.total() + 10, .boulderhead_crush_land));
    try t.expectEqual(@as(u16, 2000), game.mobs.hp[0]);
    try t.expect(engine_fixed.to_float(game.mobs.middle(0))[0] > at[0] + 8);
}

test "boulderhead: the drop's crack topples what stands on its line ahead, not beside it" {
    var game = Game.init_plain();
    boulderhead_at(&game, 56);
    game.mobs.n = 2;
    game.mobs.pos[1] = game.mobs.pos[0] + engine_fixed.from_px(.{ 0, 40 });
    test_util.still(&game, 1);
    game.mobs.hp[1] = 2000;
    for (0..fight_combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
    try t.expect(heard(&game, 61, .boulderhead_quake));
    try t.expect(game.mobs.hp[0] < 2000);
    try t.expect(game.mobs.state[0] == .open or game.mobs.state[0] == .flipped);
    try t.expectEqual(@as(u16, 2000), game.mobs.hp[1]);
    try t.expect(game.runs.boulderhead.crack == null);
    try t.expect(game.parts.count(.crack) > 0 and game.parts.count(.crack_up) > 0);
}

test "boulderhead: the crack stops at a wall: a mob past it stands" {
    var game = Game.init_plain();
    boulderhead_at(&game, 56);
    test_util.wall_by(&game, .{ -1, 0 }, 1);
    for (0..fight_combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
    game.step(.empty);
    run(&game, 60);
    try t.expectEqual(@as(u16, 2000), game.mobs.hp[0]);
}

test "boulderhead: the crack runs up to a wall's foot a step short of it, heaves, is heard" {
    var game = Game.init_plain();
    game.solid = @splat(false);
    game.mobs.n = 0;
    const tile = engine_shader_layout.tile_px;
    const at = engine_fixed.from_px(.{ 21 * tile - 3, 20 * tile + 8 });
    game.solid[overworld.tile_index(.{ 21 * tile, 20 * tile + 8 })] = true;
    game.runs.boulderhead.crack = .{
        .at = at,
        .way = .{ engine_fixed.one, 0 },
        .damage = 10,
        .gain = 0,
        .poise = 0,
        .struck = .empty,
        .level = 0,
    };
    game.runs.boulderhead.run_crack(game.make_scene());
    try t.expect(game.parts.count(.crack) > 0 and game.parts.count(.clod) > 0);
    try t.expect(game.sounds.contains(.boulderhead_crack_wall));
    try t.expectEqual(fight_weapon_boulderhead.crack_run, game.runs.boulderhead.crack.?.run);
}

test "boulderhead: the drop raises spikes along the crack from short of the stone, gone after" {
    var game = Game.init_plain();
    boulderhead_at(&game, 90);
    game.mobs.n = 0;
    for (0..fight_combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
    run(&game, 20);
    var up: usize = 0;
    var nearest = std.math.floatMax(f32);
    const feet = engine_fixed.to_float(game.player.feet_middle());
    for (game.runs.boulderhead.spikes.items) |spike| if (spike.up()) {
        up += 1;
        const at = engine_fixed.to_float(spike.at);
        nearest = @min(nearest, at[0] - feet[0]);
        const side = engine_fixed.float_of(fight_weapon_boulderhead.spike_side);
        try t.expect(@abs(at[1] - feet[1]) <= side + 1);
    };
    try t.expect(up >= 9);
    const spec = fight_class.spec(.boulderhead, .charged);
    const reach: f32 = @floatFromInt(spec.reach);
    const crack_from = reach - engine_fixed.float_of(fight_weapon_boulderhead.crack_back);
    const first = engine_fixed.float_of(fight_weapon_boulderhead.spike_first);
    try t.expect(nearest < crack_from + first + 1);
    run(&game, Boulderhead.spike_life + 1);
    for (game.runs.boulderhead.spikes.items) |sunk| try t.expect(!sunk.up());
}

test "boulderhead: Millstone roll throws a mob on the line aside, then is reeled back" {
    for ([_]u2{ 3, 1 }) |level| {
        var game = Game.init_plain();
        boulderhead_at(&game, 70);
        game.skilltree.set_blade_level(.boulderhead, level);
        const at = engine_fixed.to_float(game.mobs.middle(0));
        for (0..fight_combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
        game.step(.empty);
        const rolled = game.runs.boulderhead.roll != null;
        try t.expectEqual(level == 3, rolled);
        var moved: f32 = 0;
        for (0..40) |_| {
            game.step(.empty);
            moved = @max(moved, @abs(engine_fixed.to_float(game.mobs.middle(0))[1] - at[1]));
        }
        try t.expect(game.runs.boulderhead.roll == null);
        if (rolled) try t.expect(moved > 8);
        try t.expect(!game.runs.boulderhead.rolling(&game.player));
    }
}

test "boulderhead: dying while the millstone rolls leaves no stone or rope behind" {
    var game = Game.init_plain();
    boulderhead_at(&game, 90);
    game.mobs.n = 0;
    game.skilltree.set_blade_level(.boulderhead, 3);
    for (0..fight_combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
    var ticks: usize = 0;
    while (!game.runs.boulderhead.rolling(
        &game.player,
    ) and ticks < 40) : (ticks += 1) game.step(.empty);
    try t.expect(game.runs.boulderhead.rolling(&game.player));
    game.player.weapon = .hedgecutter;
    try t.expect(!game.runs.boulderhead.rolling(&game.player));
    game.hurt(game.vitals.health, game.player.feet_middle());
    try t.expect(game.runs.boulderhead.roll == null);
}
