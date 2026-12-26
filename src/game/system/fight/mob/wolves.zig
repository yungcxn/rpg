//! the wolves in play: where each goes round the player, the call, the leap at the back, the crash

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_wolves = @import("../../../entity/mob/wolves.zig");
const Status = @import("../../../entity/Status.zig");
const Scene = @import("../../Scene.zig");
const Annoy = @import("../Annoy.zig");
const fight_hit = @import("../hit.zig");
const mob_voice = @import("voice.zig");

// by his cracks
const calls = [_][2]recipe.Id{
    .{ .wolves_calls_1, .wolves_calls_1_b }, .{ .wolves_calls_2, .wolves_calls_2 },
    .{ .wolves_calls_3, .wolves_calls_3 },
};
// the young one's, the old one's
const crouches = [_][2]recipe.Id{
    .{ .wolves_crouches_young, .wolves_crouches_young_b },
    .{ .wolves_crouches_old, .wolves_crouches_old_b },
};
const leaps = [_][2]recipe.Id{
    .{ .wolves_leaps_young, .wolves_leaps_young_b }, .{ .wolves_leaps_old, .wolves_leaps_old_b },
};
const crashes = [_][2]recipe.Id{
    .{ .wolves_crash_1_young, .wolves_crash_1_old },
    .{ .wolves_crash_2_young, .wolves_crash_2_old },
    .{ .wolves_crash_3_young, .wolves_crash_3_old },
};
const sobs = [_]recipe.Id{ .wolves_sobs_young, .wolves_sobs_old };
const drops = [_]recipe.Id{ .wolves_drops_young, .wolves_drops_old };
const bites = [_]recipe.Id{ .wolves_bites_young, .wolves_bites_old };
const yelps = [_]recipe.Id{ .wolves_yelps_young, .wolves_yelps_old };
const flights = [_]recipe.Id{ .wolves_flees_young, .wolves_flees_old };
const pads = [_]recipe.Id{ .wolves_pads_1, .wolves_pads_2, .wolves_pads_3 };
const landings = [_]recipe.Id{ .wolves_lands, .wolves_lands_b };

// one of a pack is heard walking in as many ticks, so much off the beat
const pad_ticks = 12;
const pad_late = 5;
const pack_heard = 3;
// ticks before his next call one of them can not keep it in
const sobs_before = 64;
// ticks after his end until the first of them is heard running, the next so many later
const cries_after = 30;
const cries_apart = 10;

// up and down they stand as much nearer as the ground is seen
const squash = 70;
// the scarred one stays where he is while the player is no nearer and no farther than this
const stands_from = fixed.sub(46);
const stands_until = fixed.sub(104);
// he walks round so much ahead of where he is
const round_by = [2]@Vector(2, i32){ fixed.turn_of(0.5), fixed.turn_of(-0.5) };

// the first gets the back itself, the next a place beside it
const most_others = 7;
const beside = [2]@Vector(2, i32){ fixed.turn_of(0.95), fixed.turn_of(-0.95) };
const farther_beside = [2]@Vector(2, i32){ fixed.turn_of(1.7), fixed.turn_of(-1.7) };

// behind him: within 45 degrees of the back, near enough to reach the scarred one past him
const behind_cos: i64 = fixed.sub(0.7);
const behind_within = fixed.sub(100);

/// one of them has nothing against the werewolf: it is never after him
pub fn after(
    scene: Scene,
    i: usize,
    aim: Annoy.Aim,
    point: @Vector(2, i32),
) @Vector(2, i32) {
    if (aim != .player or !is_kin(scene)) return point;
    return scene.mobs.feet(i) + @Vector(2, i32){ 2 * entity_mob_wolves.row.senses.give_up, 0 };
}

fn is_kin(scene: Scene) bool {
    return scene.player.form == .wolf;
}

/// once a tick, before the mobs' turns: each pack wakes as one, takes its places, calls and leaps
pub fn lead(scene: Scene) void {
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (mobs.kind[i] != .wolves or mobs.asleep(i)) continue;
        // one struck out of its calm is not to bite uncalled
        entity_mob_wolves.acted(mobs, i, null);
        if (entity_mob_wolves.leads(mobs, i)) lead_pack(scene, i);
    }
}

