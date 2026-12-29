//! tests: the plough torn up to him, dragged on, the wheat stamped or burst out, who walks into it

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Game = @import("../../Game.zig");
const Input = @import("../../input/control.zig").Actions;
const fight_form_zombie_plough = @import("../../fight/form/zombie/plough.zig");
const Plough = @import("Plough.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;
const plenty = 1000;
const own = fight_form_zombie_plough;
const dirs = std.enums.values(SheetStrip.Dir);

// he looks `dir`, mob 0 stands `px` of the ground ahead of him, below 0 behind
fn before(level: u2, dir: SheetStrip.Dir, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 40);
    game.mobs.hp[0] = plenty;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.plough, level);
    game.player.zombie.held.set = .plough;
    game.player.dir = dir;
    waits(&game, .empty, 4);
    puts(&game, px);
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

fn puts(game: *Game, px: i32) void {
    const way = game.player.dir.way();
    const down: i32 = if (way[1] != 0) @divTrunc(px * 6, 10) else px;
    const off = game.mobs.feet(0) - game.mobs.pos[0];
    const by = way * @as(@Vector(2, i32), @splat(down * fixed.one));
    game.mobs.pos[0] = game.player.feet_middle() + by - off;
}

fn lost(game: *const Game) u16 {
    return plenty - game.mobs.hp[0];
}

fn furrows(run: *const Plough) usize {
    var out: usize = 0;
    for (&run.fields.all) |*field| out += @intFromBool(field.live);
    return out;
}

fn tears(game: *Game) void {
    game.step(test_util.press(.attack));
    waits(game, .empty, own.ticks_of(.light) + 2);
}

test "plough: light tears the ground open behind him, who stands there stumbles in it" {
    for (1..4) |level| for (dirs) |dir| {
        errdefer std.debug.print("M level {d} {s}\n", .{ level, @tagName(dir) });
        var game = before(@intCast(level), dir, -20);
        const run = &game.runs.plough;
        game.step(test_util.press(.attack));
        waits(&game, .empty, own.leaps_at - 1);
        try t.expectEqual(0, lost(&game));
        waits(&game, .empty, own.leap_ticks + 6);
        try t.expectEqual(own.tear_damage(level - 1), lost(&game));
        try t.expect(game.mobs.reeling(0));
        const field = &run.fields.all[0];
        try t.expect(field.bare() and field.to - field.from > 24);
        waits(&game, .empty, 30);
        try t.expectEqual(.idle, game.player.mode);
        try t.expectEqual(.follows, run.does);
        const gap = run.share.far_from(.{
            fixed.to_float(game.player.feet_middle())[0],
            fixed.to_float(game.player.feet_middle())[1],
        });
        try t.expect(gap > 14 and gap < 40);
        try t.expectEqual(own.tear_damage(level - 1), lost(&game));
        waits(&game, .empty, own.stands[level - 1] + 130);
        try t.expectEqual(0, furrows(run));
    };
}

test "plough: it strikes only behind him: a foe he looks at is not touched" {
    for (dirs) |dir| {
        var game = before(2, dir, 40);
        tears(&game);
        try t.expectEqual(0, lost(&game));
    }
}

test "plough: heavy lets the wheat out of the bare furrow: that is the blow, he stands stunned" {
    for (1..4) |level| for (dirs) |dir| {
        errdefer std.debug.print("M level {d} {s}\n", .{ level, @tagName(dir) });
        var game = before(@intCast(level), dir, -20);
        const run = &game.runs.plough;
        tears(&game);
        const small = lost(&game);
        game.step(test_util.press(.heavy));
        waits(&game, .empty, 40);
        try t.expectEqual(small + own.wheat_damage(level - 1, 0), lost(&game));
        try t.expect(run.fields.all[0].wheat != null);
        waits(&game, .empty, 14);
        try t.expect(game.statuses.is_stunned(.mob(0)));
        // it stands on, a second heavy finds nothing bare
        waits(&game, .empty, 40);
        const once = lost(&game);
        game.step(test_util.press(.heavy));
        waits(&game, .empty, 60);
        try t.expectEqual(once, lost(&game));
        try t.expectEqual(1, furrows(run));
    };
}

