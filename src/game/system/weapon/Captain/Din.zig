//! the captain heard, his ship aside: pole, balls of the sky, arms, spyglass, the bow's one gun

const Din = @This();

/// the bow's shots so far, those of them that are down: repeats take turns
shots: u8 = 0,
bites: u8 = 0,
/// the tick arms last did a thing: what two do together is one sound
last: std.EnumArray(Together, ?u32) = .initFill(null),

const std = @import("std");
const Mixer = @import("engine:audio/Mixer.zig");
const fixed = @import("engine:fixed.zig");
const recipe = @import("recipe");
const Hole = @import("../../../art/form/pirate/water/Hole.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");
const Captain = @import("../Captain.zig");
const Arms = @import("Arms.zig");
const Falls = @import("Falls.zig");

const Together = enum { rise, close, slam, clap };

/// ship and all he stands beside gun, anchor and flag: 3 db under where the arms' sets stand
pub const set_gain = Mixer.gain_of(0.46);

const set = "captain_";
/// ticks within which arms do it together
const together = 4;
/// the bow is through the cloud so long before it shoots
const through_before = 14;

/// `level` from 0, `nth`: how many of it came before
fn say(scene: Scene, comptime word: []const u8, level: usize, nth: usize, x: f32) void {
    const sound = arm_sound.id(set ++ word, level, nth);
    scene.play_pitched(sound, fixed.from_float(x), set_gain, arm_sound.pitch(nth));
}

/// what he does himself, with the pole or the glass
pub fn his(scene: Scene, comptime word: []const u8) void {
    const x = fixed.px_float(scene.player.feet_middle())[0];
    say(scene, word, scene.player.gain, 0, x);
}

/// a ball begins to fall; the spyglass's comes unheard, the order was its warning
pub fn falls(scene: Scene, one: *const Falls.Fall) void {
    const level = one.level - 1;
    switch (one.kind) {
        .stab => say(scene, "fall", level, 0, one.at[0]),
        .small => if (one.nth == 1)
            say(scene, "fall2", level, 0, one.at[0])
        else
            say(scene, "fall3", level, 0, one.at[0]),
        // as long as it falls, its blow within it
        .comet => say(scene, "comet", level, 0, one.at[0]),
        .glass => {},
    }
}

/// it is down
pub fn lands(scene: Scene, one: *const Falls.Fall) void {
    const level = one.level - 1;
    switch (one.kind) {
        .stab => say(scene, "land", level, 0, one.at[0]),
        .small => if (one.nth == 1)
            say(scene, "land2", level, 0, one.at[0])
        else
            say(scene, "land3", level, 0, one.at[0]),
        .glass => say(scene, "struck", level, 0, one.at[0]),
        .comet => {},
    }
}

/// an arm comes up; under the butt and the order those are what is heard
pub fn rises(din: *Din, scene: Scene, arm: *const Arms.Arm) void {
    switch (arm.by) {
        .swing, .ship => if (din.first(scene, .rise)) {
            say(scene, "breach", arm.level - 1, 0, arm.hangs[0]);
        },
        .butt, .glass => {},
    }
}

/// it has closed round somebody
pub fn closes(din: *Din, scene: Scene, arm: *const Arms.Arm) void {
    if (din.first(scene, .close)) say(scene, "grip", arm.level - 1, 0, arm.feet[0]);
}

/// all its length comes down on the grass, or whom it holds does
pub fn slams(din: *Din, scene: Scene, by: Arms.By, level: u2, x: f32) void {
    switch (by) {
        .swing => say(scene, "lash", level - 1, 0, x),
        .butt => if (din.first(scene, .slam)) say(scene, "slam", level - 1, 0, x),
        .glass => if (din.first(scene, .clap))
            say(scene, "arm", level - 1, 0, x)
        else
            say(scene, "arm2", level - 1, 0, x),
        .ship => {},
    }
}

fn first(din: *Din, scene: Scene, thing: Together) bool {
    const last = din.last.getPtr(thing);
    if (last.*) |tick| if (scene.tick -% tick < together) return false;
    last.* = scene.tick;
    return true;
}

/// the cloud her bow alone comes out of
pub fn puffs(captain: *const Captain, scene: Scene) void {
    bow_says(captain, scene, "puff");
}

/// every tick before her guns go on: the bow comes through, shoots, its ball is down
pub fn bow_shoots(captain: *Captain, scene: Scene) void {
    const din = &captain.din;
    if (captain.salvo) |*salvo| if (salvo.stage == 0 and scene.tick == salvo.lands_at) {
        const dry = !Captain.is_over_water(scene, salvo.at);
        if (dry) say(scene, "bite", captain.ship.level - 1, din.bites, salvo.at[0]);
        din.bites +%= 1;
    };
    const tapped = captain.tapped orelse return;
    if (scene.tick + through_before == tapped.fires_at) bow_says(captain, scene, "bow");
    if (scene.tick != tapped.fires_at) return;
    bow_says(captain, scene, "shot");
    din.shots +%= 1;
}

// a hole's own sounds: a small ball's, then a gun's three
const stands_open: [4]recipe.Id = .{
    .pirate_hole_small_bowl, .pirate_hole_bowl, .pirate_hole_bowl2, .pirate_hole_bowl3,
};
const claps_shut: [4]recipe.Id = .{
    .pirate_hole_small_slam, .pirate_hole_slam, .pirate_hole_slam2, .pirate_hole_slam3,
};
const whips_up: [4]recipe.Id = .{
    .pirate_hole_small_jet, .pirate_hole_jet, .pirate_hole_jet2, .pirate_hole_jet3,
};
const drop_is_back: [4]recipe.Id = .{
    .pirate_hole_small_drop, .pirate_hole_drop, .pirate_hole_drop2, .pirate_hole_drop3,
};

/// every tick after the balls are down: what each hole in the water does on its frame
pub fn holes(captain: *const Captain, scene: Scene) void {
    for (&captain.marks.list) |*mark| {
        if (mark.kind != .hole or (scene.tick -% mark.tick) % Hole.frame_ticks != 0) continue;
        const frame = mark.age(scene.tick) orelse continue;
        const heard = heard_at(mark.water_hole(), frame) orelse continue;
        scene.play_pitched(heard[mark.count], fixed.from_float(mark.at[0]), set_gain, 0);
    }
}

fn heard_at(hole: Hole, frame: u32) ?*const [4]recipe.Id {
    const claps = hole.claps_at();
    if (frame == 0) return &stands_open;
    if (frame == claps) return &claps_shut;
    if (frame == claps + 1) return &whips_up;
    return if (frame == hole.drop_at()) &drop_is_back else null;
}

fn bow_says(captain: *const Captain, scene: Scene, comptime word: []const u8) void {
    const x: f32 = @floatCast(captain.ship.mouth(null)[0]);
    say(scene, word, captain.ship.level - 1, captain.din.shots, x);
}
