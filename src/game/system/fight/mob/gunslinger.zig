//! the gunslinger in play: his shots, off walls and back at him, the open coat, his end

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const world_grid = @import("../../../world/grid.zig");
const mob_pack = @import("../../../art/mob/pack.zig");
const Loose = @import("../../../entity/Loose.zig");
const Status = @import("../../../entity/Status.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_gunslinger = @import("../../../entity/mob/gunslinger.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const fight_mob_loose = @import("loose.zig");
const mob_voice = @import("voice.zig");
const recipe = @import("recipe");

// by the pipes still lit, one first: with each there is one knock less, and another one bangs
const winds = [_][2]recipe.Id{
    @splat(.gunslinger_winds_1),
    @splat(.gunslinger_winds_2),
    @splat(.gunslinger_winds_4),
    @splat(.gunslinger_winds_4),
    .{ .gunslinger_winds_6, .gunslinger_winds_6_b },
    .{ .gunslinger_winds_6, .gunslinger_winds_6_b },
};
const bangs = [entity_mob_gunslinger.rounds]recipe.Id{
    .gunslinger_bang_1, .gunslinger_bang_2, .gunslinger_bang_3,
    .gunslinger_bang_4, .gunslinger_bang_5, .gunslinger_bang_6,
};
const pipes = [entity_mob_gunslinger.rounds]recipe.Id{
    .gunslinger_pipe_1, .gunslinger_pipe_2, .gunslinger_pipe_3,
    .gunslinger_pipe_4, .gunslinger_pipe_5, .gunslinger_pipe_6,
};
const fills = [_]recipe.Id{ .gunslinger_fills_1, .gunslinger_fills_2, .gunslinger_fills_3 };
const cracks = [_]recipe.Id{ .gunslinger_crack_1, .gunslinger_crack_2, .gunslinger_crack_3 };
const feet_of = [_]recipe.Id{ .gunslinger_step_1, .gunslinger_step_2 };
const off_walls = [_]recipe.Id{
    .gunslinger_bounce_1, .gunslinger_bounce_2, .gunslinger_bounce_3,
};
const paces = [_]recipe.Id{ .gunslinger_paces, .gunslinger_paces_b };
const homes = [_]recipe.Id{ .gunslinger_home, .gunslinger_home_b };
const sends = [_]recipe.Id{ .gunslinger_sent, .gunslinger_sent_b };
const step_ticks = 16;

/// px right of and over his feet each gun's mouth is as he aims, the bare arm's first
pub const mouths = std.EnumArray(mob_pack.Facing, [2][2]i32).init(.{
    .right = .{ .{ 33, 29 }, .{ 27, 29 } },
    .down = .{ .{ 11, 20 }, .{ -11, 20 } },
    .up = .{ .{ -15, 48 }, .{ 15, 48 } },
});

/// what a shot is of (its thing's look): the turn it flies, walls it met, from his raised gun
const Shot = packed struct(u8) { turn: u5, bounces: u2 = 0, raised: bool };
/// turns a shot is drawn in, the first to the right, on toward the view
pub const turns = 24;
const turn_ways = blk: {
    var out: [turns]@Vector(2, i32) = undefined;
    for (&out, 0..) |*way, k| {
        way.* = fixed.turn_of(@as(f32, @floatFromInt(k)) * std.math.tau / turns);
    }
    break :blk out;
};

pub fn shot_of(things: *const Loose, k: usize) Shot {
    return @bitCast(things.look[k]);
}

/// the nearest of the drawn turns
pub fn turn_of(way: @Vector(2, i32)) u5 {
    var best: usize = 0;
    for (turn_ways, 0..) |of, k| {
        if (fixed.dot(way, of) > fixed.dot(way, turn_ways[best])) best = k;
    }
    return @intCast(best);
}

const chest_high = 18;

/// after his turn: a shot, a hammer on nothing, a pipe that lights, what a cut does to him
pub fn turned(
    scene: Scene,
    i: usize,
    event: ?entity_mob.Event,
    target: @Vector(2, i32),
) void {
    const mobs = scene.mobs;
    if (!mobs.alive(i)) return ends(scene, i);
    const lit = entity_mob_gunslinger.lit(mobs, i);
    if (event == .alert) mob_voice.say(scene, i, .gunslinger_notice);
    if (event == .windup) mob_voice.say_one(scene, i, &winds[lit - 1]);
    if (entity_mob_gunslinger.starts_round(mobs, i)) mob_voice.say_one(scene, i, &paces);
    if (mobs.walked[i] and scene.tick % step_ticks == 0)
        mob_voice.say(scene, i, feet_of[scene.tick / step_ticks % feet_of.len]);
    if (mobs.state[i] == .gap) entity_mob_gunslinger.turns_to(mobs, i, target);
    if (event == .lunge) shoot(scene, i, target);
    if (mobs.shield[i].fresh(.cracked)) cut_open(scene, i);
    if (mobs.state[i] == .own) moves(scene, i);
    const jammed = scene.statuses.stacks(.mob(i), .gunk) > 0;
    if ((jammed or mobs.shield[i].hot()) and scene.tick % 5 == 0)
        scene.parts.emit(.huff, mobs.feet(i), scene.parts.range(16, 28), .{ 0, 0, 0.5 });
    if (mobs.shield[i].hot() and scene.tick % 9 == 0)
        scene.parts.burst(.spark, mobs.feet(i), chest_high, 2, 1, 0.8);
}

fn moves(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const left = mobs.timer[i];
    switch (entity_mob_gunslinger.phase_of(mobs, i)) {
        // the hammers fall on nothing, one after the other
        .dry => if (left == clicks[0] or left == clicks[1]) {
            scene.parts.emit(.huff, mobs.feet(i), chest_high + 8, .{ 0, 0, 0.4 });
            // both are in it
            if (left == clicks[0]) mob_voice.say(scene, i, .gunslinger_dry);
        },
        .loads => loads(scene, i),
        .reels => if (entity_mob_gunslinger.just_filled(mobs, i)) {
            const lit = entity_mob_gunslinger.lit(mobs, i);
            mob_voice.say(scene, i, fills[lit % fills.len]);
        },
        .stalks, .fired, .paces, .jolted => {},
    }
}

const clicks = [2]u16{ 16, 8 };

fn loads(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    const lit = entity_mob_gunslinger.lit(mobs, i);
    if (lit == 0 and mobs.timer[i] == entity_mob_gunslinger.opens_ticks) {
        const wide = fixed.from_px(.{ 12, 0 });
        for ([_]@Vector(2, i32){ feet - wide, feet + wide }) |at|
            scene.parts.burst(.dust, at, 1, 5, 1.2, 0.3);
        scene.parts.burst(.huff, feet, chest_high, 5, 1, 0.6);
        mob_voice.say(scene, i, .gunslinger_opens);
        return;
    }
    if (lit == 0 or !entity_mob_gunslinger.just_lit(mobs, i)) return;
    scene.parts.burst(.glint, feet, chest_high, 2, 0.8, 0.6);
    mob_voice.say(scene, i, pipes[lit - 1]);
}

fn cut_open(scene: Scene, i: usize) void {
    const feet = scene.mobs.feet(i);
    scene.parts.burst(.oil, feet, chest_high, 14, 2.2, 1.6);
    scene.parts.burst(.scrap, feet, chest_high, 7, 2, 2);
    scene.parts.burst(.spark, feet, chest_high, 12, 2.6, 1.6);
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    scene.juice.shake = 2 * fight_hit.shake_ticks;
    mob_voice.say(scene, i, cracks[scene.mobs.shield[i].cracks - 1]);
}

const shot_speed = fixed.sub(3.6);
/// the second shot leads one who walks on by as many ticks as it is on its way
const lead_most = fixed.sub(44);
const arms_reach = fixed.sub(48);
const near_out = fixed.sub(6);

fn shoot(scene: Scene, i: usize, target: @Vector(2, i32)) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    const gun = entity_mob_gunslinger.gun_of(mobs, i);
    const goal = if (gun == 1) ahead(scene, feet, target) else target;
    const way = SheetStrip.facing(mobs.face[i]);
    const mouth = mouth_of(way, gun);
    const muzzle = feet + fixed.from_px(.{ mouth[0], 2 });
    // one in his arms has the barrel past him
    const close = fixed.within(feet, target, arms_reach);
    const chest = feet + fixed.scale(fixed.unit_or(target - feet, mobs.face[i]), near_out);
    const at = if (close) chest else muzzle;
    const unit = fixed.unit_or(goal - at, mobs.face[i]);
    const look: Shot = .{ .turn = turn_of(unit), .raised = way == .up };
    scene.loose.add(.{
        .kind = .slug,
        .at = at,
        .step = fixed.scale(unit, shot_speed),
        .by = i,
        .look = @bitCast(look),
    });
    const high: f32 = @floatFromInt(mouth[1]);
    scene.parts.spray(.spark, muzzle, high, 7, fixed.angle_of(unit), 0.5, 2.4, 0.6);
    scene.parts.burst(.huff, muzzle, high, 3, 0.7, 0.6);
    // the shell
    scene.parts.burst(.scrap, feet, high, 1, 1.2, 1.4);
    scene.juice.shake = fight_hit.shake_ticks;
    // the one that went off is dark by now
    mob_voice.say(scene, i, bangs[entity_mob_gunslinger.lit(mobs, i)]);
}

