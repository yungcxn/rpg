//! tests: the mecha in play: answered three in a row he is open, steel else, his end in pieces

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const Loose = @import("../../../entity/Loose.zig");
const entity_mob_mecha = @import("../../../entity/mob/mecha.zig");
const fight_mob_mecha = @import("mecha.zig");
const fight_hit = @import("../hit.zig");
const test_util = @import("../../test_util.zig");
const view_mob = @import("../../../view/mob.zig");
const t = std.testing;

const near = [2]i32{ 34, 0 };

fn field() Game {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.mecha});
    game.solid = .empty;
    game.mobs.state[0] = .chase;
    return game;
}

const Answer = enum { stands, parries, slips, leaves };

// a tick near him: when his cut comes the player is in his parry, at the start of his roll, or
// neither
fn step(game: *Game, how: Answer) void {
    const player = &game.player;
    test_util.feet_at(game, game.mobs.feet(0) + fixed.from_px(near));
    game.vitals.health = 100;
    const comes = game.mobs.lunging(0) or
        (game.mobs.state[0] == .own and game.mobs.timer[0] <= 1);
    player.set_mode(.idle);
    if (comes) switch (how) {
        .stands => {},
        .parries => {
            player.set_mode(.attack);
            player.move = .parry;
            player.mode_ticks = player.spec().windup;
        },
        .slips => {
            player.set_mode(.roll);
            player.mode_ticks = 4;
        },
        .leaves => {
            player.set_mode(.roll);
            player.mode_ticks = fight_mob_mecha.slip_ticks + 2;
        },
    };
    game.step(.empty);
}

fn blow(game: *Game, off: [2]i32) bool {
    const from = game.mobs.middle(0) + fixed.from_px(off);
    return fight_hit.hit_mob(game.make_scene(), 0, .light, 30, 0, from, .clank);
}

fn phase(game: *const Game) entity_mob_mecha.Phase {
    return entity_mob_mecha.phase_of(&game.mobs, 0);
}

test "each cut parried, or slipped by who has no parry, he opens; from behind one blow ends him" {
    for ([_]Answer{ .parries, .slips }) |how| {
        var game = field();
        if (how == .slips) game.player.form = .wolf;
        for (0..1500) |_| {
            if (phase(&game) == .vents) break;
            step(&game, how);
        } else return error.NeverOpens;
        const way = fixed.px(fixed.scale(game.mobs.face[0], fixed.sub(20)));
        try t.expect(!blow(&game, way));
        try t.expect(blow(&game, -way));
        try t.expect(!game.mobs.alive(0));
    }
}

test "who stands there, who rolls too soon, a man who only rolls: he never heats for good" {
    for ([_]Answer{ .stands, .leaves, .slips }) |how| {
        var game = field();
        var most: u2 = 0;
        for (0..1200) |_| {
            step(&game, how);
            most = @max(most, entity_mob_mecha.heat(&game.mobs, 0));
        }
        try t.expectEqual(0, most);
    }
}

test "blows on him: one goes in, the next meets crossed blades and is paid for" {
    var game = field();
    try t.expect(blow(&game, near));
    try t.expect(phase(&game) == .crossed);
    const hp = game.mobs.hp[0];
    try t.expect(!blow(&game, near));
    try t.expectEqual(hp, game.mobs.hp[0]);
    for (0..entity_mob_mecha.cut.windup + 2) |_| step(&game, .stands);
    try t.expect(game.vitals.health < 100);
}

test "four blades answered in a row: each is drawn where it met steel, and as he opens" {
    var game = field();
    game.mobs.hp[0] = 1;
    var fell: u32 = 0;
    var up: u8 = 0;
    for (0..1500) |_| {
        step(&game, .parries);
        const now = entity_mob_mecha.up(&game.mobs, 0);
        if (now < up) {
            const met = view_mob.sprite(&game, 0).cell;
            for (0..entity_mob_mecha.cut.windup) |_| step(&game, .parries);
            fell += @intFromBool(view_mob.sprite(&game, 0).cell != met);
        }
        up = now;
        if (phase(&game) == .vents) break;
    } else return error.NeverOpens;
    try t.expectEqual(entity_mob_mecha.most_blades, fell);
}

test "his end: he bursts, his pieces fly, his four blades come down round him and stay" {
    var game = field();
    entity_mob_mecha.opens(&game.mobs, 0);
    try t.expect(blow(&game, -fixed.px(fixed.scale(game.mobs.face[0], fixed.sub(20)))));
    test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(.{ 90, 0 }));
    for (0..entity_mob_mecha.row.death) |_| game.step(.empty);
    var lumps: usize = 0;
    var fallen: usize = 0;
    for (game.loose.kind[0..game.loose.n]) |kind| {
        lumps += @intFromBool(kind == .lump);
        fallen += @intFromBool(kind == .fallen);
    }
    try t.expectEqual(fight_mob_mecha.lumps, lumps);
    try t.expectEqual(entity_mob_mecha.most_blades, fallen);
    try t.expect(Loose.life.get(.fallen) > entity_mob_mecha.row.death);
}
