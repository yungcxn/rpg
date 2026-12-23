//! tests: the vampire's Shadow: the jaws, the held pool, the crescent, the abyss, every cut short

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const combat = @import("../../fight/combat.zig");
const Game = @import("../../Game.zig");
const Status = @import("../../entity/Status.zig");
const Shadow = @import("Shadow.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const fight_form_vampire_shadow = @import("../../fight/form/vampire/shadow.zig");
const input_control = @import("../../input/control.zig");
const health = @import("../../player/health.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const recipe = @import("recipe");
const test_util = @import("../test_util.zig");

const t = std.testing;
const hp = 1000;

// the vampire with the set at `level`, still crabs of 1000 hp `ats` px ahead (x, y off the first)
fn shadowed(level: u2, ats: []const [2]i32) Game {
    var game = Game.init_plain();
    game.player.form = .vampire;
    game.skilltree.set_blade_level(.shadow, level);
    game.player.sets = .{ .set = .shadow, .levels = game.skilltree.vampire_sets() };
    _ = test_util.mob_target(&game, if (ats.len > 0) ats[0][0] else 40);
    game.vitals.mana = health.in_parts(game.skilltree.vessel);
    game.mobs.n = @intCast(ats.len);
    for (ats, 0..) |at, i| {
        game.mobs.kind[i] = game.mobs.kind[0];
        game.mobs.hp[i] = hp;
        game.mobs.poise[i] = game.mobs.row(i).poise;
        test_util.still(&game, i);
        const off = @Vector(2, i32){ at[0] - ats[0][0], at[1] - ats[0][1] };
        game.mobs.pos[i] = game.mobs.pos[0] + fixed.from_px(off);
        game.mobs.home[i] = game.mobs.pos[i];
    }
    game.step(.empty);
    return game;
}

fn wounds(game: *const Game, i: usize) u3 {
    return game.statuses.stacks(Status.Carrier.mob(i), .wound);
}

fn run(game: *Game, actions: input_control.Actions, ticks: usize) void {
    for (0..ticks) |_| game.step(actions);
}

fn stamina(game: *const Game) u32 {
    return game.vitals.stamina / health.part;
}

fn mana(game: *const Game) u32 {
    return game.vitals.mana / health.part;
}

test "shadow: a tap runs his shadow on to the first mob: bitten once, wounded, held a while" {
    var game = shadowed(1, &.{ .{ 70, 0 }, .{ 90, 0 } });
    const before = stamina(&game);
    const full = mana(&game);
    const at = game.mobs.pos[0];
    game.step(test_util.press(.attack));
    run(&game, .empty, 32);
    try t.expectEqual(@as(u16, hp - 9), game.mobs.hp[0]);
    try t.expectEqual(@as(u16, hp), game.mobs.hp[1]);
    try t.expectEqual(@as(u3, 1), wounds(&game, 0));
    try t.expectEqual(at, game.mobs.pos[0]);
    try t.expect(stamina(&game) < before);
    try t.expectEqual(full, mana(&game));
    try t.expectEqual(@as(u3, 0), game.player.blood.stacks);
}

test "shadow: the jaws run straight, never steered: only what stands in their lane is bitten" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        const wide: i32 = @intFromFloat(Shadow.jaw_halves[level - 1][1]);
        for ([_]i32{ wide - 2, -(wide - 2), wide + 3, -(wide + 3) }) |off| {
            var game = shadowed(level, &.{ .{ 60, 0 }, .{ 30, 40 } });
            const ground = Shadow.ground_of(&game.mobs, 0)[1];
            const feet = Shadow.feet_of(&game.player)[1];
            game.mobs.pos[0][1] += fixed.from_float(feet - ground) + fixed.from_px(.{ 0, off })[1];
            game.step(test_util.press(.attack));
            run(&game, .empty, 40);
            try t.expectEqual(@abs(off) < wide, game.mobs.hp[0] < hp);
            try t.expectEqual(@as(u16, hp), game.mobs.hp[1]);
        }
    }
}