/// a gun's mouth, px right of and over his feet as he is drawn
pub fn mouth_of(way: SheetStrip.Dir, gun: usize) [2]i32 {
    const mouth = mouths.get(switch (way) {
        .right, .left => .right,
        .down => .down,
        .up => .up,
    })[gun];
    return if (way == .left) .{ -mouth[0], mouth[1] } else mouth;
}

// where one who walks on as now will be when the shot is there
fn ahead(scene: Scene, from: @Vector(2, i32), target: @Vector(2, i32)) @Vector(2, i32) {
    if (@reduce(.Or, target != scene.player.feet_middle())) return target;
    const ticks = @divTrunc(fixed.distance(from, target), shot_speed);
    const on = scene.mobs.target_drift * @as(@Vector(2, i32), @splat(ticks));
    if (fixed.within(on, .{ 0, 0 }, lead_most)) return target + on;
    return target + fixed.scale(fixed.unit(on), lead_most);
}

const flies_high = 11;
const sinks_ticks = 14;
const shot_box: @Vector(2, i32) = .{ 10, 10 };
const cut_box: @Vector(2, i32) = .{ 20, 20 };
// no blade meets one so fresh out of the gun: who hugs him and hacks away is shot all the same
const seen_ticks = 7;
const point: @Vector(2, i32) = .{ 2, 2 };
const most_bounces = 2;
const sent_speed = fixed.sub(5.4);
const there = fixed.sub(9);

