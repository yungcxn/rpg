//! a class's sounds: its swing, its blow on a mob, a guard's ring, its own motions' swings

const recipe = @import("recipe");

swing: recipe.Id,
hit: recipe.Id,
// the ring of a blow a guard turns (null: the plain clink, the crab's own)
clink: ?recipe.Id = null,
// the swings of its own motions (combat.Motion, by name) where they differ from the plain one
motions: Motions = .{},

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
};