test "shadow: the jaws reach further by level and end there" {
    for ([_]u2{ 1, 2, 3 }, [_]i32{ 88, 102, 116 }) |level, reach| {
        for ([_]i32{ reach, reach + 30 }) |dx| {
            var game = shadowed(level, &.{.{ dx, 0 }});
            game.solid = .empty;
            game.step(test_util.press(.attack));
            run(&game, .empty, 40);
            try t.expectEqual(dx == reach, game.mobs.hp[0] < hp);
        }
    }
}

test "shadow: its chain bites again and again, a tucked crab too: from below no shell turns it" {
    var game = shadowed(2, &.{.{ 60, 0 }});
    for (0..4) |_| {
        game.step(test_util.press(.attack));
        run(&game, .empty, 40);
        game.mobs.state[0] = .guard;
        game.mobs.timer[0] = 600;
    }
    try t.expectEqual(@as(u16, hp - 4 * 10), game.mobs.hp[0]);
    try t.expectEqual(@as(u3, 3), wounds(&game, 0));
}

test "shadow: with no mob ahead the jaw snaps on a spot, what stands behind him is left alone" {
    var game = shadowed(1, &.{.{ 40, 0 }});
    game.player.dir = .left;
    game.step(test_util.press(.attack));
    var snapped = false;
    for (0..40) |_| {
        game.step(.empty);
        snapped = snapped or game.sounds.contains(.vamp_shadow_jaw);
    }
    try t.expect(snapped);
    try t.expectEqual(@as(u16, hp), game.mobs.hp[0]);
}

fn hold(game: *Game, action: input_control.Action, ticks: usize) void {
    run(game, test_util.press(action), ticks);
}

test "shadow: held the pool sinks a mob a level, holds them still, bites for mana, lets go" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = shadowed(level, &.{ .{ 50, 0 }, .{ 58, 10 }, .{ 66, 2 } });
        const full = mana(&game);
        hold(&game, .attack, 40);
        const at = [_]@Vector(2, i32){ game.mobs.pos[0], game.mobs.pos[1], game.mobs.pos[2] };
        hold(&game, .attack, 100);
        try t.expectEqual(combat.Move.channel, game.player.move);
        var held: usize = 0;
        for (0..3) |i| {
            const bitten = game.mobs.hp[i] < hp;
            held += @intFromBool(bitten);
            if (bitten) {
                try t.expectEqual(at[i], game.mobs.pos[i]);
                try t.expect(wounds(&game, i) > 0);
                try t.expect(hp - game.mobs.hp[i] >= 3 * 5 and hp - game.mobs.hp[i] <= 6 * 6);
            }
        }
        try t.expectEqual(@as(usize, level), held);
        try t.expect(mana(&game) < full);
        // past a bite's hit stop
        run(&game, .empty, 8);
        try t.expectEqual(combat.Move.channeled, game.player.move);
        run(&game, .empty, 40);
        for (game.runs.shadow.pools) |pool| try t.expect(!pool.live);
        try t.expect(game.player.mode == .idle);
    }
}

test "shadow: the held pool runs his mana dry and ends by itself; a mob felled in it lets it on" {
    var game = shadowed(1, &.{ .{ 50, 0 }, .{ 70, 0 } });
    game.vitals.mana = health.in_parts(2);
    game.mobs.shield[0].heat();
    hold(&game, .attack, 60);
    try t.expect(!game.mobs.alive(0));
    var second = false;
    for (0..60) |_| {
        game.step(test_util.press(.attack));
        second = second or game.runs.shadow.pools[0].mob == 1;
    }
    try t.expect(second);
    for (0..240) |_| game.step(test_util.press(.attack));
    try t.expect(game.player.move != .channel or game.player.mode != .attack);
}

// px ahead the crescent of a hold of `held` ticks flies, the hp it takes a crab `dx` px ahead
fn thrown(level: u2, held: usize, dx: i32) struct { taken: u16, stage: u8, mana: u32 } {
    var game = shadowed(level, &.{.{ dx, 0 }});
    const full = mana(&game);
    hold(&game, .heavy, held);
    var stage: u8 = 0;
    for (0..90) |_| {
        game.step(.empty);
        for (game.runs.shadow.crescents) |crescent| {
            if (crescent.live) stage = crescent.stage;
        }
    }
    return .{ .taken = hp - game.mobs.hp[0], .stage = stage, .mana = full - mana(&game) };
}

