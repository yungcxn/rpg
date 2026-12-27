//! the Moon Sword heard: the stone before its tide, the stones it moves, a held breath, its fall

const std = @import("std");
const recipe = @import("recipe");
const BladeBeat = @import("../../../art/weapon/BladeBeat.zig");
const moon_beats = @import("../../../art/weapon/moon/beats.zig");
const Tide = @import("../../../art/weapon/moon/Tide.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "moon_";
// ticks the air of a stroke starts before its tide: drawn flat, over his head
const flat_ahead = 8;
const tall_ahead = 10;
/// ticks the frost on a crest runs up to its fall: the heavy, charged, seen from above
const frost_ticks = [3]u16{ 34, 42, 20 };

/// a tide under way as it is heard
pub const Heard = struct { kind: Tide.Kind, nth: u8, age: u16 };

fn say(scene: Scene, comptime word: []const u8, level: usize) void {
    const id = arm_sound.id(set ++ word, level, take(scene));
    scene.put(id, arm_sound.set_gain, 0, 0);
}

fn take(scene: Scene) usize {
    return scene.tick / 16 % 2;
}

/// the air of stroke `id`, its tide `starts` ticks into the move
pub fn swings(scene: Scene, id: moon_beats.Id, tick: u32, starts: u32) void {
    if (tick != starts -| air_ahead(id)) return;
    const level = scene.player.gain;
    switch (id) {
        .ebb => say(scene, "reaps", level),
        .flood, .rise, .lunge => say(scene, "turns", level),
        .breaker, .held_breaker, .sweep => say(scene, "scoops", level),
        .cleave, .charged, .tops, .run, .riposte => say(scene, "cleaves", level),
        .parry => {},
    }
}

fn air_ahead(id: moon_beats.Id) u16 {
    return switch (id) {
        .cleave, .charged, .tops, .run, .riposte => tall_ahead,
        .ebb, .flood, .breaker, .held_breaker, .sweep, .rise, .lunge, .parry => flat_ahead,
    };
}

/// the stone goes into the ground under a cleave
pub fn digs(scene: Scene, charged: bool) void {
    const level = scene.player.gain;
    if (charged) say(scene, "digs2", level) else say(scene, "digs1", level);
}

/// basalt on a body
pub fn struck_id(scene: Scene, level: usize) recipe.Id {
    return arm_sound.id(set ++ "struck", level, take(scene));
}

/// the wave takes someone up: soft, inside of it
pub fn bump_id(level: usize) recipe.Id {
    return arm_sound.id(set ++ "bump", level, 0);
}

/// a tide begins, its head at `at`, px
pub fn opens(scene: Scene, tide_heard: Heard, tide: *const Tide, at: [2]f32) void {
    const id = begins(tide_heard, tide.side_way(), tide.level, take(scene));
    arm_sound.heard(scene, id, at, 0);
}

/// what of it is heard later, by its age
pub fn runs(scene: Scene, tide_heard: Heard, tide: *const Tide, at: [2]f32) void {
    const level: usize = tide.level;
    const falls = ticks_of(tide.breaks() orelse return);
    if (tide.ridden) {
        const which = frost(tide_heard.kind, tide.side_way());
        const ids = [3]recipe.Id{ .moon_frost1_3, .moon_frost2_3, .moon_frost3_3 };
        if (tide_heard.age + frost_ticks[which] == falls) {
            arm_sound.heard(scene, ids[which], at, 0);
        }
    }
    if (tide_heard.age == falls) arm_sound.heard(scene, breaks(tide_heard.kind, level), at, 0);
}

fn ticks_of(frame: f64) u16 {
    return @intFromFloat(frame * BladeBeat.film_ticks);
}

fn frost(kind: Tide.Kind, side: bool) usize {
    if (!side) return 2;
    return @intFromBool(kind == .charged);
}

fn begins(tide: Heard, side: bool, level: usize, nth: usize) recipe.Id {
    return switch (tide.kind) {
        .ebb => arm_sound.id(set ++ "ebb1", level, 0),
        // the first wash comes from far, the next ones from nearer and with more in them
        .draws => if (tide.nth == 0)
            arm_sound.id(set ++ "ebb1", level, 0)
        else
            arm_sound.id(set ++ "ebb2", level, tide.nth),
        .long_ebb => if (tide.nth == 0)
            arm_sound.id(set ++ "tow1", level, 0)
        else
            arm_sound.id(set ++ "tow2", level, 0),
        .home => .moon_home_3,
        .flood, .ripple, .channel => arm_sound.id(set ++ "flood", level, nth),
        .breaker, .held_breaker, .heavy, .charged => rolls(tide.kind, side, level),
    };
}

// it rolls as long as it stands, seen from above that is shorter
fn rolls(kind: Tide.Kind, side: bool, level: usize) recipe.Id {
    return switch (kind) {
        .breaker => if (side)
            arm_sound.id(set ++ "rolls1", level, 0)
        else
            arm_sound.id(set ++ "rolls5", level, 0),
        .held_breaker => if (side)
            arm_sound.id(set ++ "rolls2", level, 0)
        else
            arm_sound.id(set ++ "rolls5", level, 0),
        .heavy => if (side)
            arm_sound.id(set ++ "rolls3", level, 0)
        else
            arm_sound.id(set ++ "rolls6", level, 0),
        .charged => if (side)
            arm_sound.id(set ++ "rolls4", level, 0)
        else
            arm_sound.id(set ++ "rolls6", level, 0),
        .ebb, .flood, .home, .draws, .long_ebb, .ripple, .channel => unreachable,
    };
}

fn breaks(kind: Tide.Kind, level: usize) recipe.Id {
    return switch (kind) {
        .breaker => arm_sound.id(set ++ "breaks1", level, 0),
        .held_breaker => arm_sound.id(set ++ "breaks2", level, 0),
        .heavy => arm_sound.id(set ++ "breaks3", level, 0),
        .charged => arm_sound.id(set ++ "breaks4", level, 0),
        .ebb, .flood, .home, .draws, .long_ebb, .ripple, .channel => unreachable,
    };
}

test "moon: a wave holds its breath before it falls, the frost on it runs until the fall" {
    const t = std.testing;
    const audio_sfx = @import("../../../audio/sfx.zig");
    const rate = @import("engine:audio/synth.zig").rate;
    const tick = rate / 60;
    const breath = 9;
    for ([_]Tide.Kind{ .breaker, .held_breaker, .heavy, .charged }) |kind| {
        for (0..3) |level| for ([_]@FieldType(Tide, "dir"){ .right, .down, .up }) |dir| {
            errdefer std.debug.print("{t} {d} {t}\n", .{ kind, level, dir });
            const tide: Tide = .of(kind, @intCast(level), dir, 0);
            const falls: usize = ticks_of(tide.breaks().?);
            const long = audio_sfx.bank.decoded(rolls(kind, tide.side_way(), level)).len;
            try t.expect(long / tick + breath <= falls);
            if (!tide.ridden) continue;
            const which = frost(kind, tide.side_way());
            try t.expect(frost_ticks[which] < falls);
            const ids = [3]recipe.Id{ .moon_frost1_3, .moon_frost2_3, .moon_frost3_3 };
            const runs_for = audio_sfx.bank.decoded(ids[which]).len / tick;
            try t.expect(runs_for >= frost_ticks[which] - 2 and runs_for <= frost_ticks[which] + 4);
        };
    }
}

test "moon: the air of every stroke has room before its tide" {
    for (std.enums.values(moon_beats.Id)) |id| for (std.enums.values(moon_beats.View)) |view| {
        if (id == .parry) continue;
        const from = moon_beats.of(id, view).strikes().from + moon_beats.starts(id);
        try std.testing.expect(from >= air_ahead(id));
    };
}