/// px one of his things is over its spot of ground
pub fn high_of(things: *const Loose, k: usize, kind: Loose.Gunslinger) f32 {
    const age: f32 = @floatFromInt(things.age[k]);
    return switch (kind) {
        .slug => sinks: {
            const raised: f32 = if (shot_of(things, k).raised) 48 else 28;
            const share = @min(1, age / sinks_ticks);
            break :sinks raised + (flies_high - raised) * share;
        },
        .slug_sent => flies_high + @min(1, age / sinks_ticks) * (chest_high - flies_high),
        // it takes its time
        .hat => @max(heap_high, @min(40 + 30 * age / hat_up, 70 - (age - hat_up) * 1.9)),
        .eye => @max(0, 18 - age * 0.9),
        .iron => @max(0, 26 + age * 1.6 - age * age * 0.14),
    };
}

const hat_up = 9;
const heap_high = 11;

/// a tick of one of his things; false: it is gone
pub fn loose(scene: Scene, k: usize, kind: Loose.Gunslinger, lives: bool) bool {
    const things = scene.loose;
    switch (kind) {
        .slug => return flies(scene, k, lives),
        .slug_sent => return comes_home(scene, k, lives),
        .hat => {},
        .eye => things.step[k] = fixed.hundredths(things.step[k], 95),
        .iron => if (high_of(things, k, .iron) == 0) {
            if (@reduce(.Or, things.step[k] != @Vector(2, i32){ 0, 0 }))
                scene.play_from(.gunslinger_iron, things.at[k], scene.wander(5));
            things.step[k] = .{ 0, 0 };
        },
    }
    return lives;
}

