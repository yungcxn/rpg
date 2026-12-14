//! the weapon and scroll systems in their step order: each tick, on a landed blow, at a respawn
// a new weapon is its file, its run state in Runs and its lines in step, cut and reset

const FightScene = @import("fight/Scene.zig");
const fight_combat = @import("../fight/combat.zig");
const fight_hits = @import("fight/hits.zig");
const weapons_shears = @import("weapons/shears.zig");
const WeaponsWellchain = @import("weapons/Wellchain.zig");
const WeaponsGlowy = @import("weapons/Glowy.zig");
const WeaponsBoulderhead = @import("weapons/Boulderhead.zig");
const WeaponsReach = @import("weapons/Reach.zig");
const WeaponsHedge = @import("weapons/Hedge.zig");
const WeaponsKnocks = @import("weapons/Knocks.zig");
const weapons_moon = @import("weapons/moon.zig");
const weapons_fallow = @import("weapons/fallow.zig");
const weapons_dreck = @import("weapons/dreck.zig");
const scrolls_fire = @import("scrolls/fire.zig");
const ScrollsThunder = @import("scrolls/Thunder.zig");
const ScrollsZaps = @import("scrolls/Zaps.zig");

/// the run state of each weapon and scroll system
pub const Runs = struct {
    shears: weapons_shears.Run = .{},
    well: WeaponsWellchain = .{},
    glowy: WeaponsGlowy = .{},
    boulder: WeaponsBoulderhead = .{},
    reach: WeaponsReach = .{},
    hedge: WeaponsHedge = .{},
    knocks: WeaponsKnocks = .{},
    fire_circle: scrolls_fire.Circle = .{},
    thunder: ScrollsThunder = .{},
    zaps: ScrollsZaps = .{},
};

/// the blade the player's swing holds out this tick, struck before the systems step
pub fn step(scene: FightScene, runs: *Runs) ?[4]f32 {
    weapons_shears.lead(&runs.shears, scene);
    var blade = scene.player.sword_box();
    blade = runs.well.blade(scene, blade);
    blade = runs.glowy.blade(scene, blade);
    blade = runs.reach.blade(scene, blade);
    if (blade) |box| fight_hits.strike(scene, runs, box);
    runs.well.step(scene, blade);
    runs.glowy.step(scene, blade);
    runs.boulder.step(scene, &runs.knocks, blade);
    runs.reach.step(scene);
    weapons_moon.step(scene, blade);
    weapons_fallow.step(scene);
    weapons_dreck.step(scene);
    scrolls_fire.step(&runs.fire_circle, scene);
    runs.thunder.step(scene, &runs.zaps);
    return blade;
}

/// mob i took a landed blow of `weapon`: that weapon's own cut
pub fn cut(
    scene: FightScene,
    runs: *Runs,
    weapon: fight_combat.Weapon,
    i: usize,
    from: @Vector(2, f32),
    back: bool,
) void {
    switch (weapon) {
        .shears => weapons_shears.cut(scene, i, from, back),
        .reach => runs.reach.cut(scene, &runs.knocks, i),
        .fallow => weapons_fallow.cut(scene, i, from),
        .dreck => weapons_dreck.cut(scene, i),
        else => {},
    }
}

pub fn reset(scene: FightScene, runs: *Runs) void {
    runs.glowy.reset(scene);
    runs.boulder.reset();
}
