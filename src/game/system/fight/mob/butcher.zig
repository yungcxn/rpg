//! the butcher in play: his hook meets a wall, a mob or the player, whom he hauls in and tosses

const fixed = @import("engine:fixed.zig");
const world_grid = @import("../../../world/grid.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_butcher = @import("../../../entity/mob/butcher.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Shield = @import("../../../entity/mob/Shield.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const hurt = @import("../hurt.zig");
const mob_voice = @import("voice.zig");

// px about the spot of ground the hook is over
const hook_box: @Vector(2, i32) = .{ 10, 10 };
/// px over the ground it sits in the player
pub const chest = 11;
// px the player's feet leave the ground in a jerk, by its tick
const hops = [_]i32{ 1, 2, 2, 1, 1, 0 };
// he shows the bite of the hook so long
const flash_ticks = 5;
// a player this far from where the hook sat last is no longer on it (a warp, a respawn)
const torn_off = fixed.sub(24);
const toss_speed = fixed.sub(7);
const step_ticks = 16;
const foot_px = 8;
const blow_sparks = 6;
const leaks_every = 26;
const leaks_less = 7;
// ticks between two drops, by his cracks
const leaks_at = blk: {
    var out: [Shield.hot_at + 1]u32 = undefined;
    for (&out, 0..) |*every, cracks| every.* = leaks_every - leaks_less * cracks;
    break :blk out;
};
const belly = 17;
const brow = 40;

/// after his turn: where his hook is and whom it holds, what his weight does to the ground
pub fn turned(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    if (mobs.state[i] == .down) return ends(scene, i);
    switch (entity_mob_butcher.phase_of(mobs, i)) {
        .throws => flies(scene, i, event == .lunge),
        .hauls => hauls(scene, i),
        .rears => if (mobs.timer[i] == entity_mob_butcher.gapes_ticks)
            scene.parts.burst(.huff, feet, belly, 4, 0.8, 0.5),
        .reels => gushes(scene, i),
        .stalks, .returns => {},
    }
    // each cut leaves him leaking more
    const cracks = mobs.shield[i].cracks;
    const leaks = switch (cracks) {
        0 => false,
        inline 1...Shield.hot_at => |torn| scene.tick % leaks_at[torn] == 0,
    };
    if (leaks) scene.parts.burst(.blood, feet, belly, 1, 0.4, 0.3);
    if (mobs.walked[i] and scene.tick % step_ticks == 0) {
        const left = scene.tick / step_ticks % 2 == 0;
        const side: i32 = if (left) -foot_px else foot_px;
        scene.parts.burst(.dust, feet + fixed.from_px(.{ side, 0 }), 1, 4, 0.6, 0.15);
    }
}

fn flies(scene: Scene, i: usize, leaves_hand: bool) void {
    const mobs = scene.mobs;
    const at = mobs.own.of(i).place;
    if (leaves_hand) scene.parts.burst(.dust, mobs.feet(i), 1, 6, 1, 0.2);
    const box = fixed.box_about(at, hook_box);
    if (world_grid.Tiles.first_solid_in(scene.solid, fixed.box_about(at, .{ 2, 2 })) != null)
        return rings(scene, i);
    for (0..mobs.n) |j| {
        if (j == i or !mobs.alive(j) or !fixed.overlaps(box, mobs.base_of(j))) continue;
        fight_hit.mob_blow(scene, j, entity_mob_butcher.hook.harm, at, blow_sparks);
        return entity_mob_butcher.misses(mobs, i);
    }
    if (!fixed.overlaps(box, scene.player.feet()) or !hurt.allowed(scene)) return;
    const harm = entity_mob_butcher.hook.harm;
    if (!hurt.by_mob(scene, harm, mobs.feet(i), .shot)) return rings(scene, i);
    entity_mob_butcher.catches(mobs, i, scene.player.feet_middle());
    holds(scene, 0, true);
    scene.parts.burst(.blood, scene.player.feet_middle(), chest, 9, 1.8, 1.2);
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    scene.juice.shake = fight_hit.shake_ticks;
    scene.play_from(.wellchain_hook, scene.player.feet_middle(), 0);
}

// off a wall or a guard: sparks, and it is on its way home
fn rings(scene: Scene, i: usize) void {
    const at = scene.mobs.own.of(i).place;
    scene.parts.burst(.spark, at, chest, 8, 1.6, 1.2);
    scene.play_from(.wellchain_clink, at, 0);
    entity_mob_butcher.misses(scene.mobs, i);
}

fn holds(scene: Scene, high: i32, flash: bool) void {
    const player = scene.player;
    player.set_mode(.idle);
    player.knock = .{ 0, 0 };
    player.ledge_hop = null;
    player.grip = .{ .high = high * fixed.one, .flash = flash };
}

fn hauls(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const player = scene.player;
    const at = player.feet_middle();
    const own = mobs.own.at(i);
    if (scene.vitals.health == 0 or !fixed.within(at, own.place, torn_off))
        return entity_mob_butcher.misses(mobs, i);
    const jerks = entity_mob_butcher.jerks(mobs, i);
    const gone = entity_mob_butcher.jerk_tick(mobs, i);
    const first = entity_mob_butcher.pull_of(mobs, i) == 0;
    const high = if (jerks and gone < hops.len) hops[gone] else 0;
    holds(scene, high, first and gone < flash_ticks);
    const to = entity_mob_butcher.hauled(mobs, i, at);
    player.move_to(player.pos + to - at, scene.solid);
    own.place = player.feet_middle();
    // the next blow is his gore: what the hook took does not shield from it
    scene.vitals.hurt_cool = 0;
    if (!jerks) return;
    if (gone == 0) scene.play_from(.wellchain_reel, mobs.feet(i), 0);
    if (gone % 2 == 0) scene.parts.burst(.clod, own.place, 1, 2, 1, 1);
    if (gone == 1) {
        scene.parts.burst(.dust, own.place, 1, 5, 1, 0.2);
        scene.juice.shake = @max(scene.juice.shake, 2);
    }
}

/// his horns met the player: out they go to where the hook reaches
pub fn tossed(scene: Scene, i: usize) void {
    const player = scene.player;
    const at = player.feet_middle();
    scene.parts.burst(.blood, at, chest, 12, 2, 1.6);
    scene.juice.shake = fight_hit.shake_ticks;
    if (player.armored()) return;
    const away = fixed.unit_or(at - scene.mobs.middle(i), scene.mobs.face[i]);
    player.knock = fixed.scale(away, toss_speed);
}

const gush_ticks = 12;

fn gushes(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const gone = entity_mob_butcher.reel_ticks - mobs.timer[i];
    const at = mobs.feet(i) + fixed.scale(mobs.face[i], fixed.sub(4));
    if (gone == 1) {
        scene.parts.burst(.blood, at, belly, 20, 2.2, 1.6);
        scene.juice.impact = fight_hit.impact_ticks;
        scene.juice.shake = fight_hit.shake_ticks;
    }
    if (gone < gush_ticks) scene.parts.burst(.blood, at, belly, 2, 1.3, 0.8);
    if (gone % 6 == 2) scene.parts.burst(.dust, mobs.feet(i), 1, 4, 0.9, 0.2);
}

/// ticks of his end: the seam runs up, he comes apart, both halves are down
pub const End = struct {
    pub const tears = 22;
    pub const lands = tears + 17;

    pub fn gone(mobs: *const Mobs, i: usize) u16 {
        return entity_mob_butcher.row.death - mobs.timer[i];
    }
};

fn ends(scene: Scene, i: usize) void {
    if (scene.mobs.timer[i] == 0) return;
    const gone = End.gone(scene.mobs, i);
    const feet = scene.mobs.feet(i);
    if (gone < End.tears) {
        const high = belly + (brow - belly) * @as(f32, @floatFromInt(gone)) / End.tears;
        return scene.parts.burst(.blood, feet, high, 2, 1.3, 1);
    }
    if (gone < End.lands) scene.parts.burst(.blood, feet, belly, 2, 1.8, 1.2);
    if (gone == End.tears) {
        scene.juice.impact = fight_hit.impact_ticks;
        scene.juice.shake = fight_hit.shake_ticks;
        mob_voice.say(scene, i, .plate_snap);
    }
    if (gone != End.lands) return;
    for ([_]i32{ -16, 16 }) |side| {
        const at = feet + fixed.from_px(.{ side, 0 });
        scene.parts.burst(.dust, at, 1, 8, 1.4, 0.2);
        scene.parts.burst(.blood, at, 3, 8, 1.8, 1.2);
    }
    scene.juice.shake = fight_hit.shake_ticks;
    mob_voice.say(scene, i, .slam);
}
