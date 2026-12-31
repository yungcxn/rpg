//! the old screen heard: dead stations as it flies, a blow tears a word out, who comes out counts

const Din = @This();

// blows that met somebody: they take turns
blows: u8 = 0,

const recipe = @import("recipe");
const combat = @import("../../../fight/combat.zig");
const fight_form_zombie_telly = @import("../../../fight/form/zombie/telly.zig");
const player_form_zombie_telly = @import("../../../player/form/zombie/telly.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "old_screen_";
pub const slot = 0;

// ticks, as in the clips they were picked with
const heave_ahead = 28;

fn id(scene: Scene, comptime word: []const u8, nth: usize) recipe.Id {
    return arm_sound.id(set ++ word, player_form_zombie_telly.level_of(scene.player) - 1, nth);
}

fn say(scene: Scene, comptime word: []const u8, nth: usize) void {
    scene.put(id(scene, word, nth), arm_sound.set_gain, 0, arm_sound.pitch(nth));
}

// from where it is
fn tells(scene: Scene, comptime word: []const u8, at: [2]f32, nth: usize) void {
    arm_sound.heard(scene, id(scene, word, nth), at, arm_sound.pitch(nth));
}

/// a new tick of his move: what starts on it
pub fn moves(scene: Scene, move: combat.Move, tick: u32) void {
    const telly = fight_form_zombie_telly;
    const gain = player_form_zombie_telly.level_of(scene.player) - 1;
    switch (telly.act_of(move) orelse return) {
        .winds, .comes_back, .goes_again => if (tick == telly.swings(move).?[0]) {
            swings(scene, scene.player.zombie.cable);
        },
        .whirls => if (telly.turn_begins(tick, gain)) say(scene, "pass", tick),
        .slows => if (tick == 0) say(scene, "slow", 0),
        .slams => {
            const at = telly.slams_at(gain);
            // held it turns into another before that
            if (tick == @max(telly.heavy_windup, at -| heave_ahead)) say(scene, "heave", 0);
            if (tick == at) say(scene, "slam_great", 0);
        },
        .opens => if (tick == telly.stands_at) say(scene, "set", 0),
        .frees => if (tick == 0) say(scene, "go_great", 0),
    }
}

fn swings(scene: Scene, cable: u2) void {
    switch (cable) {
        0, 1 => say(scene, "swing1", 0),
        2 => say(scene, "swing2", 0),
        3 => say(scene, "swing3", 0),
    }
}

/// it met somebody with so much of the cable out; the cable alone and a face are the least
pub fn hits(self: *Din, scene: Scene, cable: u2) void {
    switch (cable) {
        0, 1 => say(scene, "hit1", self.blows),
        2 => say(scene, "hit2", self.blows),
        3 => say(scene, "hit3", self.blows),
    }
    self.blows +%= 1;
}

/// the face jumps out of the glass, the first of them speaks
pub fn jumps_out(scene: Scene) void {
    say(scene, "picture", 0);
}

/// it is at rest beside him again
pub fn comes_down(scene: Scene) void {
    say(scene, "down", 0);
}

/// who is in there comes further out
pub fn comes_out(scene: Scene, stage: u2) void {
    switch (stage) {
        0 => {},
        1 => say(scene, "out1", 0),
        2 => say(scene, "out2", 0),
        3 => say(scene, "out3", 0),
    }
}

/// a hand tears the ground
pub fn claws(scene: Scene, nth: usize) void {
    say(scene, "claw", nth);
}

/// a hand has somebody
pub fn takes(scene: Scene) void {
    say(scene, "take", 0);
}

/// what happens to one who is out of it
pub const Out = enum { treads, strikes, comes_apart, goes_home, is_in };

pub fn runs(scene: Scene, what: Out, at: [2]f32, nth: usize) void {
    switch (what) {
        .treads => tells(scene, "step", at, nth),
        .strikes => tells(scene, "ran", at, nth),
        .comes_apart => tells(scene, "apart", at, 0),
        .goes_home => tells(scene, "home", at, 0),
        .is_in => tells(scene, "in", at, 0),
    }
}

/// each tick it is his
pub fn step(scene: Scene) void {
    const player = scene.player;
    if (player.mode != .attack or player.move != fight_form_zombie_telly.whirls) return;
    scene.sounds.held[slot] = .{
        .loop = @backingInt(id(scene, "whirl_hold", 0)),
        .gain = arm_sound.set_gain,
    };
}
