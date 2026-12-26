//! the zombie cowboy in play: whom he rides down, his rope about the player, his bike sent home

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const world_grid = @import("../../../world/grid.zig");
const Loose = @import("../../../entity/Loose.zig");
const Status = @import("../../../entity/Status.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_cowboy = @import("../../../entity/mob/cowboy.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const hurt = @import("../hurt.zig");
const mob_voice = @import("voice.zig");

const Phase = entity_mob_cowboy.Phase;

const rounds = [_]recipe.Id{ .cowboy_rides, .cowboy_rides_b };
const lanes = [_]recipe.Id{ .cowboy_passes, .cowboy_passes_b };
const brakes = [_]recipe.Id{ .cowboy_skids, .cowboy_skids_b };
const casts = [_]recipe.Id{ .cowboy_throws, .cowboy_throws_b };
// by the ropes of his that are cut
const flogs = [_]recipe.Id{ .cowboy_flogs_1, .cowboy_flogs_2, .cowboy_flogs_3 };
const creaks = [_]recipe.Id{ .cowboy_creaks_1, .cowboy_creaks_2, .cowboy_creaks_3 };
const partings = [_]recipe.Id{ .cowboy_parts_1, .cowboy_parts_2, .cowboy_parts_3 };
const hands = [_]recipe.Id{ .cowboy_hand_1, .cowboy_hand_2, .cowboy_hand_3 };

/// px over the player's feet the loop holds him, px over the ground it flies in at
pub const waist = 11;
const slow = Status.rules.get(.slow);
const throw_out = fixed.sub(5.5);
const jerk_out = fixed.sub(4.5);
const loop_box: @Vector(2, i32) = .{ 26, 20 };
const rut_ticks = 4;
// ticks out of the saddle until the coil is heard over its tail
const flung_after = 8;

/// before his turn: with the loop about the player he minds nobody else
pub fn after(scene: Scene, i: usize, point: @Vector(2, i32)) @Vector(2, i32) {
    const phase = entity_mob_cowboy.phase_of(scene.mobs, i);
    return if (entity_mob_cowboy.ties(phase)) scene.player.feet_middle() else point;
}

/// after his turn: what his wheels and his rope do
pub fn turned(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    if (!mobs.alive(i)) return ends(scene, i);
    const feet = mobs.feet(i);
    const phase = entity_mob_cowboy.phase_of(mobs, i);
    if (event == .alert) mob_voice.say(scene, i, .cowboy_notice);
    if (event == .windup) starts_up(scene, i);
    wheels(scene, i, phase);
    if (mobs.shield[i].fresh(.cracked)) parts_with(scene, i);
    if (entity_mob_cowboy.grounded(phase)) keeps_bike(scene, i, phase);
    switch (phase) {
        .rides => if (mobs.state[i] == .own)
            mob_voice.hold(scene, i, rounds[turn_of(mobs, i)], .over),
        .revs, .swings => if (whirls(mobs, i)) mob_voice.hold_at(scene, i, feet, .{
            .head = .cowboy_whirls,
            .loop = .cowboy_whirls_on,
        }),
        .rams => {
            mob_voice.hold(scene, i, lanes[turn_of(mobs, i)], .once);
            rams(scene, i);
        },
        .flies => {
            const left = mobs.timer[i];
            if (left == entity_mob_cowboy.fly_ticks) mob_voice.say_one(scene, i, &casts);
            if (left == 1) lands(scene, i);
        },
        .slack => {
            const at = scene.player.feet_middle();
            mob_voice.hold_at(scene, i, at, .{ .head = .cowboy_coils, .loop = null });
            holds(scene, i);
        },
        .taut => drags(scene, i),
        .thrown => {
            const gone = entity_mob_cowboy.thrown_ticks - mobs.timer[i];
            if (gone == flung_after) mob_voice.say(scene, i, .cowboy_flung);
            if (gone == 14) falls(scene, i);
        },
        .calls => if (mobs.timer[i] == entity_mob_cowboy.call_ticks - 6)
            mob_voice.say(scene, i, .cowboy_calls),
        .crawls => {
            const hand = mobs.timer[i] % entity_mob_cowboy.hand_ticks;
            if (hand == 0) scene.parts.burst(.clod, feet, 1, 2, 0.7, 0.4);
            // one of the two bears
            const bears = mobs.timer[i] % (2 * entity_mob_cowboy.hand_ticks) == 0;
            if (bears) mob_voice.say_one(scene, i, &hands);
        },
        .reels => if (mobs.timer[i] % 3 == 0) scene.parts.burst(.dust, feet, 1, 2, 0.9, 0.2),
        .skids => if (mobs.timer[i] == entity_mob_cowboy.ram.recover - 1)
            mob_voice.say_one(scene, i, &brakes),
        .met => {},
    }
}

// he takes his turns by twos: another take of the same
fn turn_of(mobs: *const Mobs, i: usize) usize {
    return mobs.own.of(i).rest % 2;
}

fn ropes_cut(mobs: *const Mobs, i: usize) usize {
    return @min(mobs.shield[i].cracks, creaks.len - 1);
}

/// the rope goes round over his head
pub fn whirls(mobs: *const Mobs, i: usize) bool {
    const phase = entity_mob_cowboy.phase_of(mobs, i);
    return phase == .swings or phase == .revs and mobs.strike(i).thrown;
}

fn starts_up(scene: Scene, i: usize) void {
    if (!whirls(scene.mobs, i)) mob_voice.say(scene, i, flogs[ropes_cut(scene.mobs, i)]);
    scene.parts.burst(.dust, scene.mobs.feet(i), 1, 8, 1.3, 0.3);
}

const axle = 15;

/// the spot of ground his back wheel is on
fn tail(mobs: *const Mobs, i: usize) @Vector(2, i32) {
    return mobs.feet(i) - fixed.scale(mobs.face[i], axle * fixed.one);
}

fn wheels(scene: Scene, i: usize, phase: Phase) void {
    const mobs = scene.mobs;
    if (entity_mob_cowboy.grounded(phase)) return;
    const at = tail(mobs, i);
    const spins = phase == .revs or phase == .taut;
    if (mobs.walked[i] and mobs.state[i] == .own and scene.tick % rut_ticks == 0)
        scene.loose.add(.{ .kind = .rut, .at = at, .by = i, .look = rut_of(mobs.face[i]) });
    if (spins or phase == .rams) {
        const back = fixed.angle_of(-mobs.face[i]);
        if (scene.tick % 2 == 0) scene.parts.spray(.clod, at, 1, 1, back, 0.6, 1.8, 1.3);
        if (scene.tick % 4 == 0) scene.parts.spray(.dust, at, 2, 2, back, 0.8, 1.2, 0.4);
        if (scene.tick % 5 == 0) scene.parts.spray(.ember_mote, at, 5, 1, back, 0.4, 1.4, 0.4);
    } else if (mobs.walked[i] and scene.tick % 6 == 0)
        scene.parts.burst(.dust, at, 1, 1, 0.6, 0.2);
}

/// ways a tyre mark lies: across, a little down, half, steep, down; so many more are mirrored
pub const rut_ways = 5;

fn rut_of(way: @Vector(2, i32)) u8 {
    const across = @abs(way[0]);
    const down = @abs(way[1]);
    // half way between two of them each
    const steep: u8 = @as(u8, @intFromBool(5 * down > across)) +
        @intFromBool(3 * down > 2 * across) + @intFromBool(2 * down > 3 * across) +
        @intFromBool(down > 5 * across);
    const as_drawn = (way[0] > 0) == (way[1] > 0);
    return if (as_drawn) steep else steep + rut_ways;
}

test "a tyre's mark lies the way he rides, there and back" {
    const Case = struct { way: @Vector(2, i32), look: u8 };
    const cases = [_]Case{
        .{ .way = .{ 100, 9 }, .look = 0 },  .{ .way = .{ 100, 50 }, .look = 1 },
        .{ .way = .{ 100, 99 }, .look = 2 }, .{ .way = .{ 50, 100 }, .look = 3 },
        .{ .way = .{ 9, 100 }, .look = 4 },  .{ .way = .{ 100, -50 }, .look = 1 + rut_ways },
    };
    for (cases) |case| {
        try std.testing.expectEqual(case.look, rut_of(case.way));
        try std.testing.expectEqual(case.look, rut_of(-case.way));
    }
}

fn rams(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (!fixed.overlaps(mobs.base_of(i), scene.player.feet()) or !hurt.allowed(scene)) return;
    const from = mobs.feet(i) - mobs.aim[i];
    if (!hurt.by_mob(scene, entity_mob_cowboy.ram.harm, from, .claw)) return;
    fling(scene, fixed.unit_or(mobs.aim[i], mobs.face[i]), throw_out);
    mob_voice.say(scene, i, .cowboy_strikes);
}

fn fling(scene: Scene, way: @Vector(2, i32), speed: i32) void {
    scene.player.knock = fixed.scale(way, speed);
    scene.parts.burst(.dust, scene.player.feet_middle(), 1, 8, 1.4, 0.3);
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    scene.juice.shake = 2 * fight_hit.shake_ticks;
}

// the loop is down: about the player if he stands in it and is no roll away
fn lands(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const at = mobs.own.of(i).place;
    const player = scene.player;
    const box = fixed.box_about(at, loop_box);
    const under = fixed.overlaps(box, player.feet()) and scene.vitals.health > 0;
    const caught = under and !player.invulnerable();
    entity_mob_cowboy.lands(mobs, i, caught, scene.tick);
    if (!caught) {
        scene.loose.add(.{ .kind = .lasso, .at = at, .by = i });
        scene.parts.burst(.dust, at, 1, 4, 0.7, 0.2);
        return scene.play_from(.cowboy_misses, at, 0);
    }
    hurt.afflict(scene, .slow, slow.ticks, slow.max);
    scene.parts.burst(.straw, player.feet_middle(), waist, 6, 1.1, 0.6);
    scene.juice.shake = 2;
}

// a player so far off is on no rope of his (a warp, a respawn)
const torn_off = fixed.sub(190);

fn holds(scene: Scene, i: usize) void {
    const player = scene.player;
    const off = player.feet_middle() - scene.mobs.feet(i);
    const gone = scene.vitals.health == 0 or !fixed.within(off, .{ 0, 0 }, torn_off);
    if (gone) return entity_mob_cowboy.lets_go(scene.mobs, i);
    if (entity_mob_cowboy.phase_of(scene.mobs, i) != .slack) return;
    // who hacks away in a hanging loop winds himself into it, whichever way he hacks
    const hung = entity_mob_cowboy.slack_ticks - scene.mobs.timer[i];
    if (hung > lets_finish and (player.mode == .attack or keys_down(scene))) tangles(scene, i);
}

fn keys_down(scene: Scene) bool {
    return scene.held.contains(.attack) or scene.held.contains(.heavy);
}

// he strikes along the rope: a spell, a fist, a shot, a drawn bow hold out no blade to meet it
fn strikes_along(scene: Scene, to: @Vector(2, i32)) bool {
    const faces = @reduce(.Add, scene.player.dir.way() * to) > 0;
    const free = switch (scene.player.mode) {
        .idle, .walk, .run, .attack => true,
        .roll, .morph, .swap => false,
    };
    return faces and free and keys_down(scene);
}

// he strikes with no blade out
fn strikes_bare(scene: Scene) bool {
    if (!keys_down(scene)) return false;
    return switch (scene.player.mode) {
        .idle, .walk, .run => true,
        .attack => !scene.player.spec().blade(),
        .roll, .morph, .swap => false,
    };
}

// ticks a blow begun before the loop came down may take
const lets_finish = 10;

fn tangles(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (entity_mob_cowboy.tangled(mobs, i)) return;
    const at = scene.player.feet_middle();
    entity_mob_cowboy.tangle(mobs, i);
    mobs.shield[i].glint();
    scene.parts.burst(.straw, at, waist, 7, 0.9, 0.5);
    scene.play_from(.cowboy_tangles, at, 0);
}

fn drags(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const player = scene.player;
    holds(scene, i);
    if (entity_mob_cowboy.phase_of(mobs, i) != .taut) return;
    const at = player.feet_middle();
    const to = mobs.feet(i) - at;
    const left = mobs.timer[i];
    if (left == entity_mob_cowboy.tow_ticks(mobs, i)) {
        scene.juice.hit_stop = 2;
        scene.juice.shake = 3;
        scene.parts.burst(.straw, at + fixed.hundredths(to, 50), 18, 9, 1.6, 0.6);
    }
    if (entity_mob_cowboy.frays(mobs, i, strikes_along(scene, to))) return;
    if (left == 1) {
        if (hurt.allowed(scene)) {
            const harm = entity_mob_cowboy.noose.harm;
            hurt.take(scene, harm, at - to);
        }
        fling(scene, fixed.unit_or(to, .{ 0, fixed.one }), jerk_out);
        scene.loose.add(.{ .kind = .lasso, .at = at, .by = i });
        scene.play_from(.cowboy_jerks, at, 0);
        return entity_mob_cowboy.lets_go(mobs, i);
    }
    // its strands tell him how long it still holds
    mob_voice.hold(scene, i, creaks[ropes_cut(mobs, i)], .once);
    const over = fixed.len(to) - entity_mob_cowboy.rope_px(mobs, i) * fixed.one;
    if (over > 0) {
        const pull = fixed.scale(fixed.unit_or(to, .{ 0, 0 }), @min(over, drag_most));
        player.move_to(player.pos + pull, scene.solid);
        if (left % 3 == 0) scene.parts.burst(.clod, at, 1, 2, 1, 0.7);
    }
}

const drag_most = fixed.sub(4);

/// where his rope hand is, px right of his feet and over them, as he pulls: facing right, down, up
pub const tow_hands = std.EnumArray(SheetStrip.Dir, [2]i32).init(.{
    .right = .{ -28, 26 },
    .left = .{ 28, 26 },
    .down = .{ -21, 41 },
    .up = .{ 21, 20 },
});

const rope_cuts = 10;

/// a blade on his taut rope parts it; one on his bike sends it home
pub fn cut_back(scene: Scene, blade: [4]i32) void {
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (mobs.kind[i] != .cowboy) continue;
        if (entity_mob_cowboy.phase_of(mobs, i) != .taut) continue;
        if (on_rope(scene, i, blade)) cuts(scene, i);
    }
    const things = scene.loose;
    for (0..things.n) |k| {
        if (waits(things.kind[k]) and fixed.overlaps(blade, bike_box(things, k))) sends(scene, k);
    }
}

