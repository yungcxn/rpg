//! the irons heard: the prison comes along, a bolt a throw, a cell door a blow, the warder's steps

const Din = @This();

// blows that met somebody: they take turns
blows: u8 = 0,

const recipe = @import("recipe");
const fight_form_zombie_irons = @import("../../../fight/form/zombie/irons.zig");
const player_form_zombie_irons = @import("../../../player/form/zombie/irons.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");
const Hung = @import("Hung.zig");

const set = "wall_irons_";
pub const slot = 0;

// ticks, as in the clips they were picked with
const runs_after = 8;
const whirls_after = 4;

fn id(scene: Scene, comptime word: []const u8, nth: usize) recipe.Id {
    return arm_sound.id(set ++ word, player_form_zombie_irons.level_of(scene.player) - 1, nth);
}

fn say(scene: Scene, comptime word: []const u8, nth: usize) void {
    scene.put(id(scene, word, nth), arm_sound.set_gain, 0, arm_sound.pitch(nth));
}

/// the iron leaves where it is, as hot as `heat`
pub fn leaves(self: *const Din, scene: Scene, what: Hung.Throw, heat: u2) void {
    switch (what) {
        .jerk, .jerk_back => switch (heat) {
            0, 1 => say(scene, "jerk1", self.blows),
            2 => say(scene, "jerk2", self.blows),
            3 => say(scene, "jerk3", self.blows),
        },
        .stop => say(scene, "stop", 0),
        .slam => say(scene, "heave", 0),
        .let_fly => say(scene, "fly", 0),
        .takes_him => say(scene, "along", 0),
    }
}

/// it met somebody
pub fn hits(self: *Din, scene: Scene, heat: u2) void {
    switch (heat) {
        0, 1 => say(scene, "hit1", self.blows),
        2 => say(scene, "hit2", self.blows),
        3 => say(scene, "hit3", self.blows),
    }
    self.blows +%= 1;
}

/// down at the chain's end: from over his head, or let fly
pub fn comes_down(scene: Scene, slams: bool) void {
    if (slams) say(scene, "slam_great", 0) else say(scene, "land_great", 0);
}

/// it falls by itself, or into a wall
pub fn drops(self: *Din, scene: Scene) void {
    say(scene, "drop", self.blows);
    self.blows +%= 1;
}

/// he turned with it and was stopped
pub fn calms(scene: Scene) void {
    say(scene, "calm", 0);
}

/// each tick they hang on him: somebody walks behind him, faster as he turns
pub fn step(scene: Scene) void {
    const player = scene.player;
    if (player.mode != .attack) return;
    const sound = switch (fight_form_zombie_irons.act_of(player.move) orelse return) {
        .hauls => if (player.mode_ticks < runs_after) return else id(scene, "run_hold", 0),
        .whirls => if (player.mode_ticks < whirls_after) return else id(scene, "whirl_hold", 0),
        .jerks, .jerks_back, .stops, .taken, .slams, .lets_fly => return,
    };
    scene.sounds.held[slot] = .{ .loop = @backingInt(sound), .gain = arm_sound.set_gain };
}
