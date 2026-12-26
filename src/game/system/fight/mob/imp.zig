//! the imps in play: who has the fire, its way from hand to hand, at the player and back, their end

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const world_grid = @import("../../../world/grid.zig");
const Loose = @import("../../../entity/Loose.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Status = @import("../../../entity/Status.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_imp = @import("../../../entity/mob/imp.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const hurt = @import("../hurt.zig");
const fight_mob_loose = @import("loose.zig");
const mob_voice = @import("voice.zig");
const recipe = @import("recipe");

/// px over his feet the fire is held at, the great one of a hot pack a little higher
pub const held_high = 31;
pub const great_high = 35;
const caught_high = 28;
const lands_high = 8;
const cut_high = 12;

const pass_arc = 22;
const hurl_arc = 6;
const lies_ticks = 14;
const hop_ticks = Loose.life.get(.coal) - lies_ticks;

// stations: so far round the player, up and down as short as the ground is seen
const station_out = fixed.sub(74);
const station_squash = 70;
const calm_pass_every = 150;

// a ways apart for so many who stand
const spread = blk: {
    var out: [4][4]@Vector(2, i32) = undefined;
    for (&out, 0..) |*turns, more| for (turns, 0..) |*turn, k| {
        const share = @as(f32, @floatFromInt(k)) / @as(f32, @floatFromInt(more + 1));
        turn.* = fixed.turn_of(share * std.math.tau);
    };
    break :blk out;
};
const most_stations = spread.len;

/// once a tick, before the mobs' turns: each pack wakes as one, has a fire and stands round him
pub fn lead(scene: Scene) void {
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (mobs.kind[i] != .imp or mobs.asleep(i)) continue;
        const first = for (0..i) |j| {
            if (mobs.same_pack(i, j)) break false;
        } else true;
        if (first) lead_pack(scene, i);
    }
}

fn lead_pack(scene: Scene, first: usize) void {
    const mobs = scene.mobs;
    const player_at = scene.player.feet_middle();
    var standing: [most_stations]u8 = undefined;
    var n: usize = 0;
    var clock: u16 = 0;
    var lit = flies(scene, first);
    for (first..mobs.n) |i| {
        if (!mobs.same_pack(first, i)) continue;
        clock = @max(clock, mobs.own.of(i).clock);
        const makes = entity_mob_imp.does(mobs, i, .lights) or entity_mob_imp.just_burnt(mobs, i);
        lit = lit or makes or entity_mob_imp.holds_fire(mobs, i);
        if (!entity_mob_imp.stands(mobs, i) or n == standing.len) continue;
        standing[n] = @intCast(i);
        n += 1;
    }
    if (n == 0) return;
    const base = mobs.feet(standing[0]) - player_at;
    const round = fixed.unit(base);
    // round the shorter way, so that no two cross
    if (n > 2) {
        const second = fixed.rotate(round, spread[n - 1][1]);
        const last = fixed.rotate(round, spread[n - 1][n - 1]);
        const off = mobs.feet(standing[1]) - mobs.feet(standing[n - 1]);
        if (fixed.dot(second - last, off) < 0)
            std.mem.swap(u8, &standing[1], &standing[n - 1]);
    }
    for (standing[0..n], 0..) |i, k| {
        const way = fixed.scale(fixed.rotate(round, spread[n - 1][k]), station_out);
        const own = mobs.own.at(i);
        const low = fixed.hundredths(way, station_squash)[1];
        own.place = player_at + @Vector(2, i32){ way[0], low };
        own.clock = clock;
        if (clock > 0 and mobs.state[i] == .patrol) _ = mobs.spots(i, player_at);
    }
    if (!lit) for (standing[0..n]) |i| {
        if (entity_mob_imp.can_catch(mobs, i)) return entity_mob_imp.lights(mobs, i);
    };
    if (clock > 0 or scene.tick % calm_pass_every != 0) return;
    for (standing[0..n]) |i| {
        if (mobs.state[i] != .patrol or !entity_mob_imp.holds_fire(mobs, i)) continue;
        if (entity_mob_imp.mate(mobs, i, player_at)) |j| entity_mob_imp.passes_to(mobs, i, j);
    }
}

fn flies(scene: Scene, first: usize) bool {
    const things = scene.loose;
    for (things.kind[0..things.n], things.by[0..things.n]) |kind, by| {
        const fire = kind == .passed or kind == .hurled or kind == .sent or kind == .coal;
        if (fire and scene.mobs.same_pack(first, by)) return true;
    }
    return false;
}

// each of the three by his own head
const pack_most = 3;
const hops = [pack_most]recipe.Id{ .imp_hop_1, .imp_hop_2, .imp_hop_3 };
const lights = [pack_most]recipe.Id{ .imp_lights_1, .imp_lights_2, .imp_lights_3 };
const calls = [pack_most]recipe.Id{ .imp_calls_1, .imp_calls_2, .imp_calls_3 };
const tosses = [pack_most]recipe.Id{ .imp_tossed_1, .imp_tossed_2, .imp_tossed_3 };
const throws = [pack_most]recipe.Id{ .imp_throws_1, .imp_throws_2, .imp_throws_3 };
const taunts = [pack_most]recipe.Id{ .imp_taunts_1, .imp_taunts_2, .imp_taunts_3 };
const bursts = [pack_most]recipe.Id{ .imp_burst_1, .imp_burst_2, .imp_burst_3 };
// by how often the fire still goes on before it is thrown
const talks = [pack_most][3]recipe.Id{
    .{ .imp_talk_1_last, .imp_talk_1_a, .imp_talk_1_b },
    .{ .imp_talk_2_last, .imp_talk_2_a, .imp_talk_2_b },
    .{ .imp_talk_3_last, .imp_talk_3_a, .imp_talk_3_b },
};
// by how many of them stand, one first
const winds = [pack_most][2]recipe.Id{
    @splat(.imp_winds_1), @splat(.imp_winds_2), .{ .imp_winds_3, .imp_winds_3_b },
};
const coals = [_]recipe.Id{ .imp_coal, .imp_coal_b };
const sends = [_]recipe.Id{ .imp_sent, .imp_sent_b };

fn head_of(scene: Scene, i: usize) usize {
    return scene.mobs.rank(i) % pack_most;
}

fn standing_of(scene: Scene, i: usize) usize {
    var n: usize = 0;
    for (0..scene.mobs.n) |j| {
        n += @intFromBool(scene.mobs.same_pack(i, j) and entity_mob_imp.stands(scene.mobs, j));
    }
    return n;
}

// only who holds the fire speaks; the word before a throw they say together, then nobody breathes
fn whispers(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    const who = head_of(scene, i);
    if (event == .alert) mob_voice.say(scene, i, .imp_notice);
    if (event == .windup) {
        const stand = std.math.clamp(standing_of(scene, i), 1, winds.len);
        mob_voice.say_one(scene, i, &winds[stand - 1]);
    }
    if (entity_mob_imp.landed(mobs, i)) mob_voice.say(scene, i, hops[who]);
    if (entity_mob_imp.starts_pass(mobs, i)) mob_voice.say(scene, i, calls[who]);
    if (entity_mob_imp.does(mobs, i, .lights)) mob_voice.hold(scene, i, lights[who], .once);
    if (!entity_mob_imp.does(mobs, i, .holds)) return;
    const passes = @min(mobs.own.of(i).rest, talks[who].len - 1);
    mob_voice.hold(scene, i, talks[who][passes], .over);
}

/// a blow on empty hands: he laughs
pub fn struck(scene: Scene, i: usize) void {
    if (entity_mob_imp.does(scene.mobs, i, .taunts))
        mob_voice.say(scene, i, taunts[head_of(scene, i)]);
}

const smokes_every = 9;
const sparks_every = 4;

/// after his turn: the fire leaves his hands or goes off in them, `target` the ground it is
/// thrown at
pub fn turned(
    scene: Scene,
    i: usize,
    event: ?entity_mob.Event,
    target: @Vector(2, i32),
) void {
    const mobs = scene.mobs;
    if (!mobs.alive(i)) return ends(scene, i);
    const feet = mobs.feet(i);
    whispers(scene, i, event);
    if (entity_mob_imp.lets_go(mobs, i)) toss(scene, i);
    if (event == .lunge) hurl(scene, i, target);
    keep_lit(scene, i);
    if (entity_mob_imp.does(mobs, i, .lights) and scene.tick % sparks_every == 0)
        scene.parts.burst(.ember_mote, feet, 14, 1, 0.7, 0.9);
    if (!entity_mob_imp.does(mobs, i, .burnt)) return;
    const left = mobs.timer[i];
    if (left == entity_mob_imp.burnt_ticks - 1) goes_off(scene, i);
    if (left == entity_mob_imp.burnt_ticks - entity_mob_imp.seat_ticks) {
        scene.parts.burst(.dust, feet, 1, 8, 1.3, 0.2);
        mob_voice.say(scene, i, .imp_sits);
    }
    if (scene.tick % smokes_every == 0)
        scene.parts.emit(.huff, feet, scene.parts.range(8, 16), .{ 0, 0, 0.5 });
}

// the fire over his head is a stack on the shared table: who sets him alight hands him one
fn keep_lit(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const carrier = Status.Carrier.mob(i);
    const lit = scene.statuses.stacks(carrier, .burn);
    if (lit == 0 and entity_mob_imp.can_catch(mobs, i)) return;
    if (lit > 0 and entity_mob_imp.can_catch(mobs, i))
        entity_mob_imp.takes(mobs, i, entity_mob_imp.passes_for(scene.tick, i));
    if (!entity_mob_imp.holds_fire(mobs, i)) return snuff(scene, i);
    if (lit > 0) return;
    scene.statuses.add(carrier, .burn, Status.kept, 1);
    scene.parts.burst(.ember_mote, mobs.feet(i), held_high, 6, 1.2, 0.8);
}

fn snuff(scene: Scene, i: usize) void {
    const carrier = Status.Carrier.mob(i);
    for (0..scene.statuses.stacks(carrier, .burn)) |_| _ = scene.statuses.spend(carrier, .burn);
}

// to the mate who waits for it; nobody does any more: it falls before his feet
fn toss(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    snuff(scene, i);
    mob_voice.say(scene, i, tosses[head_of(scene, i)]);
    const to = for (0..mobs.n) |j| {
        const his = mobs.same_pack(i, j);
        if (his and entity_mob_imp.does(mobs, j, .waits)) break j;
    } else return drop_coal(scene, i, mobs.feet(i));
    const at = mobs.feet(i);
    scene.loose.add(.{ .kind = .passed, .at = at, .by = i, .look = @intCast(to) });
}

fn drop_coal(scene: Scene, by: usize, at: @Vector(2, i32)) void {
    scene.loose.add(.{ .kind = .coal, .at = at, .by = by });
}

fn hurl(scene: Scene, i: usize, target: @Vector(2, i32)) void {
    const mobs = scene.mobs;
    snuff(scene, i);
    mob_voice.say(scene, i, throws[head_of(scene, i)]);
    const at = mobs.feet(i);
    scene.parts.burst(.flame, at, held_high, 5, 1, 0.6);
    scene.loose.add(.{
        .kind = .hurled,
        .at = at,
        .step = Loose.step_to(.hurled, at, target),
        .by = i,
    });
}

// thrown on his seat; the crack runs over to his mates, what is left of the fire lies there
fn goes_off(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    snuff(scene, i);
    scene.parts.burst(.flame, feet, caught_high, 16, 2.2, 1.6);
    scene.parts.burst(.ember_mote, feet, caught_high, 14, 2.4, 1.6);
    scene.juice.shake = 2 * fight_hit.shake_ticks;
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    scene.loose.add(.{ .kind = .scorch, .at = feet, .by = i });
    mob_voice.say(scene, i, bursts[head_of(scene, i)]);
    var any = false;
    for (0..mobs.n) |j| {
        if (j == i or !mobs.same_pack(i, j) or !mobs.alive(j)) continue;
        any = any or entity_mob_imp.stands(mobs, j);
        runs_over(scene, feet, mobs.feet(j));
    }
    if (any) drop_coal(scene, i, feet);
}

const run_steps = 9;
const run_arc = 40;

fn runs_over(scene: Scene, from: @Vector(2, i32), to: @Vector(2, i32)) void {
    const step = Loose.step_over(to - from, run_steps);
    for (1..run_steps + 1) |k| {
        const share = @as(f32, @floatFromInt(k)) / run_steps;
        const at = from + step * @as(@Vector(2, i32), @splat(@intCast(k)));
        const high = held_high + run_arc * share * (1 - share);
        scene.parts.emit(.spark, at, high, .{ 0, 0, 0.2 });
    }
}

/// px one of his things is over its spot of ground
pub fn high_of(kind: Loose.Imp, age: u16) f32 {
    const gone: f32 = @floatFromInt(age);
    return switch (kind) {
        .passed => arced(held_high, held_high, pass_arc, gone / flight(.passed)),
        .hurled => arced(held_high, lands_high, hurl_arc, gone / flight(.hurled)),
        .sent => arced(cut_high, caught_high, 0, gone / flight(.sent)),
        .coal => if (age < lies_ticks) 0 else blk: {
            break :blk arced(0, caught_high, pass_arc, (gone - lies_ticks) / hop_ticks);
        },
        .tongue => 0,
    };
}

fn flight(comptime kind: Loose.Kind) comptime_float {
    return Loose.life.get(kind);
}

fn arced(from: f32, to: f32, arc: f32, share: f32) f32 {
    return from + (to - from) * share + 4 * arc * share * (1 - share);
}

/// a tick of one of their things; false: it is gone
pub fn loose(scene: Scene, k: usize, kind: Loose.Imp, lives: bool) bool {
    const things = scene.loose;
    if (kind == .tongue) return lives;
    // one down, all are: their fire goes with them
    if (!scene.mobs.alive(things.by[k])) return false;
    if (kind != .coal or things.age[k] > lies_ticks)
        scene.parts.emit(.flame, things.at[k], high_of(kind, things.age[k]), .{ 0, 0, 0.2 });
    return switch (kind) {
        .passed => comes(scene, k, .passed, lives),
        .hurled => falls(scene, k, lives),
        .sent => comes_back(scene, k, lives),
        .coal => if (things.age[k] > lies_ticks) comes(scene, k, .coal, lives) else lies(scene, k),
        .tongue => unreachable,
    };
}

// steered at whoever is `to`, there as its life ends
fn steers(scene: Scene, k: usize, comptime kind: Loose.Kind, to: usize) void {
    const things = scene.loose;
    const left = Loose.life.get(kind) - things.age[k];
    things.step[k] = Loose.step_over(scene.mobs.feet(to) - things.at[k], left);
}

// into the hands that wait for it, a coal catches fire there; else it lies
fn comes(scene: Scene, k: usize, comptime kind: Loose.Kind, lives: bool) bool {
    const things = scene.loose;
    const mobs = scene.mobs;
    const to = things.look[k];
    if (lives) {
        steers(scene, k, kind, to);
        return true;
    }
    if (!entity_mob_imp.does(mobs, to, .waits)) {
        things.become(k, .coal);
        return true;
    }
    const passes = if (kind == .passed)
        mobs.own.of(things.by[k]).rest -| 1
    else
        entity_mob_imp.passes_for(scene.tick, to);
    entity_mob_imp.takes(mobs, to, passes);
    return false;
}

// it hops to the nearest who can catch it; with another fire in the pack, or nobody up, it is out
fn lies(scene: Scene, k: usize) bool {
    const things = scene.loose;
    const mobs = scene.mobs;
    if (things.age[k] < lies_ticks) return true;
    const by = things.by[k];
    var up = false;
    var nearest: ?usize = null;
    var least: i64 = std.math.maxInt(i64);
    for (0..mobs.n) |j| {
        if (!mobs.same_pack(by, j)) continue;
        if (entity_mob_imp.holds_fire(mobs, j)) return goes_out(scene, k);
        up = up or entity_mob_imp.stands(mobs, j);
        const squared = fixed.squared(mobs.feet(j) - things.at[k]);
        if (!entity_mob_imp.can_catch(mobs, j) or squared >= least) continue;
        least = squared;
        nearest = j;
    }
    if (!up) return goes_out(scene, k);
    const to = nearest orelse {
        // all are busy: it lies on
        things.age[k] -= 1;
        return true;
    };
    things.look[k] = @intCast(to);
    entity_mob_imp.waits(mobs, to);
    steers(scene, k, .coal, to);
    return true;
}

fn goes_out(scene: Scene, k: usize) bool {
    scene.parts.burst(.huff, scene.loose.at[k], 2, 3, 0.5, 0.6);
    return false;
}

const lands_box: @Vector(2, i32) = .{ 20, 14 };
const flying_box: @Vector(2, i32) = .{ 14, 10 };
// it is low enough to meet him over its last ticks
const low_ticks = 6;
const cut_box: @Vector(2, i32) = .{ 22, 22 };
// ticks each cut and each bat takes off the next flight
const faster = 4;
const burn = Status.rules.get(.burn);

fn falls(scene: Scene, k: usize, lives: bool) bool {
    const things = scene.loose;
    const at = things.at[k];
    const walled = world_grid.Tiles.first_solid_in(scene.solid, fixed.box_about(at, .{ 2, 2 }));
    const low = things.age[k] + low_ticks >= Loose.life.get(.hurled);
    if (walled == null and !low) return true;
    const box = fixed.box_about(at, if (lives) flying_box else lands_box);
    if (scene.player.parrying() and fixed.overlaps(box, scene.player.feet())) {
        send(scene, k);
        return true;
    }
    spare_pack(scene, k);
    const harm = entity_mob_imp.throw.harm;
    const met = fight_mob_loose.strike(scene, k, box, harm, .shot);
    if (met.player == .hurt) hurt.afflict(scene, .burn, burn.ticks, burn.max);
    if (lives and walled == null and met.nobody()) return true;
    scene.parts.burst(.flame, at, lands_high, 8, 1.6, 1);
    scene.parts.burst(.ember_mote, at, lands_high, 6, 1.4, 1.2);
    scene.play_from(mob_voice.one_of(scene, k, &coals), at, scene.wander(5));
    scene.loose.add(.{ .kind = .scorch, .at = at, .by = things.by[k] });
    // out of the wall it met
    if (walled != null) things.at[k] -= things.step[k];
    things.become(k, .coal);
    return true;
}

// their own fire harms none of them on its way
fn spare_pack(scene: Scene, k: usize) void {
    const things = scene.loose;
    for (0..scene.mobs.n) |j| {
        if (scene.mobs.same_pack(things.by[k], j)) things.struck[k].set(j);
    }
}

/// a blade that meets the thrown fire sends it back at who threw it
pub fn cut_back(scene: Scene, blade: [4]i32) void {
    const things = scene.loose;
    for (0..things.n) |k| {
        if (things.kind[k] != .hurled) continue;
        const high: i32 = @intFromFloat(high_of(.hurled, things.age[k]));
        const at = things.at[k] - fixed.from_px(.{ 0, high });
        if (fixed.overlaps(blade, fixed.box_about(at, cut_box))) send(scene, k);
    }
}

fn send(scene: Scene, k: usize) void {
    const things = scene.loose;
    const at = things.at[k];
    const by = things.by[k];
    things.become(k, .sent);
    things.age[k] = quickened(things.look[k]);
    steers(scene, k, .sent, by);
    if (entity_mob_imp.stands(scene.mobs, by) and !entity_mob_imp.holds_fire(scene.mobs, by))
        entity_mob_imp.waits(scene.mobs, by);
    scene.parts.burst(.spark, at, cut_high, 8, 2, 1.4);
    scene.parts.burst(.ember_mote, at, cut_high, 10, 2, 1.2);
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    scene.juice.shake = fight_hit.shake_ticks;
    scene.play_from(mob_voice.one_of(scene, k, &sends), at, scene.wander(5));
}

fn quickened(bats: u8) u16 {
    return faster * @as(u16, @min(bats, most_bats));
}

const most_bats = 3;

// he bats it off once for each crack; then it goes off in his hands
fn comes_back(scene: Scene, k: usize, lives: bool) bool {
    const things = scene.loose;
    const mobs = scene.mobs;
    const by = things.by[k];
    if (lives) {
        steers(scene, k, .sent, by);
        return true;
    }
    if (!entity_mob_imp.does(mobs, by, .waits)) {
        things.become(k, .coal);
        return true;
    }
    const from = scene.player.feet_middle();
    if (mobs.shield[by].hot()) {
        // the fire is his again as it goes off
        entity_mob_imp.takes(mobs, by, 0);
        fight_hit.mob_blow(scene, by, entity_mob_imp.throw.harm, from, 6);
        return false;
    }
    if (things.look[k] >= mobs.shield[by].cracks) {
        entity_mob_imp.bursts(mobs, by, from);
        return false;
    }
    entity_mob_imp.bats(mobs, by);
    things.look[k] += 1;
    things.become(k, .hurled);
    things.age[k] = quickened(things.look[k]);
    const left = Loose.life.get(.hurled) - things.age[k];
    things.step[k] = Loose.step_over(from - things.at[k], left);
    scene.parts.burst(.spark, things.at[k], caught_high, 6, 1.6, 1.2);
    scene.play_from(.imp_bats, things.at[k], scene.wander(5));
    return true;
}

/// ticks of their end: the fire stands over each, soot is left standing, it falls to ash
pub const End = struct {
    const soot = 14;
    pub const ash = 60;

    pub fn gone(left: u16) u16 {
        return entity_mob_imp.row.death - left;
    }
};

const tongues = [_][2]i32{ .{ 0, 2 }, .{ -14, 0 }, .{ 14, 1 }, .{ -6, 7 }, .{ 8, 7 } };

fn ends(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.timer[i] == 0) return;
    const gone = End.gone(mobs.timer[i]);
    const feet = mobs.feet(i);
    if (gone == 1) {
        all_end(scene, i);
        snuff(scene, i);
        for (tongues, 0..) |off, k| scene.loose.add(.{
            .kind = .tongue,
            .at = feet + fixed.from_px(off),
            .by = i,
            .look = @intCast(k),
        });
        scene.loose.add(.{ .kind = .scorch, .at = feet, .by = i, .look = 1 });
        scene.parts.burst(.flame, feet, 10, 24, 2.8, 1.8);
        scene.parts.burst(.ember_mote, feet, 10, 20, 3, 2);
        scene.juice.shake = 3 * fight_hit.shake_ticks;
    }
    if (gone > End.soot and gone < End.ash and gone % 6 == 0)
        scene.parts.emit(.huff, feet, scene.parts.range(14, 26), .{ 0, 0, 0.6 });
    if (gone != End.ash) return;
    scene.parts.burst(.dust, feet, 4, 14, 1.2, 0.8);
}

fn all_end(scene: Scene, i: usize) void {
    const mobs: *Mobs = scene.mobs;
    for (0..mobs.n) |j| {
        if (!mobs.same_pack(i, j) or !mobs.alive(j)) continue;
        // one shield for all three: what was not cracked yet is with him
        mobs.shield[j].heat();
        _ = fight_hit.drain(scene, j, std.math.maxInt(u16), .burn);
    }
}