fn on_rope(scene: Scene, i: usize, blade: [4]i32) bool {
    const mobs = scene.mobs;
    const hand = tow_hands.get(SheetStrip.facing(mobs.face[i]));
    const from = scene.player.feet_middle() - fixed.from_px(.{ 0, waist });
    const to = mobs.feet(i) + fixed.from_px(.{ hand[0], -hand[1] });
    const part = @divTrunc(to - from, @as(@Vector(2, i32), @splat(rope_cuts)));
    for (1..rope_cuts + 1) |k| {
        const at = from + part * @as(@Vector(2, i32), @splat(@intCast(k)));
        if (fixed.overlaps(blade, fixed.box_about(at, .{ 8, 8 }))) return true;
    }
    return false;
}

fn cuts(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const at = scene.player.feet_middle();
    if (entity_mob_cowboy.cut(mobs, i)) return;
    mobs.shield[i].glint();
    if (scene.tick % 6 == 0) scene.play_from(.cowboy_holds, at, 0);
}

/// his rope was cut this tick, by a blade or by a blow that reached him
fn parts_with(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const at = scene.player.feet_middle();
    const to = mobs.feet(i) - at;
    scene.loose.add(.{ .kind = .lasso, .at = at, .by = i });
    scene.parts.burst(.straw, at + fixed.hundredths(to, 20), waist, 16, 2.4, 1);
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    scene.juice.shake = fight_hit.shake_ticks;
    mobs.jolted[i] = scene.tick;
    scene.play_at(partings[mobs.shield[i].cracks - 1], at[0]);
}

