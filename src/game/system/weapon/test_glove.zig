//! tests: the hands scroll's glove: reach, the combo's clap stacks, the double clap, the count

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const Glove = @import("Glove.zig");
const glove_path = @import("Glove/path.zig");
const EntityStatus = @import("../../entity/Status.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_class = @import("../../fight/class.zig");
const fight_weapon_glove = @import("../../fight/weapon/glove.zig");
const test_util = @import("../test_util.zig");
const overworld = @import("../../overworld.zig");
const EntityDummy = @import("../../entity/Dummy.zig");
const input_control = @import("../../input/control.zig");
const recipe = @import("recipe");

const t = std.testing;
const hp = 1000;

// the hands scroll in hand far left of the dummy, a grazer `dx` px right of the feet on their
// row, mana full
fn glove_at(dx: f32) Game {
    var game = Game.init_plain();
    test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{.grazer});
    game.mobs.n = 1;
    test_util.still(&game, 0);
    const dummy = engine_fixed.to_float(EntityDummy.feet(overworld.baked.dummy));
    test_util.feet_at(&game, dummy - @Vector(2, f32){ 3 * Glove.reach_x, 0 });
    const feet = engine_fixed.to_float(game.player.feet_middle());
    const shift = feet + @Vector(2, f32){ dx, 0 } - engine_fixed.to_float(game.mobs.feet(0));
    game.mobs.pos[0] += engine_fixed.from_floats(shift);
    game.mobs.hp[0] = hp;
    game.player.dir = .right;
    game.player.weapon = .glove;
    game.vitals.mana = @floatFromInt(game.skilltree.vessel);
    return game;
}

fn claps_of(game: *const Game) u3 {
    return game.statuses.stacks(EntityStatus.Carrier.mob(0), .clap);
}

fn run(game: *Game, ticks: usize) void {
    for (0..ticks) |_| game.step(.empty);
}

// steps until `done`, the world ticks it took (a hit stop's steps hold the world)
fn world_ticks_until(game: *Game, comptime done: fn (*const Game) bool) usize {
    var ticks: usize = 0;
    while (!done(game)) {
        if (game.juice.hit_stop == 0) ticks += 1;
        game.step(.empty);
        if (ticks > 1000) break;
    }
    return ticks;
}

fn full(game: *const Game) bool {
    return claps_of(game) == 3;
}

fn emptied(game: *const Game) bool {
    return claps_of(game) == 0;
}

test "glove: a key with nobody in reach spends no mana, the glove only shakes no and settles" {
    var game = glove_at(Glove.reach_x + 20);
    const mana = game.vitals.mana;
    for ([_]input_control.Action{ .attack, .heavy }) |key| {
        run(&game, 40);
        const rest = drawn(&game).?;
        game.step(test_util.press(key));
        try t.expect(game.player.mode != .attack);
        var widest: f32 = 0;
        for (0..20) |_| {
            widest = @max(widest, @abs(drawn(&game).?[0] - rest[0]));
            game.step(.empty);
        }
        try t.expect(widest >= 2);
        try t.expectEqual(rest[0], drawn(&game).?[0]);
    }
    try t.expectEqual(mana, game.vitals.mana);
    try t.expectEqual(hp, game.mobs.hp[0]);
}

test "glove: slap, slap back, flick land three hits from alternating sides, a full stack" {
    var game = glove_at(40);
    var sides: [3]f32 = undefined;
    var hits: usize = 0;
    var last = game.mobs.hp[0];
    for (0..3) |press| {
        game.step(test_util.press(.attack));
        for (0..40) |_| {
            game.step(.empty);
            if (game.mobs.hp[0] < last) {
                sides[hits] = game.runs.glove.side;
                hits += 1;
                last = game.mobs.hp[0];
            }
            if (hits > press and game.player.mode_ticks >= game.player.spec().chain_from) break;
        }
    }
    try t.expectEqual(3, hits);
    try t.expectEqual([3]f32{ -1, 1, -1 }, sides);
    try t.expect(game.runs.glove.act == .flick);
    try t.expectEqual(3, claps_of(&game));
    try t.expect(Glove.armed(&game.mobs, &game.statuses, 0));
}

fn place_of(game: *const Game) glove_path.Place {
    return game.runs.glove.place(.{
        .player = &game.player,
        .mobs = &game.mobs,
        .statuses = &game.statuses,
        .tick = game.tick,
    });
}

// the glove's palm on the screen (x, the ground's y less its height), null while it is unseen
fn drawn(game: *const Game) ?@Vector(2, f32) {
    const place = place_of(game);
    if (place.phase == .gone or place.phase == .hidden) return null;
    return .{ place.at[0], place.at[1] - place.at[2] };
}