fn flies(scene: Scene, k: usize, lives: bool) bool {
    const things = scene.loose;
    const mobs = scene.mobs;
    if (solid_at(scene, things.at[k]) and !bounces(scene, k)) return false;
    const at = things.at[k];
    const box = fixed.box_about(at, shot_box);
    if (scene.player.parrying() and fixed.overlaps(box, scene.player.feet())) {
        send(scene, k);
        return true;
    }
    const harm = entity_mob_gunslinger.pair.harm;
    if (!fight_mob_loose.strike(scene, k, box, harm, .shot).nobody()) return false;
    const by = things.by[k];
    const back = shot_of(things, k).bounces > 0 and slings(scene, by);
    if (back and fixed.overlaps(box, mobs.base_of(by))) return arrives(scene, k);
    if (!lives) scene.parts.burst(.dust, at, 1, 4, 0.8, 0.2);
    return lives;
}

fn solid_at(scene: Scene, at: @Vector(2, i32)) bool {
    return world_grid.Tiles.first_solid_in(scene.solid, fixed.box_about(at, point)) != null;
}

// off the side of the wall it met; false: it met its last one
fn bounces(scene: Scene, k: usize) bool {
    const things = scene.loose;
    var shot = shot_of(things, k);
    const step = things.step[k];
    const from = things.at[k] - step;
    const across = solid_at(scene, from + @Vector(2, i32){ step[0], 0 });
    const down = solid_at(scene, from + @Vector(2, i32){ 0, step[1] });
    const corner = across == down;
    const off = @Vector(2, i32){
        if (across or corner) -step[0] else step[0],
        if (down or corner) -step[1] else step[1],
    };
    scene.parts.burst(.spark, from, flies_high, 8, 2.4, 1.2);
    scene.parts.burst(.shard, from, flies_high, 3, 1.4, 1.2);
    scene.play_from(off_walls[shot.bounces], from, scene.wander(5));
    if (shot.bounces == most_bounces) return false;
    shot.bounces += 1;
    shot.turn = turn_of(off);
    things.at[k] = from;
    things.step[k] = off;
    things.look[k] = @bitCast(shot);
    return true;
}

fn slings(scene: Scene, by: usize) bool {
    return scene.mobs.kind[by] == .gunslinger and scene.mobs.alive(by);
}

/// a blade that meets a shot of his sends it home
pub fn cut_back(scene: Scene, blade: [4]i32) void {
    const things = scene.loose;
    for (0..things.n) |k| {
        if (things.kind[k] != .slug or things.age[k] < seen_ticks) continue;
        const high: i32 = @intFromFloat(high_of(things, k, .slug));
        const at = things.at[k] - fixed.from_px(.{ 0, high });
        if (fixed.overlaps(blade, fixed.box_about(at, cut_box))) send(scene, k);
    }
}

fn send(scene: Scene, k: usize) void {
    const at = scene.loose.at[k];
    scene.loose.become(k, .slug_sent);
    steers(scene, k);
    scene.parts.burst(.spark, at, flies_high, 10, 2.6, 1.4);
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    scene.juice.shake = fight_hit.shake_ticks;
    scene.play_from(mob_voice.one_of(scene, k, &sends), at, scene.wander(5));
}

fn steers(scene: Scene, k: usize) void {
    const things = scene.loose;
    const to = scene.mobs.feet(things.by[k]) - things.at[k];
    const unit = fixed.unit_or(to, .{ fixed.one, 0 });
    things.step[k] = fixed.scale(unit, sent_speed);
    var shot = shot_of(things, k);
    shot.turn = turn_of(unit);
    things.look[k] = @bitCast(shot);
}

