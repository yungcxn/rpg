//! the beekeeper in play: his swarm out after somebody, lost, home again; the comb, his end

const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Loose = @import("../../../entity/Loose.zig");
const Status = @import("../../../entity/Status.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_beekeeper = @import("../../../entity/mob/beekeeper.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const hurt = @import("../hurt.zig");
const fight_mob_loose = @import("loose.zig");
const mob_voice = @import("voice.zig");

// by the holes in his comb: they are quicker each time
const sits = [_]recipe.Id{
    .beekeeper_sits_1, .beekeeper_sits_2, .beekeeper_sits_3, .beekeeper_sits_4,
};
const rouses = [_]recipe.Id{
    .beekeeper_roused_1, .beekeeper_roused_2, .beekeeper_roused_3, .beekeeper_roused_4,
};
const swells = [_]recipe.Id{
    .beekeeper_swells_1, .beekeeper_swells_2, .beekeeper_swells_3, .beekeeper_swells_4,
};
const breaks = [_]recipe.Id{ .beekeeper_gives_1, .beekeeper_gives_2, .beekeeper_gives_3 };
const throws = [_]recipe.Id{ .beekeeper_sends, .beekeeper_sends_b };
const homes = [_]recipe.Id{ .beekeeper_home, .beekeeper_home_b };
const stings = [_]recipe.Id{ .beekeeper_stings, .beekeeper_stings_b };
const blows = [_]recipe.Id{ .beekeeper_struck, .beekeeper_struck_b };

const poison = Status.rules.get(.poison);
const comb_high = 24;
const step_ticks = 16;
const foot_px = 7;

/// after his turn: the swarm leaves his hand, or him once it was struck; honey out of his holes
pub fn turned(
    scene: Scene,
    i: usize,
    event: ?entity_mob.Event,
    at: @Vector(2, i32),
) void {
    const mobs = scene.mobs;
    if (!mobs.alive(i)) return ends(scene, i);
    mobs.own.at(i).place = at;
    hums(scene, i, event);
    if (event == .lunge) sends(scene, i, mobs.aim[i]);
    if (entity_mob_beekeeper.roused(mobs, i) == 1)
        sends(scene, i, fixed.unit_or(at - mobs.feet(i), mobs.face[i]));
    leaks(scene, i);
    if (mobs.walked[i] and scene.tick % step_ticks == 0) {
        const left = scene.tick / step_ticks % 2 == 0;
        const side: i32 = if (left) -foot_px else foot_px;
        scene.parts.burst(.dust, mobs.feet(i) + fixed.from_px(.{ side, 0 }), 1, 3, 0.5, 0.15);
    }
}

// what sits on him: deep and dull, up as it is roused, still before it leaves
fn hums(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    if (event == .alert) mob_voice.say(scene, i, .beekeeper_notice);
    if (entity_mob_beekeeper.bare(mobs, i)) return;
    const holes_in = mobs.shield[i].cracks;
    if (event == .windup) mob_voice.say(scene, i, rouses[holes_in]);
    const roused = entity_mob_beekeeper.roused(mobs, i);
    if (roused == entity_mob_beekeeper.roused_ticks - 1) mob_voice.say(scene, i, swells[holes_in]);
    const state = mobs.state[i];
    const stirs = state == .alert or state == .windup or state == .lunge or roused > 0;
    if (!stirs) mob_voice.hold(scene, i, sits[holes_in], .over);
}

/// a blow that did not end him, his bees away
pub fn struck(scene: Scene, i: usize) void {
    if (entity_mob_beekeeper.bare(scene.mobs, i)) mob_voice.say_one(scene, i, &blows);
}

// from his feet to the hand it leaves
const hand_out = fixed.sub(20);
const hand_high = 20;
const thrown_speed = fixed.sub(3.4);

fn sends(scene: Scene, i: usize, way: @Vector(2, i32)) void {
    const mobs = scene.mobs;
    if (entity_mob_beekeeper.bare(mobs, i)) return;
    mobs.own.at(i).clock = 0;
    // no room among the loose things: it stays on him
    if (scene.loose.n == Loose.max) return;
    const at = mobs.feet(i) + fixed.scale(way, hand_out);
    scene.loose.add(.{
        .kind = .swarm,
        .at = at,
        .step = fixed.scale(way, thrown_speed),
        .by = i,
        .look = look_of(mobs.shield[i].cracks),
    });
    entity_mob_beekeeper.leaves(mobs, i);
    scene.parts.burst(.honey, at, hand_high, 5, 1.2, 0.8);
    mob_voice.say_one(scene, i, &throws);
}

const cracked: u8 = 1;

// a swarm's look: the hive's cracks as it left, and whether it brought one more
fn look_of(cracks: u8) u8 {
    return cracks << 1;
}

/// how quick a swarm is: the cracks its hive had as it left
pub fn quick(look: u8) u8 {
    return look >> 1;
}

const Hole = struct { x: i32, high: f32 };
// a hole a crack, across his back from behind
const holes = [_]Hole{
    .{ .x = -4, .high = 25 }, .{ .x = 3, .high = 17 }, .{ .x = 1, .high = 31 },
};
const drips_every = 30;

/// px right of his feet the comb's hole is as he stands
fn beside(facing: SheetStrip.Dir, hole: Hole) i32 {
    return switch (facing) {
        .right => -@as(i32, @intCast(@abs(hole.x))) - 9,
        .left => @as(i32, @intCast(@abs(hole.x))) + 9,
        .down => hole.x - 10,
        .up => hole.x,
    };
}

fn leaks(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const facing = SheetStrip.facing(mobs.face[i]);
    for (holes[0..mobs.shield[i].cracks], 0..) |hole, which| {
        if ((scene.tick + 10 * which) % drips_every != 0) continue;
        const at = mobs.feet(i) + fixed.from_px(.{ beside(facing, hole), 1 });
        scene.parts.emit(.honey, at, hole.high, .{ 0, 0, 0 });
    }
}

// px a tick after somebody: he runs from it, he does not walk from it; quicker a crack
const hunts_speed = fixed.sub(1.3);
const hunts_more = fixed.sub(0.12);
const home_speed = fixed.sub(1.6);
const home_more = fixed.sub(0.07);
// it turns a share of the way to where it wants a tick
const steers = 7;
const lost_less = 5;
// so far from him, up and down as much farther as the ground is seen, the comb gives
const lured = fixed.sub(120);
// farther from the hive they do not go: he would fall asleep over it
const leash = fixed.sub(200);
const steep_percent = 150;
// who is so far off when it looks for him is gone
const loses_at = fixed.sub(96);
const swarm_box: @Vector(2, i32) = .{ 18, 12 };

/// a tick of one of his things; false: it is gone
pub fn loose(scene: Scene, k: usize, kind: Loose.Beekeeper, lives: bool) bool {
    const things = scene.loose;
    const by = things.by[k];
    const mobs = scene.mobs;
    switch (kind) {
        .swarm, .swarm_lost, .swarm_home => {
            if (!mobs.alive(by)) {
                things.become(k, .swarm_gone);
                return true;
            }
            // he slept, or it was out too long: it is on him already
            if (!entity_mob_beekeeper.bare(mobs, by)) return false;
        },
        .comb, .wax => if (things.age[k] == lump_flight) {
            things.step[k] = .{ 0, 0 };
            scene.parts.burst(.honey, things.at[k], 1, 3, 0.7, 0.6);
        },
        .swarm_gone => {},
    }
    switch (kind) {
        .swarm => {
            in_flight(scene, k, .hunts);
            hunts(scene, k, lives);
        },
        .swarm_lost => {
            in_flight(scene, k, .searches);
            const less = lost_less * @as(u16, quick(things.look[k]));
            if (!lives or things.age[k] + less >= Loose.life.get(.swarm_lost))
                things.become(k, .swarm_home);
        },
        .swarm_home => {
            const to = mobs.feet(by) - things.at[k];
            in_flight(scene, k, .returns);
            const speed = home_speed + home_more * @as(i32, quick(things.look[k]));
            if (!lives or fixed.within(to, .{ 0, 0 }, speed)) {
                entity_mob_beekeeper.comes_home(mobs, by);
                mob_voice.say_one(scene, by, &homes);
                return false;
            }
            steer(things, k, to, speed);
        },
        .swarm_gone, .comb, .wax => return lives,
    }
    return true;
}

const Flight = enum { hunts, searches, returns };

// a crack more, a tone and a half quicker; as much again at his ear, and down as they come home
const pitch_crack = 26;
const pitch_near = 30;
const pitch_home = -64;
// how loud a hunt is far off, the rest of it comes with the last px to him
const share_far = 130;
const share_near = 125;
const near_px = 96;
const home_px = 48;

// the swarm out there, heard from where it is
fn in_flight(scene: Scene, k: usize, does: Flight) void {
    const things = scene.loose;
    const at = things.at[k];
    const by = things.by[k];
    const quicker = pitch_crack * @as(i32, quick(things.look[k]));
    const near = nearness(at - scene.player.feet_middle(), near_px);
    const home = nearness(at - scene.mobs.feet(by), home_px);
    mob_voice.hold_at(scene, by, at, switch (does) {
        .hunts => .{
            .head = .beekeeper_hunts,
            .loop = .beekeeper_hunts,
            .pitch = @intCast(quicker + (pitch_near * near >> 8)),
            .share = @intCast(share_far + (share_near * near >> 8)),
        },
        .searches => .{
            .head = .beekeeper_loses,
            .loop = .beekeeper_searches,
            .pitch = @intCast(quicker),
        },
        .returns => .{
            .head = .beekeeper_returns,
            .loop = .beekeeper_returns,
            .pitch = @intCast(quicker + (pitch_home * home >> 8)),
        },
    });
}

// 0 at `far` px and past it, 256 on the spot
fn nearness(off: @Vector(2, i32), comptime far: i32) i32 {
    const left = far - @divTrunc(fixed.len(off), fixed.one);
    return @divTrunc(@max(left, 0) * 256, far);
}

fn steer(things: *Loose, k: usize, to: @Vector(2, i32), speed: i32) void {
    const want = fixed.scale(fixed.unit(to), speed);
    things.step[k] += @divTrunc(want - things.step[k], @as(@Vector(2, i32), @splat(steers)));
}

fn hunts(scene: Scene, k: usize, lives: bool) void {
    const things = scene.loose;
    const mobs = scene.mobs;
    const by = things.by[k];
    const at = things.at[k];
    if (things.look[k] & cracked == 0 and is_past(lured, at - mobs.feet(by))) {
        things.look[k] |= cracked;
        gives(scene, by);
    }
    const box = fixed.box_about(at, swarm_box);
    const through = scene.player.invulnerable() and fixed.overlaps(box, scene.player.feet());
    const met = fight_mob_loose.strike(
        scene,
        k,
        box,
        entity_mob_beekeeper.throw.harm,
        .shot,
    );
    if (met.player == .hurt) {
        hurt.afflict(scene, .poison, poison.ticks, poison.max);
        scene.parts.burst(.spark, at, 11, 12, 1.4, 1);
        scene.juice.hit_stop = fight_hit.hit_stop_ticks;
        scene.juice.shake = fight_hit.shake_ticks;
        scene.play_from(mob_voice.one_of(scene, k, &stings), at, scene.wander(5));
        return things.become(k, .swarm_home);
    }
    const to = mobs.own.of(by).place - at;
    const gone = !fixed.within(to, .{ 0, 0 }, loses_at);
    if (through or met.player == .stopped or gone) return things.become(k, .swarm_lost);
    const leashed = is_past(leash, at - mobs.feet(by));
    if (!lives or leashed) return things.become(k, .swarm_home);
    steer(things, k, to, hunts_speed + hunts_more * @as(i32, quick(things.look[k])));
}

fn is_past(far: i32, off: @Vector(2, i32)) bool {
    const seen = @Vector(2, i32){ off[0], fixed.hundredths(off, steep_percent)[1] };
    return !fixed.within(seen, .{ 0, 0 }, far);
}

/// ticks a lump of comb is in the air
pub const lump_flight = 24;
const lump_step = fixed.sub(0.6);

// they are far from it: the comb gives, a lump comes off
fn gives(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.shield[i].hot()) return;
    const hole = holes[mobs.shield[i].cracks];
    mobs.shield[i].crack();
    mobs.jolted[i] = scene.tick;
    const aside = beside(SheetStrip.facing(mobs.face[i]), hole);
    const at = mobs.feet(i) + fixed.from_px(.{ aside, 2 });
    const way: i32 = if (aside > 0) lump_step else -lump_step;
    scene.loose.add(.{ .kind = .comb, .at = at, .step = .{ way, lump_step / 4 }, .by = i });
    scene.parts.burst(.honey, at, comb_high, 12, 1.2, 1.3);
    // he is far off by then: it is heard all the same
    scene.play_at(breaks[mobs.shield[i].cracks - 1], at[0]);
}

