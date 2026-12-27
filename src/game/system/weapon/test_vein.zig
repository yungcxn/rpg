//! tests: the vampire's Veinleash: the lashes and their veins, the haul, the tear, the reel

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Status = @import("../../entity/Status.zig");
const entity_mob = @import("../../entity/mob.zig");
const input_control = @import("../../input/control.zig");
const Game = @import("../../Game.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_vampire_vein = @import("../../fight/form/vampire/vein.zig");
const test_util = @import("../test_util.zig");
const Vein = @import("Vein.zig");

const t = std.testing;

fn wounds(game: *const Game, i: usize) u3 {
    return game.statuses.stacks(Status.Carrier.mob(i), .wound);
}

fn veins(game: *const Game) usize {
    var n: usize = 0;
    for (game.runs.vein.roots) |root| n += @intFromBool(root.live);
    return n;
}

const Spot = struct { kind: entity_mob.Kind, at: @Vector(2, i32) };

// the vampire with the set at `level` on open ground facing right, still mobs of 1000 hp, their
// middles at px off his feet
fn leashed(level: u2, spots: []const Spot) Game {
    var game = Game.init_plain();
    var homes: [entity_mob.max][2]i32 = undefined;
    var kinds: [entity_mob.max]entity_mob.Kind = undefined;
    const feet = test_util.ground_run(&game, .{ .surface = .grass }, 12) +
        fixed.from_px(.{ 5 * 16, 0 });
    for (spots, 0..) |spot, i| {
        homes[i] = fixed.px(feet) + spot.at - @Vector(2, i32){ 16, 19 };
        kinds[i] = spot.kind;
    }
    test_util.arena(&game, homes[0..spots.len], kinds[0..spots.len]);
    for (0..spots.len) |i| {
        game.mobs.hp[i] = 1000;
        const at = feet + fixed.from_px(spots[i].at);
        game.mobs.pos[i] += at - game.mobs.middle(i);
        test_util.still(&game, i);
    }
    game.player.form = .vampire;
    game.skilltree.set_blade_level(.vein, level);
    game.player.sets = .{ .set = .veinleash, .levels = game.skilltree.vampire_sets() };
    test_util.feet_at(&game, feet);
    game.player.dir = .right;
    return game;
}

fn run(game: *Game, actions: input_control.Actions, ticks: usize) void {
    for (0..ticks) |_| {
        game.step(actions);
        tame(game);
    }
}

// a mob back on its feet stands still again, it never fights back
fn tame(game: *Game) void {
    const free = [_]entity_mob.State{ .patrol, .alert, .chase, .windup, .lunge };
    for (0..game.mobs.n) |i| {
        const stirs = std.mem.indexOfScalar(entity_mob.State, &free, game.mobs.state[i]) != null;
        if (stirs) test_util.still(game, i);
    }
}

// a press, then `ticks` with nothing held
fn tap(game: *Game, action: input_control.Action, ticks: usize) void {
    game.step(test_util.press(action));
    run(game, .empty, ticks);
}

const small: Spot = .{ .kind = .grazer, .at = .{ 48, 0 } };
const big: Spot = .{ .kind = test_util.big, .at = .{ 48, 0 } };

test "vein: the first lash roots a dead vein, the second cuts: it wakes and pumps blood home" {
    var game = leashed(1, &.{small});
    try t.expectEqual(combat.Weapon.vein, game.player.fighter());
    game.vitals.health = 40;
    tap(&game, .attack, 22);
    try t.expectEqual(@as(usize, 1), veins(&game));
    try t.expect(!game.runs.vein.roots[0].pumps and wounds(&game, 0) == 0);
    const after_one = game.mobs.hp[0];
    try t.expect(after_one < 1000);
    tap(&game, .attack, 20);
    try t.expectEqual(@as(usize, 1), veins(&game));
    try t.expectEqual(@as(u3, 1), wounds(&game, 0));
    try t.expect(game.runs.vein.roots[0].pumps);
    const drained = game.mobs.hp[0];
    run(&game, .empty, 230);
    try t.expect(game.mobs.hp[0] < drained);
    try t.expect(game.vitals.health > 40);
    try t.expect(game.runs.vein.pumped > 0 or game.player.blood.stacks > 0);
}

test "vein: a dead vein drains nothing and feeds nothing, and dries up in its time" {
    var game = leashed(1, &.{small});
    game.vitals.health = 40;
    tap(&game, .attack, 22);
    const hp = game.mobs.hp[0];
    run(&game, .empty, 300);
    try t.expectEqual(hp, game.mobs.hp[0]);
    try t.expectEqual(@as(u16, 40), game.vitals.health);
    try t.expectEqual(@as(usize, 1), veins(&game));
    run(&game, .empty, 80);
    try t.expectEqual(@as(usize, 0), veins(&game));
}

test "vein: more wounds pump faster" {
    var drained: [2]u16 = undefined;
    for (&drained, [_]usize{ 1, 3 }) |*out, cuts| {
        var game = leashed(1, &.{small});
        tap(&game, .attack, 22);
        _ = game.statuses.inflict(0, .wound, 3, cuts);
        const hp = game.mobs.hp[0];
        run(&game, .empty, 240);
        out.* = hp - game.mobs.hp[0];
    }
    try t.expect(drained[1] > drained[0] and drained[0] > 0);
}

test "vein: the lash is a fixed arc: past it or behind him it cracks in the air" {
    const spots = [_]@Vector(2, i32){ .{ 90, 0 }, .{ -40, 0 }, .{ 48, 40 } };
    for (spots) |at| {
        var game = leashed(1, &.{.{ .kind = .grazer, .at = at }});
        tap(&game, .attack, 26);
        try t.expectEqual(@as(u16, 1000), game.mobs.hp[0]);
        try t.expectEqual(@as(usize, 0), veins(&game));
        try t.expect(game.runs.vein.crack.live and !game.runs.vein.crack.hit);
    }
}

test "vein: the second lash sweeps a fan the first one misses, never behind him" {
    var game = leashed(1, &.{ .{ .kind = .grazer, .at = .{ 34, 34 } }, .{
        .kind = .grazer,
        .at = .{ -34, 10 },
    } });
    tap(&game, .attack, 22);
    try t.expectEqual(@as(u16, 1000), game.mobs.hp[0]);
    tap(&game, .attack, 30);
    try t.expect(game.mobs.hp[0] < 1000 and wounds(&game, 0) == 1);
    try t.expectEqual(@as(u16, 1000), game.mobs.hp[1]);
}

test "vein: the lash keeps four veins out, the oldest makes room; a level holds them longer" {
    var spots: [5]Spot = undefined;
    for (&spots, 0..) |*spot, k| spot.* =
        .{ .kind = .grazer, .at = .{ 24 + 8 * @as(i32, @intCast(k)), 0 } };
    var game = leashed(1, &spots);
    tap(&game, .attack, 22);
    try t.expectEqual(@as(usize, Vein.few), veins(&game));
    var far: [2]u16 = undefined;
    for (&far, [_]u2{ 1, 3 }) |*left, level| {
        var one = leashed(level, &.{small});
        tap(&one, .attack, 14);
        left.* = one.runs.vein.roots[0].left;
    }
    try t.expectEqual(@as(u16, 120), far[1] - far[0]);
}

test "vein: it holds as he walks and snaps past its length, and when its mob dies" {
    var game = leashed(1, &.{small});
    tap(&game, .attack, 40);
    run(&game, test_util.press(.left), 30);
    try t.expectEqual(@as(usize, 1), veins(&game));
    var snapped = false;
    for (0..80) |_| {
        game.step(test_util.press(.left));
        snapped = snapped or game.sounds.contains(.vamp_vein_snap);
    }
    try t.expect(snapped and veins(&game) == 0);

    var dying = leashed(1, &.{small});
    tap(&dying, .attack, 22);
    dying.mobs.hp[0] = 1;
    dying.mobs.shield[0].heat();
    _ = dying.statuses.inflict(0, .wound, 3, 3);
    run(&dying, .empty, 90);
    try t.expect(!dying.mobs.alive(0));
    try t.expectEqual(@as(usize, 0), veins(&dying));
}

test "vein: the heavy hauls every veined light mob up and slams it: area damage, a print" {
    var game = leashed(1, &.{ small, .{ .kind = .crab, .at = .{ 36, 16 } } });
    tap(&game, .attack, 40);
    try t.expectEqual(@as(usize, 1), veins(&game));
    const before = [2]u16{ game.mobs.hp[0], game.mobs.hp[1] };
    const stamina = game.vitals.stamina;
    const mana = game.vitals.mana;
    game.step(test_util.press(.heavy));
    try t.expectEqual(combat.Move.reel, game.player.move);
    var most: f32 = 0;
    for (0..fight_form_vampire_vein.haul_land + 24) |_| {
        game.step(.empty);
        if (game.runs.vein.hauled(0)) |haul| most = @max(most, haul.lift);
    }
    try t.expect(most >= 24 and most < 30);
    try t.expect(before[0] - game.mobs.hp[0] >= 26);
    try t.expect(before[1] > game.mobs.hp[1]);
    try t.expect(game.runs.vein.prints.items[0].live);
    try t.expect(game.vitals.stamina < stamina and game.vitals.mana >= mana);
    // broad as it is the crab goes up too, only a banger or another big one is torn
    try t.expect(Vein.lifts(&game.mobs, 1) and !Vein.lifts(&leashed(1, &.{big}).mobs, 0));
    // the vein stays
    try t.expectEqual(@as(usize, 1), veins(&game));
    const ahead = game.mobs.middle(0) - game.player.feet_middle();
    try t.expect(ahead[0] > 0 and ahead[0] < fixed.sub(60));
}

test "vein: the heavy tears the vein out of a heavy mob, a stack home a wound, up to three" {
    var lost: [2]u16 = undefined;
    for (&lost, [_]usize{ 0, 3 }) |*out, cuts| {
        var game = leashed(1, &.{big});
        tap(&game, .attack, 30);
        try t.expectEqual(@as(usize, 1), veins(&game));
        _ = game.statuses.inflict(0, .wound, 3, cuts);
        const hp = game.mobs.hp[0];
        game.player.blood = .{};
        game.step(test_util.press(.heavy));
        try t.expectEqual(combat.Move.leap, game.player.move);
        run(&game, .empty, fight_form_vampire_vein.tear_rip + 60);
        out.* = hp - game.mobs.hp[0];
        try t.expectEqual(@as(usize, 0), veins(&game));
        try t.expectEqual(@as(u3, @intCast(cuts)), game.player.blood.stacks);
        try t.expectEqual(cuts > 0, wounds(&game, 0) > 0);
    }
    try t.expect(lost[0] >= 30 and lost[1] >= lost[0] + 20);
}

test "vein: one press answers light and heavy mobs at once" {
    var game = leashed(1, &.{ small, .{ .kind = test_util.big, .at = .{ 54, 4 } } });
    tap(&game, .attack, 30);
    try t.expectEqual(@as(usize, 2), veins(&game));
    game.step(test_util.press(.heavy));
    var hauled = false;
    for (0..90) |_| {
        game.step(.empty);
        hauled = hauled or game.runs.vein.hauled(0) != null;
        try t.expect(game.runs.vein.hauled(1) == null);
    }
    try t.expect(hauled and game.runs.vein.prints.items[0].live);
    try t.expectEqual(@as(usize, 1), veins(&game));
}

test "vein: cut in the haul the mob drops with no slam, its lift gone; no vein is lost" {
    for ([_]enum { hit, morph, respawn }{ .hit, .morph, .respawn }) |how| {
        var game = leashed(1, &.{small});
        tap(&game, .attack, 40);
        tap(&game, .heavy, fight_form_vampire_vein.haul_top);
        try t.expect(game.runs.vein.hauled(0) != null);
        switch (how) {
            .hit => {
                game.player.set_mode(.idle);
                game.player.knock = fixed.from_px(.{ -2, 0 });
            },
            .morph => {
                game.player.set_mode(.morph);
                game.player.morph_to = .human;
            },
            .respawn => game.runs.vein.reset(test_util.context(&game)),
        }
        run(&game, .empty, 20);
        try t.expect(game.runs.vein.hauled(0) == null);
        try t.expect(!game.runs.vein.prints.items[0].live);
        try t.expectEqual(@as(usize, if (how == .hit) 1 else 0), veins(&game));
    }
}

test "vein: a swap of sets lets every vein go; a mob dead midway falls and lands nothing" {
    var game = leashed(1, &.{small});
    tap(&game, .attack, 40);
    game.player.sets.set = .slash_drink;
    game.step(.empty);
    try t.expectEqual(@as(usize, 0), veins(&game));
    try t.expect(game.runs.vein.breaks.items[0].at.live);

    var dies = leashed(1, &.{small});
    tap(&dies, .attack, 40);
    tap(&dies, .heavy, fight_form_vampire_vein.haul_top);
    dies.mobs.hp[0] = 0;
    dies.mobs.fall(0);
    run(&dies, .empty, 40);
    try t.expect(dies.runs.vein.hauled(0) == null);
    try t.expect(!dies.runs.vein.prints.items[0].live);
}

test "vein: with no vein out the heavy is the reel: a tap's ring strikes, roots and drags near" {
    var game = leashed(1, &.{ .{ .kind = .grazer, .at = .{ -40, 0 } }, .{
        .kind = .grazer,
        .at = .{ 80, 0 },
    } });
    const mana = game.vitals.mana;
    tap(&game, .heavy, 70);
    try t.expect(game.mobs.hp[0] < 1000 and game.mobs.hp[1] == 1000);
    try t.expectEqual(@as(usize, 1), veins(&game));
    const way = game.mobs.middle(0) - game.player.feet_middle();
    try t.expect(way[0] < 0 and way[0] > -fixed.sub(36));
    try t.expect(game.vitals.mana >= mana);
}

// the heavy held `ticks`, let go, its end seen
fn reeled(level: u2, ticks: usize) Game {
    var game = leashed(level, &.{ .{ .kind = .grazer, .at = .{ 80, 0 } }, .{
        .kind = .grazer,
        .at = .{ -60, 0 },
    } });
    run(&game, test_util.press(.heavy), ticks);
    run(&game, .empty, 50);
    return game;
}

test "vein: the charge reaches as far as its stage, a level opens each; too early is nothing" {
    const early = reeled(3, 30);
    try t.expectEqual(@as(usize, 0), veins(&early));
    try t.expect(early.runs.vein.slack.live and !early.runs.vein.ring.live);
    const full = fight_form_vampire_vein.stage_ticks[2] + 4;
    const lost = struct {
        fn of(game: *const Game) [2]bool {
            return .{ game.mobs.hp[0] < 1000, game.mobs.hp[1] < 1000 };
        }
    }.of;
    try t.expectEqual([2]bool{ false, true }, lost(&reeled(1, full)));
    try t.expectEqual([2]bool{ true, true }, lost(&reeled(3, full)));
    const third = reeled(3, full);
    try t.expectEqual(@as(u3, 2), wounds(&third, 0));
    try t.expect(third.player.blood.stacks >= 1);
}

test "vein: a hold with no mana for its ring falls back to the tap; level 3 closes the dark" {
    var dry = leashed(1, &.{small});
    dry.vitals.mana = 0;
    run(&dry, test_util.press(.heavy), 60);
    try t.expect(dry.player.move != .charge);
    var game = leashed(3, &.{});
    run(&game, test_util.press(.heavy), fight_form_vampire_vein.stage_ticks[2] + 4);
    try t.expectEqual(@as(f32, 1), game.juice.focus.strength);
    const mana = game.vitals.mana;
    run(&game, .empty, 4);
    try t.expect(game.vitals.mana < mana);
    run(&game, .empty, 30);
    try t.expectEqual(@as(f32, 0), game.juice.focus.strength);
    var second = leashed(2, &.{});
    run(&second, test_util.press(.heavy), fight_form_vampire_vein.stage_ticks[2] + 4);
    try t.expectEqual(@as(f32, 0), second.juice.focus.strength);
}

test "vein: a haul against a wall slams where the wall stops the mob, none in it" {
    var game = leashed(1, &.{small});
    tap(&game, .attack, 40);
    const feet = fixed.px(game.player.feet_middle());
    const game_overworld = @import("../../overworld.zig");
    game.solid.set(game_overworld.tile_index(feet + @Vector(2, i32){ 32, 0 }));
    tap(&game, .heavy, 70);
    const world_grid = @import("../../world/grid.zig");
    try t.expect(world_grid.Tiles.first_solid_in(&game.solid, game.mobs.base_of(0)) == null);
    try t.expect(game.runs.vein.prints.items[0].live);
}

test "vein: with no mob at all every move runs to its end" {
    for ([_]input_control.Action{ .attack, .heavy }) |action| {
        for ([_]usize{ 1, 20, 70, 120 }) |held| {
            var game = leashed(3, &.{});
            run(&game, test_util.press(action), held);
            run(&game, .empty, 80);
            try t.expect(game.player.mode == .idle);
            try t.expectEqual(@as(usize, 0), veins(&game));
        }
    }
}

test "vein: level 2 lashes further and its veins beat faster" {
    var struck: [2]bool = undefined;
    for (&struck, [_]u2{ 1, 2 }) |*hit, level| {
        var game = leashed(level, &.{.{ .kind = .grazer, .at = .{ 78, 0 } }});
        tap(&game, .attack, 20);
        hit.* = game.mobs.hp[0] < 1000;
    }
    try t.expectEqual([2]bool{ false, true }, struck);
    for (1..4) |cuts| {
        const wounded: u3 = @intCast(cuts);
        try t.expect(Vein.pulse_every(wounded, 1) < Vein.pulse_every(wounded, 0));
    }
}

test "vein: level 3's full reel veins every mob in its ring, a shorter one only a few" {
    var spots: [7]Spot = undefined;
    for (&spots, 0..) |*spot, k| {
        const x: i32 = if (k % 2 == 0) 40 else -40;
        spot.* = .{ .kind = .grazer, .at = .{ x, 5 * @as(i32, @intCast(k)) - 20 } };
    }
    for ([_]u2{ 2, 3 }, [_]usize{ Vein.few, spots.len }) |level, rooted| {
        var game = leashed(level, &spots);
        run(&game, test_util.press(.heavy), fight_form_vampire_vein.stage_ticks[2] + 4);
        run(&game, .empty, 24);
        try t.expectEqual(rooted, veins(&game));
        game.step(test_util.press(.heavy));
        run(&game, .empty, 24);
        tap(&game, .heavy, 80);
        try t.expect(game.runs.vein.prints.items[0].live);
    }
}

test "vein: its look draws every move at every level within its sprites, some of it always seen" {
    const view_form_vampire_vein = @import("../../view/form/vampire/vein.zig");
    const Layer = @import("../../view/fight/Layer.zig");
    const Sorted = @import("engine:Sorted.zig");
    const player_look = @import("../../player/look.zig");
    var buffers: Sorted.Buffers(view_form_vampire_vein.max_sprites * 2, 0) = .{};
    var layer: Layer = .{};
    var spots: [entity_mob.max]Spot = undefined;
    for (&spots, 0..) |*spot, k| {
        const near: i32 = @intCast(k);
        spot.* = .{
            .kind = if (k % 5 == 4) test_util.big else .grazer,
            .at = .{ if (k % 2 == 0) 30 + 3 * near else -30 - 3 * near, 5 * near - 38 },
        };
    }
    var worst: usize = 0;
    for ([_]usize{ 4, entity_mob.max }, [_]u2{ 1, 3 }) |crowd, level| {
        for (std.enums.values(@FieldType(@import("../../Player.zig"), "dir"))) |dir| {
            var game = leashed(level, spots[0..crowd]);
            game.player.dir = dir;
            const script = [_]struct { input_control.Action, usize, usize }{
                .{ .attack, 1, 22 }, .{ .attack, 1, 40 }, .{ .heavy, 1, 90 },
                .{ .heavy, 1, 60 },  .{ .heavy, 1, 90 },  .{ .heavy, 94, 60 },
                .{ .attack, 1, 22 }, .{ .attack, 1, 40 }, .{ .heavy, 1, 90 },
            };
            for (script) |move| for (0..move[1] + move[2]) |tick| {
                game.step(if (tick < move[1]) test_util.press(move[0]) else .empty);
                tame(&game);
                const body = player_look.drawn(&game.player, player_look.sprite(&game.player));
                const feet = fixed.to_float(game.player.feet_middle());
                layer.begin(.{ feet[0] - 160, feet[1] - 90 });
                var sorted = buffers.sorted();
                view_form_vampire_vein.add(&sorted, &layer, &game, body, 0);
                worst = @max(worst, sorted.n);
            };
        }
    }
    try t.expect(worst > 100 and worst <= view_form_vampire_vein.max_sprites);
}