fn lead_pack(scene: Scene, leader: usize) void {
    const mobs = scene.mobs;
    var others: [most_others]u8 = undefined;
    var n: usize = 0;
    var clock = mobs.own.of(leader).clock;
    for (leader + 1..mobs.n) |i| {
        if (!mobs.same_pack(leader, i) or !mobs.alive(i) or mobs.asleep(i)) continue;
        if (n == others.len) break;
        others[n] = @intCast(i);
        n += 1;
        clock = @max(clock, mobs.own.of(i).clock);
    }
    const rest = others[0..n];
    if (!mobs.alive(leader)) return scatters(scene, rest);
    if (is_kin(scene)) {
        entity_mob_wolves.calms(mobs, leader);
        for (rest) |i| entity_mob_wolves.calms(mobs, i);
        return;
    }
    if (clock == 0) return;
    const player_at = scene.player.feet_middle();
    if (mobs.state[leader] == .patrol) mob_voice.say(scene, leader, .wolves_notice);
    wakes(scene, leader, clock);
    for (rest) |i| wakes(scene, i, clock);
    // nobody left to call: he has to come himself
    if (n == 0) mobs.shield[leader].heat();

    const back = -scene.player.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
    place_leader(scene, leader, player_at, back);
    place_others(scene, rest, player_at, back);
    const called = most_behind(scene, rest, player_at, back);
    if (entity_mob_wolves.does(mobs, leader, .calls) and mobs.timer[leader] == 1) {
        if (called) |i| {
            entity_mob_wolves.crouches(mobs, i, player_at - mobs.feet(i));
            mob_voice.say_one(scene, i, &crouches[entity_mob_wolves.age_of(mobs, i)]);
        }
        return;
    }
    keeps_it_in(scene, leader, rest);
    const near = fixed.within(mobs.feet(leader), player_at, stands_until);
    if (!near or !entity_mob_wolves.may_call(mobs, leader)) return;
    const quickened = called orelse return;
    entity_mob_wolves.calls(mobs, leader);
    // the nearer his end, the quicker they leap for him
    const stacks: usize = @as(usize, mobs.shield[leader].cracks) + 1;
    _ = scene.statuses.inflict(quickened, .agility, Status.rules.get(.agility).max, stacks);
    mob_voice.say_one(scene, leader, &calls[mobs.shield[leader].cracks]);
}

// while they go round him one of them whimpers under its breath
fn keeps_it_in(scene: Scene, leader: usize, others: []const u8) void {
    const mobs = scene.mobs;
    const goes_round = entity_mob_wolves.does(mobs, leader, .prowls);
    if (!goes_round or mobs.own.of(leader).rest != sobs_before or others.len == 0) return;
    // eight bits of the roll as a share of the pack
    const i = others[(Rng.hash(scene.tick, leader_salt) & 0xff) * others.len >> 8];
    mob_voice.say(scene, i, sobs[entity_mob_wolves.age_of(mobs, i)]);
}

const leader_salt = 0x3f1;

fn wakes(scene: Scene, i: usize, clock: u16) void {
    const mobs = scene.mobs;
    mobs.own.at(i).clock = clock;
    if (mobs.state[i] == .patrol) _ = mobs.spots(i, scene.player.feet_middle());
}

fn spot(player_at: @Vector(2, i32), way: @Vector(2, i32)) @Vector(2, i32) {
    const off = fixed.scale(way, entity_mob_wolves.keeps_off);
    return player_at + @Vector(2, i32){ off[0], fixed.hundredths(off, squash)[1] };
}

// round to another side after each call, then he stands: the player can get in line with him
fn place_leader(
    scene: Scene,
    leader: usize,
    player_at: @Vector(2, i32),
    back: @Vector(2, i32),
) void {
    const mobs = scene.mobs;
    const own = mobs.own.at(leader);
    const feet = mobs.feet(leader);
    const way = fixed.unit_or(feet - player_at, -back);
    if (entity_mob_wolves.walks_round(mobs, leader)) {
        const side: usize = @intCast(own.count);
        own.place = spot(player_at, fixed.rotate(way, round_by[side]));
        return;
    }
    const near = fixed.within(feet, player_at, stands_from);
    const far = !fixed.within(feet, player_at, stands_until);
    own.place = if (near or far) spot(player_at, way) else feet;
}

