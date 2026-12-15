//! a class's sounds: its swing, its blow on a mob, the ring of a blow a guard turns (null: the
// plain clink, the crab's own), and the swings of its own motions (combat.Motion, by name)
// where they differ from the plain one

const recipes = @import("recipes");

swing: recipes.Id,
hit: recipes.Id,
clink: ?recipes.Id = null,
motions: Motions = .{},

pub const Motions = struct {
    back: ?recipes.Id = null,
    chop: ?recipes.Id = null,
    thrust: ?recipes.Id = null,
    back_cut: ?recipes.Id = null,
    turn: ?recipes.Id = null,
    long_lunge: ?recipes.Id = null,
    held: ?recipes.Id = null,
    shiv_low: ?recipes.Id = null,
    rip_back: ?recipes.Id = null,
    twist: ?recipes.Id = null,
    drag: ?recipes.Id = null,
    shears_snap: ?recipes.Id = null,
    shears_shear: ?recipes.Id = null,
    shears_run: ?recipes.Id = null,
    reach_thrust: ?recipes.Id = null,
    reach_level: ?recipes.Id = null,
    reach_hook: ?recipes.Id = null,
    reach_rake: ?recipes.Id = null,
    boulderhead_back: ?recipes.Id = null,
    boulderhead_slam: ?recipes.Id = null,
    boulderhead_spin: ?recipes.Id = null,
    boulderhead_drop: ?recipes.Id = null,
    wellchain_back: ?recipes.Id = null,
    wellchain_whirl: ?recipes.Id = null,
    wellchain_cast: ?recipes.Id = null,
    wellchain_slam: ?recipes.Id = null,
    glowy_throw: ?recipes.Id = null,
};
