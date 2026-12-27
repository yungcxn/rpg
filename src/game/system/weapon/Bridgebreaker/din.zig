//! the Bridgebreaker heard: a groan as it is dragged, one deep whoosh, a hush, then its fall

const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const Film = @import("../../../art/weapon/bridgebreaker/Film.zig");
const combat = @import("../../../fight/combat.zig");
const fight_weapon_bridgebreaker = @import("../../../fight/weapon/bridgebreaker.zig");
const Player = @import("../../../Player.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");

const set = "bridge_";
// ticks a sound starts before what it leads to: the air of a sweep and of the way back, the air
// under a fall by level, the lattice springing, the way up on its end
const round_ahead = 7;
const back_ahead = 9;
const falls_ahead = [3]u16{ 10, 12, 16 };
const springs_ahead = 4;
const upends_ahead = 10;
/// ticks it lies on his shoulder before its long end tips over
pub const tips_after = [3]u16{ 10, 8, 8 };
// ticks after: the ground breaks up behind the blow, the failed heave sinks back
const rises_after = 4;
const sinks_after = 4;

/// the set is balanced in itself, it stands under the other weapons as the arms do
pub fn say(scene: Scene, comptime word: []const u8) void {
    scene.put(arm_sound.id(set ++ word, scene.player.gain, take(scene)), arm_sound.set_gain, 0, 0);
}

/// where a word has two takes they come mixed
pub fn take(scene: Scene) usize {
    return scene.tick / 16 % 2;
}

/// what of the film is heard on `tick`
pub fn follow(scene: Scene, film: *const Film, tick: u32) void {
    const move = scene.player.move;
    const gain = scene.player.gain;
    const back = goes_back(move);
    const ahead: u16 = if (back) back_ahead else round_ahead;
    const swung = film.strikes > 0 and !fight_weapon_bridgebreaker.falls(move);
    if (swung and tick == film.from -| ahead) {
        if (back) say(scene, "gives2") else say(scene, "gives1");
    }
    for (film.moments) |moment| {
        const due = moment.tick;
        const now = tick == due;
        switch (moment.what) {
            .drags => if (now) if (back) say(scene, "drags") else say(scene, "winds"),
            .springs => if (tick + springs_ahead == due) {
                scene.put(.bridge_springs_2, arm_sound.set_gain, 0, 0);
            },
            .slab => if (now) scene.put(.bridge_slabs_3, arm_sound.set_gain, 0, 0),
            .stands => {
                if (now) say(scene, "plants");
                if (back and tick + upends_ahead == due) say(scene, "upends");
            },
            .lands => {
                if (tick + falls_ahead[gain] == due) say(scene, "falls");
                if (now) comes_down(scene);
                if (tick == due + rises_after) breaks_up(scene);
            },
            .slaps => if (now) say(scene, "slaps"),
            .under => if (now) say(scene, "grips"),
            .fails => {
                if (now) say(scene, "strains");
                if (tick == due + sinks_after) say(scene, "sinks");
            },
            .heaves => if (now) say(scene, "tears"),
            .hoists => if (now) say(scene, "hoists"),
            .knocks => {
                if (tick + tips_after[gain] == due) say(scene, "shoulders");
                if (now) say(scene, "knocks");
            },
            .swings, .swings_back, .falls, .rams => {},
        }
    }
}

fn goes_back(move: combat.Move) bool {
    return move == .light2 or move == .finisher;
}

fn comes_down(scene: Scene) void {
    if (scene.player.move == .charged) return say(scene, "crashes");
    if (combat.is_heavy(scene.player.move)) say(scene, "fells") else say(scene, "lands");
}

fn breaks_up(scene: Scene) void {
    if (scene.player.move == .charged) return say(scene, "rises2");
    if (combat.is_heavy(scene.player.move)) say(scene, "rises1");
}

/// held upright it sways, a third of the hold each time more, then it only trembles
pub fn held(scene: Scene, tick: u32, third: u32) void {
    if (tick % third != 0) return;
    switch (tick / third) {
        1 => say(scene, "carries1"),
        2 => say(scene, "carries2"),
        3 => say(scene, "trembles"),
        else => {},
    }
}

/// it knocks as he walks with it, a tick after his step
pub fn carried(scene: Scene) void {
    if (scene.tick -% scene.steps.at != 1) return;
    switch (scene.player.mode) {
        .walk, .run => {},
        .idle, .roll, .attack, .swap, .morph => return,
    }
    const loose = arm_sound.id(set ++ "steps", scene.player.gain, scene.steps.next);
    scene.put(loose, Mixer.full, 0, 0);
}

/// iron on a body: under the fall it leans there, the truss's way back is the lighter
pub fn hit_id(player: *const Player, again: bool, nth: usize) recipe.Id {
    const gain = player.gain;
    if (fight_weapon_bridgebreaker.falls(player.move)) {
        return arm_sound.id(set ++ "leans", gain, nth);
    }
    if (again) return .bridge_hits3_2;
    if (goes_back(player.move)) return arm_sound.id(set ++ "hits2", gain, nth);
    return arm_sound.id(set ++ "hits1", gain, nth);
}
