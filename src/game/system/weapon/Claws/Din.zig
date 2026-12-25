//! the claws heard: a blow's air, what tears, each claw that stays in, his hide as he rises

const Din = @This();

// blows that met a foe so far: two takes in turn
met: u8 = 0,
// ticks until the claw a foe just got is heard in it, which of its five it is
stays_in: u8 = 0,
stays_nth: u8 = 0,
// how high he stood a tick ago
height: u2 = 0,

const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const combat = @import("../../../fight/combat.zig");
const fight_form_wolf_claws = @import("../../../fight/form/wolf/claws.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "wolf_claws_";
/// a claw settles this long after its blow
const settles = 7;

/// the set is balanced in itself: it stands at full gain
fn say(scene: Scene, comptime word: []const u8, nth: usize) void {
    const sound = arm_sound.id(set ++ word, scene.player.gain, nth);
    scene.put(sound, Mixer.full, 0, arm_sound.pitch(nth));
}

/// `word` where it happens, by the level of the claws in there
pub fn say_from(
    scene: Scene,
    comptime word: []const u8,
    level: usize,
    at: @Vector(2, i32),
) void {
    scene.play_from(arm_sound.id(set ++ word, level, 0), at, 0);
}

/// what a foe adds to the blow it meets
pub fn hit_id(self: *const Din, move: combat.Move, level: usize) recipe.Id {
    return switch (fight_form_wolf_claws.act_of(move) orelse .low) {
        .low, .sinks => arm_sound.id(set ++ "light1", level, self.met),
        .mid => arm_sound.id(set ++ "light2", level, self.met),
        .top => arm_sound.id(set ++ "light3", level, self.met),
        .rakes => arm_sound.id(set ++ "last", level, 0),
        .rears => arm_sound.id(set ++ "swat", level, self.met),
        .low_fall => arm_sound.id(set ++ "fall1", level, 0),
        .half_fall => arm_sound.id(set ++ "fall2", level, 0),
        .high_fall => arm_sound.id(set ++ "fall3", level, 0),
    };
}

/// a claw stays in a foe that now holds `count`
pub fn stays(self: *Din, count: u8) void {
    if (self.stays_in != settles) self.met +%= 1;
    self.stays_nth = if (self.stays_in == settles) @max(self.stays_nth, count) else count;
    self.stays_in = settles;
}

/// a new tick of his move: what starts on it
pub fn moves(scene: Scene, move: combat.Move, ticks: u32) void {
    if (ticks == 0 and move == fight_form_wolf_claws.sinks) say(scene, "sinks", 0);
    if (ticks == 0 and move == fight_form_wolf_claws.rears) say(scene, "rears", 0);
    if (!fight_form_wolf_claws.swings_on(move, ticks, scene.player.gain)) return;
    switch (fight_form_wolf_claws.act_of(move) orelse return) {
        .low => say(scene, "swing1", 0),
        .mid => say(scene, "swing2", 0),
        .top, .rakes, .rears => say(scene, "swing3", 0),
        .sinks, .low_fall, .half_fall, .high_fall => {},
    }
}

/// he comes down, whoever is under him
pub fn falls(scene: Scene, height: usize) void {
    switch (height) {
        0 => say(scene, "fall1", 0),
        1 => say(scene, "fall2", 0),
        else => say(scene, "fall3", 0),
    }
}

pub fn step(self: *Din, scene: Scene) void {
    const player = scene.player;
    const height = player.beast.how.count;
    const reared = player.mode == .attack and player.move == fight_form_wolf_claws.rears;
    if (height > self.height and !reared) {
        if (height == 1) say(scene, "rises1", 0) else say(scene, "rises2", 0);
    }
    self.height = height;
    if (self.stays_in == 0) return;
    self.stays_in -= 1;
    if (self.stays_in > 0) return;
    switch (self.stays_nth) {
        0, 1 => say(scene, "stays1", 0),
        2 => say(scene, "stays2", 0),
        3 => say(scene, "stays3", 0),
        4 => say(scene, "stays4", 0),
        else => say(scene, "stays5", 0),
    }
}
