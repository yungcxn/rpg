//! the flag heard: its set's words by level; the run, the held skull, its teeth while they last

const Din = @This();

// blows that met somebody, runs and calls so far: they take turns, each hold starts anew
blows: u8 = 0,
holds: u8 = 0,
// ticks the run under way has lasted
ran: u32 = 0,

const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const vecmath = @import("engine:vecmath.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Held = @import("engine:audio/Held.zig");
const audio_sfx = @import("../../../audio/sfx.zig");
const combat = @import("../../../fight/combat.zig");
const fight_form_pirate_flag = @import("../../../fight/form/pirate/flag.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "flag_";
// the run and the held flag never meet, the teeth may meet either
const his_slot = 0;
const teeth_slot = 1;
/// its first boot comes down as he is off
const run_from = 12;
/// the cast's way through the air is heard this long before the skull is off
const cast_ahead = 8;

/// the whole set is balanced in itself: it stands at full gain
pub fn say(scene: Scene, comptime word: []const u8, level: usize, nth: usize) void {
    scene.put(id(word, level, nth), Mixer.full, 0, arm_sound.pitch(nth));
}

/// `word` where it happens, quieter the farther from him
pub fn say_from(
    scene: Scene,
    comptime word: []const u8,
    level: usize,
    nth: usize,
    at: @Vector(2, i32),
) void {
    scene.play_from(id(word, level, nth), at, arm_sound.pitch(nth));
}

pub fn id(comptime word: []const u8, level: usize, nth: usize) recipe.Id {
    return arm_sound.id(set ++ word, level, nth);
}

/// what a foe adds to the light it meets
pub fn hit_id(self: *const Din, move: combat.Move, level: usize) recipe.Id {
    if (move == .light2) return id("light_over_hit", level, self.blows);
    if (move == .light3) return id("light_round_hit", level, self.blows);
    if (move == .light4) return id("light_point_hit", level, self.blows);
    return id("light_across_hit", level, self.blows);
}

/// a light met somebody: once, however many
pub fn met(self: *Din, scene: Scene) void {
    const player = scene.player;
    const sound = self.hit_id(player.move, player.gain);
    scene.put(sound, Mixer.full, 0, arm_sound.pitch(self.blows));
    self.blows +%= 1;
}

/// a new tick of his move: what starts on it
pub fn moves(self: *Din, scene: Scene, ticks: u32) void {
    const player = scene.player;
    const move = player.move;
    const level = player.gain;
    if (move == .light1 and ticks == 11) say(scene, "light_across", level, 0);
    if (move == .light2 and ticks == 2) say(scene, "light_over", level, 0);
    if (move == .light3 and ticks == 7) say(scene, "light_round", level, 0);
    if (move == .light4 and ticks == 10) say(scene, "light_point", level, 0);

    if (move == fight_form_pirate_flag.runs) self.ran = ticks;
    if (move == fight_form_pirate_flag.brakes and ticks == 0 and self.ran >= run_from) {
        say(scene, "run_stop", level, 0);
    }
    if (move == fight_form_pirate_flag.raises and ticks == 0) say(scene, "charge_up", level, 0);
    if (ticks == 0) self.holds +%= 1;

    const throws = move == fight_form_pirate_flag.throws;
    // let go too soon it is the tapped call
    const loose = player.niche.held_ticks >= fight_form_pirate_flag.Raise.least;
    if (throws and ticks == 0 and loose) say(scene, "charge_loose", level, 0);
    const thrown = throws and ticks == fight_form_pirate_flag.thrown_at - cast_ahead;
    const called = move == .heavy and ticks == fight_form_pirate_flag.called_at - cast_ahead;
    if (thrown or called) say(scene, "skull_swing", level, 0);
}

/// the skull leaves the cloth for `men` men, 0: dark
pub fn skull_off(scene: Scene, men: u8, level: usize) void {
    switch (men) {
        0 => say(scene, "skull_dark", level, 0),
        1 => say(scene, "skull_off1", level, 0),
        2 => say(scene, "skull_off2", level, 0),
        else => say(scene, "skull_off3", level, 0),
    }
}

/// stated every tick of his move, a hit stop's too: the run, the held skull by the stage open
pub fn holding(self: *const Din, scene: Scene, stage: u2) void {
    const player = scene.player;
    const level = player.gain;
    if (player.move == fight_form_pirate_flag.runs and player.mode_ticks >= run_from) {
        self.hold(scene, id("run_start", level, 0), id("run_hold", level, 0));
    }
    if (player.move != fight_form_pirate_flag.raises) return;
    switch (stage) {
        0 => {},
        1 => self.hold(scene, id("charge_stage1", level, 0), id("charge_stage1_hold", level, 0)),
        2 => self.hold(scene, id("charge_stage2", level, 0), id("charge_stage2_hold", level, 0)),
        3 => self.hold(scene, id("charge_stage3", level, 0), id("charge_stage3_hold", level, 0)),
    }
}

fn hold(self: *const Din, scene: Scene, head: recipe.Id, loop: recipe.Id) void {
    scene.sounds.held[his_slot] = .{
        .head = @backingInt(head),
        .loop = @backingInt(loop),
        .gain = Mixer.full,
        .take = self.holds,
    };
}

/// stated every tick the skull's teeth are in a foe
pub fn chews(scene: Scene, level: usize, at: @Vector(2, i32)) void {
    const away = fixed.to_float(at - scene.player.feet_middle());
    scene.sounds.held[teeth_slot] = .{
        .head = @backingInt(id("bite_chew", level, 0)),
        .loop = Held.none,
        .gain = audio_sfx.gain_of(vecmath.len(away)),
        .pan = scene.pan_at(at[0]),
    };
}