// his bike runs on without him; none about any more: he is in the saddle again
fn keeps_bike(scene: Scene, i: usize, phase: Phase) void {
    const mobs = scene.mobs;
    const things = scene.loose;
    for (0..things.n) |k| {
        if (things.by[k] != i or !is_bike(things.kind[k])) continue;
        mobs.own.at(i).place = things.at[k];
        return;
    }
    if (phase != .thrown or things.n == Loose.max) return entity_mob_cowboy.remounts(mobs, i);
    const way = mobs.face[i];
    things.add(.{
        .kind = .bike_runs,
        .at = mobs.feet(i),
        .step = fixed.scale(way, runs_speed),
        .by = i,
        .look = look_of(way),
    });
    // he is flung over its tail and lands looking after it
    mobs.face[i] = .{ if (way[0] < 0) -fixed.one else fixed.one, 0 };
    scene.juice.impact = fight_hit.impact_ticks;
    scene.juice.shake = 2 * fight_hit.shake_ticks;
}

fn falls(scene: Scene, i: usize) void {
    const feet = scene.mobs.feet(i);
    scene.parts.burst(.dust, feet, 1, 12, 1.5, 0.3);
    scene.parts.burst(.bone_chip, feet, 5, 6, 1.6, 1.4);
    scene.juice.shake = fight_hit.shake_ticks;
    mob_voice.say(scene, i, .cowboy_falls);
}