/// ticks of his end: the hive bursts, he feels for them, goes over, lies
pub const End = struct {
    pub const feels = 12;
    pub const stands = 34;
    pub const tips = 44;
    pub const falls = 51;
    pub const lies = 57;

    pub fn gone(left: u16) u16 {
        return entity_mob_beekeeper.row.death - left;
    }
};

pub const wax_looks = 6;
const Lump = struct { x: i32, y: i32, way: @Vector(2, i32) };
const burst = [_]Lump{
    .{ .x = -6, .y = 2, .way = .{ fixed.sub(-1.3), fixed.sub(0.3) } },
    .{ .x = 5, .y = 2, .way = .{ fixed.sub(1.2), fixed.sub(0.45) } },
    .{ .x = -2, .y = 3, .way = .{ fixed.sub(-0.5), fixed.sub(0.8) } },
    .{ .x = 7, .y = 0, .way = .{ fixed.sub(1.7), fixed.sub(-0.1) } },
    .{ .x = -8, .y = 0, .way = .{ fixed.sub(-1.8), fixed.sub(0.05) } },
    .{ .x = 2, .y = 3, .way = .{ fixed.sub(0.4), fixed.sub(0.95) } },
    .{ .x = -4, .y = -1, .way = .{ fixed.sub(-0.8), fixed.sub(-0.4) } },
    .{ .x = 4, .y = -1, .way = .{ fixed.sub(0.9), fixed.sub(-0.35) } },
};

