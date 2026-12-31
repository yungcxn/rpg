//! the door heard: each word of its set on its tick, one more knock back with every blow it keeps

const Din = @This();

// blows it kept since its dents jumped out
kept: u8 = 0,
// fists that met somebody: they take turns
blows: u8 = 0,
/// the tick it is hauled up again, the tick its dents are heard
lifts_at: ?u32 = null,
bursts_at: ?u32 = null,

const recipe = @import("recipe");
const combat = @import("../../../fight/combat.zig");
const fight_form_zombie_door = @import("../../../fight/form/zombie/door.zig");
const player_form_zombie_door = @import("../../../player/form/zombie/door.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "rotten_door_";
pub const slot = 0;

// ticks, as in the clips they were picked with
const shut_after = 16;
const lean_ahead = 26;
const jump_ahead = 22;
const burst_after = 6;
const late_most = 2;
const Lifts = enum(u8) { dropped = 18, crushed = 54, leapt = 56 };

fn id(scene: Scene, comptime word: []const u8, nth: usize) recipe.Id {
    return arm_sound.id(set ++ word, player_form_zombie_door.level_of(scene.player) - 1, nth);
}

fn say(scene: Scene, comptime word: []const u8, nth: usize) void {
    scene.put(id(scene, word, nth), arm_sound.set_gain, 0, arm_sound.pitch(nth));
}

/// what a foe adds to the fist; what he shoves off is heard without it
pub fn hit_id(self: *const Din, scene: Scene) recipe.Id {
    const shoves = scene.player.move == fight_form_zombie_door.shoves;
    return if (shoves) id(scene, "shove", 0) else id(scene, "hit", self.blows);
}

/// one more is met, a tick or two after the first
pub fn cuts(self: *const Din, scene: Scene) void {
    scene.put(self.hit_id(scene), arm_sound.set_gain, 0, arm_sound.pitch(self.blows));
}

/// the fist met somebody: once, however many
pub fn met(self: *Din, scene: Scene) void {
    if (scene.player.move == fight_form_zombie_door.shoves) return say(scene, "shove", 0);
    say(scene, "hit", self.blows);
    self.blows +%= 1;
}

/// it kept a blow, or a harder one knocks it over
pub fn struck(self: *Din, scene: Scene, topples: bool) void {
    if (topples) return say(scene, "blow_great", 0);
    self.kept +|= 1;
    switch (self.kept) {
        0 => unreachable,
        1 => say(scene, "knock1", 0),
        2 => say(scene, "knock2", 0),
        else => say(scene, "knock3", self.kept),
    }
}

/// he braces himself deeper behind it
pub fn braces(scene: Scene, stage: u2) void {
    switch (stage) {
        0 => {},
        1 => say(scene, "press1", 0),
        2 => say(scene, "press2", 0),
        3 => say(scene, "press3", 0),
    }
}

/// it lies on them
pub fn falls(self: *Din, scene: Scene, leaping: bool) void {
    say(scene, "slam_great", 0);
    self.lifts(scene, if (leaping) .leapt else .dropped);
    if (!leaping) return;
    self.bursts_at = scene.tick + burst_after;
    self.kept = 0;
}

fn lifts(self: *Din, scene: Scene, how: Lifts) void {
    self.lifts_at = scene.tick + @backingInt(how);
}

/// a new tick of his move: what starts on it
pub fn moves(self: *Din, scene: Scene, move: combat.Move, tick: u32) void {
    const act = fight_form_zombie_door.act_of(move) orelse return;
    // another deed: it is up already
    if (tick == 0) self.lifts_at = null;
    switch (act) {
        .punches => {
            if (tick == 0) say(scene, "open", 0);
            if (tick == fight_form_zombie_door.fist_from) say(scene, "fist", 0);
            if (tick == fight_form_zombie_door.punch_at + shut_after) say(scene, "shut", 0);
        },
        .shoves => if (tick == fight_form_zombie_door.shove_at) say(scene, "shove", 0),
        .drops => if (tick == fight_form_zombie_door.drop_at -| lean_ahead) say(scene, "lean", 0),
        .leaps => if (tick == fight_form_zombie_door.leap_at -| jump_ahead) say(scene, "jump", 0),
        .topples => if (tick == fight_form_zombie_door.topple_at) {
            say(scene, "crush_great", 0);
            self.lifts(scene, .crushed);
        },
        .pushes, .braces => {},
    }
}

/// each tick it is his
pub fn step(self: *Din, scene: Scene) void {
    if (scene.player.mode != .attack) {
        self.lifts_at = null;
    } else if (scene.player.move == fight_form_zombie_door.pushes) {
        scene.sounds.held[slot] = .{
            .loop = @backingInt(id(scene, "push_hold", 0)),
            .gain = arm_sound.set_gain,
        };
    }
    if (due(&self.bursts_at, scene.tick)) say(scene, "burst_great", 0);
    if (due(&self.lifts_at, scene.tick)) say(scene, "lift", 0);
}

fn due(at: *?u32, now: u32) bool {
    const when = at.* orelse return false;
    if (now < when) return false;
    at.* = null;
    // it was out of his hands meanwhile: too late to be heard
    return now - when <= late_most;
}
