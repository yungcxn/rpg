//! the candelabra heard: a candle clock, it ticks as he pushes it, each blow is iron and then nails

const Din = @This();

// blows that met somebody: they take turns
blows: u8 = 0,

const std = @import("std");
const recipe = @import("recipe");
const combat = @import("../../../fight/combat.zig");
const fight_form_zombie_candelabra = @import("../../../fight/form/zombie/candelabra.zig");
const player_form_zombie_candelabra = @import("../../../player/form/zombie/candelabra.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const own_fight = fight_form_zombie_candelabra;
const set = "nail_candelabra_";
pub const slot = 0;

// ticks, as in the clips they were picked with
const falls_ahead = 14;
const hauled_after = 4;
const upright_after = 26;
const rises_after = 21;
const stands_after = 43;
const turns_from = 2;
const turns_until = 18;
const pushes_from = 4;

fn id_at(scene: Scene, comptime word: []const u8, nth: usize) recipe.Id {
    const level = player_form_zombie_candelabra.level_of(scene.player) - 1;
    return arm_sound.id(set ++ word, level, nth);
}

fn say(scene: Scene, comptime word: []const u8, nth: usize) void {
    scene.put(id_at(scene, word, nth), arm_sound.set_gain, 0, arm_sound.pitch(nth));
}

/// a new tick of his move: what starts on it
pub fn moves(scene: Scene, move: combat.Move, tick: u32) void {
    const act = own_fight.act_of(move) orelse return;
    switch (act) {
        .fells => {
            if (tick == 0) say(scene, "lean", 0);
            if (tick == own_fight.falls_at - falls_ahead) say(scene, "fall", 0);
            if (tick == own_fight.falls_at) say(scene, "fell_great", 0);
        },
        .fells_big => {
            if (tick == 0) say(scene, "lean", 0);
            if (tick == own_fight.falls_on_big_at - falls_ahead) say(scene, "fall", 0);
            if (tick == own_fight.falls_on_big_at) say(scene, "fell_great", 0);
        },
        .sweeps => {
            if (tick == 0) say(scene, "grip", 0);
            if (tick == own_fight.sweeps_from) say(scene, "sweep", 0);
            if (tick == own_fight.swept_at) say(scene, "lies", 0);
        },
        .tears => {
            if (tick == 0) say(scene, "grip", 0);
            if (tick == own_fight.tears_from) say(scene, "tear", 0);
            if (tick == own_fight.goes_up_at) say(scene, "blaze_great", 0);
            if (tick == own_fight.torn_up_at) say(scene, "stand", 0);
        },
        .grinds => {
            if (tick == 0) say(scene, "grip", 0);
            // its foot turns on him
            if (tick == own_fight.grinds_at) say(scene, "roll", 0);
        },
        .rams => {
            if (tick == 0) say(scene, "lift", 0);
            if (tick == own_fight.rams_at) say(scene, "ram_great", 0);
            if (tick == own_fight.rams_at + rises_after) say(scene, "raise", 0);
            if (tick == own_fight.rams_at + stands_after) say(scene, "stand", 0);
        },
        .draws => if (tick == 0) say(scene, "draw", 0),
        .pushes, .lights_up => {},
    }
    const gain = player_form_zombie_candelabra.level_of(scene.player) - 1;
    const hauls_from = own_fight.hauls_from(act, gain) orelse return;
    if (tick == hauls_from + hauled_after) say(scene, "raise", 0);
    if (tick == hauls_from + upright_after) say(scene, "stand", 0);
}

/// it met somebody on its way round, or its wheel did
pub fn hits(self: *Din, scene: Scene) void {
    say(scene, "hit", self.blows);
    self.blows +%= 1;
}

/// wax or fire is on somebody: a nail
pub fn drips(scene: Scene, at: [2]f32) void {
    arm_sound.heard(scene, id_at(scene, "wax", 0), at, 0);
}

/// a row of fires runs off ahead of it
pub fn runs(scene: Scene) void {
    say(scene, "run", 0);
}

/// he stops pushing it
pub fn stops(scene: Scene) void {
    say(scene, "stop", 0);
}

/// the hour is struck
pub fn is_lit(scene: Scene) void {
    say(scene, "lit", 0);
}

/// the wheel is off its trunk, and home again
pub fn rolls(scene: Scene) void {
    say(scene, "roll", 0);
}
pub fn rolled(scene: Scene) void {
    say(scene, "rolled", 0);
}

/// each tick it is his
pub fn step(scene: Scene) void {
    const player = scene.player;
    if (player.mode == .idle) switch (player.zombie.candelabra.since_turned) {
        turns_from => say(scene, "raise", 0),
        turns_until => say(scene, "stand", 0),
        else => {},
    };
    if (player.mode != .attack or player.move != own_fight.pushes) return;
    if (player.mode_ticks < pushes_from) return;
    scene.sounds.held[slot] = .{
        .loop = @backingInt(id_at(scene, "push_hold", 0)),
        .gain = arm_sound.set_gain,
    };
}

test "nail candelabra heard: its words fall inside the moves they belong to" {
    const t = std.testing;
    try t.expect(own_fight.falls_at >= falls_ahead);
    try t.expect(own_fight.falls_on_big_at >= falls_ahead);
    try t.expect(own_fight.rams_at + stands_after < own_fight.ticks_of(.ram));
    try t.expect(own_fight.torn_up_at < own_fight.ticks_of(.tear));
    try t.expect(upright_after < own_fight.ticks_of(.up));
    try t.expect(turns_until < player_form_zombie_candelabra.turn_ticks);
}
