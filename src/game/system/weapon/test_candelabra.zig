//! tests: the candelabra felled, swept, torn up, on a big one, pushed, rammed, its wax drawn up

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const Input = @import("../../input/control.zig").Actions;
const fight_form_zombie_candelabra = @import("../../fight/form/zombie/candelabra.zig");
const Candelabra = @import("Candelabra.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;
const plenty = 1000;
const own = fight_form_zombie_candelabra;

fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = plenty;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.candelabra, level);
    game.player.zombie.held.set = .candelabra;
    waits(&game, .empty, 4);
    return game;
}

fn waits(game: *Game, input: Input, ticks: usize) void {
    for (0..ticks) |_| {
        // he lives through whatever they do meanwhile, and is never out of breath
        game.vitals.health = 200;
        game.vitals.stamina = 200;
        game.step(input);
    }
}

// a blow that lands holds his move for some ticks
fn till(game: *Game, tick: u32) void {
    for (0..300) |_| {
        if (game.player.mode_ticks >= tick) return;
        waits(game, .empty, 1);
    }
}

// pressing light until the next one runs
fn goes_on(game: *Game) void {
    const was = game.player.move;
    for (0..200) |_| {
        if (game.player.move != was) return;
        game.step(test_util.press(.attack));
        waits(game, .empty, 1);
    }
}

// mob 0 with its feet `px` ahead of his
fn puts(game: *Game, px: i32) void {
    const way = game.player.dir.way() * @as(@Vector(2, i32), @splat(px * fixed.one));
    const off = game.mobs.feet(0) - game.mobs.pos[0];
    game.mobs.pos[0] = game.player.feet_middle() + way - off;
}

fn lost(game: *const Game) u16 {
    return plenty - game.mobs.hp[0];
}

fn beds(run: *const Candelabra) usize {
    var out: usize = 0;
    for (&run.fires.beds) |*bed| out += @intFromBool(bed.live());
    return out;
}

test "candelabra: it falls on who stands ahead, sets him and the grass alight, burns shorter" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = facing(level, 44);
        const run = &game.runs.candelabra;
        try t.expectEqual(1, run.stand.stands.left);
        game.step(test_util.press(.attack));
        waits(&game, .empty, own.falls_at - 1);
        try t.expectEqual(0, lost(&game));
        waits(&game, .empty, 4);
        errdefer std.debug.print("M level {d}: lost {d}\n", .{ level, lost(&game) });
        try t.expect(lost(&game) >= own.fell_damage(level - 1, 0));
        try t.expect(game.statuses.stacks(.mob(0), .burn) >= own.stacks[level - 1]);
        try t.expect(beds(run) >= 3);
        try t.expectEqual(1 - own.cost, run.stand.stands.left);
        try t.expectEqual(level == 3, run.wheel != null);
        waits(&game, .empty, 140);
        try t.expect(game.player.mode == .idle);
        try t.expect(run.wheel == null and @abs(run.stand.stands.tilt) < 1);
    }
}

test "candelabra: light goes on: round low and he looks the other way, then up with every fire" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = facing(level, 44);
        const run = &game.runs.candelabra;
        const looks = game.player.dir;
        game.step(test_util.press(.attack));
        waits(&game, .empty, own.falls_at + 6);
        goes_on(&game);
        try t.expectEqual(own.sweeps, game.player.move);
        till(&game, own.swept_at + 1);
        try t.expect(game.player.dir != looks);
        const fires = beds(run);
        try t.expect(fires >= 5);
        goes_on(&game);
        try t.expectEqual(own.tears, game.player.move);
        till(&game, 28);
        var pillars: usize = 0;
        for (&run.fires.pillars) |*pillar| pillars += @intFromBool(pillar.age < 40);
        errdefer std.debug.print("M level {d}: {d} up\n", .{ level, pillars });
        try t.expect(pillars >= 3);
        try t.expectApproxEqAbs(1 - 3 * own.cost, run.stand.stands.left, 1e-9);
        waits(&game, .empty, 80);
        try t.expect(game.player.mode == .idle and @abs(run.stand.stands.tilt) < 1);
    }
}

