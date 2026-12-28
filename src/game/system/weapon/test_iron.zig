//! the hot iron in the real game: heat by hits, the core's way home, the fuse, the dead arm

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const recipe = @import("recipe");
const game_overworld = @import("../../overworld.zig");
const layout = @import("engine:shader/layout.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const fight_form_cyborg_iron = @import("../../fight/form/cyborg/iron.zig");
const test_rockets = @import("test_rockets.zig");
const test_util = @import("../test_util.zig");
const arm_sound = @import("arm_sound.zig");

fn armed(level: u2, dir: SheetStrip.Dir) Game {
    var game: Game = Game.init();
    game.mobs.n = 0;
    game.skilltree.arms_undrawn = true;
    game.skilltree.put_arm_level(.iron, level);
    game.player.form = .cyborg;
    game.player.arms.held = .iron;
    game.player.dir = dir;
    test_util.feet_at(&game, test_util.ground_run(&game, .{ .surface = .grass }, 12) +
        fixed.from_px(.{ 80, 0 }));
    game.step(.empty);
    return game;
}

// a foe that far ahead of him, it stands and does not fall
fn foe_ahead(game: *Game, px: i32) void {
    const feet = fixed.px(game.player.feet_middle());
    const way = game.player.dir.way() * @as(@Vector(2, i32), @splat(px));
    test_util.arena(game, &.{.{ feet[0] + way[0] - 8, feet[1] + way[1] - 12 }}, &.{.crab});
    game.mobs.hp[0] = 10_000;
    test_util.still(game, 0);
}

const Action = @import("../../input/control.zig").Action;
const back = std.EnumArray(SheetStrip.Dir, Action).init(.{
    .right = .left,
    .left = .right,
    .down = .up,
    .up = .down,
});

// one press, then back onto the core till it is home; the ticks it took, null: never
fn shot(game: *Game) ?usize {
    game.step(test_util.press(.attack));
    const dir = game.player.dir;
    for (0..240) |tick| {
        const out = game.runs.iron.core.state != .home;
        const lies = game.runs.iron.core.state == .lies;
        game.step(if (lies) test_util.press(back.get(dir)) else .empty);
        if (out) t.expectEqual(dir, game.player.dir) catch return null;
        // his kick is over before it lands, a hit stop or not
        if (lies) t.expect(game.player.move != fight_form_cyborg_iron.thrown) catch return null;
        if (out and game.runs.iron.core.state == .home) return tick;
    }
    return null;
}

test "iron: a hit makes the core a step hotter, to the level's top, home by a step back" {
    for ([_]u2{ 1, 2, 3 }) |level| for (std.enums.values(SheetStrip.Dir)) |dir| {
        var game = armed(level, dir);
        for (1..5) |hits| {
            foe_ahead(&game, 40);
            const full = game.mobs.hp[0];
            const ticks = shot(&game) orelse return error.NeverHome;
            try t.expect(ticks < 130);
            try t.expect(game.mobs.hp[0] < full);
            try t.expectEqual(@min(level, hits), game.runs.iron.core.heat);
            for (0..12) |_| game.step(.empty);
        }
    };
}

test "iron: a miss comes back no hotter, one left lying goes cold and is in the arm by itself" {
    var game = armed(3, .right);
    foe_ahead(&game, 40);
    _ = shot(&game) orelse return error.NeverHome;
    game.mobs.n = 0;
    for (0..12) |_| game.step(.empty);
    _ = shot(&game) orelse return error.NeverHome;
    try t.expectEqual(1, game.runs.iron.core.heat);
    for (0..12) |_| game.step(.empty);
    game.step(test_util.press(.attack));
    for (0..185) |_| game.step(.empty);
    try t.expectEqual(.lies, game.runs.iron.core.state);
    try t.expect(game.player.mode != .attack);
    for (0..300) |_| game.step(.empty);
    try t.expectEqual(0, game.runs.iron.loaded().?);
}

test "iron: no core, a dry click; a press while he waits goes off as the core is home" {
    var game = armed(1, .right);
    game.runs.iron.core.state = .spent;
    game.runs.iron.awake = true;
    game.runs.iron.spent = game.tick;
    game.step(test_util.press(.attack));
    try t.expectEqual(fight_form_cyborg_iron.clicks, game.player.move);
    game = armed(1, .right);
    foe_ahead(&game, 40);
    game.step(test_util.press(.attack));
    var fired: usize = 1;
    for (0..160) |tick| {
        const was = game.runs.iron.core.state;
        const lies = was == .lies;
        const walks = test_util.press(if (lies) .left else .interact);
        game.step(if (tick == 40) test_util.press(.attack) else walks);
        fired += @intFromBool(was == .home and game.runs.iron.core.state == .flies);
    }
    try t.expect(fired >= 3);
}

test "iron: a press with the core on the ground clicks at once, given up it goes off no more" {
    const spark = @import("arm_sound.zig").id("cyborg_iron_spark", 0, 0);
    var game = armed(1, .right);
    foe_ahead(&game, 40);
    game.step(test_util.press(.attack));
    while (game.runs.iron.core.state != .lies) game.step(.empty);
    game.mobs.n = 0;
    for (0..10) |_| game.step(.empty);
    try t.expectEqual(null, game.sounds.of(spark));
    game.step(test_util.press(.attack));
    try t.expect(game.sounds.of(spark) != null);
    while (game.player.mode == .attack) game.step(.empty);
    for (0..60) |_| {
        game.step(.empty);
        try t.expect(game.player.mode != .attack);
    }
}

test "iron: the fuse bursts tapped, held and rolled away from, then the arm is dead a while" {
    const How = enum { tapped, held, rolled };
    for ([_]How{ .tapped, .held, .rolled }) |how| for ([_]u2{ 1, 3 }) |level| {
        var game = armed(level, .right);
        test_rockets.held_back(&game);
        for (0..level) |_| {
            foe_ahead(&game, 40);
            _ = shot(&game) orelse return error.NeverHome;
            for (0..12) |_| game.step(.empty);
        }
        foe_ahead(&game, 24);
        const full = game.mobs.hp[0];
        var burst: ?usize = null;
        var forged: ?usize = null;
        for (0..420) |tick| {
            const held: usize = if (how == .tapped) 2 else 90;
            const rolls = how == .rolled and tick == 60;
            if (rolls) {
                game.step(test_util.press(.roll));
            } else game.step(if (tick < held) test_util.press(.heavy) else .empty);
            test_util.still(&game, 0);
            const iron = &game.runs.iron;
            if (burst == null and iron.fuse.state == .burst) burst = tick;
            if (burst != null and forged == null and iron.loaded() != null) forged = tick;
        }
        try t.expect(game.runs.iron.fuse.long > 20);
        try t.expect(game.mobs.hp[0] + 20 < full);
        try t.expect(forged.? >= burst.? + 34);
        if (how == .held) try t.expect(burst.? > 90);
        try t.expectEqual(0, game.runs.iron.loaded().?);
    };
}

test "iron: a reset leaves nothing" {
    var game = armed(2, .down);
    foe_ahead(&game, 30);
    for (0..40) |tick| game.step(if (tick == 0) test_util.press(.attack) else .empty);
    try t.expect(game.runs.iron.awake);
    game.runs.iron.reset(test_util.context(&game));
    try t.expect(!game.runs.iron.awake and game.runs.iron.core.state == .home);
    for (&game.runs.iron.marks) |*mark| try t.expect(!mark.live);
}

// so many tiles ahead of him is a wall
fn wall_ahead(game: *Game, tiles: i32) @Vector(2, i32) {
    const way = game.player.dir.way() * @as(@Vector(2, i32), @splat(tiles * layout.tile_px));
    const at = fixed.px(game.player.feet_middle()) + way;
    game.solid.set(game_overworld.tile_index(at));
    return at;
}

test "iron: a wall ahead sends the core back no hotter, one behind stops him and never holds it" {
    for ([_]SheetStrip.Dir{ .right, .left }) |dir| {
        var game = armed(3, dir);
        _ = wall_ahead(&game, 4);
        game.runs.iron.core.heat = 3;
        const ticks = shot(&game) orelse return error.NeverHome;
        try t.expect(ticks < 130);
        try t.expectEqual(3, game.runs.iron.core.heat);

        game = armed(3, dir);
        const wall = wall_ahead(&game, -2);
        foe_ahead(&game, 40);
        game.runs.iron.core.heat = 3;
        const began = fixed.px(game.player.feet_middle())[0];
        _ = shot(&game) orelse return error.NeverHome;
        const gone = @abs(fixed.px(game.player.feet_middle())[0] - began);
        try t.expect(gone < @abs(wall[0] - began));
    }
}

test "iron: a hot core left in the grass cools a step at a time, he stands free meanwhile" {
    var game = armed(3, .right);
    game.runs.iron.core.heat = 3;
    game.step(test_util.press(.attack));
    var cooled: [3]u32 = undefined;
    var steps: usize = 0;
    var heat = game.runs.iron.core.heat;
    for (0..700) |_| {
        game.step(.empty);
        const core = &game.runs.iron.core;
        if (core.heat < heat) {
            cooled[steps] = game.tick;
            steps += 1;
            heat = core.heat;
            try t.expect(core.state == .lies and game.player.mode == .idle);
        }
    }
    try t.expectEqual(3, steps);
    try t.expectEqual(cooled[1] - cooled[0], cooled[2] - cooled[1]);
    try t.expectEqual(0, game.runs.iron.loaded().?);
}

test "iron: a small foe thrown high turns over in the air, down again it faces who threw it" {
    var game = armed(3, .right);
    foe_ahead(&game, 40);
    game.runs.iron.core.heat = 3;
    game.step(test_util.press(.attack));
    var sides: std.EnumSet(SheetStrip.Dir) = .empty;
    var highest: f32 = 0;
    var landed: ?@Vector(2, i32) = null;
    for (0..140) |_| {
        const was = game.runs.iron.height(0, game.tick);
        game.step(.empty);
        const now = game.runs.iron.height(0, game.tick);
        highest = @max(highest, now);
        if (now > 0) sides.insert(SheetStrip.facing(game.mobs.face[0]));
        if (was > 0 and now == 0 and landed == null) landed = game.mobs.face[0];
    }
    try t.expect(highest > 38);
    try t.expectEqual(4, sides.count());
    try t.expectEqual(.left, SheetStrip.facing(landed.?));
}

const Heard = std.EnumSet(recipe.Id);

fn ours(sound: recipe.Id) bool {
    return std.mem.startsWith(u8, @tagName(sound), "cyborg_iron_");
}

// the loudest of the arm's own sounds, its gain
fn listens(game: *Game, key: Action, held: usize, set: *Heard) u8 {
    var loudest: u8 = 0;
    for (0..360) |tick| {
        for (0..game.mobs.n) |i| if (game.mobs.alive(i)) test_util.still(game, i);
        const lies = game.runs.iron.core.state == .lies;
        const walks = test_util.press(if (lies) back.get(.right) else .interact);
        game.step(if (tick < held) test_util.press(key) else walks);
        for (game.sounds.slice()) |entry| if (ours(entry.sound)) {
            set.insert(entry.sound);
            loudest = @max(loudest, entry.gain);
        };
        for (game.sounds.held) |want| {
            if (want.gain == 0) continue;
            const sound: recipe.Id = @fromBackingInt(want.loop);
            if (ours(sound)) set.insert(sound);
        }
    }
    return loudest;
}

// the first level's core is never hot enough to go on to a second foe or to light the line
const never = [_]recipe.Id{ .cyborg_iron_hit2_1, .cyborg_iron_hit2_1_b, .cyborg_iron_line_1 };

test "iron: every other sound of the set is heard, a level only its own" {
    var all: Heard = .empty;
    for ([_]u2{ 1, 2, 3 }) |level| {
        var heard: Heard = .empty;
        for (0..@as(usize, level) + 1) |heat| for ([_]usize{ 0, 0, 1, 90 }, 0..) |held, turn| {
            var game = armed(level, .right);
            foe_ahead(&game, 40);
            game.mobs.n = 2;
            game.mobs.kind[1] = .crab;
            game.mobs.pos[1] = game.mobs.pos[0] + fixed.from_px(.{ 24, 0 });
            game.mobs.hp[1] = 10_000;
            game.runs.iron.core.heat = @intCast(heat);
            game.runs.iron.turn = @intCast(turn);
            const key: Action = if (held == 0) .attack else .heavy;
            const loudest = listens(&game, key, @max(1, held), &heard);
            try t.expectEqual(arm_sound.set_gain, loudest);
        };
        var each = heard.iterator();
        while (each.next()) |sound| {
            const own = std.mem.trimEnd(u8, @tagName(sound), "_b");
            const digit = own[own.len - 1];
            if (std.ascii.isDigit(digit)) try t.expectEqual('0' + @as(u8, level), digit);
        }
        all.setUnion(heard);
    }
    var missing: usize = 0;
    for (std.enums.values(recipe.Id)) |sound| {
        if (!ours(sound)) continue;
        const silent = std.mem.findScalar(recipe.Id, &never, sound) != null;
        if (all.contains(sound) != silent) continue;
        std.debug.print("{s}: {t}\n", .{ if (silent) "heard now" else "never heard", sound });
        missing += 1;
    }
    try t.expectEqual(0, missing);
}