// the farthest the glove moved in one tick since `last`, kept in `most`
fn moved(game: *const Game, last: *?@Vector(2, f32), most: *f32) void {
    const now = drawn(game);
    if (last.*) |before| if (now) |here| {
        most.* = @max(most.*, std.math.hypot(here[0] - before[0], here[1] - before[1]));
    };
    last.* = now;
}

test "glove: the combo, the flight home and the stomp never jump past the slam's step" {
    var game = glove_at(40);
    var last = drawn(&game);
    var most: f32 = 0;
    for (0..3) |_| {
        game.step(test_util.press(.attack));
        moved(&game, &last, &most);
        for (0..20) |_| {
            game.step(.empty);
            moved(&game, &last, &most);
        }
    }
    for (0..60) |_| {
        game.step(.empty);
        moved(&game, &last, &most);
    }
    try t.expect(game.runs.glove.act == .home);
    game.step(test_util.press(.heavy));
    for (0..60) |_| {
        game.step(.empty);
        moved(&game, &last, &most);
    }
    // the count: risen over the head, then the stomp sent from there
    const counted = fight_class.spec(.glove, .heavy).windup + fight_weapon_glove.charge.full - 6;
    for (0..counted) |_| {
        game.step(test_util.press(.heavy));
        moved(&game, &last, &most);
    }
    for (0..80) |_| {
        game.step(.empty);
        moved(&game, &last, &most);
    }
    // the mockup's own fastest frames (two ticks each): the swing 15 px, the stomp's slam 16 px;
    // a wrong start spot jumped 36 (send read the act it was overwriting)
    try t.expect(most > 0);
    try t.expect(most <= 16);
}

test "glove: a full stack takes no more, waits out its pin, then the double clap lands" {
    var game = glove_at(40);
    const scene = game.make_scene();
    const contact = fight_weapon_glove.slap_contact;
    for (0..2) |_| {
        game.runs.glove.send(scene, .slap, false);
        run(&game, contact + 10);
    }
    game.runs.glove.send(scene, .slap, false);
    try t.expectEqual(contact, world_ticks_until(&game, full));
    game.runs.glove.send(scene, .slap, false);
    const before = game.mobs.hp[0];
    run(&game, contact + 10);
    try t.expectEqual(3, claps_of(&game));
    try t.expect(game.mobs.hp[0] < before);

    const struck = game.mobs.hp[0];
    const waited = world_ticks_until(&game, emptied);
    try t.expect(waited + contact + 10 >= Glove.clap_wait - 1);
    try t.expect(waited + contact <= Glove.clap_wait);
    try t.expectEqual(struck, game.mobs.hp[0]);
    run(&game, Glove.clap_contact - 1);
    const before_clap = game.mobs.pos[0];
    // palms from both sides: squeezed where it stands, pushed nowhere
    run(&game, 1);
    // its contact shoots gold rays out of the mob
    try t.expect(game.parts.count(.ray) > 0);
    run(&game, 8);
    try t.expect(game.mobs.hp[0] < struck);
    try t.expectEqual(before_clap, game.mobs.pos[0]);
}

// the heavy key held `held` ticks (the mob taken out of the ring at tick `leave` when given), then
// let go
fn hold_heavy(game: *Game, held: usize, leave: ?usize) void {
    const key = test_util.press(.heavy);
    game.step(key);
    for (0..held) |tick| {
        if (leave == tick) game.mobs.pos[0][0] += engine_fixed.sub(3 * Glove.reach_x);
        game.step(key);
    }
    game.step(.empty);
}

test "glove: the count rises over the head, one finger up at count 1" {
    var game = glove_at(40);
    const key = test_util.press(.heavy);
    for (0..fight_weapon_glove.count_starts[1] - 2) |_| game.step(key);
    const place = place_of(&game);
    try t.expectEqual(glove_path.Phase.count, place.phase);
    try t.expectEqual(1, place.frame);
    const feet = engine_fixed.to_float(game.player.feet_middle());
    try t.expectApproxEqAbs(feet[0], place.at[0], 0.01);
    try t.expectApproxEqAbs(glove_path.head_height, place.at[2], 0.01);
}

test "glove: walking out of the ring mid count lets the stomp go by the count reached" {
    var game = glove_at(40);
    const left = fight_weapon_glove.count_starts[1] + 4;
    hold_heavy(&game, left + 4, left);
    try t.expectEqual(fight_combat.Move.heavy, game.player.move);
    try t.expect(game.runs.glove.act == .stomp);
    try t.expectEqual(2, game.runs.glove.count);
    try t.expectEqual(0, game.juice.hit_stop);
}

