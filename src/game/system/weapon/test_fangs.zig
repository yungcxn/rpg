//! the cyborg's fangs driven by keys through the running game

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const winch = @import("Fangs/winch.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const input_control = @import("../../input/control.zig");
const entity_mob = @import("../../entity/mob.zig");
const test_util = @import("../test_util.zig");

const small: entity_mob.Kind = .crab;
const big: entity_mob.Kind = test_util.big;

fn armed(level: u2, kind: entity_mob.Kind, px: i32) Game {
    var game: Game = .init();
    game.player.form = .cyborg;
    game.skilltree.arms_undrawn = true;
    game.skilltree.put_arm_level(.fangs, level);
    game.player.arms.held = .fangs;
    const at = test_util.ground_run(&game, .{ .surface = .grass }, 12);
    test_util.feet_at(&game, at);
    game.player.dir = .right;
    const spot = fixed.px(at);
    test_util.arena(&game, &.{.{ spot[0] + px - 8, spot[1] - 12 }}, &.{kind});
    game.mobs.hp[0] = 900;
    test_util.still(&game, 0);
    return game;
}

fn run(game: *Game, actions: input_control.Actions, ticks: usize) void {
    for (0..ticks) |_| game.step(actions);
}

fn tap(game: *Game, action: input_control.Action, ticks: usize) void {
    game.step(test_util.press(action));
    run(game, .empty, ticks - 1);
}

test "fangs: the bite leaves a fang, the next tap pulls him through, tapped on he spins quicker" {
    for (1..4) |level| {
        var game = armed(@intCast(level), small, 26);
        tap(&game, .attack, 27);
        try t.expect(game.runs.fangs.stuck[0].live);
        const bitten = game.mobs.hp[0];
        try t.expect(bitten < 900);
        // level 2 and 3 bite twice: the press waits for the second one
        tap(&game, .attack, 38);
        try t.expect(game.player.feet_middle()[0] > game.mobs.middle(0)[0]);
        try t.expect(game.mobs.hp[0] < bitten);
        var last: u16 = 100;
        for (0..3) |_| {
            tap(&game, .attack, 1);
            for (0..30) |_| if (!game.runs.fangs.spins or game.player.mode_ticks > 1) {
                game.step(test_util.press(.attack));
                game.step(.empty);
            };
            try t.expect(game.runs.fangs.spins);
            const now = game.player.spec().active;
            try t.expect(now <= last);
            last = now;
        }
        run(&game, .empty, 90);
        try t.expect(!game.runs.fangs.spins);
    }
}

test "fangs: a fang in a big foe swings him round it into its back, it is never moved" {
    var game = armed(1, big, 34);
    tap(&game, .attack, 27);
    try t.expect(game.runs.fangs.stuck[0].live);
    tap(&game, .attack, 45);
    try t.expect(game.player.feet_middle()[0] > game.mobs.middle(0)[0]);
}

test "fangs: held light throws a fang far off, a fang left alone falls out" {
    var game = armed(1, small, 60);
    run(&game, test_util.press(.attack), 48);
    try t.expect(game.runs.fangs.stuck[0].live);
    run(&game, .empty, 120);
    try t.expect(!game.runs.fangs.stuck[0].live);
}

test "fangs: held heavy tows a small foe after him, let go it flies ahead of him" {
    for (1..4) |level| {
        var game = armed(@intCast(level), small, 26);
        run(&game, test_util.press(.heavy), 30);
        try t.expect(game.runs.fangs.stuck[0].live);
        var acts = test_util.press(.heavy);
        acts.insert(.right);
        const stood = game.mobs.middle(0)[0];
        run(&game, acts, 40);
        try t.expect(game.mobs.middle(0)[0] > stood);
        try t.expect(game.mobs.middle(0)[0] < game.player.feet_middle()[0]);
        try t.expectEqual(.right, game.player.dir);
        const hp = game.mobs.hp[0];
        run(&game, .empty, 40);
        try t.expect(game.mobs.hp[0] < hp);
        try t.expect(game.mobs.middle(0)[0] > game.player.feet_middle()[0]);
    }
}

test "fangs: a tapped heavy slings by itself, another arm in hand drops every fang" {
    var game = armed(1, small, 26);
    tap(&game, .heavy, 80);
    try t.expect(game.mobs.middle(0)[0] > game.player.feet_middle()[0]);
    game.runs.fangs.stuck[0] = .{ .live = true, .mob = 0, .left = 50 };
    game.player.arms.held = .saber;
    game.step(.empty);
    try t.expect(!game.runs.fangs.stuck[0].live);
}

// two small foes, each so many px before him and beside his way
fn against(level: u2, spots: [2][2]i32) Game {
    var game = armed(level, small, 26);
    const at = fixed.px(game.player.feet_middle()) - @Vector(2, i32){ 8, 12 };
    var homes: [2][2]i32 = undefined;
    for (&homes, spots) |*home, spot| home.* = .{ at[0] + spot[0], at[1] + spot[1] };
    test_util.arena(&game, &homes, &.{ small, small });
    for (0..2) |i| {
        game.mobs.hp[i] = 900;
        test_util.still(&game, i);
    }
    return game;
}

test "fangs: at level two what the towed foe is swung into is strung on behind it" {
    var game = against(2, .{ .{ 26, 0 }, .{ 96, 0 } });
    var acts = test_util.press(.heavy);
    run(&game, acts, 30);
    try t.expect(game.runs.fangs.stuck[0].live and !game.runs.fangs.stuck[1].live);
    acts.insert(.right);
    run(&game, acts, 60);
    try t.expect(game.runs.fangs.stuck[1].live);
}

test "fangs: at level three each fang takes a foe, let go the two are clapped together" {
    var game = against(3, .{ .{ 26, -6 }, .{ 28, 8 } });
    run(&game, test_util.press(.heavy), 40);
    try t.expect(game.runs.fangs.stuck[0].live and game.runs.fangs.stuck[1].live);
    run(&game, .empty, 60);
    var clapped = false;
    for (game.runs.fangs.clash.hits) |hit| clapped = clapped or hit.live and hit.kind == .claps;
    try t.expect(clapped);
    for (0..2) |i| try t.expect(game.mobs.hp[i] < 900 - 26);
}

test "fangs: the ring marks at level two and all marks burst, at three it carries small foes" {
    for ([_]u2{ 2, 3 }) |level| {
        var game = against(level, .{ .{ 24, -4 }, .{ -20, 4 } });
        const ring = &game.runs.fangs.ring;
        const stood = game.mobs.middle(0);
        var marked: usize = 0;
        var carried: usize = 0;
        var burst: u16 = 0;
        for (0..150) |tick| {
            const were = ring.scarred.count();
            const hp = game.mobs.hp[0];
            const taps = tick % 6 < 2 and tick < 90;
            game.step(if (taps) test_util.press(.attack) else .empty);
            if (were > 0 and ring.scarred.count() == 0) burst = hp - game.mobs.hp[0];
            marked = @max(marked, ring.scarred.count());
            var n: usize = 0;
            for (ring.carried) |one| n += @intFromBool(one.live);
            carried = @max(carried, n);
        }
        try t.expect(ring.scarred.count() == 0 and !ring.carried[0].live);
        try t.expect((marked > 0) == (level == 2));
        try t.expectEqual(@as(u16, if (level == 2) 9 else 0), burst);
        try t.expect((carried > 0) == (level == 3));
        if (level == 3) try t.expect(fixed.distance(game.mobs.middle(0), stood) > 12 * fixed.one);
    }
}

const Heard = std.EnumSet(recipe.Id);

// a fight from one key press on, what sounds in it kept
const Play = struct {
    game: Game,
    heard: Heard = .empty,
    // the foe that keeps up with the ring
    beside: bool = false,

    fn keys(self: *Play, actions: input_control.Actions, ticks: usize) void {
        for (0..ticks) |_| {
            const game = &self.game;
            for (0..game.mobs.n) |i| {
                const state = game.mobs.state[i];
                const reels = state == .stagger or state == .open or state == .flipped;
                if (!reels) test_util.still(game, i);
            }
            if (self.beside and game.runs.fangs.spins) {
                const to = game.player.feet_middle() + fixed.from_px(.{ 20, 0 });
                game.mobs.pos[0] += to - game.mobs.middle(0);
            }
            game.step(actions);
            for (game.sounds.slice()) |entry| self.heard.insert(entry.sound);
            for (game.sounds.held) |want| for ([_]u16{ want.head, want.loop }) |clip| {
                if (clip != Held.none) self.heard.insert(@fromBackingInt(clip));
            };
        }
    }

    fn press(self: *Play, action: input_control.Action, ticks: usize) void {
        self.keys(test_util.press(action), 1);
        self.keys(.empty, ticks - 1);
    }

    fn spin(self: *Play) void {
        self.press(.attack, 45);
        self.press(.attack, 20);
        for (0..18) |_| self.press(.attack, 6);
        self.keys(.empty, 90);
    }

    fn drag(self: *Play) void {
        var acts = test_util.press(.heavy);
        self.keys(acts, 34);
        acts.insert(.right);
        self.keys(acts, 60);
        self.keys(.empty, 90);
    }
};

fn fights(level: u2, first_tick: u32, heard: *Heard) void {
    const near = [2]i32{ 26, 0 };
    const crowd = [_]Game{
        against(level, .{ near, .{ 40, 6 } }),
        against(level, .{ near, .{ 100, 0 } }),
        against(level, .{ .{ 26, -6 }, .{ 28, 8 } }),
        armed(level, small, 26),
        armed(level, small, 60),
        armed(level, small, 260),
        armed(level, big, 34),
    };
    for (crowd) |stood| for (0..4) |way| {
        var play: Play = .{ .game = stood, .beside = true };
        play.game.tick += first_tick;
        switch (way) {
            0 => play.spin(),
            1 => {
                play.keys(test_util.press(.attack), 48);
                play.keys(.empty, 20);
                play.press(.attack, 60);
            },
            2 => play.press(.heavy, 120),
            else => play.drag(),
        }
        heard.setUnion(play.heard);
    };
}

fn of_level(name: []const u8, level: usize) bool {
    const end = std.mem.trimEnd(u8, name, "_b");
    return end[end.len - 1] == '1' + @as(u8, @intCast(level - 1)) and end[end.len - 2] == '_';
}

test "fangs: every sound of the set is heard at its own level and only there" {
    // only at level two the ring marks foes and the marks burst
    const never: Heard = .initMany(&.{
        .cyborg_fangs_mark_1,       .cyborg_fangs_mark_3,
        .cyborg_fangs_fall_great_1, .cyborg_fangs_fall_great_3,
    });
    var wrong: usize = 0;
    for (1..4) |level| {
        var heard: Heard = .empty;
        for (0..5) |turn| fights(@intCast(level), @intCast(turn * 7), &heard);
        for (std.enums.values(recipe.Id)) |sound| {
            const name = @tagName(sound);
            if (!std.mem.startsWith(u8, name, "cyborg_fangs_")) continue;
            const own = sound == .cyborg_fangs_spin_hold or of_level(name, level);
            const expected = own and !never.contains(sound);
            if (heard.contains(sound) == expected) continue;
            std.debug.print("level {d}, heard {}: {s}\n", .{ level, !expected, name });
            wrong += 1;
        }
    }
    try t.expectEqual(0, wrong);
}

test "fangs: the drum turns through every turn, is cut as it brakes, a roll brakes it at once" {
    for ([_]bool{ false, true }) |rolls| {
        var play: Play = .{ .game = against(1, .{ .{ 24, -4 }, .{ -20, 4 } }) };
        const game = &play.game;
        play.press(.attack, 32);
        play.press(.attack, 20);
        for (0..5) |_| play.press(.attack, 6);
        try t.expect(game.runs.fangs.spins);
        var brakes: usize = 0;
        for (0..90) |tick| {
            const turned = game.sounds.held[0].loop != Held.none;
            play.keys(if (rolls and tick == 30) test_util.press(.roll) else .empty, 1);
            const turns = game.sounds.held[0].loop != Held.none;
            const stops = game.sounds.contains(.cyborg_fangs_stop_1);
            try t.expectEqual(turned and !turns, stops);
            brakes += @intFromBool(stops);
        }
        try t.expectEqual(1, brakes);
    }
}

// ticks of the world, a hit stop left out, from `sound` to the next blow foe 0 takes
fn before_blow(play: *Play, sound: recipe.Id) !usize {
    const game = &play.game;
    var begun: ?u32 = null;
    for (0..160) |_| {
        const hp = game.mobs.hp[0];
        play.keys(.empty, 1);
        if (game.sounds.contains(sound)) begun = game.tick;
        if (begun) |since| if (game.mobs.hp[0] < hp) return game.tick - since;
    }
    return error.NoBlow;
}

test "fangs: a great sound starts so long before its blow that the drum's scream ends in it" {
    const last = [3]recipe.Id{
        .cyborg_fangs_last_great_1, .cyborg_fangs_last_great_2, .cyborg_fangs_last_great_3,
    };
    const hit = [3]recipe.Id{
        .cyborg_fangs_hit_great_1, .cyborg_fangs_hit_great_2, .cyborg_fangs_hit_great_3,
    };
    for (0..3) |level| {
        var tapped: Play = .{ .game = armed(@intCast(level + 1), small, 26) };
        tapped.press(.heavy, 20);
        try t.expectEqual(winch.last_lead[level], try before_blow(&tapped, last[level]));
        var held: Play = .{ .game = armed(@intCast(level + 1), small, 26) };
        held.keys(test_util.press(.heavy), 60);
        try t.expectEqual(winch.hit_lead[level], try before_blow(&held, hit[level]));
        var round: Play = .{ .game = armed(@intCast(level + 1), big, 34) };
        round.press(.heavy, 34);
        try t.expectEqual(winch.last_lead[level], try before_blow(&round, last[level]));
    }
}

test "fangs: two slung at each other meet on the blow that screamed up to it" {
    var play: Play = .{ .game = against(3, .{ .{ 26, -6 }, .{ 28, 8 } }) };
    const game = &play.game;
    play.keys(test_util.press(.heavy), 60);
    var begun: u32 = 0;
    for (0..90) |_| {
        play.keys(.empty, 1);
        if (game.sounds.contains(.cyborg_fangs_hit_great_3)) begun = game.tick;
        for (game.runs.fangs.clash.hits) |one| {
            if (!one.live or one.kind != .claps) continue;
            return t.expectEqual(winch.hit_lead[2], one.tick + 1 - begun);
        }
    }
    return error.NeverMet;
}
