//! his own arm heard: joint after joint as it closes, climbs and is dragged, its fingers going home

const Din = @This();

// blows that met somebody: they take turns
blows: u8 = 0,
// ticks yet that who it drags is heard: he slid a moment ago
slides: u8 = 0,

const std = @import("std");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const fixed = @import("engine:fixed.zig");
const vecmath = @import("engine:vecmath.zig");
const audio_sfx = @import("../../../audio/sfx.zig");
const combat = @import("../../../fight/combat.zig");
const fight_form_zombie_arm = @import("../../../fight/form/zombie/arm.zig");
const player_form_zombie_arm = @import("../../../player/form/zombie/arm.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "own_arm_";
pub const slot = 0;

// ticks, as in the clips they were picked with
const reach_ahead = 8;
const lift_ahead = 22;
const lifts_at = 12;
const lifts_again_after = 8;
/// ticks into its climb that the joints are heard
pub const climbs_at = 14;
// a stride in which he hardly moves does not cut it off
const slides_for = 10;

fn level_of(scene: Scene) usize {
    return player_form_zombie_arm.level_of(scene.player) - 1;
}

fn id(scene: Scene, comptime word: []const u8, nth: usize) recipe.Id {
    return arm_sound.id(set ++ word, level_of(scene), nth);
}

fn say(scene: Scene, comptime word: []const u8, nth: usize) void {
    scene.put(id(scene, word, nth), arm_sound.set_gain, 0, arm_sound.pitch(nth));
}

/// a new tick of his move: what starts on it
pub fn moves(scene: Scene, move: combat.Move, tick: u32) void {
    const arm = fight_form_zombie_arm;
    switch (arm.act_of(move) orelse return) {
        .reaches, .takes => if (tick == arm.meets_at - reach_ahead) say(scene, "reach", 0),
        .lets_go => switch (level_of(scene)) {
            0 => {},
            1 => if (tick == arm.sling.begins) say(scene, "sling", 0),
            2 => {
                if (tick == arm.hurl.lands_at - lift_ahead) say(scene, "lift", 0);
                if (tick == arm.hurl.lands_at) say(scene, "hurl_great", 0);
            },
            else => unreachable,
        },
        .smashes => {
            const twice = arm.smashes_most[level_of(scene)] > 1;
            const again = twice and tick == arm.first_lands + lifts_again_after;
            if (tick == lifts_at or again) say(scene, "lift", @intFromBool(again));
        },
        .shoulders, .butts, .drags, .calls => {},
    }
}

/// it shuts on somebody
pub fn grips(self: *Din, scene: Scene) void {
    say(scene, "grip", self.blows);
    self.blows +%= 1;
}

/// his shoulder or his head met somebody
pub fn rams(self: *Din, scene: Scene) void {
    say(scene, "ram", self.blows);
    self.blows +%= 1;
}

/// it is higher up on him
pub fn climbs(scene: Scene, climbed: u2) void {
    switch (climbed) {
        0 => {},
        1 => say(scene, "climb1", 0),
        2, 3 => say(scene, "climb2", 0),
    }
}

/// who is dragged slid on
pub fn drags(self: *Din) void {
    self.slides = slides_for;
}

/// it opens and falls off
pub fn lets_go(scene: Scene) void {
    say(scene, "let", 0);
}

/// what it swings or drags threw one, or came down itself
pub fn flings(self: *Din, scene: Scene) void {
    say(scene, "flung", self.blows);
    self.blows +%= 1;
}

/// who is in the hand comes down, for the last time or not
pub fn smashes(scene: Scene, is_last: bool) void {
    if (is_last) say(scene, "smash_great", 0) else say(scene, "smash", 0);
}

/// it is in his hand again
pub fn is_back(scene: Scene) void {
    say(scene, "back", 0);
}

/// each tick it is his; `crawls`: where it walks home, px of the world
pub fn step(self: *Din, scene: Scene, crawls: ?[2]f32) void {
    self.slides -|= 1;
    if (scene.player.zombie.arm.where != .dragged) self.slides = 0;
    if (self.slides > 0) scene.sounds.held[slot] = .{
        .loop = @backingInt(id(scene, "drag_hold", 0)),
        .gain = arm_sound.set_gain,
    };
    const at = fixed.from_floats(crawls orelse return);
    const away = vecmath.len(fixed.to_float(at - scene.player.feet_middle()));
    const near = @as(u16, audio_sfx.gain_of(away));
    scene.sounds.held[slot] = .{
        .loop = @backingInt(id(scene, "crawl_hold", 0)),
        .gain = @intCast(near * arm_sound.set_gain / Mixer.full),
        .pan = scene.pan_at(at[0]),
    };
}

test "own arm heard: its words fall inside the moves they belong to" {
    const t = std.testing;
    const arm = fight_form_zombie_arm;
    try t.expect(arm.meets_at >= reach_ahead);
    try t.expect(arm.hurl.lands_at >= lift_ahead);
    try t.expect(lifts_at < arm.first_lands);
    try t.expect(climbs_at <= arm.climb_ticks);
}
