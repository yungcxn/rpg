//! the shovel heard: earth, and the bell somebody below still rings, wilder the more he lifts out

const Din = @This();

// blows that met somebody: they take turns
blows: u8 = 0,

const recipe = @import("recipe");
const combat = @import("../../../fight/combat.zig");
const fight_form_zombie_shovel = @import("../../../fight/form/zombie/shovel.zig");
const player_form_zombie_shovel = @import("../../../player/form/zombie/shovel.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");
const Hill = @import("Hill.zig");
const fixed = @import("engine:fixed.zig");

const set = "grave_shovel_";

// ticks, as in the clips they were picked with
const swing_ahead = 10;
const boards_ahead = 2;
const skulls_ahead = 2;

fn id(scene: Scene, comptime word: []const u8, nth: usize) recipe.Id {
    return arm_sound.id(set ++ word, player_form_zombie_shovel.level_of(scene.player) - 1, nth);
}

fn say(scene: Scene, comptime word: []const u8, nth: usize) void {
    scene.put(id(scene, word, nth), arm_sound.set_gain, 0, arm_sound.pitch(nth));
}

/// what a foe adds to the blade that meets it: the more lies on it the wilder the bell; null:
/// what flies off it is louder
pub fn hit_id(self: *const Din, scene: Scene) ?recipe.Id {
    const player = scene.player;
    if (fight_form_zombie_shovel.act_of(player.move) != .scoops) return null;
    return switch (player.zombie.heap) {
        0, 1 => id(scene, "hit1", self.blows),
        2 => id(scene, "hit2", self.blows),
        3 => id(scene, "hit3", self.blows),
    };
}

/// the blade is in one of them
pub fn cuts(self: *const Din, scene: Scene) void {
    const sound = self.hit_id(scene) orelse return;
    scene.put(sound, arm_sound.set_gain, 0, arm_sound.pitch(self.blows));
}

/// the first that a blow met, the dummy too
pub fn met(self: *Din, scene: Scene) void {
    self.cuts(scene);
    self.blows +%= 1;
}

/// what goes round him has struck one
pub fn sweeps(self: *Din, scene: Scene) void {
    say(scene, "hit2", self.blows);
    self.blows +%= 1;
}

/// a new tick of his move: what starts on it
pub fn moves(scene: Scene, move: combat.Move, tick: u32) void {
    const shovel = fight_form_zombie_shovel;
    switch (shovel.act_of(move) orelse return) {
        .scoops => if (tick == shovel.digs_at) say(scene, "dig", scene.player.zombie.heap),
        .hails => {
            const round = shovel.ticks_of(.hail);
            if (tick % round == shovel.hail_digs_at) say(scene, "scoop", tick / round);
            if (tick % round == shovel.tosses_at) say(scene, "toss", tick / round);
        },
        .stops => {},
        .flings => {
            if (tick == shovel.flings_at - swing_ahead) say(scene, "swing", 0);
            if (tick == shovel.flings_at) say(scene, "fling_great", 0);
        },
        .whirls => goes_round(scene, tick),
        .drives => {
            if (tick == 0) say(scene, "feed", 0);
            if (tick == shovel.drives_at) say(scene, "plant_great", 0);
        },
    }
}

// once a round, the last of them as long as he keeps it going
fn goes_round(scene: Scene, tick: u32) void {
    const shovel = fight_form_zombie_shovel;
    if (tick < shovel.winds) return;
    const round = shovel.rounds(tick);
    if (tick > shovel.winds and round == shovel.rounds(tick - 1)) return;
    const level = player_form_zombie_shovel.level_of(scene.player);
    switch (@min(round, shovel.stages[level - 1], 2)) {
        0 => say(scene, "round1", 0),
        1 => say(scene, "round2", round - 1),
        2 => say(scene, "round3", round - 2),
        else => unreachable,
    }
}

/// a new tick of a hill: what of it starts
pub fn hill(scene: Scene, one: *const Hill) void {
    if (one.age == Hill.heaves_at) tells(scene, one, "swell");
    if (one.age == Hill.bursts_at) tells(scene, one, "hill_great");
    if (one.level == 2 and one.age == Hill.boards_land - boards_ahead) {
        tells(scene, one, "boards_great");
    }
    if (one.level == 3 and one.age == Hill.skulls_out_at - skulls_ahead) {
        tells(scene, one, "skulls_great");
    }
    if (one.age == Hill.sinks_at(one.level)) sinks(scene, one);
}

/// it goes back into the ground
pub fn sinks(scene: Scene, one: *const Hill) void {
    tells(scene, one, "sink");
}

/// something ends in it
pub fn blocks(scene: Scene, one: *const Hill) void {
    tells(scene, one, "block");
}

// from where it stands
fn tells(scene: Scene, one: *const Hill, comptime word: []const u8) void {
    const at = fixed.px_float(one.middle());
    arm_sound.heard(scene, arm_sound.id(set ++ word, one.level - 1, one.age), at, 0);
}
