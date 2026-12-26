//! the headless man in play: what he hears of the player, his head's way out and home, his end

const fixed = @import("engine:fixed.zig");
const world_grid = @import("../../../world/grid.zig");
const Loose = @import("../../../entity/Loose.zig");
const Status = @import("../../../entity/Status.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_headless = @import("../../../entity/mob/headless.zig");
const Player = @import("../../../Player.zig");
const Scene = @import("../../Scene.zig");
const Annoy = @import("../Annoy.zig");
const fight_hit = @import("../hit.zig");
const hurt = @import("../hurt.zig");
const fight_mob_loose = @import("loose.zig");
const mob_voice = @import("voice.zig");
const recipe = @import("recipe");

// by how often he struck where nobody was: with each more blood stands in his neck
const hears = [_]recipe.Id{
    .headless_hears_1, .headless_hears_2, .headless_hears_3, .headless_hears_4,
};
const steps = [_][2]recipe.Id{
    .{ .headless_step_1, .headless_step_1_b }, .{ .headless_step_2, .headless_step_2_b },
    .{ .headless_step_3, .headless_step_3_b }, .{ .headless_step_4, .headless_step_4_b },
};
const winds = [_]recipe.Id{
    .headless_winds_1, .headless_winds_2, .headless_winds_3, .headless_winds_4,
};
const aims = [_]recipe.Id{
    .headless_aims_1, .headless_aims_2, .headless_aims_3, .headless_aims_4,
};
const strikes = [_]recipe.Id{
    .headless_strikes_1, .headless_strikes_2, .headless_strikes_3, .headless_strikes_4,
};
const throws = [_]recipe.Id{
    .headless_throws_1, .headless_throws_2, .headless_throws_3, .headless_throws_4,
};
const wells = [_]recipe.Id{ .headless_wells_1, .headless_wells_2, .headless_wells_3 };
const listens = [_]recipe.Id{
    .headless_listens_1, .headless_listens_2, .headless_listens_3, .headless_listens_4,
};
const jolts = [_]recipe.Id{ .headless_jolts_1, .headless_jolts_2, .headless_jolts_3 };
const sods = [_]recipe.Id{ .headless_sod, .headless_sod_b };
const thuds = [_]recipe.Id{ .headless_thud, .headless_thud_b };
const leaps = [_]recipe.Id{ .headless_hops, .headless_hops_b };

const slow = Status.rules.get(.slow);
const step_ticks = 14;
const foot_px = 7;
const stump = 30;
const bleeds_every = 12;
// ticks between two footfalls of a run, two thumps of a roll
const footfall_every = 7;
const thump_every = 9;

/// what the player does this tick is heard through the ground, a walk is not
fn loud(player: *const Player) bool {
    return switch (player.mode) {
        .idle, .walk, .swap => false,
        .run => player.mode_ticks % footfall_every == 1,
        .roll, .morph => player.mode_ticks % thump_every == 1,
        .attack => player.mode_ticks == player.spec().windup,
    };
}

/// once a tick, before the mobs' turns: a noise of the player's reaches each of them near enough;
/// one whose shield is hot feels him wherever he is
pub fn listen(scene: Scene) void {
    const mobs = scene.mobs;
    const at = scene.player.feet_middle();
    const noise = loud(scene.player);
    // a roll is one long noise: where it ends is where he is heard
    const heard = noise or scene.player.mode == .roll;
    var rang = false;
    for (0..mobs.n) |i| {
        if (mobs.kind[i] != .headless or !mobs.alive(i) or mobs.asleep(i)) continue;
        if (!fixed.within(mobs.feet(i), at, entity_mob_headless.hears_within(mobs, i))) continue;
        const feels = mobs.shield[i].hot() and mobs.state[i] != .patrol;
        const deaf = entity_mob_headless.phase_of(mobs, i) == .deaf;
        // his own blow is louder to him than you are
        const caught = deaf and mobs.state[i] != .lunge and mobs.state[i] != .windup;
        if (heard or feels) {
            entity_mob_headless.hear(mobs, i, at);
            if (caught) mob_voice.say(scene, i, hears[mobs.shield[i].cracks]);
        }
        if (!noise or rang) continue;
        rang = true;
        scene.loose.add(.{ .kind = .noise, .at = at, .by = i });
    }
}

/// where he takes the one he is after to be: the player by ear, what annoys him as it stands
pub fn after(scene: Scene, i: usize, aim: Annoy.Aim, point: @Vector(2, i32)) @Vector(2, i32) {
    if (aim != .player) entity_mob_headless.hear(scene.mobs, i, point);
    return entity_mob_headless.target(scene.mobs, i);
}

/// after his turn: the head leaves his hand, the axe bites the ground, he bleeds from the neck
pub fn turned(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    if (!mobs.alive(i)) return ends(scene, i);
    const feet = mobs.feet(i);
    const cracks = mobs.shield[i].cracks;
    if (event == .windup)
        mob_voice.say(scene, i, (if (mobs.strike(i).thrown) &aims else &winds)[cracks]);
    // his axe fell and met nobody: iron in the turf, and what that cost him
    const fell = mobs.state[i] == .recover and mobs.timer[i] == entity_mob_headless.chop.recover;
    if (fell and !mobs.strike(i).thrown) {
        mob_voice.say_one(scene, i, &sods);
        if (mobs.shield[i].fresh(.cracked)) mob_voice.say(scene, i, wells[cracks - 1]);
    }
    // not a breath as long as he listens
    if (mobs.state[i] == .own) mob_voice.hold(scene, i, listens[cracks], .once);
    if (event == .lunge) {
        if (mobs.strike(i).thrown) throw(scene, i) else bites_ground(scene, i);
    }
    if (entity_mob_headless.head_off(mobs, i) and head_of(scene, i) == null)
        entity_mob_headless.catches(mobs, i);
    if (scene.tick % bleeds_every == 0) scene.parts.burst(.blood, feet, stump, 1, 0.5, 1);
    if (mobs.walked[i] and scene.tick % step_ticks == 0) {
        const left = scene.tick / step_ticks % 2 == 0;
        const side: i32 = if (left) -foot_px else foot_px;
        scene.parts.burst(.dust, feet + fixed.from_px(.{ side, 0 }), 1, 3, 0.5, 0.15);
        mob_voice.say(scene, i, steps[cracks][@intFromBool(left)]);
    }
}

/// a blow presses a mouthful out of his neck
pub fn struck(scene: Scene, i: usize) void {
    mob_voice.say(scene, i, jolts[@min(scene.mobs.shield[i].cracks, jolts.len - 1)]);
}

// his head among the things, null: he has it
fn head_of(scene: Scene, i: usize) ?usize {
    const things = scene.loose;
    for (things.kind[0..things.n], things.by[0..things.n], 0..) |kind, by, k| {
        const his = by == i;
        switch (kind) {
            .head, .head_lies, .head_hops, .head_sent => if (his) return k,
            .head_rid, .noise => {},
            .stump, .chip, .tear, .rift, .hole, .glob, .pool, .rag, .bone, .trail => {},
            .cloud, .fire, .blaze, .scorch, .arm, .furrow, .limb, .soul => {},
            .passed, .hurled, .sent, .coal, .tongue => {},
            .snout_flies, .snout_hops, .snout_squats, .snout_snaps, .snout_rests => {},
            .snout_dead, .neck => {},
            .slug, .slug_sent, .hat, .eye, .iron => {},
            .swarm, .swarm_lost, .swarm_home, .swarm_gone, .comb, .wax => {},
            .bone_flies, .bone_creeps, .bone_leaps, .bone_dust, .bone_bit => {},
            .shard, .veil, .stub => {},
            .gash, .gore, .relic => {},
            .gouge, .lump, .fallen => {},
            .bike_runs, .bike_comes, .bike_waits, .bike_sent, .bike_lies => {},
            .lasso, .rut, .ride_bit, .skull_rolls => {},
            .husk_bit => {},
        }
    }
    return null;
}

fn bites_ground(scene: Scene, i: usize) void {
    const at = scene.mobs.feet(i) + scene.mobs.claw_of(i);
    scene.parts.burst(.clod, at, 1, 10, 1.6, 1.4);
    scene.parts.burst(.dust, at, 1, 5, 1.2, 0.2);
    scene.juice.shake = fight_hit.shake_ticks;
    mob_voice.say(scene, i, strikes[scene.mobs.shield[i].cracks]);
}

/// px over the ground the head leaves his hand at and flies on at
const hand_high = 24;
const flies_high = 7;
const sinks_ticks = 14;
const hop_arc = 16;
const rid_arc = 14;
/// ticks a head he is rid of is in the air
pub const rid_flight = 26;
// px from his feet to the hand
const hand_out = fixed.sub(14);
const head_speed = fixed.sub(6);
const sent_speed = fixed.sub(7);
// it is there within so much of the spot
const there = fixed.sub(7);
const head_box: @Vector(2, i32) = .{ 16, 12 };
const cut_box: @Vector(2, i32) = .{ 20, 20 };
const sent_harm = 40;
const blow_sparks = 10;

/// px a head is over its spot of ground
pub fn high_of(kind: Loose.Headless, age: u16) f32 {
    const gone: f32 = @floatFromInt(age);
    return switch (kind) {
        .head => flies_high + (hand_high - flies_high) * (1 - @min(1, gone / sinks_ticks)),
        .head_lies, .noise => 0,
        .head_hops => {
            const share = gone / @as(f32, @floatFromInt(Loose.life.get(.head_hops)));
            return hand_high * share + hop_arc * 4 * share * (1 - share);
        },
        .head_sent => flies_high + @min(gone * 2, hand_high - flies_high),
        .head_rid => {
            const share = @min(1, gone / rid_flight);
            return hand_high * (1 - share * share) + rid_arc * 4 * share * (1 - share);
        },
    };
}

fn throw(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const at = mobs.feet(i) + fixed.scale(mobs.aim[i], hand_out);
    entity_mob_headless.throws(mobs, i);
    scene.parts.burst(.blood, at, hand_high, 6, 1.3, 1);
    mob_voice.say(scene, i, throws[mobs.shield[i].cracks]);
    scene.loose.add(.{
        .kind = .head,
        .at = at,
        .step = fixed.scale(mobs.aim[i], head_speed),
        .by = i,
    });
}

/// a tick of one of his things; false: it is gone
pub fn loose(scene: Scene, k: usize, kind: Loose.Headless, lives: bool) bool {
    const things = scene.loose;
    return switch (kind) {
        .head => flies(scene, k, lives),
        .head_lies => {
            if (!lives) {
                things.become(k, .head_hops);
                const sound = mob_voice.one_of(scene, k, &leaps);
                scene.play_from(sound, things.at[k], scene.wander(5));
            }
            return true;
        },
        .head_hops => hops(scene, k, lives),
        .head_sent => comes_back(scene, k, lives),
        .head_rid => {
            if (things.age[k] == rid_flight) {
                things.step[k] = .{ 0, 0 };
                scene.parts.burst(.dust, things.at[k], 1, 5, 0.9, 0.2);
                scene.parts.burst(.blood, things.at[k], 1, 6, 1, 0.8);
            }
            return lives;
        },
        .noise => lives,
    };
}

fn bleeds(scene: Scene, k: usize, high: f32) void {
    if (scene.loose.age[k] % 2 == 0)
        scene.parts.emit(.blood, scene.loose.at[k], high, .{ 0, 0, 0.2 });
}

// at the last noise, also one made since it left him
fn flies(scene: Scene, k: usize, lives: bool) bool {
    const things = scene.loose;
    const mobs = scene.mobs;
    const by = things.by[k];
    const at = things.at[k];
    bleeds(scene, k, high_of(.head, things.age[k]));
    const box = fixed.box_about(at, head_box);
    if (scene.player.parrying() and fixed.overlaps(box, scene.player.feet())) {
        send(scene, k);
        return true;
    }
    const met = fight_mob_loose.strike(
        scene,
        k,
        box,
        entity_mob_headless.throw.harm,
        .shot,
    );
    if (met.player == .hurt) {
        hurt.afflict(scene, .slow, slow.ticks, slow.max);
        scene.parts.burst(.blood, at, 11, 12, 2, 1.4);
        scene.juice.hit_stop = fight_hit.hit_stop_ticks;
        scene.juice.shake = fight_hit.shake_ticks;
        scene.play_from(.headless_butts, at, 0);
    }
    if (!met.nobody()) {
        things.become(k, .head_lies);
        return true;
    }
    const to = mobs.own.of(by).place - at;
    const walled = world_grid.Tiles.first_solid_in(scene.solid, fixed.box_about(at, .{ 2, 2 }));
    if (lives and walled == null and !fixed.within(to, .{ 0, 0 }, there)) {
        const want = fixed.scale(fixed.unit(to), head_speed);
        const turn = @divTrunc(want - things.step[k], @as(@Vector(2, i32), @splat(3)));
        things.step[k] += turn;
        return true;
    }
    scene.parts.burst(.clod, at, 1, 7, 1.4, 1.3);
    scene.parts.burst(.dust, at, 1, 5, 1, 0.2);
    scene.play_from(mob_voice.one_of(scene, k, &sods), at, scene.wander(5));
    scene.play_from(mob_voice.one_of(scene, k, &thuds), at, scene.wander(5));
    if (mobs.alive(by) and entity_mob_headless.missed(mobs, by))
        mob_voice.say(scene, by, wells[mobs.shield[by].cracks - 1]);
    things.become(k, .head_lies);
    return true;
}

fn hops(scene: Scene, k: usize, lives: bool) bool {
    const things = scene.loose;
    const by = things.by[k];
    if (!lives) {
        entity_mob_headless.catches(scene.mobs, by);
        return false;
    }
    const left = Loose.life.get(.head_hops) - things.age[k];
    things.step[k] = Loose.step_over(scene.mobs.feet(by) - things.at[k], left);
    bleeds(scene, k, high_of(.head_hops, things.age[k]));
    return true;
}

/// a blade on a head in the air sends it back; one he threw cracks him as it lands
pub fn cut_back(scene: Scene, blade: [4]i32) void {
    const things = scene.loose;
    for (0..things.n) |k| {
        if (things.kind[k] != .head and things.kind[k] != .head_hops) continue;
        const high: i32 = if (things.kind[k] == .head) flies_high else hop_arc;
        const at = things.at[k] - fixed.from_px(.{ 0, high });
        if (fixed.overlaps(blade, fixed.box_about(at, cut_box))) send(scene, k);
    }
}

// its look says it was on its way out
fn send(scene: Scene, k: usize) void {
    const things = scene.loose;
    const at = things.at[k];
    things.look[k] = @intFromBool(things.kind[k] == .head);
    things.become(k, .head_sent);
    scene.parts.burst(.spark, at, flies_high, 10, 2, 1.4);
    scene.parts.burst(.blood, at, flies_high, 10, 2, 1.2);
    scene.juice.hit_stop = 2 * fight_hit.hit_stop_ticks;
    scene.juice.shake = fight_hit.shake_ticks;
    scene.juice.impact = fight_hit.impact_ticks;
    scene.play_from(.headless_sent, at, 0);
}

fn comes_back(scene: Scene, k: usize, lives: bool) bool {
    const things = scene.loose;
    const mobs = scene.mobs;
    const by = things.by[k];
    const at = things.at[k];
    const to = mobs.feet(by) - at;
    bleeds(scene, k, high_of(.head_sent, things.age[k]));
    if (lives and !fixed.within(to, .{ 0, 0 }, sent_speed)) {
        things.step[k] = fixed.scale(fixed.unit(to), sent_speed);
        return true;
    }
    if (mobs.alive(by)) {
        fight_hit.mob_blow(scene, by, sent_harm, at, blow_sparks);
        if (mobs.alive(by)) {
            if (things.look[k] == 1) mobs.shield[by].crack();
            entity_mob_headless.dazed(mobs, by);
            _ = scene.statuses.stun(.mob(by), Status.max_for(.headless, .stun), 1);
        }
        scene.parts.burst(.blood, at, hand_high, 14, 2.2, 1.6);
        scene.juice.shake = 2 * fight_hit.shake_ticks;
        mob_voice.say(scene, by, .headless_rams);
    }
    // dead of it: his end throws it off him
    if (!mobs.alive(by)) return lives;
    things.become(k, .head_lies);
    return true;
}

/// ticks of his end: he stands a moment and feels for it, goes over, lies
pub const End = struct {
    pub const tips = 34;
    pub const falls = 40;
    pub const lies = 46;

    pub fn gone(left: u16) u16 {
        return entity_mob_headless.row.death - left;
    }
};

const rid_step = fixed.sub(0.8);
const pool_out = 16;

fn ends(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.timer[i] == 0) return;
    const gone = End.gone(mobs.timer[i]);
    const feet = mobs.feet(i);
    if (gone == 1) rid(scene, i);
    if (gone < End.tips and gone % 3 == 0) scene.parts.burst(.blood, feet, stump, 2, 0.9, 1.8);
    if (gone != End.lies) return;
    const back: i32 = if (mobs.face[i][0] < 0) pool_out else -pool_out;
    scene.parts.burst(.dust, feet, 1, 12, 1.6, 0.2);
    scene.parts.burst(.blood, feet + fixed.from_px(.{ back, 0 }), 4, 18, 1.8, 1.2);
    scene.juice.shake = fight_hit.shake_ticks;
}

// his head falls where it is, out of his hand if he had it
fn rid(scene: Scene, i: usize) void {
    const things = scene.loose;
    const mobs = scene.mobs;
    const left = mobs.face[i][0] < 0;
    if (head_of(scene, i) == null) things.add(.{ .kind = .head, .at = mobs.feet(i), .by = i });
    const k = head_of(scene, i) orelse return;
    const lay = things.kind[k] == .head_lies;
    things.become(k, .head_rid);
    if (lay) things.age[k] = rid_flight;
    if (lay) return;
    things.step[k] = .{ if (left) -rid_step else rid_step, @divTrunc(rid_step, 3) };
}