test "candelabra: the second one's wax carries him round with it, then he flies over his head" {
    var game = facing(2, 46);
    const run = &game.runs.candelabra;
    game.step(test_util.press(.attack));
    waits(&game, .empty, own.falls_at - 4);
    // as he would stand there if he had not been struck
    goes_on(&game);
    puts(&game, 44);
    waits(&game, .empty, 40);
    try t.expect(run.hooked[0] != null);
    till(&game, own.swept_at - 1);
    try t.expect(run.height(0, game.tick) > 0);
    goes_on(&game);
    till(&game, 29);
    try t.expect(run.height(0, game.tick) > 15);
    waits(&game, .empty, 50);
    try t.expect(run.hooked[0] == null);
    const off = game.mobs.feet(0) - game.player.feet_middle();
    errdefer std.debug.print("M off {any} {t}\n", .{ fixed.px(off), game.player.dir });
    // he looks back where the foe came from: thrown over him he lies on the other side
    try t.expect(fixed.dot(off, game.player.dir.way() * @as(@Vector(2, i32), @splat(-1))) > 0);
}

test "candelabra: on a big one it stays, grinds, lumps stick to him and bite" {
    var game = facing(2, 46);
    test_util.become(&game, 0, .ogre);
    test_util.still(&game, 0);
    game.mobs.hp[0] = plenty;
    puts(&game, 46);
    waits(&game, .empty, 2);
    const run = &game.runs.candelabra;
    game.step(test_util.press(.attack));
    try t.expectEqual(own.fells_big, game.player.move);
    waits(&game, .empty, own.falls_on_big_at + 2);
    try t.expect(lost(&game) > 0 and run.under != null);
    try t.expect(run.stand.stands.tilt < 60);
    goes_on(&game);
    try t.expectEqual(own.grinds, game.player.move);
    waits(&game, .empty, 60);
    var stuck: usize = 0;
    for (&run.lumps.all) |*lump| stuck += @intFromBool(lump.doing == .sticks);
    try t.expect(stuck >= 3);
    const before = lost(&game);
    goes_on(&game);
    try t.expectEqual(own.tears, game.player.move);
    till(&game, 30);
    try t.expect(game.player.zombie.candelabra.tears_big);
    try t.expect(lost(&game) >= before + own.tear_damage(1, 0));
}

test "candelabra: pushed on, fires run ahead of it as long as he holds" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = facing(level, 70);
        const run = &game.runs.candelabra;
        const from = game.player.feet_middle();
        game.step(test_util.press(.attack));
        waits(&game, Input.initOne(.attack), 100);
        errdefer std.debug.print("M level {d}: lost {d} at {any}, went {d}\n", .{
            level,
            lost(&game),
            fixed.px(game.mobs.feet(0) - game.player.feet_middle()),
            fixed.float_of(fixed.len(game.player.feet_middle() - from)),
        });
        try t.expectEqual(own.pushes, game.player.move);
        try t.expect(fixed.len(game.player.feet_middle() - from) > fixed.sub(20));
        try t.expect(lost(&game) >= own.fire_harm[level - 1]);
        try t.expect(run.stand.stands.left < 1 and run.stand.stands.tilt > 15);
        waits(&game, .empty, 30);
        try t.expect(game.player.mode == .idle);
    }
}

test "candelabra: rammed down short it strikes harder than long, then it is dark" {
    var harms: [2]u16 = undefined;
    for (&harms, [_]f64{ 1, 0.12 }) |*harm, left| {
        var game = facing(2, 44);
        const run = &game.runs.candelabra;
        run.stand.stands.left = left;
        game.step(test_util.press(.heavy));
        waits(&game, .empty, own.rams_at + 2);
        harm.* = lost(&game);
        try t.expect(run.out and run.heat() == 0);
        try t.expectEqual(left < 0.5, run.bang != null);
        waits(&game, .empty, 80);
        try t.expect(game.player.mode == .idle);
        // left alone it is long again and burns
        waits(&game, .empty, own.grows_after + own.grows_in + 10);
        try t.expect(!run.out and run.stand.stands.left == 1);
    }
    try t.expect(harms[1] > harms[0] + 8);
}

test "candelabra: heavy held: the wax comes back, it is long and lit, by itself at an end" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = facing(level, 40);
        const run = &game.runs.candelabra;
        run.stand.stands.left = 0.1;
        run.out = true;
        waits(&game, .empty, 1);
        game.step(test_util.press(.heavy));
        waits(&game, Input.initOne(.heavy), 40);
        try t.expectEqual(own.draws, game.player.move);
        try t.expect(run.flow != null and run.stand.stands.left > 0.1);
        waits(&game, Input.initOne(.heavy), own.draw_ticks[level - 1]);
        try t.expect(run.stand.stands.left == 1 and !run.out);
        try t.expect(lost(&game) >= own.lit_damage(level - 1, 0.8));
        waits(&game, Input.initOne(.heavy), 30);
        try t.expect(game.player.move != own.draws or game.player.mode == .idle);
    }
}

