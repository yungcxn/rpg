//! which of an arm's own sounds a run plays: what its listening test asks of them

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const Game = @import("../../Game.zig");
const input_control = @import("../../input/control.zig");
const health = @import("../../player/health.zig");
const arm_sound = @import("arm_sound.zig");
const fixed = @import("engine:fixed.zig");
const test_util = @import("../test_util.zig");

pub const Heard = std.EnumSet(recipe.Id);

fn ours(sound: recipe.Id, comptime arm: []const u8) bool {
    return std.mem.startsWith(u8, @tagName(sound), arm ++ "_");
}

/// a tick of the game, what `arm` ("cyborg_umbrella") plays in it goes into `set`
pub fn listens(
    game: *Game,
    keys: input_control.Actions,
    comptime arm: []const u8,
    set: *Heard,
) !void {
    game.step(keys);
    for (game.sounds.slice()) |entry| if (ours(entry.sound, arm)) {
        try t.expect(entry.gain <= arm_sound.set_gain);
        set.insert(entry.sound);
    };
    for (game.sounds.held) |want| {
        if (want.gain == 0) continue;
        for ([_]u16{ want.head, want.loop }) |clip| {
            const sound = std.enums.fromInt(recipe.Id, clip) orelse continue;
            if (ours(sound, arm)) set.insert(sound);
        }
    }
}

/// the words `arm` says, in order; the first foe is put back each tick, he never tires
pub fn Log(comptime arm: []const u8) type {
    return struct {
        said: [64][]const u8 = undefined,
        n: usize = 0,
        set: Heard = .empty,

        const Self = @This();

        pub fn run(log: *Self, game: *Game, keys: input_control.Actions, ticks: usize) !void {
            const at = game.mobs.pos[0];
            for (0..ticks) |_| {
                game.mobs.pos[0] = at;
                game.vitals.stamina = (health.Vitals{}).stamina;
                try listens(game, keys, arm, &log.set);
                for (game.sounds.slice()) |entry| {
                    // nothing is lent
                    for ([_]recipe.Id{ .swing, .thud }) |lent| try t.expect(entry.sound != lent);
                    if (!ours(entry.sound, arm)) continue;
                    log.said[log.n] = word_of(@tagName(entry.sound)[arm.len + 1 ..]);
                    log.n += 1;
                }
            }
        }

        pub fn is(log: *const Self, wanted: []const []const u8) !void {
            errdefer for (log.said[0..log.n]) |word| std.debug.print("M {s}\n", .{word});
            try t.expectEqual(wanted.len, log.n);
            for (wanted, log.said[0..log.n]) |word, said| try t.expectEqualStrings(word, said);
        }

        pub fn count(log: *const Self, word: []const u8) usize {
            var out: usize = 0;
            for (log.said[0..log.n]) |said| out += @intFromBool(std.mem.eql(u8, said, word));
            return out;
        }
    };
}

// without its take and its level
fn word_of(name: []const u8) []const u8 {
    const first = std.mem.cutSuffix(u8, name, "_b") orelse name;
    const leveled = first.len > 2 and first[first.len - 2] == '_';
    return if (leveled) first[0 .. first.len - 2] else first;
}

/// one who comes into the blow after another was met is no louder than the first
pub fn late_foe(game: *Game, key: input_control.Actions, comptime arm: []const u8) !void {
    game.mobs.n = 2;
    test_util.still(game, 1);
    const plenty = 1000;
    for (0..2) |i| game.mobs.hp[i] = plenty;
    const at = game.mobs.feet(0);
    game.mobs.pos[1] += at + fixed.from_px(.{ 300, 0 }) - game.mobs.feet(1);
    var heard: Heard = .empty;
    try listens(game, key, arm, &heard);
    for (0..60) |_| if (game.mobs.hp[0] == plenty) try listens(game, .empty, arm, &heard);
    game.mobs.pos[1] += at - game.mobs.feet(1);
    for (0..12) |_| try listens(game, .empty, arm, &heard);
    try t.expect(game.mobs.hp[1] < plenty);
}

/// every sound of the arm was heard, in one of its takes, but those of `never`
pub fn every_word(heard: Heard, comptime arm: []const u8, never: []const recipe.Id) !void {
    var missing: usize = 0;
    for (std.enums.values(recipe.Id)) |sound| {
        if (!ours(sound, arm) or std.mem.endsWith(u8, @tagName(sound), "_b")) continue;
        const silent = std.mem.findScalar(recipe.Id, never, sound) != null;
        if (silent or was_heard(heard, @tagName(sound))) continue;
        std.debug.print("M never heard: {t}\n", .{sound});
        missing += 1;
    }
    try t.expectEqual(0, missing);
}

fn was_heard(heard: Heard, name: []const u8) bool {
    var each = heard;
    var all = each.iterator();
    return while (all.next()) |sound| {
        const said = @tagName(sound);
        if (std.mem.eql(u8, std.mem.cutSuffix(u8, said, "_b") orelse said, name)) break true;
    } else false;
}

/// what one level played bears no other level's number
pub fn only_its_own(heard: Heard, level: u2) !void {
    var each = heard.iterator();
    while (each.next()) |sound| {
        const own = std.mem.trimEnd(u8, @tagName(sound), "_b");
        const digit = own[own.len - 1];
        // a word may end in a number of its own
        const is_leveled = std.ascii.isDigit(digit) and own[own.len - 2] == '_';
        if (is_leveled) try t.expectEqual('0' + @as(u8, level), digit);
    }
}

/// every sound of the arm was heard, those of `never` were not
pub fn all_but(heard: Heard, comptime arm: []const u8, never: []const recipe.Id) !void {
    var missing: usize = 0;
    for (std.enums.values(recipe.Id)) |sound| {
        if (!ours(sound, arm)) continue;
        const silent = std.mem.findScalar(recipe.Id, never, sound) != null;
        if (heard.contains(sound) != silent) continue;
        std.debug.print("M {s}: {t}\n", .{ if (silent) "heard now" else "never heard", sound });
        missing += 1;
    }
    try t.expectEqual(0, missing);
}
