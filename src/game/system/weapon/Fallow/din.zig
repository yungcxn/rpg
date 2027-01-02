//! Fallow heard: each blow on its contact, stalks that stand up, a held breath, the fall, the heads

const std = @import("std");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const combat = @import("../../../fight/combat.zig");
const fallow_beats = @import("../../../art/weapon/fallow/beats.zig");
const Fallow = @import("../Fallow.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "fallow_";

// ticks a word's air goes ahead of its contact (audio/recipe/weapon/fallow/ lead)
const Ahead = struct {
    const draws = 7;
    const hauls = 9;
    const low = 8;
    const back = 6;
    const reaps = 15;
    const turn = 7;
};
// ticks after the blade went back until the handle creaks over his shoulder
const hangs_after = 2;

fn say(scene: Scene, comptime word: []const u8) void {
    const id = arm_sound.id(set ++ word, scene.player.gain, scene.tick / 16);
    scene.put(id, arm_sound.set_gain, 0, 0);
}

/// what tick `tick` of his move `move` has to say
pub fn says(scene: Scene, move: combat.Move, film: fallow_beats.Move, tick: u32) void {
    // the short ones begin with their blow: the loved reap, the hook
    const reaps = move == .roll_attack or move == .sprint_attack;
    if (!reaps and move != .riposte) return strokes(scene, move, film, tick);
    if (tick == 0) layered(scene, if (reaps) .fallow_reap else .fallow_hook);
}

fn layered(scene: Scene, base: recipe.Id) void {
    scene.put(base, Mixer.full, 0, 0);
    switch (scene.player.gain) {
        0 => {},
        1 => scene.put(.fallow_sap_fling, Mixer.full, 0, 0),
        else => scene.put(.fallow_glass_sing, Mixer.full, 0, 0),
    }
}

fn strokes(scene: Scene, move: combat.Move, film: fallow_beats.Move, tick: u32) void {
    var at: u32 = 0;
    var turn: u32 = 0;
    for (film.beats) |*beat| {
        defer at += beat.ticks;
        switch (beat.deed) {
            .rakes => if (tick == at -| Ahead.draws) {
                const back = move == .light2 or move == .arm_light2;
                if (back) say(scene, "draws2") else say(scene, "draws1");
            },
            .hooks => if (tick == at -| Ahead.hauls) say(scene, "hauls"),
            .stands_near => if (tick == at -| Ahead.low) say(scene, "low"),
            .stands_far => {
                if (tick == at -| Ahead.back) say(scene, "again");
                if (tick == at + beat.ticks + hangs_after) say(scene, "hang");
            },
            .stands_beyond => if (tick == at -| Ahead.reaps) say(scene, "reaps"),
            .fells => if (tick == at) say(scene, "falls"),
            .fells_round => if (tick == at) say(scene, "round"),
            .none, .rounds => {
                if (beat.deed == .rounds and tick == at) say(scene, "stands");
                if (!beat.out or !beat.anew) continue;
                if (tick == at -| Ahead.turn) turns(scene, turn);
                turn += 1;
            },
        }
    }
}

fn turns(scene: Scene, nth: u32) void {
    switch (nth) {
        0 => say(scene, "turn1"),
        1 => say(scene, "turn2"),
        2 => say(scene, "turn3"),
        else => say(scene, "turn4"),
    }
}

/// turned away under it, a stage lower: what stands about him gives
pub fn winds(scene: Scene, stage: u32) void {
    switch (stage) {
        0 => say(scene, "stage1"),
        1 => say(scene, "stage2"),
        else => say(scene, "stage3"),
    }
}

/// the fall runs on over the grass
pub fn runs(scene: Scene, at: [2]f32) void {
    arm_sound.heard(scene, .fallow_runs_3, at, 0);
}

/// what lay there gets up again
pub fn rises(scene: Scene) void {
    say(scene, "rises");
}

/// a row nobody let fall goes over by itself
pub fn sinks(scene: Scene, at: [2]f32, level: usize) void {
    arm_sound.heard(scene, arm_sound.id(set ++ "rises", level, 0), at, sinks_lower);
}
const sinks_lower = Mixer.pitch_of(-3);

/// the hook has him over all that lies there
pub fn hauled(scene: Scene, at: [2]f32) void {
    arm_sound.heard(scene, switch (scene.player.gain) {
        0 => .fallow_hauled_1,
        1 => .fallow_hauled_2,
        // the heads that burst on it are its sound
        else => return,
    }, at, 0);
}

/// a stalk breaks under who followed; at level 3 head `many` takes hold of it
pub fn treads(scene: Scene, at: [2]f32, level: usize, many: u8) void {
    const nth = scene.tick / 16;
    const id = if (level < 2) arm_sound.id(set ++ "treads", level, nth) else switch (many) {
        1 => recipe.Id.fallow_clings1_3,
        2 => .fallow_clings2_3,
        3 => .fallow_clings3_3,
        4 => .fallow_clings4_3,
        else => .fallow_clings5_3,
    };
    arm_sound.heard(scene, id, at, arm_sound.pitch(nth));
}

/// a drop falls off the heads it carries
pub fn sheds(scene: Scene, at: [2]f32) void {
    arm_sound.heard(scene, .fallow_sheds_3, at, arm_sound.pitch(scene.tick / 16));
}

/// its knees go: all it walked into comes out of it
pub fn pays(scene: Scene, at: [2]f32) void {
    arm_sound.heard(scene, arm_sound.id(set ++ "pays", scene.player.gain, 0), at, 0);
}

/// a cut killed who had poison in it: it comes down in drops
pub fn bursts(scene: Scene, at: [2]f32) void {
    arm_sound.heard(scene, arm_sound.id(set ++ "bursts", scene.player.gain, 0), at, 0);
}

/// a head bursts, `left` of them with it: no two alike, the last is the low one
pub fn pops(scene: Scene, at: [2]f32, left: u8) void {
    arm_sound.heard(scene, switch (left) {
        1 => .fallow_pods_3,
        2 => .fallow_pops4_3,
        3 => .fallow_pops3_3,
        4 => .fallow_pops2_3,
        else => .fallow_pops1_3,
    }, at, 0);
}

/// one that lies in the grass
pub fn lies_bursts(scene: Scene, at: [2]f32, nth: usize) void {
    const id: recipe.Id = if (nth % 2 == 0) .fallow_pops1_3 else .fallow_pops3_3;
    arm_sound.heard(scene, id, at, lies_higher + arm_sound.pitch(nth));
}
const lies_higher = Mixer.pitch_of(3);

/// what a fallen row makes of who stood in it
pub fn struck(scene: Scene) ?recipe.Id {
    return switch (scene.player.gain) {
        0 => .fallow_hit,
        1 => .fallow_squirt,
        else => .fallow_glass_crack,
    };
}

test "fallow: every fall of a row, a round has its words at each level" {
    const t = std.testing;
    try t.expectEqual(recipe.Id.fallow_falls_1, arm_sound.id(set ++ "falls", 0, 0));
    try t.expectEqual(recipe.Id.fallow_turn4_3, arm_sound.id(set ++ "turn4", 2, 1));
    try t.expectEqual(10, Fallow.falls_ticks);
}