fn ends(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.timer[i] == 0) return;
    const gone = End.gone(mobs.timer[i]);
    const feet = mobs.feet(i);
    if (gone == 1) {
        for (burst, 0..) |lump, which| scene.loose.add(.{
            .kind = .wax,
            .at = feet + fixed.from_px(.{ lump.x, lump.y }),
            .step = lump.way,
            .by = i,
            .look = @intCast(which % wax_looks),
        });
        scene.parts.burst(.honey, feet, comb_high, 36, 1.7, 1.8);
        if (!entity_mob_beekeeper.bare(mobs, i))
            scene.loose.add(.{ .kind = .swarm_gone, .at = feet, .by = i });
        scene.juice.shake = 2 * fight_hit.shake_ticks;
    }
    if (gone > End.feels and gone < End.stands and gone % 3 == 0)
        scene.parts.burst(.honey, feet, 16, 1, 0.4, 0.2);
    // how he goes over is drawn from the side alone
    if (gone == End.stands)
        mobs.face[i] = .{ if (mobs.face[i][0] < 0) -fixed.one else fixed.one, 0 };
    if (gone != End.lies) return;
    const ahead: i32 = if (mobs.face[i][0] < 0) -18 else 18;
    const chest = feet + fixed.from_px(.{ ahead, 1 });
    scene.parts.burst(.dust, chest, 1, 12, 1.5, 0.2);
    scene.parts.burst(.honey, chest, 4, 12, 0.9, 0.9);
    scene.juice.shake = fight_hit.shake_ticks;
    mob_voice.say(scene, i, .beekeeper_falls);
}