test "shadow: the crescent grows with the hold: its stage, range and damage, the third at level 2" {
    const near = thrown(1, 1, 60);
    const held = thrown(1, fight_form_vampire_shadow.stages[0] + 2, 60);
    const capped = thrown(1, fight_form_vampire_shadow.full + 10, 60);
    const deeper = thrown(2, fight_form_vampire_shadow.stages[1] + 2, 60);
    try t.expectEqual([4]u8{ 0, 1, 1, 2 }, .{ near.stage, held.stage, capped.stage, deeper.stage });
    try t.expect(near.taken > 0 and near.taken < held.taken and held.taken < deeper.taken);
    try t.expectEqual(held.taken, capped.taken);
    try t.expect(near.mana > 0 and near.mana <= 6);
    const far = 128;
    try t.expectEqual(@as(u16, 0), thrown(1, 1, far).taken);
    try t.expect(thrown(1, fight_form_vampire_shadow.stages[0] + 2, far).taken > 0);
}

test "shadow: the crescent passes through every mob in its lane once, none beside it" {
    var game = shadowed(1, &.{ .{ 50, 0 }, .{ 80, 0 }, .{ 110, 0 }, .{ 80, 70 } });
    hold(&game, .heavy, fight_form_vampire_shadow.stages[0] + 2);
    run(&game, .empty, 90);
    for (0..3) |i| try t.expectEqual(@as(u16, hp - 24), game.mobs.hp[i]);
    try t.expectEqual(@as(u16, hp), game.mobs.hp[3]);
    try t.expectEqual(@as(u3, 1), wounds(&game, 0));
}

test "shadow: no mana no crescent, the bar told" {
    var game = shadowed(1, &.{.{ 50, 0 }});
    game.vitals.mana = 0;
    game.step(test_util.press(.heavy));
    try t.expect(game.player.mode != .attack);
}

const Dived = struct {
    gone: usize = 0,
    // he moved, px, the dir he faces
    moved: i32 = 0,
    hurt: bool = false,
};

// the abyss held full and let go, hits rained on him all the way
fn dive(game: *Game) Dived {
    var out: Dived = .{};
    hold(game, .heavy, fight_form_vampire_shadow.full + 3);
    const from = game.player.feet_middle();
    game.vitals.health = game.skilltree.max_health;
    game.step(.empty);
    while (game.player.mode == .attack and game.player.move == .finisher) {
        out.gone += @intFromBool(game.player.niche.gone);
        const hits_in = game.vitals.health;
        if (game.player.invulnerable()) {} else game.mob_hit(10, from);
        out.hurt = out.hurt or game.vitals.health < hits_in;
        game.step(.empty);
    }
    const moved = game.player.feet_middle() - from;
    const along = fixed.px(moved * game.player.dir.way());
    out.moved = along[0] + along[1];
    return out;
}