test "glove: a tapped heavy stomps at count 0, never at an earlier hold's count" {
    var game = glove_at(40);
    const windup = fight_class.spec(.glove, .heavy).windup;
    hold_heavy(&game, fight_weapon_glove.charge.full - 6, null);
    try t.expectEqual(2, game.runs.glove.count);
    run(&game, 90);
    hold_heavy(&game, 1, null);
    run(&game, windup);
    try t.expect(game.runs.glove.act == .stomp);
    try t.expectEqual(0, game.runs.glove.count);
}

test "glove: the full count freezes the world for the cut in, then the hand forms and lands" {
    var game = glove_at(40);
    const windup = fight_class.spec(.glove, .heavy).windup;
    hold_heavy(&game, windup + fight_weapon_glove.charge.full + 4, null);
    try t.expectEqual(fight_combat.Move.charged, game.player.move);
    try t.expect(game.runs.glove.cut_in);
    try t.expectEqual(Glove.cut_in_ticks - 1, game.juice.hit_stop);
    for (0..Glove.cut_in_ticks - 1) |_| {
        // the cut in's own hand falls; the world's glove and its puff stay unseen
        try t.expectEqual(glove_path.Phase.hidden, place_of(&game).phase);
        game.step(.empty);
    }
    try t.expectEqual(hp, game.mobs.hp[0]);
    // the world runs on: a cloud over the mob, the hand forms in it and falls
    game.step(.empty);
    try t.expect(!game.runs.glove.cut_in);
    try t.expectEqual(glove_path.Phase.form, place_of(&game).phase);
    run(&game, fight_weapon_glove.stomp_contact - 2);
    try t.expectEqual(hp, game.mobs.hp[0]);
    game.step(.empty);
    try t.expect(game.mobs.hp[0] < hp);
    try t.expectEqual(1, claps_of(&game));
}

// one step with `key`, every sound it fired added to `heard`
fn step_heard(game: *Game, key: input_control.Actions, heard: *std.EnumSet(recipe.Id)) void {
    game.step(key);
    for (game.sounds.slice()) |entry| heard.insert(entry.sound);
}

test "glove: every moment is heard: the no, darts, blows, stacks, the clap, the count, the cut in" {
    var heard: std.EnumSet(recipe.Id) = .empty;
    var nobody = glove_at(Glove.reach_x + 20);
    step_heard(&nobody, test_util.press(.attack), &heard);
    try t.expect(heard.contains(.glove_no));

    var game = glove_at(40);
    var last = game.mobs.hp[0];
    for (0..3) |press| {
        step_heard(&game, test_util.press(.attack), &heard);
        for (0..40) |_| {
            step_heard(&game, .empty, &heard);
            const struck = game.mobs.hp[0] < last;
            last = game.mobs.hp[0];
            // each blow is heard on its contact
            if (struck) try t.expect(game.sounds.contains(switch (press) {
                0 => .glove_slap,
                1 => .glove_slap_back,
                else => .glove_flick,
            }));
            if (press < 2 and struck) break;
        }
    }
    for (0..Glove.clap_wait + 40) |_| step_heard(&game, .empty, &heard);
    const key = test_util.press(.heavy);
    const windup = fight_class.spec(.glove, .heavy).windup;
    // a tapped heavy: the hand lifts and stomps at count 0
    var tapped = glove_at(40);
    step_heard(&tapped, key, &heard);
    for (0..60) |_| step_heard(&tapped, .empty, &heard);
    // the flick knocked it out of reach: the count on a fresh mob
    var counted = glove_at(40);
    for (0..windup + fight_weapon_glove.charge.full + 6) |_| step_heard(&counted, key, &heard);
    for (0..Glove.cut_in_ticks + 40) |_| step_heard(&counted, .empty, &heard);
    const moments = [_]recipe.Id{
        .glove_dart,    .glove_load,    .glove_flick,   .glove_glint, .glove_stack,
        .glove_armed,   .glove_clap_in, .glove_clap,    .glove_up,    .glove_count_1,
        .glove_count_2, .glove_count_3, .glove_cut_in,  .glove_form,  .glove_stomp_full,
        .glove_rubble,  .glove_lift,    .glove_stomp_0,
    };
    for (moments) |moment| {
        if (!heard.contains(moment)) std.debug.print("not heard: {t}\n", .{moment});
        try t.expect(heard.contains(moment));
    }
}

test "glove: a mob far across the map is out of the ring, its squares in range" {
    var game = glove_at(4000);
    try t.expect(Glove.nearest(&game.player, &game.mobs) == null);
}