const runs_speed = fixed.sub(5.4);
const runs_keep = 96;
const comes_speed = fixed.sub(2.4);
/// so far from him it stands and waits
const stands_off = fixed.sub(60);
const sent_speed = fixed.sub(6);
/// ticks it rears before it runs home
pub const rears = 9;
const over_him = fixed.sub(9);
const bike_size: @Vector(2, i32) = .{ 42, 26 };
const bike_high = 12;
const sheds = 20;

const bikes = std.EnumSet(Loose.Kind).initMany(&.{
    .bike_runs, .bike_comes, .bike_waits, .bike_sent,
});

/// his bike, still about
pub fn is_bike(kind: Loose.Kind) bool {
    return bikes.contains(kind);
}

// it is on its way back to him or stands there: a blow can turn it
fn waits(kind: Loose.Kind) bool {
    return kind == .bike_comes or kind == .bike_waits;
}

fn bike_box(things: *const Loose, k: usize) [4]i32 {
    return fixed.box_about(things.at[k] - fixed.from_px(.{ 0, bike_high }), bike_size);
}

/// a bike's look: 0 to the right, 1 to the left, 2 up the screen
fn look_of(way: @Vector(2, i32)) u8 {
    if (-way[1] > @as(i32, @intCast(@abs(way[0])))) return 2;
    return if (way[0] < 0) 1 else 0;
}