test "shadow: the abyss: gone, unhurt, down on its spot, all in the splash struck once, none out" {
    for ([_]SheetStrip.Dir{ .right, .down, .up, .left }) |dir| {
        var game = shadowed(3, &.{ .{ 80, 0 }, .{ 100, 6 }, .{ -40, 0 }, .{ 40, 0 } });
        const feet = game.player.feet_middle();
        const way = dir.way();
        const offs = [_][2]i32{ .{ 80, 0 }, .{ 92, 0 }, .{ 130, 0 }, .{ 40, 0 } };
        for (offs, 0..) |off, i| {
            const to = feet + fixed.from_px(.{ way[0] * off[0], way[1] * off[0] });
            game.mobs.pos[i] += to - game.mobs.feet(i);
        }
        game.player.dir = dir;
        game.solid = .empty;
        const full = mana(&game);
        const seen = dive(&game);
        try t.expect(!seen.hurt);
        try t.expectEqual(@as(i32, 80), seen.moved);
        const under = fight_form_vampire_shadow.abyss.stood - fight_form_vampire_shadow.abyss.dive;
        try t.expect(seen.gone >= under);
        // thrown they may slam into another
        for (0..2) |i| {
            const taken = hp - game.mobs.hp[i];
            try t.expect(taken >= 72 and taken <= 72 + 2 * 18);
        }
        try t.expectEqual(@as(u16, hp), game.mobs.hp[2]);
        try t.expectEqual(@as(u16, hp), game.mobs.hp[3]);
        try t.expect(full - mana(&game) >= fight_form_vampire_shadow.abyss.mana - 3);
        try t.expectEqual(@as(u3, 0), game.player.blood.stacks);
        try t.expect(!game.player.niche.gone);
        run(&game, .empty, Shadow.abyss_ticks);
        try t.expect(!game.runs.shadow.abyss.live);
        try t.expectEqual(@as(f32, 0), game.juice.focus.strength);
        try t.expectEqual((@import("../../fx/Focus.zig"){}).clear, game.juice.focus.clear);
    }
}

test "shadow: before a wall or the map's edge the leap comes down short of it, on open ground" {
    for ([_]i32{ 1, 2, 4 }) |tiles| {
        var game = shadowed(3, &.{.{ 200, 0 }});
        const from = fixed.px(game.player.feet_middle());
        const wall = (@divFloor(from[0], layout.tile_px) + tiles) * layout.tile_px;
        for (0..5) |k| {
            const y = from[1] + (@as(i32, @intCast(k)) - 2) * layout.tile_px;
            const tile = @import("../../overworld.zig").tile_index(.{ wall, y });
            game.solid.set(tile);
        }
        _ = dive(&game);
        const box = game.player.feet();
        try t.expect(box[0] + box[2] <= wall);
        try t.expect(wall - box[0] - box[2] <= 1);
    }
    var edge = shadowed(3, &.{});
    edge.solid = .empty;
    edge.player.place(fixed.from_px(.{ 6, 400 }));
    edge.player.dir = .left;
    _ = dive(&edge);
    try t.expect(fixed.px(edge.player.pos)[0] >= -8);
}

test "shadow: short of its mana, or of level 3, the full hold is the crescent, never the abyss" {
    for ([_]u2{ 2, 3 }) |level| {
        var game = shadowed(level, &.{.{ 60, 0 }});
        if (level == 3) game.vitals.mana = health.in_parts(10);
        hold(&game, .heavy, fight_form_vampire_shadow.full + 3);
        game.step(.empty);
        try t.expectEqual(combat.Move.charged, game.player.move);
        try t.expectEqual(@as(f32, 0), game.juice.focus.strength);
    }
}

test "shadow: a hit cuts the wings and the hold short: no crescent, no pool left" {
    for ([_]input_control.Action{ .heavy, .attack }) |action| {
        var game = shadowed(3, &.{.{ 50, 0 }});
        hold(&game, action, 50);
        game.mob_hit(10, game.player.feet_middle() - fixed.from_px(.{ 8, 0 }));
        run(&game, .empty, 40);
        for (game.runs.shadow.crescents) |crescent| try t.expect(!crescent.live);
        for (game.runs.shadow.pools) |pool| try t.expect(!pool.live);
        try t.expectEqual(@as(f32, 0), game.juice.focus.strength);
    }
}

test "shadow: a roll out of the stroke lets the crescent fly on; a set swap leaves it cutting too" {
    for ([_]input_control.Action{ .roll, .swap }) |out| {
        var game = shadowed(2, &.{.{ 120, 0 }});
        hold(&game, .heavy, fight_form_vampire_shadow.stages[1] + 2);
        run(&game, .empty, fight_form_vampire_shadow.thrown_after + 11);
        if (out == .swap) game.player.set_mode(.idle);
        game.step(test_util.press(out));
        run(&game, .empty, 60);
        try t.expect(game.mobs.hp[0] < hp);
    }
}

