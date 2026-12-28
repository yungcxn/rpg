//! tests: his change plays whole, stays where it was, and ends sane whatever comes between

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../../Game.zig");
const SystemFormWolfChange = @import("Change.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const player_form_wolf = @import("../../../player/form/wolf.zig");
const health = @import("../../../player/health.zig");
const test_util = @import("../../test_util.zig");

const lengths = [wolf_pack.levels]u32{ 170, 194, 220 };
const back_length = 86;

fn ready(level: u2) Game {
    var game = Game.init_plain();
    _ = game.inventory.add(.moon_ring, 1);
    game.mobs.n = 0;
    game.skilltree.owned.setPresent(.scariness_2, level >= 2);
    game.skilltree.owned.setPresent(.scariness_3, level >= 3);
    game.step(.empty);
    return game;
}

const Seen = struct { ticks: u32 = 0, sounds: usize = 0, shake: u8 = 0, impact: bool = false };

const his_sounds = his: {
    @setEvalBranchQuota(1_000_000);
    var out: []const recipe.Id = &.{};
    for (std.enums.values(recipe.Id)) |sound| {
        if (std.mem.startsWith(u8, @tagName(sound), "wolf_change_")) out = out ++ .{sound};
    }
    break :his out;
};

// steps his change to its end, no key held
fn watch(game: *Game, own: *std.EnumSet(recipe.Id)) Seen {
    var out: Seen = .{};
    while (game.player.mode == .morph) : (out.ticks += 1) {
        for (his_sounds) |sound| {
            if (!game.sounds.contains(sound)) continue;
            out.sounds += 1;
            own.insert(sound);
        }
        out.shake = @max(out.shake, game.juice.shake);
        out.impact = out.impact or game.juice.impact > 0;
        game.step(.empty);
    }
    return out;
}

test "in and back at each level: as long as shown, each cue once, harder by the level" {
    const t = std.testing;
    var hardest: u8 = 0;
    for (1..wolf_pack.levels + 1) |level| {
        var game = ready(@intCast(level));
        const stood = game.player.pos;
        game.step(test_util.press(.morph));
        try t.expect(game.player.invulnerable());
        try t.expect(!game.sounds.contains(.morph_in));
        var said: std.EnumSet(recipe.Id) = .empty;
        const into = watch(&game, &said);
        try t.expectEqual(lengths[level - 1] - 1, into.ticks);
        const cues = SystemFormWolfChange.in_cues[level - 1];
        try t.expectEqual(cues.len, into.sounds);
        try t.expectEqual(cues.len, said.count());
        try t.expect(into.shake > hardest);
        hardest = into.shake;
        try t.expectEqual(level == wolf_pack.levels, into.impact);
        try t.expect(game.player.form == .wolf);

        game.step(test_util.press(.morph));
        said = .empty;
        const back = watch(&game, &said);
        try t.expectEqual(back_length - 1, back.ticks);
        try t.expectEqual(SystemFormWolfChange.out_cues.len, back.sounds);
        try t.expect(game.player.form == .human);
        try t.expectEqual(fixed.px(stood), fixed.px(game.player.pos));
    }
}

test "what a change leaves stays where he changed, goes on when he walks off, and ends" {
    const t = std.testing;
    var game = ready(3);
    game.step(test_util.press(.morph));
    const spot = game.change.into.at;
    while (game.player.mode == .morph) game.step(.empty);
    const age = game.change.into.age;
    try t.expect(game.change.into.live());
    for (0..30) |_| game.step(test_util.press(.right));
    try t.expectEqual(spot, game.change.into.at);
    try t.expectEqual(age + 30, game.change.into.age);
    // the skin he threw over his back is still in the air, behind him
    const thrown = SystemFormWolfChange.throws[2].?.at(game.change.into.age).?;
    try t.expect(thrown.x < 0 and !thrown.lies);
    for (0..400) |_| game.step(.empty);
    try t.expect(!game.change.into.live() and !game.change.back.live());
}

test "a skin thrown comes down once and is gone" {
    const t = std.testing;
    for (SystemFormWolfChange.throws) |throw| {
        const one = throw orelse continue;
        try t.expectEqual(null, one.at(one.tick - 1));
        var down = false;
        var x: f32 = one.x + 1;
        for (one.tick..one.tick + 300) |age| {
            const now = one.at(@intCast(age)) orelse continue;
            try t.expect(now.x <= x and now.up >= 0);
            try t.expect(!down or now.lies);
            down = now.lies;
            x = now.x;
        }
        try t.expect(down);
        try t.expectEqual(null, one.at(one.tick + 300));
    }
}

test "the way back lets him walk once he is out of the hide, never before, never the way in" {
    const t = std.testing;
    var game = ready(1);
    game.step(test_util.press(.morph));
    var ticks: u32 = 1;
    while (game.player.mode == .morph) : (ticks += 1) game.step(test_util.press(.right));
    try t.expectEqual(lengths[0], ticks);

    game.step(.empty);
    game.step(test_util.press(.morph));
    const stood = game.player.pos;
    ticks = 1;
    while (game.player.mode == .morph) : (ticks += 1) game.step(test_util.press(.right));
    try t.expectEqual(back_length - player_form_wolf.steps_out, ticks);
    try t.expect(game.player.form == .human);
    // he goes on from where he is drawn: two or three px behind the hide
    const rose = fixed.px(stood)[1] - fixed.px(game.player.pos)[1];
    try t.expect(rose >= 2 and rose <= 3);
    try t.expect(game.change.back.live());
    game.step(test_util.press(.right));
    try t.expect(game.player.mode == .walk and game.player.pos[0] > stood[0]);
}

test "his time runs out: torn off him at once, from wherever he is in a move" {
    const t = std.testing;
    var game = ready(2);
    game.player.form = .wolf;
    game.step(test_util.press(.attack));
    game.vitals.form_time = health.part;
    var torn: usize = 0;
    for (0..200) |_| {
        game.step(.empty);
        torn += @intFromBool(game.sounds.contains(.wolf_torn));
        if (game.player.form == .human) break;
    }
    try t.expectEqual(1, torn);
    try t.expect(game.player.form == .human);
}

test "a death and a hit stop in the middle leave nothing behind" {
    const t = std.testing;
    var game = ready(3);
    game.step(test_util.press(.morph));
    for (0..80) |_| game.step(.empty);
    game.respawn();
    try t.expect(game.player.mode == .idle and game.player.form == .human);
    try t.expect(!game.change.into.live());
    try t.expect(!game.sounds.contains(.wolf_change_bursts_3));

    // paused he waits, and each cue is still heard once
    game = ready(1);
    game.step(test_util.press(.morph));
    var bursts: usize = 0;
    for (0..90) |_| {
        game.step(.empty);
        bursts += @intFromBool(game.sounds.contains(.wolf_change_bursts_1));
        if (game.player.mode_ticks == 67 and game.juice.hit_stop == 0 and bursts == 1) {
            game.juice.hit_stop = 3;
            for (0..3) |_| {
                game.step(.empty);
                bursts += @intFromBool(game.sounds.contains(.wolf_change_bursts_1));
            }
            try t.expectEqual(67, game.player.mode_ticks);
            try t.expectEqual(66, game.change.into.age);
        }
    }
    try t.expectEqual(1, bursts);
}

test "the menu open in the middle of it he waits, shut he goes on" {
    const t = std.testing;
    var game = ready(2);
    game.step(test_util.press(.morph));
    for (0..40) |_| game.step(.empty);
    game.step(test_util.press(.menu));
    const at = game.change.into.age;
    for (0..30) |_| game.step(.empty);
    try t.expectEqual(at, game.change.into.age);
    try t.expectEqual(at + 1, game.player.mode_ticks);
    game.step(test_util.press(.menu));
    while (game.player.mode == .morph) game.step(.empty);
    try t.expect(game.player.form == .wolf);
}

test "only on grass is grass torn up, in water nothing lies" {
    const t = std.testing;
    const spots = [_]struct { [2]i32, bool, bool }{
        .{ .{ 497, 580 }, true, true },
        .{ .{ 509, 589 }, false, true },
        .{ .{ 432, 852 }, false, false },
    };
    for (spots) |spot| {
        const tile, const grass, const earth = spot;
        var game = ready(2);
        game.player = .init(fixed.from_px(.{ tile[0] * 16, tile[1] * 16 }));
        game.step(.empty);
        game.step(test_util.press(.morph));
        const run = &game.change.into;
        try t.expect(run.live());
        try t.expectEqual(grass, run.grass);
        try t.expectEqual(earth, run.earth);
        try t.expectEqual(!earth, run.water);
    }
}