test "candelabra: let go of early what came back stays, a dash leaves nothing behind" {
    var game = facing(3, 60);
    const run = &game.runs.candelabra;
    run.stand.stands.left = 0.12;
    waits(&game, .empty, 1);
    game.step(test_util.press(.heavy));
    waits(&game, Input.initOne(.heavy), 44);
    waits(&game, .empty, 4);
    try t.expect(run.stand.stands.left > 0.13 and run.stand.stands.left < 1);
    waits(&game, .empty, 40);
    try t.expect(game.player.mode == .idle);
    game.step(test_util.press(.attack));
    waits(&game, .empty, own.falls_at + 10);
    try t.expect(run.wheel != null);
    game.player.set_mode(.idle);
    // it swings a while till it stands
    waits(&game, .empty, 90);
    try t.expect(run.wheel == null and @abs(run.stand.stands.tilt) < 2);
}

test "candelabra: he turns, it comes round to his other side and stands there" {
    var game = facing(2, 200);
    const run = &game.runs.candelabra;
    waits(&game, Input.initOne(.left), 40);
    waits(&game, .empty, 30);
    const left = run.stand.foot[0] - fixed.to_float(game.player.feet_middle())[0];
    try t.expectApproxEqAbs(-16, left, 0.5);
    waits(&game, Input.initOne(.right), 40);
    waits(&game, .empty, 30);
    const right = run.stand.foot[0] - fixed.to_float(game.player.feet_middle())[0];
    try t.expectApproxEqAbs(16, right, 0.5);
    try t.expectEqual(@as(f64, 1), run.stand.stands.faces);
}

test "candelabra: swept to his other side it stays there, no tick of it back where it came from" {
    for ([_]u2{ 1, 2, 3 }) |level| for ([_]@FieldType(@TypeOf(facing(1, 44).player), "dir"){
        .right, .left, .down, .up,
    }) |dir| {
        var game = facing(level, 44);
        const run = &game.runs.candelabra;
        puts(&game, -400);
        game.player.dir = dir;
        waits(&game, .empty, 40);
        game.step(test_util.press(.attack));
        till(&game, own.falls_at + 6);
        goes_on(&game);
        try t.expectEqual(own.sweeps, game.player.move);
        till(&game, own.swept_at - 1);
        var last = run.stand.head();
        const from = game.player.feet_middle();
        for (0..12) |_| {
            waits(&game, .empty, 1);
            const now = run.stand.head();
            const went = fixed.to_float(game.player.feet_middle() - from);
            errdefer std.debug.print("M {d} {t}: {any} {any}\n", .{ level, dir, last, now });
            try t.expect(@abs(now[0] - last[0]) < 9 + @abs(went[0]));
            try t.expect(@abs(now[1] - last[1]) < 9 + @abs(went[1]));
            last = now;
        }
    };
}

test "candelabra: as it strikes it lies there whole, on the grass, on a big one, rammed" {
    const lampstand = @import("../../art/form/zombie/lampstand.zig");
    for ([_]u2{ 1, 2, 3 }) |level| for ([_]@import("../../input/control.zig").Action{
        .attack, .heavy,
    }) |key| {
        var game = facing(level, 44);
        const run = &game.runs.candelabra;
        game.step(test_util.press(key));
        till(&game, if (key == .attack) own.falls_at else own.rams_at);
        const least = lampstand.lies[level - 1] - 18;
        errdefer std.debug.print("M {d} {t}: {d}\n", .{ level, key, run.stand.stands.tilt });
        try t.expect(lost(&game) > 0 and run.stand.stands.tilt >= least);
    };
}

test "candelabra: cut short as it falls on a big one, nobody is under it any more" {
    var game = facing(2, 46);
    test_util.become(&game, 0, .ogre);
    test_util.still(&game, 0);
    game.mobs.hp[0] = plenty;
    puts(&game, 46);
    waits(&game, .empty, 2);
    const run = &game.runs.candelabra;
    game.step(test_util.press(.attack));
    waits(&game, .empty, 4);
    try t.expectEqual(own.fells_big, game.player.move);
    try t.expectEqual(0, run.under);
    game.player.mode = .idle;
    waits(&game, .empty, 2);
    try t.expectEqual(null, run.under);
}