test "shadow: a respawn or the change back leaves nothing of it" {
    for ([_]bool{ false, true }) |changes| {
        var game = shadowed(3, &.{.{ 80, 0 }});
        hold(&game, .heavy, fight_form_vampire_shadow.full + 3);
        run(&game, .empty, 24);
        if (changes) {
            game.player.form = .human;
            game.step(.empty);
        } else game.respawn();
        const shadow = &game.runs.shadow;
        try t.expect(!shadow.abyss.live and !shadow.widened);
        for (shadow.jaws) |jaw| try t.expect(!jaw.live);
        for (shadow.crescents) |crescent| try t.expect(!crescent.live);
        try t.expectEqual(@as(u16, hp), game.mobs.hp[0]);
    }
}

test "shadow: the crescent breaks on what blocks sight" {
    const built = &@import("../../overworld.zig").built;
    var game = shadowed(2, &.{});
    // the first open tile with cover five tiles to its right
    const w = @import("../../world/grid.zig").w;
    const spot = for (0..built.surface.len - 6) |i| {
        if (i % w > w - 7 or i / w < 3) continue;
        var open = true;
        for (i..i + 5) |k| open = open and !built.cover.isSet(k) and !game.solid.isSet(k);
        if (open and built.cover.isSet(i + 5)) break i;
    } else return error.NoCover;
    const at = @Vector(2, i32){ @intCast(spot % w), @intCast(spot / w) };
    test_util.feet_at(&game, fixed.from_px(at * @as(@Vector(2, i32), @splat(16)) +
        @Vector(2, i32){ 4, 8 }));
    game.player.dir = .right;
    hold(&game, .heavy, fight_form_vampire_shadow.stages[1] + 2);
    var ends: f32 = 100;
    for (0..60) |_| {
        game.step(.empty);
        for (game.runs.shadow.crescents) |crescent| {
            if (crescent.live) ends = @min(ends, crescent.ends);
        }
    }
    try t.expect(ends < Shadow.stages[2].frames - 4);
}

test "shadow: what it fells throws no balls, and is burst by it" {
    for ([_]input_control.Action{ .attack, .heavy }) |action| {
        var game = shadowed(1, &.{.{ 50, 0 }});
        game.mobs.shield[0].heat();
        game.step(test_util.press(action));
        var burst = false;
        for (0..90) |_| {
            game.step(.empty);
            for (game.runs.shadow.marks) |mark| burst = burst or (mark.live and mark.felled);
            for ([_]particle_kind.Id{ .oil, .scrap }) |ball| {
                try t.expectEqual(@as(usize, 0), game.parts.count(ball));
            }
        }
        try t.expect(burst and !game.mobs.alive(0));
    }
}

test "shadow: every move is heard, each blow once" {
    var game = shadowed(3, &.{ .{ 44, 0 }, .{ 84, 0 } });
    game.step(test_util.press(.attack));
    var heard = test_util.heard_over(&game, .empty, 60);
    for ([_]recipe.Id{ .vamp_shadow_run, .vamp_shadow_jaw, .vamp_shadow_bite }) |sound| {
        try t.expectEqual(@as(u32, 1), heard.get(sound));
    }
    const charge = fight_form_vampire_shadow.full + 2;
    heard = test_util.heard_over(&game, test_util.press(.heavy), charge);
    try t.expectEqual(@as(u32, 1), heard.get(.vamp_shadow_unfurl));
    try t.expectEqual(@as(u32, 2), heard.get(.vamp_shadow_stage));
    try t.expectEqual(@as(u32, 1), heard.get(.vamp_shadow_full));
    heard = test_util.heard_over(&game, .empty, 80);
    for ([_]recipe.Id{
        .vamp_shadow_dive, .vamp_shadow_leap, .vamp_shadow_clap, .vamp_shadow_slap,
        .vamp_shadow_rise,
    }) |sound| try t.expectEqual(@as(u32, 1), heard.get(sound));
    try t.expectEqual(@as(u32, 0), heard.get(.vamp_shadow_crescent));
}
