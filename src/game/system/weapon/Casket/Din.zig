//! the box heard: a mouth, it opens, licks, bites and chews, its belly speaks as it slides

const Din = @This();

// it slid a tick ago
slides: bool = false,

const recipe = @import("recipe");
const player_form_zombie_casket = @import("../../../player/form/zombie/casket.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "hungry_box_";
pub const slot = 0;

/// px a tick from which on its sliding is heard
const slides_from = 0.15;

fn id(scene: Scene, comptime word: []const u8, nth: usize) recipe.Id {
    return arm_sound.id(set ++ word, player_form_zombie_casket.level_of(scene.player) - 1, nth);
}

fn say(scene: Scene, comptime word: []const u8) void {
    scene.put(id(scene, word, 0), arm_sound.set_gain, 0, 0);
}

/// its lips part
pub fn opens(scene: Scene) void {
    say(scene, "open");
}

/// a tongue goes out
pub fn reaches(scene: Scene) void {
    say(scene, "reach");
}

/// its `nth` arm met somebody
pub fn claws(scene: Scene, nth: usize) void {
    switch (nth) {
        0 => say(scene, "claw1"),
        1 => say(scene, "claw2"),
        2 => say(scene, "claw3"),
        else => say(scene, "claw4"),
    }
}

/// it has one, and draws him in
pub fn grips(scene: Scene) void {
    say(scene, "grip");
}
pub fn draws(scene: Scene) void {
    say(scene, "draw");
}

/// he is down in it
pub fn is_in(scene: Scene) void {
    say(scene, "in");
}

/// its teeth meet in somebody, `done` times before
pub fn bites(scene: Scene, done: usize) void {
    switch (done) {
        0 => say(scene, "bite1"),
        1 => say(scene, "bite2"),
        2 => say(scene, "bite3"),
        // held on it goes on and on: no two alike
        else => scene.put(
            id(scene, "bite4", done),
            arm_sound.set_gain,
            0,
            arm_sound.pitch(done),
        ),
    }
}

/// it can not keep him
pub fn spits(scene: Scene) void {
    say(scene, "spit_great");
}

/// its teeth meet, on nothing
pub fn shuts(scene: Scene) void {
    say(scene, "shut");
}

/// each tick it is his; `went`: px it slid
pub fn step(self: *Din, scene: Scene, went: f64) void {
    const slid = self.slides;
    self.slides = went > slides_from;
    if (slid and !self.slides) say(scene, "rest");
    if (self.slides) scene.sounds.held[slot] = .{
        .loop = @backingInt(id(scene, "drag_hold", 0)),
        .gain = arm_sound.set_gain,
    };
}
