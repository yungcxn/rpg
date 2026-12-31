//! the sword heard: drawn further out of him with every blow, through whom it meets, into the turf

const Din = @This();

// blows that met somebody: they take turns
blows: u8 = 0,
// as of the last tick: ticks since he was struck, steps it was out
since_struck: u16 = 0,
steps: u8 = 0,
// this heavy is heard to be one: held it turns into another before it lands
hauls: bool = false,

const recipe = @import("recipe");
const combat = @import("../../../fight/combat.zig");
const driven = @import("../../../fight/form/zombie/driven.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "sunk_sword_";
pub const slot = 0;

// ticks, as in the clips they were picked with
const strike_ahead = 6;
const haul_ahead = 4;

fn id(scene: Scene, comptime word: []const u8, nth: usize) recipe.Id {
    return arm_sound.id(set ++ word, player_form_zombie.sword_level(scene.player) - 1, nth);
}

fn say(scene: Scene, comptime word: []const u8, nth: usize) void {
    scene.put(id(scene, word, nth), arm_sound.set_gain, 0, arm_sound.pitch(nth));
}

/// what a foe adds to the blow that meets it, null: nothing
pub fn hit_id(self: *const Din, scene: Scene) ?recipe.Id {
    const player = scene.player;
    return switch (driven.act_of(player.move) orelse return null) {
        .thrusts => id(scene, "hit1", self.blows),
        .second => if (player.gain == 0)
            id(scene, "hit1", self.blows)
        else
            id(scene, "hit2", self.blows),
        .hauls => id(scene, "hit2", self.blows),
        // the turf and who stands on it are one sound
        .heaves => null,
        .leans, .shrugs, .props, .falls => null,
    };
}

/// the blade is through one of them
pub fn cuts(self: *const Din, scene: Scene) void {
    const sound = self.hit_id(scene) orelse return;
    scene.put(sound, arm_sound.set_gain, 0, arm_sound.pitch(self.blows));
}

/// the first that a blow met, the dummy too
pub fn met(self: *Din, scene: Scene) void {
    self.cuts(scene);
    self.blows +%= 1;
}

/// one more hangs on the point
pub fn hangs(self: *Din, scene: Scene) void {
    say(scene, "hit1", self.blows);
    self.blows +%= 1;
}

/// a new tick of his move: what starts on it
pub fn moves(self: *Din, scene: Scene, move: combat.Move, tick: u32) void {
    const gain = scene.player.gain;
    const lands = scene.player.spec().windup;
    switch (driven.act_of(move) orelse return) {
        .thrusts => if (tick == lands - strike_ahead) say(scene, "thrust", 0),
        .second => if (tick == lands - strike_ahead) {
            if (gain == 0) say(scene, "thrust", 1) else say(scene, "rip", 0);
        },
        .heaves => {
            if (tick == lands - strike_ahead) say(scene, "rip", 1);
            if (tick == lands) say(scene, "land_great", 0);
        },
        .leans => {},
        .shrugs => if (tick == driven.throws_at - strike_ahead) say(scene, "throw", 0),
        .hauls => {
            if (tick == 0) {
                say(scene, "grab", 0);
                self.hauls = false;
            }
            const comes = tick >= driven.hauls_at - haul_ahead and !scene.player.hold;
            if (!self.hauls and (comes or tick == driven.hauls_at)) {
                say(scene, "haul_great", 0);
                self.hauls = true;
            }
            if (gain > 0 and tick == driven.hauls_up_at) say(scene, "rip", 0);
        },
        .props => bends(scene, tick, gain),
        .falls => {
            if (tick == 0) say(scene, "fall", 0);
            if (tick == driven.falls_at) say(scene, "bury_great", 0);
        },
    }
}

// the blade gives under his weight, a stage at a time
fn bends(scene: Scene, tick: u32, gain: usize) void {
    for (0..driven.stages[gain]) |stage| {
        if (tick != stage * driven.stage_ticks) continue;
        switch (stage) {
            0 => say(scene, "bend1", 0),
            1 => say(scene, "bend2", 0),
            2 => say(scene, "bend3", 0),
            else => unreachable,
        }
    }
}

/// each tick, `his`: it is what he fights with
pub fn step(self: *Din, scene: Scene, his: bool) void {
    const player = scene.player;
    const zombie = &player.zombie;
    defer {
        self.since_struck = zombie.since_struck;
        self.steps = zombie.steps;
    }
    if (!his) return;
    const falls = player.mode == .attack and player.move == driven.falls;
    if (zombie.since_struck < self.since_struck) {
        switch (zombie.steps) {
            0 => {},
            1 => say(scene, "drive1", 0),
            2 => say(scene, "drive2", 0),
            else => say(scene, "drive3", self.blows),
        }
        self.blows +%= 1;
    } else if (zombie.steps < self.steps and !falls) say(scene, "sink", zombie.steps);
    if (player.mode != .attack or player.move != driven.leans) return;
    scene.sounds.held[slot] = .{
        .loop = @backingInt(id(scene, "lean_hold", 0)),
        .gain = arm_sound.set_gain,
    };
}