test "plough: held it bursts out a stage harder, let go early the first" {
    for ([_]u2{ 1, 3 }) |level| for ([_]u2{ 1, own.stages[level - 1] }) |held| {
        var game = before(level, .right, -20);
        tears(&game);
        const small = lost(&game);
        const ticks = 12 + own.stage_ticks * @as(usize, held) + 2;
        game.step(test_util.press(.heavy));
        waits(&game, test_util.press(.heavy), if (held == 1) 20 else ticks);
        try t.expectEqual(small, lost(&game));
        try t.expect(game.runs.plough.fields.all[0].press > 0);
        // later his crows peck at him as well
        waits(&game, .empty, 16);
        try t.expectEqual(small + own.wheat_damage(level - 1, held), lost(&game));
    };
}

test "plough: light held a long furrow opens behind him, as long as he goes" {
    for (1..4) |level| for (dirs) |dir| {
        errdefer std.debug.print("M level {d} {s}\n", .{ level, @tagName(dir) });
        var game = before(@intCast(level), dir, -36);
        const run = &game.runs.plough;
        const feet = game.player.feet_middle();
        game.step(test_util.press(.attack));
        waits(&game, test_util.press(.attack), 150);
        const went = fixed.len(game.player.feet_middle() - feet);
        try t.expect(went > 20 * fixed.one);
        try t.expect(lost(&game) > 0);
        const field = &run.fields.all[0];
        try t.expectEqual(1, furrows(run));
        const long = field.to - field.from;
        try t.expect(long > 60);
        waits(&game, .empty, 40);
        try t.expectEqual(.follows, run.does);
        try t.expect(field.to - field.from <= long + 2);
    };
}

test "plough: turned round he heaves it after him, both his furrows burst at one heavy" {
    var game = before(1, .right, -200);
    const run = &game.runs.plough;
    tears(&game);
    game.step(test_util.press(.left));
    waits(&game, .empty, 30);
    try t.expectEqual(.left, game.player.dir);
    const him = fixed.to_float(game.player.feet_middle());
    try t.expect(run.share.at[0] > him[0] + 30);
    tears(&game);
    try t.expectEqual(2, furrows(run));
    game.step(test_util.press(.heavy));
    waits(&game, .empty, 50);
    for (run.fields.all[0..2]) |*field| try t.expect(field.wheat != null);
}

test "plough: turned round while the share still rises he heaves it all the same" {
    var game = before(1, .right, -200);
    const run = &game.runs.plough;
    game.step(test_util.press(.attack));
    for (0..80) |_| if (run.does != .rises) waits(&game, .empty, 1);
    try t.expectEqual(.rises, run.does);
    game.player.mode = .idle;
    game.step(test_util.press(.left));
    waits(&game, .empty, 24);
    const him = fixed.to_float(game.player.feet_middle());
    try t.expectEqual(.left, game.player.dir);
    try t.expect(run.share.at[0] > him[0] + 30);
}

test "plough: who walks into the standing wheat is held once, and not hurt" {
    var game = before(2, .right, -200);
    tears(&game);
    game.step(test_util.press(.heavy));
    waits(&game, .empty, 70);
    puts(&game, -30);
    waits(&game, .empty, 4);
    try t.expect(game.statuses.is_stunned(.mob(0)));
    try t.expectEqual(0, lost(&game));
    waits(&game, .empty, 30 * @as(usize, own.stacks[1]) + 4);
    try t.expect(!game.statuses.is_stunned(.mob(0)));
    puts(&game, -30);
    waits(&game, .empty, 4);
    try t.expect(!game.statuses.is_stunned(.mob(0)));
}

test "plough: a dash cuts the drag short, the share comes out of the ground and trails him" {
    var game = before(1, .right, -200);
    const run = &game.runs.plough;
    game.step(test_util.press(.attack));
    waits(&game, test_util.press(.attack), 60);
    try t.expectEqual(.drags, run.does);
    game.step(test_util.press(.roll));
    waits(&game, .empty, 90);
    try t.expectEqual(.follows, run.does);
    try t.expectEqual(0, run.share.lies.sunk);
    try t.expect(run.fields.all[0].bare());
}