// the one most behind him takes the back, each other a place on its own side of it
fn place_others(
    scene: Scene,
    others: []const u8,
    player_at: @Vector(2, i32),
    back: @Vector(2, i32),
) void {
    const mobs = scene.mobs;
    var first: usize = 0;
    var most: i64 = std.math.minInt(i64);
    for (others, 0..) |i, k| {
        const along = fixed.dot(fixed.unit(mobs.feet(i) - player_at), back);
        if (along <= most) continue;
        most = along;
        first = k;
    }
    var taken = [2]bool{ false, false };
    for (others, 0..) |i, k| {
        if (k == first) {
            mobs.own.at(i).place = spot(player_at, back);
            continue;
        }
        const side = @intFromBool(fixed.cross(back, mobs.feet(i) - player_at) < 0);
        const turn = if (taken[side]) farther_beside[side] else beside[side];
        taken[side] = true;
        mobs.own.at(i).place = spot(player_at, fixed.rotate(back, turn));
    }
}

fn most_behind(
    scene: Scene,
    others: []const u8,
    player_at: @Vector(2, i32),
    back: @Vector(2, i32),
) ?usize {
    const mobs = scene.mobs;
    var best: ?usize = null;
    var most = behind_cos;
    for (others) |i| {
        const off = mobs.feet(i) - player_at;
        const ready = entity_mob_wolves.does(mobs, i, .prowls) and
            fixed.within(off, .{ 0, 0 }, behind_within) and
            !fixed.within(off, .{ 0, 0 }, entity_mob_wolves.leap.from);
        const along = fixed.dot(fixed.unit(off), back);
        if (!ready or along <= most) continue;
        most = along;
        best = i;
    }
    return best;
}

fn scatters(scene: Scene, others: []const u8) void {
    for (others) |i| {
        if (entity_mob_wolves.does(scene.mobs, i, .flees)) continue;
        entity_mob_wolves.flees(scene.mobs, i);
    }
}

const bite_high = 12;
const turf_every = 5;
const lands_after = 14;

/// after its turn: the leap's dust, who it flies into, the bite that answers it, the end
pub fn turned(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    if (!mobs.alive(i)) return ends(scene, i);
    const feet = mobs.feet(i);
    const leads = entity_mob_wolves.leads(mobs, i);
    if (event == .alert and leads) mob_voice.say(scene, i, .wolves_notice);
    // he alone winds up by himself: the others are called (lead_pack)
    if (event == .windup)
        mob_voice.say(scene, i, if (leaps_now(scene, i)) .wolves_gathers else .wolves_snarls);
    if (event == .lunge) {
        if (!leads) {
            mob_voice.say_one(scene, i, &leaps[entity_mob_wolves.age_of(mobs, i)]);
        } else mob_voice.say(scene, i, if (leaps_now(scene, i)) .wolves_comes else .wolves_snaps);
        scene.parts.burst(.dust, feet, 1, 8, 1.4, 0.2);
        scene.parts.burst(.clod, feet, 1, 4, 1.4, 1.2);
    }
    const flies = mobs.state[i] == .lunge and entity_mob_wolves.leaps(mobs, i);
    if (flies) meets_leader(scene, i);
    if (entity_mob_wolves.was_stung(mobs, i))
        mob_voice.say(scene, i, yelps[entity_mob_wolves.age_of(mobs, i)]);
    if (entity_mob_wolves.just_down(mobs, i)) mob_voice.say_one(scene, i, &landings);
    if (mobs.state[i] != .own) return;
    const left = mobs.timer[i];
    switch (entity_mob_wolves.phase_of(mobs, i)) {
        .tumbles => if (left == entity_mob_wolves.tumble_ticks - lands_after) {
            scene.parts.burst(.dust, feet, 1, 10, 1.3, 0.2);
            mob_voice.say(scene, i, drops[entity_mob_wolves.age_of(mobs, i)]);
        },
        .reels => if (left == entity_mob_wolves.reel_ticks - entity_mob_wolves.bites_after) {
            mob_voice.say(scene, i, bites[entity_mob_wolves.age_of(mobs, thrown_off(mobs, i))]);
            const way = fixed.scale(mobs.face[i], fixed.sub(16));
            scene.parts.burst(.blood, feet + way, bite_high, 6, 1.4, 1);
        },
        .flees => {
            if (scene.tick % turf_every == 0) scene.parts.emit(.clod, feet, 1, .{ 0, 0, 0.8 });
            const age = entity_mob_wolves.age_of(mobs, i);
            if (left == entity_mob_wolves.flee_ticks - cries_after - cries_apart * age)
                mob_voice.say(scene, i, flights[age]);
        },
        .prowls => walks(scene, i),
        .calls, .watches => {},
    }
}

