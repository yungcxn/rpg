//! the wolves in play: where each goes round the player, the call, the leap at the back, the crash

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_wolves = @import("../../../entity/mob/wolves.zig");
const Status = @import("../../../entity/Status.zig");
const Scene = @import("../../Scene.zig");
const Annoy = @import("../Annoy.zig");
const fight_hit = @import("../hit.zig");
const mob_voice = @import("voice.zig");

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
            mob_voice.say(scene, i, .wolf_growl);
        }
        return;
    }
    const near = fixed.within(mobs.feet(leader), player_at, stands_until);
    if (!near or !entity_mob_wolves.may_call(mobs, leader)) return;
    const quickened = called orelse return;
    entity_mob_wolves.calls(mobs, leader);
    // the nearer his end, the quicker they leap for him
    const stacks: usize = @as(usize, mobs.shield[leader].cracks) + 1;
    _ = scene.statuses.inflict(quickened, .agility, Status.rules.get(.agility).max, stacks);
    mob_voice.say(scene, leader, .howl);
}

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
        mob_voice.say(scene, i, .wolf_whine);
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
    if (event == .windup) mob_voice.say(scene, i, .wolf_growl);
    if (event == .lunge) {
        mob_voice.say(scene, i, .wolf_rip);
        scene.parts.burst(.dust, feet, 1, 8, 1.4, 0.2);
        scene.parts.burst(.clod, feet, 1, 4, 1.4, 1.2);
    }
    const flies = mobs.state[i] == .lunge and entity_mob_wolves.leaps(mobs, i);
    if (flies) meets_leader(scene, i);
    if (mobs.state[i] != .own) return;
    const left = mobs.timer[i];
    switch (entity_mob_wolves.phase_of(mobs, i)) {
        .tumbles => if (left == entity_mob_wolves.tumble_ticks - lands_after) {
            scene.parts.burst(.dust, feet, 1, 10, 1.3, 0.2);
            scene.play_from(.slam, feet, 0);
        },
        .reels => if (left == entity_mob_wolves.reel_ticks - entity_mob_wolves.bites_after) {
            mob_voice.say(scene, i, .vamp_bite_crunch);
            const way = fixed.scale(mobs.face[i], fixed.sub(16));
            scene.parts.burst(.blood, feet + way, bite_high, 6, 1.4, 1);
        },
        .flees => if (scene.tick % turf_every == 0) {
            scene.parts.emit(.clod, feet, 1, .{ 0, 0, 0.8 });
        },
        .prowls, .calls, .watches => {},
    }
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
    mob_voice.say(scene, leader, .wolf_yelp);
}

/// a blow that did not end it
pub fn struck(scene: Scene, i: usize) void {
    mob_voice.say(scene, i, .wolf_yelp);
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
    mob_voice.say(scene, i, .slam);
}
