//! the plough heard: the ground torn open root by root, one crack of wheat, then its dry rattle

const Din = @This();

// blows that met somebody, whom the wheat holds: they take turns
blows: u8 = 0,
held: u8 = 0,
// ticks till the wheat is up after his heel
grows_in: u8 = 0,

const std = @import("std");
const recipe = @import("recipe");
const combat = @import("../../../fight/combat.zig");
const fight_form_zombie_plough = @import("../../../fight/form/zombie/plough.zig");
const player_form_zombie_plough = @import("../../../player/form/zombie/plough.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const own_fight = fight_form_zombie_plough;
const set = "root_plough_";
pub const slot = 0;

// ticks, as in the clips they were picked with
const taut_ahead = 12;
const heel_ahead = 12;
const wheat_after = 2;
const heaves_at = 6;
const set_at = 20;

fn id(scene: Scene, comptime word: []const u8, nth: usize) recipe.Id {
    return arm_sound.id(set ++ word, player_form_zombie_plough.level_of(scene.player) - 1, nth);
}

fn say(scene: Scene, comptime word: []const u8, nth: usize) void {
    scene.put(id(scene, word, nth), arm_sound.set_gain, 0, arm_sound.pitch(nth));
}

/// a new tick of his move: what starts on it; `bare`: a furrow lies open
pub fn moves(scene: Scene, move: combat.Move, tick: u32, bare: bool) void {
    switch (own_fight.act_of(move) orelse return) {
        .tears => if (tick == own_fight.leaps_at - taut_ahead) say(scene, "taut", 0),
        .stamps => if (tick == own_fight.stamps_at - heel_ahead) say(scene, "heel", 0),
        .hauls => {
            // nothing to press up: only the rope is heard
            if (!bare) return if (tick == 0) say(scene, "taut", 0);
            const gain = player_form_zombie_plough.level_of(scene.player) - 1;
            const presses = own_fight.stages[gain];
            if (tick == 0) say(scene, "press1", 0);
            if (tick == own_fight.stage_ticks) say(scene, "press2", 0);
            if (tick == 2 * own_fight.stage_ticks and presses == 3) say(scene, "press3", 0);
        },
        .pulls, .lets_go, .bursts => {},
    }
}

/// the share bites and leaps up to him
pub fn tears(scene: Scene) void {
    say(scene, "tear", 0);
}

/// it is out of the ground
pub fn stops(scene: Scene) void {
    say(scene, "stop", 0);
}

/// somebody was turned under
pub fn hits(self: *Din, scene: Scene) void {
    say(scene, "hit", self.blows);
    self.blows +%= 1;
}

/// his heel goes down; `grows`: there is wheat to come up
pub fn stamps(self: *Din, scene: Scene, grows: bool) void {
    say(scene, "stamp", 0);
    if (grows) self.grows_in = wheat_after;
}

/// let go, all of it at once, or there was none
pub fn bursts(scene: Scene, grows: bool) void {
    if (grows) say(scene, "burst_great", 0) else say(scene, "stamp", 0);
}

/// somebody is in the wheat, px of the world
pub fn takes(self: *Din, scene: Scene, at: [2]f32) void {
    arm_sound.heard(scene, id(scene, "in", self.held), at, arm_sound.pitch(self.held));
    self.held +%= 1;
}

/// a field of it is only straw
pub fn withers(scene: Scene, at: [2]f32) void {
    arm_sound.heard(scene, id(scene, "straw", 0), at, 0);
}

/// each tick it is his; `drags`: it tears on behind him
pub fn step(self: *Din, scene: Scene, drags: bool) void {
    if (self.grows_in > 0) {
        self.grows_in -= 1;
        if (self.grows_in == 0) say(scene, "wheat_great", 0);
    }
    const player = scene.player;
    if (player.mode != .attack) switch (player.zombie.plough.since_turned) {
        heaves_at => say(scene, "heave", 0),
        set_at => say(scene, "set", 0),
        else => {},
    };
    if (drags) scene.sounds.held[slot] = .{
        .loop = @backingInt(id(scene, "pull_hold", 0)),
        .gain = arm_sound.set_gain,
    };
}

test "root plough heard: its words fall inside the moves they belong to" {
    const t = std.testing;
    try t.expect(own_fight.leaps_at >= taut_ahead);
    try t.expect(own_fight.stamps_at >= heel_ahead);
    try t.expect(set_at < player_form_zombie_plough.turn_ticks);
}
