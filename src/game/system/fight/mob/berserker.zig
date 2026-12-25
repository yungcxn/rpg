//! the berserker in play: blows quicken him, his axe bites the ground or his own arm off him

const fixed = @import("engine:fixed.zig");
const Loose = @import("../../../entity/Loose.zig");
const Status = @import("../../../entity/Status.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_berserker = @import("../../../entity/mob/berserker.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const mob_voice = @import("voice.zig");
const recipe = @import("recipe");

const agility = Status.rules.get(.agility);
const step_dust = 3;
const foot_px = 8;
// px over his feet: the shoulders the arms come off, the chest the madness rises from
const shoulder = 22;
const chest = 30;
const mad_every = 7;
const stump_every = 14;
const bleeds_out = 16;
/// ticks an arm is in the air
pub const arm_flight = 24;

// by the arms he took off himself: each tears his voice further
const raises = [_]recipe.Id{ .berserker_raise_1, .berserker_raise_2, .berserker_raise_3 };
const roars = [_][3]recipe.Id{
    .{ .berserker_roar_1, .berserker_roar_1_b, .berserker_roar_1_c },
    .{ .berserker_roar_2, .berserker_roar_2_b, .berserker_roar_2 },
    .{ .berserker_roar_3, .berserker_roar_3_b, .berserker_roar_3 },
};
const drags = [_]recipe.Id{ .berserker_drags_1, .berserker_drags_2, .berserker_drags_3 };
const hacks = [_]recipe.Id{ .berserker_hacks_1, .berserker_hacks_2, .berserker_hacks_3 };
const slips = [_]recipe.Id{
    .berserker_slips_1, .berserker_slips_2, .berserker_slips_3, .berserker_slips_4,
};
const axes = [_]recipe.Id{ .berserker_axe, .berserker_axe_b, .berserker_axe_c };
const steps = [_]recipe.Id{ .berserker_step, .berserker_step_b };
const breaths = [_]recipe.Id{ .berserker_breathes, .berserker_breathes_b };
// ticks left of his recovery as he drags the air back in
const drags_at = 18;
// under every so many steps a little of the voice gets out
const slips_every = 6;
const breathes_every = 70;
// ticks into his end his back is down, unless he lay on it
const back_down = 8;

/// after his turn: where the axe came down, who was gone from there
pub fn turned(
    scene: Scene,
    i: usize,
    event: ?entity_mob.Event,
    at: @Vector(2, i32),
) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    const gone = entity_mob_berserker.arms_off(mobs, i);
    const phase = entity_mob_berserker.phase_of(mobs, i);
    if (event == .alert) mob_voice.say(scene, i, .berserker_notice);
    if (event == .windup)
        mob_voice.say(scene, i, if (phase == .lifts) .berserker_lifts else raises[gone]);
    if (mobs.state[i] == .recover and mobs.timer[i] == drags_at)
        mob_voice.say(scene, i, drags[gone]);
    if (event == .lunge) {
        const aim = mobs.aim[i];
        if (entity_mob_berserker.hacks(mobs, i, at)) return arm_off(scene, i, aim);
        return bites_ground(scene, i);
    }
    if (event == .slam) {
        scene.parts.burst(.dust, feet, 1, 14, 1.8, 0.2);
        scene.parts.burst(.clod, feet, 1, 8, 1.6, 1.4);
        scene.juice.shake = fight_hit.shake_ticks;
        mob_voice.say(scene, i, .berserker_back);
    }
    if (mobs.state[i] == .down) return bled(scene, i);
    if (phase == .lies and mobs.timer[i] % breathes_every == breathes_every / 2)
        mob_voice.say_one(scene, i, &breaths);
    if (entity_mob_berserker.mad(mobs, i) and scene.tick % mad_every == 0)
        scene.parts.burst(.blood, feet, chest, 1, 0.5, 1.6);
    if (gone > 0 and scene.tick % stump_every == 0)
        scene.parts.burst(.blood, feet, shoulder, 1, 0.9, 0.5);
    if (mobs.walked[i] and scene.tick % entity_mob_berserker.step_ticks == 0) {
        const step = scene.tick / entity_mob_berserker.step_ticks;
        const left = step % 2 == 0;
        const side: i32 = if (left) -foot_px else foot_px;
        scene.parts.burst(.dust, feet + fixed.from_px(.{ side, 0 }), 1, step_dust, 0.5, 0.15);
        mob_voice.say(scene, i, steps[@intFromBool(left)]);
        if (step % slips_every == 0) mob_voice.say(scene, i, slips[gone]);
    }
}

/// a blow knocks a sound out of him, and quickens him
pub fn struck(scene: Scene, i: usize) void {
    mob_voice.say(scene, i, slips[entity_mob_berserker.arms_off(scene.mobs, i)]);
    quickens(scene, i);
}

// a blow or an arm less, a stack each, until one arm is all he has
fn quickens(scene: Scene, i: usize) void {
    if (!entity_mob_berserker.mad(scene.mobs, i)) return;
    scene.statuses.add(.mob(i), .agility, agility.ticks, agility.max);
}

fn bites_ground(scene: Scene, i: usize) void {
    const at = scene.mobs.feet(i) + scene.mobs.claw_of(i);
    scene.parts.burst(.clod, at, 1, 10, 1.6, 1.4);
    scene.parts.burst(.dust, at, 1, 5, 1.2, 0.2);
    scene.juice.shake = fight_hit.shake_ticks;
    mob_voice.say_one(scene, i, &axes);
    mob_voice.say_one(scene, i, &roars[entity_mob_berserker.arms_off(scene.mobs, i)]);
}

fn arm_off(scene: Scene, i: usize, aim: @Vector(2, i32)) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    const arm = entity_mob_berserker.arms_off(mobs, i) - 1;
    // aside, the next one the other way: behind him stands who had him do it
    const aside = @Vector(2, i32){ -aim[1], aim[0] };
    const way = if (arm % 2 == 0) aside else -aside;
    quickens(scene, i);
    scene.parts.burst(.blood, feet, shoulder, 26, 2.2, 1.8);
    scene.juice.shake = fight_hit.shake_ticks;
    scene.juice.impact = fight_hit.impact_ticks;
    mob_voice.say(scene, i, hacks[arm]);
    scene.loose.add(.{
        .kind = .arm,
        .at = feet,
        .step = fixed.scale(way, arm_speed),
        .by = i,
        .look = arm,
    });
}

const arm_speed = fixed.sub(1.3);

fn bled(scene: Scene, i: usize) void {
    const left = scene.mobs.timer[i];
    if (left == 0) return;
    const gone = entity_mob_berserker.row.death - left;
    if (gone < bleeds_out) scene.parts.burst(.blood, scene.mobs.feet(i), 6, 3, 1.4, 2);
    const lay = entity_mob_berserker.phase_of(scene.mobs, i) == .lies;
    if (gone == back_down and !lay) mob_voice.say(scene, i, .berserker_back);
}

/// a tick of an arm he hacked off; false: it is gone
pub fn loose(scene: Scene, k: usize, kind: Loose.Berserker, lives: bool) bool {
    const things = scene.loose;
    switch (kind) {
        .arm => if (things.age[k] == arm_flight) {
            things.step[k] = .{ 0, 0 };
            scene.parts.burst(.dust, things.at[k], 1, 4, 0.9, 0.2);
            scene.parts.burst(.blood, things.at[k], 1, 5, 0.9, 0.8);
            scene.play_from(.berserker_arm, things.at[k], 0);
        },
    }
    return lives;
}
