//! a class's sounds: its swing, its blow on a mob, a guard's ring, its motions' swings, its levels

const recipe = @import("recipe");

swing: recipe.Id,
hit: recipe.Id,
// the ring of a blow a guard turns (null: the plain clink, the crab's own)
clink: ?recipe.Id = null,
// the swings of its own motions (combat.Motion, by name) where they differ from the plain one
motions: Motions = .{},
// what each blade level adds under every swing and every blow taking hp, told from the level's
// look (kb/design/weapons.txt weapon sounds)
levels: [3]Layer = @splat(.{}),

pub const Layer = struct { swing: ?recipe.Id = null, hit: ?recipe.Id = null };

const Motions = struct {
    back: ?recipe.Id = null,
    chop: ?recipe.Id = null,
    thrust: ?recipe.Id = null,
    back_cut: ?recipe.Id = null,
    turn: ?recipe.Id = null,
    long_lunge: ?recipe.Id = null,
    held: ?recipe.Id = null,
    shiv_low: ?recipe.Id = null,
    rip_back: ?recipe.Id = null,
    twist: ?recipe.Id = null,
    drag: ?recipe.Id = null,
    clinch: ?recipe.Id = null,
    hamstring: ?recipe.Id = null,
    shiv_rise: ?recipe.Id = null,
    shiv_run: ?recipe.Id = null,
    shove_stab: ?recipe.Id = null,
    plunge: ?recipe.Id = null,
    shears_snap: ?recipe.Id = null,
    shears_shear: ?recipe.Id = null,
    shears_run: ?recipe.Id = null,
    reach_thrust: ?recipe.Id = null,
    reach_level: ?recipe.Id = null,
    reach_hook: ?recipe.Id = null,
    reach_rake: ?recipe.Id = null,
    boulderhead_back: ?recipe.Id = null,
    boulderhead_slam: ?recipe.Id = null,
    boulderhead_spin: ?recipe.Id = null,
    boulderhead_drop: ?recipe.Id = null,
    wellchain_back: ?recipe.Id = null,
    wellchain_whirl: ?recipe.Id = null,
    wellchain_cast: ?recipe.Id = null,
    wellchain_slam: ?recipe.Id = null,
    glowy_throw: ?recipe.Id = null,
    ebur_release: ?recipe.Id = null,
    bite: ?recipe.Id = null,
    drain: ?recipe.Id = null,
    grip: ?recipe.Id = null,
};
