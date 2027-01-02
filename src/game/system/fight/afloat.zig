//! mobs without weight (entity/Status/Lift.zig): what hangs does nothing, what is too big slips

const fixed = @import("engine:fixed.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Scene = @import("../Scene.zig");
const Status = @import("../../entity/Status.zig");

// ticks past this one it is kept off its feet
const held_ticks = 3;
// of a big one's own steps so much is lost
const slipped = fixed.sub(0.7);
// its own blow throws it back so fast
const recoil = fixed.sub(0.5);

/// a small one that no wire, legs or post hold goes up
pub fn size_of(mobs: *const Mobs, i: usize) Status.Lift.Size {
    return if (mobs.row(i).heft == .small and !mobs.rooted(i)) .small else .big;
}

/// before its turn: afloat it reels, what throws or drags it does so all the same
pub fn holds(scene: Scene, i: usize) void {
    const lift = &scene.statuses.lift;
    const own: Status.Carrier = .mob(i);
    if (!scene.mobs.alive(i)) return lift.drop(own);
    if (!lift.afloat(own)) return;
    // one that no grip stops (it rolls, it hisses) strikes nobody up there either
    scene.statuses.breath.take(own, held_ticks);
    if (!scene.mobs.reeling(i)) scene.mobs.grab(i, scene.player.feet_middle(), held_ticks);
    if (scene.mobs.state[i] == .stagger) {
        scene.mobs.timer[i] = @max(scene.mobs.timer[i], held_ticks);
    }
}

/// after its turn: it goes on as it was pushed, walls stop it; `stood_at` where its turn began
pub fn slides(scene: Scene, i: usize, stood_at: @Vector(2, i32)) void {
    const lift = &scene.statuses.lift;
    const own: Status.Carrier = .mob(i);
    if (lift.count(own) == 0 or !scene.mobs.alive(i)) return;
    if (lift.slips(own) and walks(scene.mobs, i)) {
        const back = fixed.scale(scene.mobs.pos[i] - stood_at, -slipped);
        scene.mobs.move(i, back, scene.solid);
    }
    scene.mobs.move(i, lift.slide[@backingInt(own)], scene.solid);
}

fn walks(mobs: *const Mobs, i: usize) bool {
    const state = mobs.state[i];
    return state == .patrol or state == .alert or state == .chase;
}

/// the blow of a big one without weight throws itself back
pub fn recoils(scene: Scene, i: usize) void {
    const own: Status.Carrier = .mob(i);
    if (!scene.statuses.lift.slips(own)) return;
    const away = scene.mobs.middle(i) - scene.player.feet_middle();
    scene.statuses.lift.push(own, fixed.scale(fixed.unit_or(away, .{ 0, 0 }), recoil));
}