fn sends(scene: Scene, k: usize) void {
    const things = scene.loose;
    const at = things.at[k];
    things.become(k, .bike_sent);
    entity_mob_cowboy.is_sent(scene.mobs, things.by[k]);
    things.look[k] = look_of(scene.mobs.feet(things.by[k]) - at);
    scene.parts.burst(.spark, at, 9, 14, 2.4, 1.4);
    scene.parts.burst(.ember_mote, at, 8, 10, 2, 1.2);
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    scene.juice.shake = fight_hit.shake_ticks;
    scene.play_from(.cowboy_clinks, at, 0);
}

/// a tick of one of his things; false: it is gone
pub fn loose(scene: Scene, k: usize, kind: Loose.Cowboy, lives: bool) bool {
    const things = scene.loose;
    const mobs = scene.mobs;
    const by = things.by[k];
    switch (kind) {
        .bike_runs, .bike_comes, .bike_waits, .bike_sent => {
            const phase = entity_mob_cowboy.phase_of(mobs, by);
            // his end by another way: it falls over where it is
            if (!mobs.alive(by)) {
                things.become(k, .bike_lies);
                return true;
            }
            if (!entity_mob_cowboy.grounded(phase)) return false;
            rolls(scene, k, kind, phase);
        },
        .bike_lies => {
            things.step[k] = fixed.hundredths(things.step[k], 90);
            if (things.age[k] % 9 == 0 and things.age[k] < 300)
                scene.parts.burst(.dust, things.at[k], 12, 1, 0.2, 0.5);
            return lives;
        },
        .skull_rolls => if (things.age[k] == skull_ticks) {
            things.step[k] = .{ 0, 0 };
        },
        .ride_bit => if (things.age[k] == bit_ticks) {
            things.step[k] = .{ 0, 0 };
            scene.parts.burst(.dust, things.at[k], 1, 2, 0.6, 0.2);
        },
        .lasso, .rut => {},
    }
    return lives;
}

fn rolls(scene: Scene, k: usize, kind: Loose.Cowboy, phase: Phase) void {
    const things = scene.loose;
    const mobs = scene.mobs;
    const by = things.by[k];
    const at = things.at[k];
    const to = mobs.feet(by) - at;
    const walled = world_grid.Tiles.first_solid_in(scene.solid, fixed.box_about(at, .{ 10, 6 }));
    if (walled != null and kind != .bike_sent) {
        things.at[k] -= things.step[k];
        things.step[k] = .{ 0, 0 };
    }
    switch (kind) {
        .bike_runs => {
            things.step[k] = fixed.hundredths(things.step[k], runs_keep);
            if (things.age[k] % rut_ticks == 0) marks(scene, k);
            const called = phase == .crawls or
                phase == .calls and mobs.timer[by] < entity_mob_cowboy.call_ticks / 2;
            if (called) things.become(k, .bike_comes);
        },
        .bike_comes => {
            things.look[k] = look_of(to);
            if (walled != null or fixed.within(to, .{ 0, 0 }, stands_off)) {
                things.become(k, .bike_waits);
                scene.parts.burst(.dust, at, 1, 8, 1.2, 0.3);
                return scene.play_from(.cowboy_stops, at, 0);
            }
            things.step[k] = fixed.scale(fixed.unit_or(to, .{ 0, 0 }), comes_speed);
            if (things.age[k] % rut_ticks == 0) marks(scene, k);
            mob_voice.hold_at(scene, by, at, .{ .head = .cowboy_comes, .loop = null });
        },
        .bike_waits => {
            if (things.age[k] % 8 == 0) scene.parts.burst(.dust, at, 5, 1, 0.3, 0.4);
            const waiting: recipe.Id = .cowboy_waits;
            mob_voice.hold_at(scene, by, at, .{ .head = waiting, .loop = waiting });
        },
        .bike_sent => {
            mob_voice.hold_at(scene, by, at, .{ .head = .cowboy_catches, .loop = null });
            if (things.age[k] < rears) return;
            things.step[k] = fixed.scale(fixed.unit_or(to, .{ 0, 0 }), sent_speed);
            if (things.age[k] % 2 == 0) scene.parts.burst(.ember_mote, at, 5, 1, 1, 0.5);
            if (fixed.within(to, .{ 0, 0 }, over_him)) return meets(scene, k);
        },
        .bike_lies, .lasso, .rut, .ride_bit, .skull_rolls => unreachable,
    }
    const beside = fixed.within(at, scene.player.feet_middle(), arms_reach);
    const kicked = beside and strikes_bare(scene);
    if (waits(things.kind[k]) and (kicked or shot_at(scene, k))) sends(scene, k);
}