fn leaps_now(scene: Scene, i: usize) bool {
    return entity_mob_wolves.leaps(scene.mobs, i);
}

// one pair of feet at a time, whosever turn it is
fn walks(scene: Scene, i: usize) void {
    const roll = Rng.hash(scene.tick / pad_ticks, leader_salt);
    if (scene.tick % pad_ticks != roll % pad_late or !scene.mobs.walked[i]) return;
    if (scene.mobs.rank(i) == (roll >> 8) % pack_heard) mob_voice.say_one(scene, i, &pads);
}

// the one of his own that just flew into him
fn thrown_off(mobs: *const Mobs, leader: usize) usize {
    return for (0..mobs.n) |i| {
        const his = mobs.kind[i] == .wolves and mobs.same_pack(leader, i);
        if (his and entity_mob_wolves.does(mobs, i, .tumbles)) break i;
    } else leader;
}

/// the leap found the player: its teeth
pub fn bitten(scene: Scene, i: usize) void {
    if (entity_mob_wolves.leaps(scene.mobs, i)) mob_voice.say(scene, i, .wolves_snaps);
}

// px he is drawn longer than his body to each side
const wider = [2]i32{ 10, 4 };

fn meets_leader(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const leader = entity_mob_wolves.leader_of(mobs, i);
    if (leader == i or !mobs.alive(leader) or mobs.shield[leader].hot()) return;
    const body = mobs.body_of(leader);
    const drawn = [4]i32{
        body[0] - wider[0], body[1] - wider[1], body[2] + 2 * wider[0], body[3] + 2 * wider[1],
    };
    if (!fixed.overlaps(mobs.strike_box(i), drawn)) return;
    entity_mob_wolves.crashes(mobs, i, leader);
    const at = mobs.feet(leader);
    scene.parts.burst(.blood, at, bite_high, 14, 2.2, 1.4);
    scene.parts.burst(.clod, at, 1, 8, 1.8, 1.5);
    scene.parts.burst(.dust, at, 1, 8, 1.6, 0.3);
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    scene.juice.shake = 2 * fight_hit.shake_ticks;
    const cracks = mobs.shield[leader].cracks;
    const of_age = crashes[cracks - 1];
    scene.play_at(of_age[entity_mob_wolves.age_of(mobs, i)], at[0]);
}

/// a blow that did not end him: the others show no shield to read it off (turned)
pub fn struck(scene: Scene, i: usize) void {
    if (entity_mob_wolves.leads(scene.mobs, i)) mob_voice.say(scene, i, .wolves_winces);
}

/// ticks of the end: it flies a little on, then it lies
pub const falls_ticks = 10;

fn ends(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.timer[i] == 0) return;
    const gone = entity_mob_wolves.row.death - mobs.timer[i];
    const feet = mobs.feet(i);
    if (gone == 1) {
        entity_mob_wolves.turn_aside(mobs, i);
        scene.parts.burst(.blood, feet, bite_high, 14, 2.4, 1.4);
    }
    if (gone != falls_ticks) return;
    scene.parts.burst(.dust, feet, 1, 12, 1.5, 0.2);
    scene.parts.burst(.blood, feet, 2, 6, 1.2, 0.4);
    // his own last breath has his fall in it
    if (!entity_mob_wolves.leads(mobs, i)) mob_voice.say(scene, i, .wolves_falls);
}
