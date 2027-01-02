//! the haul heard: the hook, his boots, each pull, the tear, and what then lies there

const std = @import("std");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const BladeBeat = @import("../../../art/weapon/BladeBeat.zig");
const Innards = @import("../../../art/weapon/dreck/Innards.zig");
const haul = @import("../../../art/weapon/dreck/haul.zig");
const arm_sound = @import("../arm_sound.zig");
const Scene = @import("../../Scene.zig");

const film_ticks = BladeBeat.film_ticks;
// the tear stands just over the Hedgecutter's chop, the pulls where his stabs are
const gain = Mixer.gain_of(0.5);
// ticks a pull is heard before he moves, and the tear runs before it is off
const pull_ahead = 3;
const tear_ahead = 4;
/// film frames after it was let go: the last gulp, the two sparks at its ends
const stirs = 14;

/// what he hauls at and with
pub const Hauled = struct { level: u2, big: bool, kind: Innards.Kind };

/// tick `tick` of the haul
pub fn hauls(scene: Scene, hauled: Hauled, film: *const haul.Film, tick: u16) void {
    for (film.cues, 0..) |cue, nth| {
        if (tick + ahead(cue.word) != cue.at * film_ticks) continue;
        scene.put(said(hauled, cue.word, nth), gain, 0, 0);
    }
    if (tick + tear_ahead == film.gives * film_ticks) {
        scene.put(of(hauled.kind, "gives", hauled.level), gain, 0, 0);
    }
}

/// the torn end comes down on someone; on nobody it only slaps on the ground
pub fn cracks(scene: Scene, hauled: Hauled) void {
    scene.put(of(hauled.kind, "cracks", hauled.level), gain, 0, 0);
}

/// a film frame of a rope he let go of; `lay`: it lay there the frame before
pub fn lies(scene: Scene, rope: *const Innards, lay: bool) void {
    const fallen = rope.fallen orelse return;
    const at = [2]f32{ @floatCast(rope.rests_at[0]), @floatCast(rope.rests_at[1]) };
    if (rope.slapped and !lay) heard(scene, of(rope.kind, "slaps", rope.level), at);
    if (fallen == stirs) heard(scene, switch (rope.kind) {
        .guts => arm_sound.id("dreck_gulp", rope.level, 0),
        .cables => arm_sound.id("dreck_sparks", rope.level, 0),
    }, at);
    if (fallen == Innards.lies) heard(scene, switch (rope.kind) {
        .guts => arm_sound.id("dreck_dries", rope.level, 0),
        .cables => arm_sound.id("dreck_fuse", rope.level, 0),
    }, at);
}

fn heard(scene: Scene, id: recipe.Id, at: [2]f32) void {
    arm_sound.heard_at(scene, id, at, 0, gain);
}

fn ahead(word: haul.Word) u16 {
    return switch (word) {
        .heaves, .heaves_again, .heaves_out => pull_ahead,
        .hooks, .slips_out, .turns, .boots, .pulled_back, .pulled_again, .swings => 0,
    };
}

fn said(hauled: Hauled, word: haul.Word, nth: usize) recipe.Id {
    const level = hauled.level;
    return switch (word) {
        .hooks => arm_sound.id("dreck_hooks", level, 0),
        .slips_out => of(hauled.kind, "slips", level),
        .turns => of(hauled.kind, "turns", level),
        .boots => arm_sound.id("dreck_boots", level, nth),
        .heaves => if (hauled.big)
            of(hauled.kind, "heaves3", level)
        else
            of(hauled.kind, "heaves1", level),
        .heaves_again => again(hauled.kind, "heaves4", level),
        .heaves_out => of(hauled.kind, "heaves2", level),
        .pulled_back => of(hauled.kind, "pulled1", level),
        .pulled_again => again(hauled.kind, "pulled2", level),
        .swings => of(hauled.kind, "swings", level),
    };
}

fn of(kind: Innards.Kind, comptime word: []const u8, level: u2) recipe.Id {
    return switch (kind) {
        .guts => arm_sound.id("dreck_gut_" ++ word, level, 0),
        .cables => arm_sound.id("dreck_wire_" ++ word, level, 0),
    };
}

// the third knife needs no second pull
fn again(kind: Innards.Kind, comptime word: []const u8, level: u2) recipe.Id {
    const guts = [2]recipe.Id{
        @field(recipe.Id, "dreck_gut_" ++ word ++ "_1"),
        @field(recipe.Id, "dreck_gut_" ++ word ++ "_2"),
    };
    const cables = [2]recipe.Id{
        @field(recipe.Id, "dreck_wire_" ++ word ++ "_1"),
        @field(recipe.Id, "dreck_wire_" ++ word ++ "_2"),
    };
    return switch (kind) {
        .guts => guts[level],
        .cables => cables[level],
    };
}

test "dreck: the last pull is out as the tear runs up, each pull before the next word" {
    const t = std.testing;
    const audio_sfx = @import("../../../audio/sfx.zig");
    const tick = @import("engine:audio/synth.zig").rate / 60;
    // what of a pull may still be heard under the next word: its breath
    const under = 8;
    for (std.enums.values(Innards.Kind)) |kind| for (0..3) |level| {
        for ([_]bool{ false, true }) |big| {
            errdefer std.debug.print("{t} {d} {}\n", .{ kind, level, big });
            const film = haul.of(@intCast(level), .{ .big = big, .deep = false }, .side);
            const hauled: Hauled = .{ .level = @intCast(level), .big = big, .kind = kind };
            for (film.cues, 0..) |cue, nth| switch (cue.word) {
                .heaves, .heaves_again => {
                    const next = film.cues[nth + 1].at * film_ticks;
                    const from = cue.at * film_ticks - pull_ahead;
                    const long = audio_sfx.bank.decoded(said(hauled, cue.word, nth)).len / tick;
                    try t.expect(from + long >= next - film_ticks and from + long <= next + under);
                },
                .heaves_out => try t.expect(cue.at < film.gives and
                    film.gives * film_ticks >= cue.at * film_ticks + tear_ahead),
                .hooks, .slips_out, .turns, .boots, .pulled_back, .pulled_again, .swings => {},
            };
        }
    };
}
