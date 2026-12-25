//! which of an arm's own sounds a run plays: what its listening test asks of them

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const Game = @import("../../Game.zig");
const input_control = @import("../../input/control.zig");
const arm_sound = @import("arm_sound.zig");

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

/// what one level played bears no other level's number
pub fn only_its_own(heard: Heard, level: u2) !void {
    var each = heard.iterator();
    while (each.next()) |sound| {
        const own = std.mem.trimEnd(u8, @tagName(sound), "_b");
        const digit = own[own.len - 1];
        if (std.ascii.isDigit(digit)) try t.expectEqual('0' + @as(u8, level), digit);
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
