//! tests: the gargoyle in play: which statue has him, what the empty ones cost him, his end

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const combat = @import("../../../fight/combat.zig");
const Player = @import("../../../Player.zig");
const Arm = @import("../../../art/form/cyborg/arm_band.zig").Arm;
const entity_mob_gargoyle = @import("../../../entity/mob/gargoyle.zig");
const statue = @import("../statue.zig");
const fight_hit = @import("../hit.zig");
const health = @import("../../../player/health.zig");
const input_control = @import("../../../input/control.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

const built = &game_overworld.built;

fn home_of(set: usize) [2]i32 {
    var left = set;
    for (built.mob_homes, built.mob_kinds) |home, kind| if (kind == .gargoyle) {
        if (left == 0) return home;
        left -= 1;
    };
    unreachable;
}

const Set = struct {
    all: [4]usize = undefined,
    n: usize = 0,

    fn of(game: *const Game) Set {
        var out: Set = .{};
        for (statue.statues) |k| {
            if (statue.owner_of(&game.mobs, k) == null) continue;
            out.all[out.n] = k;
            out.n += 1;
        }
        return out;
    }

    fn slice(self: *const Set) []const usize {
        return self.all[0..self.n];
    }
};

// he alone with his set, the player `off` px from its middle, his first turn over
fn begins(set: usize, off: [2]i32, seed: u32) Game {
    var game = Game.init_plain();
    test_util.arena(&game, &.{home_of(set)}, &.{.gargoyle});
    test_util.feet_at(&game, game.mobs.home_middle(0) + fixed.from_px(off));
    game.tick = seed;
    game.step(.empty);
    return game;
}

const far = [2]i32{ 170, 100 };

fn hit(game: *Game, k: usize) bool {
    return fight_hit.hit_object(game.make_scene(), k);
}

fn his(game: *const Game) usize {
    return entity_mob_gargoyle.statue_of(&game.mobs, 0);
}

fn an_empty(game: *const Game) ?usize {
    const set: Set = .of(game);
    return for (set.slice()) |k| {
        if (!game.progress.gone.isSet(k) and k != his(game)) break k;
    } else null;
}

fn stands_solid(game: *const Game, k: usize) bool {
    return game.solid.isSet(game_overworld.tile_index(built.obj_pos[k]));
}

fn waits(game: *Game, phase: entity_mob_gargoyle.Phase, off: ?[2]i32) !void {
    for (0..900) |_| {
        const mobs = &game.mobs;
        const own = mobs.state[0] == .own;
        if (own and entity_mob_gargoyle.phase_of(mobs, 0) == phase) return;
        if (off) |by| test_util.feet_at(game, mobs.feet(0) + fixed.from_px(by));
        game.vitals.health = 100;
        game.step(.empty);
    }
    return error.NeverCame;
}

test "he sits in any statue of his set, at every level; all stand solid and none is another's" {
    for (0..4) |set| {
        var seen: std.EnumSet(enum { a, b, c, d }) = .empty;
        var levels: u8 = 0;
        for (0..60) |seed| {
            const game = begins(set, far, @intCast(seed * 7));
            const statues: Set = .of(&game);
            try t.expect(entity_mob_gargoyle.in_stone(&game.mobs, 0));
            const at = std.mem.findScalar(usize, statues.slice(), his(&game)).?;
            try t.expectEqual(statue.feet_of(his(&game)), game.mobs.feet(0));
            seen.insert(@fromBackingInt(@intCast(at)));
            levels |= @as(u8, 1) << @intCast(entity_mob_gargoyle.level_of(&game.mobs, 0));
            for (statues.slice()) |k| try t.expect(stands_solid(&game, k));
        }
        const game = begins(set, far, 0);
        try t.expectEqual(Set.of(&game).n, seen.count());
        try t.expectEqual(0b1110, levels);
    }
}

test "his own statue rings, does not break, and he comes; an empty one goes at a blow, a crack" {
    var game = begins(1, far, 3);
    try t.expect(!hit(&game, his(&game)));
    try t.expectEqual(0, game.mobs.shield[0].cracks);
    try t.expect(!game.progress.gone.isSet(his(&game)));
    try t.expect(entity_mob_gargoyle.phase_of(&game.mobs, 0) == .wakes);
    var other = begins(1, far, 3);
    const k = an_empty(&other).?;
    try t.expect(hit(&other, k));
    try t.expect(other.progress.gone.isSet(k) and !stands_solid(&other, k));
    try t.expectEqual(.wakes, entity_mob_gargoyle.phase_of(&other.mobs, 0));
    try t.expectEqual(1, other.mobs.shield[0].cracks);
}

test "whoever comes near has him out of it, whoever stays away never sees him move" {
    var game = begins(0, far, 5);
    for (0..600) |_| game.step(.empty);
    try t.expect(entity_mob_gargoyle.phase_of(&game.mobs, 0) == .stone);
    try waits(&game, .wakes, .{ 0, 30 });
    try waits(&game, .slips, null);
}

test "he goes home to another statue than he came out of, and to it again if it is his last" {
    for (0..4) |set| {
        var game = begins(set, far, 11);
        var was = his(&game);
        for (0..3) |_| {
            try waits(&game, .slips, .{ 0, 30 });
            try waits(&game, .stone, .{ 24, 6 });
            try t.expect(his(&game) != was);
            was = his(&game);
        }
        try t.expectEqual(0, game.mobs.shield[0].cracks);
        while (an_empty(&game)) |k| {
            if (game.mobs.shield[0].cracks == 2) break;
            _ = hit(&game, k);
        }
        if (game.mobs.shield[0].hot()) continue;
        try waits(&game, .slips, null);
        try waits(&game, .stone, .{ 24, 6 });
    }
}

test "three broken, or all of a pair: no stone holds him, a last blow ends him outside" {
    for (0..4) |set| {
        var game = begins(set, far, 2);
        const many = Set.of(&game).n;
        const needs = @min(3, many);
        for (0..needs) |broken| {
            try t.expect(!game.mobs.shield[0].hot());
            const k = an_empty(&game) orelse last: {
                // the last of a set is the one he sits in: he is out of it first
                try waits(&game, .slips, .{ 0, 30 });
                while (game.mobs.state[0] == .own) game.step(.empty);
                break :last his(&game);
            };
            try t.expect(hit(&game, k));
            try t.expect(broken + 1 == needs or !game.mobs.shield[0].hot());
        }
        try t.expect(game.mobs.shield[0].hot());
        // sits he in a fourth, it bursts off him
        while (game.mobs.state[0] == .own) game.step(.empty);
        try t.expect(game.mobs.alive(0));
        try waits(&game, .fails, .{ 24, 6 });
        fight_hit.mob_blow(game.make_scene(), 0, 1, game.player.feet_middle(), 0);
        try t.expect(!game.mobs.alive(0));
        for (0..entity_mob_gargoyle.row.death + 30) |_| game.step(.empty);
        try t.expect(!game.mobs.alive(0));
    }
}

test "once he sleeps his statues stand again, whole and solid; those of one awake never do" {
    var game = begins(2, far, 4);
    for (0..2) |_| _ = hit(&game, an_empty(&game).?);
    for (0..200) |_| {
        game.vitals.health = 100;
        game.step(.empty);
    }
    try t.expectEqual(2, broken_of(&game));
    test_util.feet_at(&game, game.mobs.home_middle(0) + fixed.from_px(.{ -1200, 0 }));
    game.step(.empty);
    game.step(.empty);
    try t.expect(game.mobs.asleep(0));
    try t.expectEqual(0, broken_of(&game));
    const statues: Set = .of(&game);
    for (statues.slice()) |k| try t.expect(stands_solid(&game, k));
}

fn broken_of(game: *const Game) usize {
    const set: Set = .of(game);
    var n: usize = 0;
    for (set.slice()) |k| n += @intFromBool(game.progress.gone.isSet(k));
    return n;
}

test "led about a set by a player who runs round it he never sticks in a statue or a wall" {
    for (0..4) |set| for (0..6) |seed| {
        var game = begins(set, far, @intCast(100 * seed + 1));
        var homes: usize = 0;
        for (0..3000) |tick| {
            const a = @as(f32, @floatFromInt(tick + 500 * seed)) / 70;
            const off = [2]i32{ @intFromFloat(90 * @cos(a)), @intFromFloat(60 * @sin(a)) };
            const middle = game.mobs.home_middle(0);
            // now he runs, now he stands and is raked
            if (tick / 250 % 2 == 0) test_util.feet_at(&game, middle + fixed.from_px(off));
            game.vitals.health = 100;
            const before = entity_mob_gargoyle.phase_of(&game.mobs, 0);
            const timer = game.mobs.timer[0];
            game.step(.empty);
            const now = entity_mob_gargoyle.phase_of(&game.mobs, 0);
            homes += @intFromBool(before == .homes and now == .enters);
            // a way home that never ends is a stuck one
            try t.expect(!(before == .homes and timer == 1));
        }
        try t.expect(homes >= 3);
    };
}

// `fighter` in hand, whatever form it is of
fn wields(game: *Game, fighter: combat.Weapon) void {
    const player = &game.player;
    const of_forms = .{
        .{ .vampire, "sets" },  .{ .pirate, "hats" }, .{ .wolf, "beast" }, .{ .alien, "alien" },
        .{ .zombie, "zombie" },
    };
    inline for (of_forms) |of| {
        const held = if (@hasField(@FieldType(Player, of[1]), "held"))
            &@field(player, of[1]).held
        else
            &@field(player, of[1]);
        for (std.enums.values(@FieldType(@TypeOf(held.*), "set"))) |set| {
            const was = held.set;
            held.set = set;
            if (held.weapon() == fighter) {
                player.form = of[0];
                return;
            }
            held.set = was;
        }
    }
    if (std.meta.stringToEnum(Arm, @tagName(fighter))) |arm| {
        player.form = .cyborg;
        game.skilltree.put_arm_level(arm, 1);
        player.arms.held = arm;
        return;
    }
    player.weapon = fighter;
}

// up at statue `k` with a key pressed or held, true once it is broken
fn breaks_it(fighter: combat.Weapon, key: input_control.Action, held: bool) bool {
    var game = begins(1, far, 3);
    const k = an_empty(&game).?;
    game.skilltree.arms_undrawn = true;
    wields(&game, fighter);
    const at = statue.feet_of(k);
    // the glove goes at nothing with nobody near: he is out of it and beside
    const beside = fighter == .glove;
    if (beside) entity_mob_gargoyle.wakes(&game.mobs, 0);
    test_util.feet_at(&game, at + fixed.from_px(if (beside) .{ -20, 0 } else .{ 0, 14 }));
    game.player.dir = if (beside) .right else .up;
    for (0..200) |tick| {
        game.vitals.health = 100;
        game.vitals.stamina = 7000;
        game.vitals.mana = health.in_parts(game.skilltree.vessel);
        if (beside and game.mobs.state[0] == .chase)
            game.mobs.pos[0] += at + fixed.from_px(.{ 30, 0 }) - game.mobs.feet(0);
        const down = if (held) tick < 90 else tick % 30 == 0;
        game.step(if (down) test_util.press(key) else .empty);
        if (game.progress.gone.isSet(k)) return true;
    }
    return false;
}

test "every weapon, arm and set there is breaks an empty statue at arm's length" {
    var none: usize = 0;
    for (std.enums.values(combat.Weapon)) |fighter| {
        const breaks = for ([_]bool{ false, true }) |held| {
            if (breaks_it(fighter, .attack, held) or breaks_it(fighter, .heavy, held)) break true;
        } else false;
        if (breaks) continue;
        std.debug.print("no statue breaks by {t}\n", .{fighter});
        none += 1;
    }
    try t.expectEqual(0, none);
}
