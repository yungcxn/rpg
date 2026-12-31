//! the gallows heard: a hanging in its order, the drum stops, the trap falls, one stroke after it

const Din = @This();

// blows, hands on the boards: they take turns
blows: u8 = 0,
hands: u8 = 0,
// one of those the ropes let go of is down already
landed: bool = false,
// ticks till the drum's last stroke, which comes only if nothing else did
strokes_in: u8 = 0,

const std = @import("std");
const recipe = @import("recipe");
const fight_form_zombie_gallows = @import("../../../fight/form/zombie/gallows.zig");
const player_form_zombie_gallows = @import("../../../player/form/zombie/gallows.zig");
const combat = @import("../../../fight/combat.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const own_fight = fight_form_zombie_gallows;
const set = "drum_gallows_";
pub const slot = 0;

// ticks, as in the clips they were picked with
const winch_ahead = 16;
const winch_ahead_again = 14;
const roll_ahead = 40;
const last_stroke_after = 58;
/// ticks into the haul that the winch takes it
pub const hauled_at = 6;
/// ticks into a pull he hauls at the rope
pub const pulls_at = 4;

fn id(scene: Scene, comptime word: []const u8, nth: usize) recipe.Id {
    return arm_sound.id(set ++ word, player_form_zombie_gallows.level_of(scene.player) - 1, nth);
}

fn say(self: *Din, scene: Scene, comptime word: []const u8, nth: usize) void {
    self.strokes_in = 0;
    scene.put(id(scene, word, nth), arm_sound.set_gain, 0, arm_sound.pitch(nth));
}

// from where it is, px of the world
fn tells(self: *Din, scene: Scene, comptime word: []const u8, at: [2]f32, nth: usize) void {
    self.strokes_in = 0;
    arm_sound.heard(scene, id(scene, word, nth), at, arm_sound.pitch(nth));
}

/// a new tick of his move: what starts on it; `hung`: how many hang there
pub fn moves(self: *Din, scene: Scene, move: combat.Move, tick: u32, hung: u2) void {
    switch (own_fight.act_of(move) orelse return) {
        .nooses, .nooses_again, .rounds, .runs_out => {},
        .drags => if (tick == 0) self.say(scene, "pull", 0),
        .sways => if (own_fight.passes(tick)) switch (hung) {
            0, 1 => self.say(scene, "pass1", tick / own_fight.swing_ticks),
            2 => self.say(scene, "pass2", tick / own_fight.swing_ticks),
            3 => self.say(scene, "pass3", tick / own_fight.swing_ticks),
        },
        .steadies => if (tick == 0) self.say(scene, "still", 0),
        // the post comes free: the last stroke may still come
        .takes_home => if (tick == own_fight.home_at) {
            scene.put(id(scene, "free", 0), arm_sound.set_gain, 0, 0);
        },
    }
}

/// a noose is ready in his hand
pub fn winds(self: *Din, scene: Scene, again: bool, tick: u32) void {
    const ahead: u32 = if (again) winch_ahead_again else winch_ahead;
    if (tick == own_fight.cast_of(again).leaves - ahead) self.say(scene, "whip", 0);
}

pub fn throws(self: *Din, scene: Scene) void {
    self.say(scene, "throw", 0);
}

/// the rope is at its end, round one more of `hung`
pub fn snaps(self: *Din, scene: Scene, hung: u2) void {
    switch (hung) {
        0, 1 => self.say(scene, "close1", 0),
        2 => self.say(scene, "close2", 0),
        3 => self.say(scene, "close3", 0),
    }
}

pub fn hauls_up(self: *Din, scene: Scene) void {
    self.say(scene, "up", 0);
}

/// an empty rope runs back
pub fn reels(self: *Din, scene: Scene) void {
    self.say(scene, "reel", 0);
}

/// who hangs there has met one with himself, `hung` beside the dead one
pub fn knocks(self: *Din, scene: Scene, hung: u2) void {
    switch (hung) {
        0 => self.say(scene, "knock1", self.blows),
        1 => self.say(scene, "knock2", self.blows),
        2 => self.say(scene, "knock3", self.blows),
        3 => self.say(scene, "knock4", self.blows),
    }
    self.blows +%= 1;
}

/// one who hung there is spent
pub fn breaks(self: *Din, scene: Scene) void {
    self.say(scene, "break", 0);
}

/// `tick` of the turn with all of it: the roll ends as the ropes let go, then nothing
pub fn goes_round(self: *Din, scene: Scene, tick: u32) void {
    // held with nobody to throw it turns into another before that
    const rolls_at = comptime @max(own_fight.winds, own_fight.lets_at - roll_ahead);
    if (tick == rolls_at) self.say(scene, "round", 0);
    if (tick == own_fight.lets_at) {
        self.say(scene, "let", 0);
        self.landed = false;
    }
}

/// one of them is down: under the first the floor goes
pub fn lands(self: *Din, scene: Scene) void {
    if (self.landed) self.say(scene, "land", self.blows) else self.say(scene, "land1_great", 0);
    self.landed = true;
    self.blows +%= 1;
}

pub fn lifts(self: *Din, scene: Scene) void {
    self.say(scene, "lift", 0);
}

pub fn plants(self: *Din, scene: Scene) void {
    self.say(scene, "plant", 0);
}

/// what the dead one does out there on its rope
pub const Out = enum { falls, sets_hand, leaps, seizes, butts, is_done };

pub fn runs(self: *Din, scene: Scene, what: Out, at: [2]f32) void {
    switch (what) {
        .falls => self.tells(scene, "drop", at, 0),
        .sets_hand => {
            self.tells(scene, "hand", at, self.hands);
            self.hands +%= 1;
        },
        .leaps => self.tells(scene, "leap", at, 0),
        .seizes => self.tells(scene, "seize", at, 0),
        .butts => {
            self.tells(scene, "butt", at, self.blows);
            self.blows +%= 1;
        },
        .is_done => {
            self.tells(scene, "rend1_great", at, 0);
            self.strokes_in = last_stroke_after;
        },
    }
}

pub fn pulls(self: *Din, scene: Scene, nth: usize) void {
    self.say(scene, "pull", nth);
}

/// the dead one hangs under its beam again: the last stroke may still come
pub fn is_home(scene: Scene) void {
    scene.put(id(scene, "home", 0), arm_sound.set_gain, 0, 0);
}

/// each tick it is his: the drum rolls low as long as they swing
pub fn step(self: *Din, scene: Scene) void {
    if (self.strokes_in > 0) {
        self.strokes_in -= 1;
        if (self.strokes_in == 0) self.say(scene, "answer", 0);
    }
    const player = scene.player;
    if (player.mode != .attack or player.move != own_fight.sways) return;
    if (!own_fight.is_swinging(player.mode_ticks)) return;
    scene.sounds.held[slot] = .{
        .loop = @backingInt(id(scene, "sway_hold", 0)),
        .gain = arm_sound.set_gain,
    };
}

test "drum gallows heard: its words fall inside the moves they belong to" {
    const t = std.testing;
    try t.expect(own_fight.cast_of(false).leaves >= winch_ahead);
    try t.expect(own_fight.cast_of(true).leaves >= winch_ahead_again);
    try t.expect(pulls_at < own_fight.pull_ticks);
    for ([_]bool{ false, true }) |again| {
        try t.expect(hauled_at < own_fight.cast_of(again).takes);
    }
}