fn comes_home(scene: Scene, k: usize, lives: bool) bool {
    const things = scene.loose;
    const by = things.by[k];
    if (!lives or !slings(scene, by)) return false;
    if (fixed.within(things.at[k], scene.mobs.feet(by), there)) return arrives(scene, k);
    steers(scene, k);
    return true;
}

// down his own barrel, or into the open coat
fn arrives(scene: Scene, k: usize) bool {
    const mobs = scene.mobs;
    const by = scene.loose.by[k];
    const feet = mobs.feet(by);
    const from = scene.player.feet_middle();
    scene.parts.burst(.spark, feet, chest_high, 14, 2.6, 1.6);
    if (entity_mob_gunslinger.is_open(mobs, by)) {
        fight_hit.mob_blow(scene, by, entity_mob_gunslinger.pair.harm, from, 6);
        return false;
    }
    entity_mob_gunslinger.jams(mobs, by, from);
    const gunk = Status.rules.get(.gunk);
    scene.statuses.add(.mob(by), .gunk, gunk.ticks, 1);
    scene.parts.burst(.scrap, feet, chest_high, 6, 1.8, 1.8);
    scene.parts.burst(.huff, feet, chest_high, 5, 0.8, 0.8);
    scene.juice.shake = 2 * fight_hit.shake_ticks;
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    mob_voice.say_one(scene, by, &homes);
    return false;
}

/// ticks of his end: what he had left goes off in him one by one, he smokes, the coat goes up
pub const End = struct {
    pub const off = [_]u16{ 3, 13, 21, 27, 32 };
    pub const bursts = 52;
    pub const falls = bursts + 24;

    pub fn gone(left: u16) u16 {
        return entity_mob_gunslinger.row.death - left;
    }

    /// which of the five went off last, so many ticks ago
    pub fn last(ticks: u16) ?struct { which: usize, ago: u16 } {
        var k: usize = off.len;
        while (k > 0) {
            k -= 1;
            if (ticks >= off[k]) return .{ .which = k, .ago = ticks - off[k] };
        }
        return null;
    }
};

const beam_turns = [_]f32{ -0.5, 3.5, -1.2, 2.8, -2 };

fn ends(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.timer[i] == 0) return;
    const gone = End.gone(mobs.timer[i]);
    const feet = mobs.feet(i);
    const parts = scene.parts;
    if (gone == 1) scene.statuses.clear(.mob(i));
    if (End.last(gone)) |shot| if (shot.ago == 0) {
        const angle = beam_turns[shot.which];
        parts.spray(.spark, feet, chest_high, 14, angle, 0.25, 4, 0.8);
        parts.spray(.oil, feet, chest_high, 5, angle, 0.6, 2, 1.2);
        scene.juice.shake = 2 * fight_hit.shake_ticks;
    };
    if (gone > End.off[4] and gone < End.bursts and gone % 2 == 0)
        parts.emit(.huff, feet, parts.range(8, 28), .{ 0, 0, 0.7 });
    if (gone == End.falls) {
        parts.burst(.dust, feet, 1, 10, 1.4, 0.2);
        mob_voice.say(scene, i, .gunslinger_falls);
    }
    if (gone != End.bursts) return;
    scene.loose.add(.{ .kind = .hat, .at = feet, .by = i });
    scene.loose.add(.{ .kind = .eye, .at = feet, .step = fixed.from_px(.{ 2, 0 }), .by = i });
    scene.loose.add(.{
        .kind = .iron,
        .at = feet,
        .step = .{ fixed.sub(-1.3), fixed.sub(0.3) },
        .by = i,
    });
    parts.burst(.spark, feet, chest_high, 34, 4, 2.2);
    parts.burst(.scrap, feet, chest_high, 22, 2.8, 2.6);
    parts.burst(.oil, feet, chest_high, 18, 2.8, 2);
    parts.burst(.dust, feet, 1, 12, 1.8, 0.3);
    scene.juice.shake = 3 * fight_hit.shake_ticks;
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    mob_voice.say(scene, i, .gunslinger_bursts);
}