const arms_reach = fixed.sub(34);

// what he shot or cast flies into it
fn shot_at(scene: Scene, k: usize) bool {
    const shots = scene.shots;
    for (0..shots.n) |j| {
        if (shots.side[j] != .player) continue;
        if (fixed.overlaps(shots.box(j), bike_box(scene.loose, k))) return true;
    }
    return false;
}

fn marks(scene: Scene, k: usize) void {
    const things = scene.loose;
    const way = things.step[k];
    if (@reduce(.And, way == @Vector(2, i32){ 0, 0 })) return;
    scene.loose.add(.{ .kind = .rut, .at = things.at[k], .by = things.by[k], .look = rut_of(way) });
    scene.parts.burst(.dust, things.at[k], 1, 1, 0.8, 0.2);
}

// it rides over him
fn meets(scene: Scene, k: usize) void {
    const things = scene.loose;
    const by = things.by[k];
    const from = things.at[k] - things.step[k];
    entity_mob_cowboy.is_met(scene.mobs, by);
    const way = things.step[k];
    things.become(k, .bike_lies);
    things.step[k] = way;
    fight_hit.mob_blow(scene, by, entity_mob_cowboy.row.hp, from, sheds);
}

/// ticks what is left of him flies, his skull rolls
pub const bit_ticks = 26;
pub const skull_ticks = 36;

const Bit = struct { step: @Vector(2, i32), look: u8 };
/// his trunk, two legs and three ribs; his skull goes on its own
const bits = [_]Bit{
    .{ .look = 0, .step = .{ fixed.sub(0.4), fixed.sub(0.5) } },
    .{ .look = 1, .step = .{ fixed.sub(0.2), fixed.sub(-0.8) } },
    .{ .look = 1, .step = .{ fixed.sub(-1.3), fixed.sub(0.4) } },
    .{ .look = 2, .step = .{ fixed.sub(-1.1), fixed.sub(-0.3) } },
    .{ .look = 2, .step = .{ fixed.sub(0.9), fixed.sub(0.35) } },
    .{ .look = 2, .step = .{ fixed.sub(1.4), fixed.sub(-0.2) } },
};

fn ends(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.timer[i] + 1 != entity_mob_cowboy.row.death) return;
    const feet = mobs.feet(i);
    for (bits) |bit| {
        scene.loose.add(.{
            .kind = .ride_bit,
            .at = feet,
            .step = bit.step,
            .by = i,
            .look = bit.look,
        });
    }
    // he looked at his bike: the skull goes back the way it came
    const right = mobs.face[i][0] >= 0;
    const rolls_by = fixed.sub(1.1);
    scene.loose.add(.{
        .kind = .skull_rolls,
        .at = feet + fixed.from_px(.{ 0, 4 }),
        .step = .{ if (right) rolls_by else -rolls_by, 0 },
        .by = i,
        .look = @intFromBool(!right),
    });
    scene.parts.burst(.bone_chip, feet, 14, 24, 2.6, 2);
    scene.parts.burst(.clod, feet, 2, 12, 2, 1.6);
    scene.juice.impact = fight_hit.impact_ticks;
    scene.juice.shake = 3 * fight_hit.shake_ticks;
}
