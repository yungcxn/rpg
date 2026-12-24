//! the demon in play: the flames his cuts light, the fires he throws, the turf they burn

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const world_grid = @import("../../../world/grid.zig");
const game_overworld = @import("../../../overworld.zig");
const Loose = @import("../../../entity/Loose.zig");
const Status = @import("../../../entity/Status.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_demon = @import("../../../entity/mob/demon.zig");
const Guard = @import("../../../fight/Guard.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const hurt = @import("../hurt.zig");
const fight_mob_loose = @import("loose.zig");
const mob_voice = @import("voice.zig");
const recipe = @import("recipe");
const hp = @import("../../../fight/hp.zig");

const fire_harm = entity_mob_demon.throw.harm;
const blaze_harm = hp.half_heart;
// px about the spot each strikes
const fire_box: @Vector(2, i32) = .{ 20, 14 };
const flying_box: @Vector(2, i32) = .{ 14, 10 };
const blaze_box: @Vector(2, i32) = .{ 18, 8 };
/// the turf burns whoever steps in so long, then its last tongues go out
pub const blaze_hot = 50;

/// a fire's look: which hand threw it, or one of the five
pub const From = enum(u8) { side, down, up, ring };
/// a scorch's look: a fire's, or the great one the five leave under him
pub const Scorched = enum(u8) { fire, burst };

// px from his feet to the hand a throw leaves, his right way; and how high it is
const Hand = struct { at: [2]i32, high: f32 };
const hands = std.EnumArray(From, Hand).init(.{
    .side = .{ .at = .{ 26, 2 }, .high = 18 },
    .down = .{ .at = .{ 5, 6 }, .high = 6 },
    .up = .{ .at = .{ 7, -2 }, .high = 45 },
    .ring = .{ .at = .{ 0, 0 }, .high = 14 },
});
const lands_high = 4;

/// px a fire is over its spot of ground
pub fn high_of(from: From, age: u16) f32 {
    const share = @as(f32, @floatFromInt(age)) / @as(f32, comptime Loose.life.get(.fire));
    const high = hands.get(from).high;
    return high + (lands_high - high) * share * @sqrt(share);
}

// the five start and end so far round him, up and down as short as the ground is seen
const ring_starts = fixed.sub(12);
const ring_ends = fixed.sub(74);
const ring_squash = 54;

const steps = [_]recipe.Id{ .demon_step, .demon_step_b };
const rips = [_]recipe.Id{ .demon_rips, .demon_rips_b };
const hurls = [_]recipe.Id{ .demon_hurl, .demon_hurl_b, .demon_hurl_c };
const fires = [_]recipe.Id{ .demon_fire, .demon_fire_b, .demon_fire_c };
// by the flames on him: what burns hurts, he breathes shorter with each
const breaths = [_]recipe.Id{
    .demon_breath_0, .demon_breath_1, .demon_breath_2, .demon_breath_3, .demon_breath_4,
};
const breath_every = [breaths.len]u32{ 80, 54, 40, 28, 22 };
const lits = [entity_mob_demon.flames_most]recipe.Id{
    .demon_lit_1, .demon_lit_2, .demon_lit_3, .demon_lit_4, .demon_lit_5,
};
const step_every = 14;
// ticks of his spent time left as he comes down on his knees
const kneels_left = entity_mob_demon.spent_ticks - 30;

/// after his turn: what leaves him, what burns on him, how he goes out
pub fn turned(
    scene: Scene,
    i: usize,
    event: ?entity_mob.Event,
    target: @Vector(2, i32),
) void {
    const mobs = scene.mobs;
    if (!mobs.alive(i)) return runs_out(scene, i);
    voice(scene, i, event);
    if (event == .lunge and mobs.strike(i).thrown) throw(scene, i, target);
    if (entity_mob_demon.lets_go(mobs, i)) let_go(scene, i);
    light(scene, i);
    if (entity_mob_demon.does(mobs, i, .spent)) smoke(scene, i);
}

fn voice(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    const left = mobs.timer[i];
    if (event == .alert) mob_voice.say(scene, i, .demon_wing);
    if (event == .windup) {
        if (mobs.strike(i).thrown) mob_voice.say_one(scene, i, &rips) else {
            mob_voice.say(scene, i, .demon_claw);
        }
    }
    if (event == .lunge) mob_voice.say_one(scene, i, &hurls);
    if (mobs.walked[i] and scene.tick % step_every == 0)
        mob_voice.say(scene, i, steps[scene.tick / step_every % steps.len]);
    if (entity_mob_demon.does(mobs, i, .bursts) and left == entity_mob_demon.burst_ticks)
        mob_voice.say(scene, i, .demon_gather);
    if (entity_mob_demon.does(mobs, i, .spent)) {
        if (left == entity_mob_demon.spent_ticks) mob_voice.say(scene, i, .demon_cold);
        if (left == kneels_left) mob_voice.say(scene, i, .demon_kneel);
        if (left < kneels_left and left % breath_every[0] == 0)
            mob_voice.say(scene, i, breaths[0]);
    }
    const flames: usize = @intCast(mobs.own.of(i).count);
    // mute while he winds up, and with all five
    const calm = mobs.state[i] == .chase or mobs.state[i] == .recover;
    const due = switch (flames) {
        inline 0...breaths.len - 1 => |burning| scene.tick % breath_every[burning] == 0,
        else => false,
    };
    if (calm and due) mob_voice.say(scene, i, breaths[flames]);
}

// the cuts of his row lit on the shared table, or the flames another lit there counted in his row
fn light(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const carrier = Status.Carrier.mob(i);
    if (mobs.shield[i].hot()) return snuff(scene, i);
    const own = mobs.own.at(i);
    const lit: i8 = scene.statuses.stacks(carrier, .burn);
    if (own.count <= lit) {
        own.count = lit;
    } else {
        const most = Status.max_for(.demon, .burn);
        const ticks = Status.lasts(.demon, .burn, Status.rules.get(.burn).ticks);
        for (0..@intCast(own.count - lit)) |_| scene.statuses.add(carrier, .burn, ticks, most);
        scene.parts.burst(.flame, mobs.feet(i), body_high, 5, 1.1, 1.2);
        scene.parts.burst(.ember_mote, mobs.feet(i), body_high, 4, 1.2, 0.8);
        mob_voice.say(scene, i, lits[@intCast(own.count - 1)]);
    }
    const due = switch (own.count) {
        inline 1...ember_every.len => |flames| scene.tick % ember_every[flames - 1] == 0,
        else => false,
    };
    if (!due) return;
    const parts = scene.parts;
    const aside = fixed.from_floats(.{ parts.range(-wing_px, wing_px), 0 });
    parts.emit(.ember_mote, mobs.feet(i) + aside, parts.range(24, 42), .{ 0, 0, 0.5 });
}

const body_high = 26;
const wing_px = 22;
// ticks between two embers off him, by his flames from one on
const ember_every = [entity_mob_demon.flames_most]u32{ 24, 14, 10, 7, 3 };

fn snuff(scene: Scene, i: usize) void {
    const carrier = Status.Carrier.mob(i);
    for (0..scene.statuses.stacks(carrier, .burn)) |_| {
        _ = scene.statuses.spend(carrier, .burn);
    }
}

fn throw(scene: Scene, i: usize, to: @Vector(2, i32)) void {
    const mobs = scene.mobs;
    _ = scene.statuses.spend(.mob(i), .burn);
    const left = mobs.face[i][0] < 0;
    const from: From = switch (SheetStrip.facing(mobs.face[i])) {
        .right, .left => .side,
        .down => .down,
        .up => .up,
    };
    const hand = hands.get(from);
    const across = if (from == .side and left) -hand.at[0] else hand.at[0];
    const at = mobs.feet(i) + fixed.from_px(.{ across, hand.at[1] });
    scene.parts.burst(.flame, at, hand.high, 4, 0.9, 0.6);
    scene.loose.add(.{
        .kind = .fire,
        .at = at,
        .step = Loose.step_to(.fire, at, to),
        .by = i,
        .look = @backingInt(from),
    });
}

// one goes to where the player stood as he began to shake, the other four round from there
fn let_go(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    snuff(scene, i);
    mob_voice.say(scene, i, .demon_bursts);
    const first = fixed.unit(mobs.face[i] * @Vector(2, i32){ ring_squash, 100 });
    for (fifths) |turn| {
        const way = fixed.rotate(first, turn);
        const seen = fixed.unit_or(way, .{ fixed.one, 0 });
        const at = feet + low(fixed.scale(seen, ring_starts));
        scene.loose.add(.{
            .kind = .fire,
            .at = at,
            .step = Loose.step_to(.fire, at, feet + low(fixed.scale(seen, ring_ends))),
            .by = i,
            .look = @backingInt(From.ring),
        });
    }
    const under: u8 = @backingInt(Scorched.burst);
    scene.loose.add(.{ .kind = .scorch, .at = feet, .by = i, .look = under });
    scene.parts.burst(.flame, feet, 10, 20, 2.2, 1.4);
    scene.parts.burst(.dust, feet, 1, 10, 1.8, 0.3);
    scene.juice.shake = fight_hit.shake_ticks;
}

const fifths = blk: {
    var out: [entity_mob_demon.flames_most]@Vector(2, i32) = undefined;
    for (&out, 0..) |*turn, k| {
        turn.* = fixed.turn_of(@as(f32, @floatFromInt(k)) * std.math.tau / out.len);
    }
    break :blk out;
};

fn low(way: @Vector(2, i32)) @Vector(2, i32) {
    return .{ way[0], fixed.hundredths(way, ring_squash)[1] };
}

// what still burnt leaves as smoke, from the brow down
fn smoke(scene: Scene, i: usize) void {
    const gone = entity_mob_demon.spent_ticks - scene.mobs.timer[i];
    const due = if (gone < chill_ticks) scene.tick % 2 == 0 else scene.tick % 40 == 0;
    if (!due) return;
    const parts = scene.parts;
    const share = @as(f32, @floatFromInt(@min(gone, chill_ticks))) / chill_ticks;
    const aside = fixed.from_floats(.{ parts.range(-wing_px, wing_px), 0 });
    parts.emit(.huff, scene.mobs.feet(i) + aside, 40 - 16 * share, .{ 0, 0, 0.6 });
}

// his smoke comes thick over the first of his spent ticks
const chill_ticks = 32;

/// he runs out as ash over the first of his end's ticks, his skull comes down before it is over
pub const melt_ticks = 68;
pub const skull_lands = 54;
const crumbles_at = 14;
const slumps_at = 34;

fn runs_out(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const timer = mobs.timer[i];
    if (timer == 0) return;
    const gone = entity_mob_demon.row.death - timer;
    const feet = mobs.feet(i);
    const parts = scene.parts;
    if (gone == skull_lands) {
        parts.burst(.dust, feet, 1, 8, 1.4, 0.2);
        scene.juice.shake = fight_hit.shake_ticks;
        mob_voice.say(scene, i, .demon_skull);
    }
    if (gone == crumbles_at) mob_voice.say(scene, i, .demon_crumble);
    if (gone == slumps_at) mob_voice.say(scene, i, .demon_wing_b);
    if (gone >= melt_ticks) return;
    const left = 1 - @as(f32, @floatFromInt(gone)) / melt_ticks;
    const aside = fixed.from_floats(.{ parts.range(-wing_px, wing_px), 0 });
    parts.emit(.mist, feet + aside, @max(2, 32 * left), .{ parts.range(0, 0.6), 0, 0.2 });
}

/// a tick of one of his things; false: it is gone
pub fn loose(scene: Scene, k: usize, kind: Loose.Demon, lives: bool) bool {
    return switch (kind) {
        .fire => fly(scene, k, lives),
        .blaze => lives and burn(scene, k),
        .scorch => lives,
    };
}

// a thrown one goes over whoever it is not meant for, one of the five strikes all it meets
fn fly(scene: Scene, k: usize, lives: bool) bool {
    const things = scene.loose;
    const at = things.at[k];
    const from: From = @fromBackingInt(things.look[k]);
    const high = high_of(from, things.age[k]);
    const head = fixed.box_about(at, .{ 2, 2 });
    if (world_grid.Tiles.first_solid_in(scene.solid, head) != null) {
        burst(scene, k, high);
        return false;
    }
    scene.parts.emit(.flame, at, high, .{ 0, 0, 0.2 });
    if (lives and from != .ring) return true;
    if (sears(scene, k, if (lives) flying_box else fire_box, fire_harm, .shot)) {
        burst(scene, k, high);
        return false;
    }
    if (!lives) lands(scene, k, from != .ring);
    return lives;
}

// what thing `k` meets in its box is burnt; false: it met nobody
fn sears(
    scene: Scene,
    k: usize,
    box: @Vector(2, i32),
    harm: u16,
    kind: Guard.Kind,
) bool {
    const met = fight_mob_loose.strike(
        scene,
        k,
        fixed.box_about(scene.loose.at[k], box),
        harm,
        kind,
    );
    const rule = comptime Status.rules.get(.burn);
    if (met.player == .hurt) hurt.afflict(scene, .burn, rule.ticks, rule.max);
    return !met.nobody();
}

fn burst(scene: Scene, k: usize, high: f32) void {
    const at = scene.loose.at[k];
    const from: From = @fromBackingInt(scene.loose.look[k]);
    scene.parts.burst(.flame, at, high, 8, 1.6, 1);
    scene.parts.burst(.ember_mote, at, high, 6, 1.4, 1.2);
    // the five land on one tick: one run of fires
    const one = mob_voice.one_of(scene, k, &fires);
    scene.play_from(if (from == .ring) .demon_fires else one, at, 0);
}

// it found only ground, and turf burns; one he threw at the player is a crack in his shield
fn lands(scene: Scene, k: usize, thrown: bool) void {
    const things = scene.loose;
    const at = things.at[k];
    const by = things.by[k];
    things.add(.{ .kind = .scorch, .at = at, .by = by });
    const tile = game_overworld.tile_index(fixed.px(at));
    if (game_overworld.grids.surface[tile] == .grass)
        things.add(.{ .kind = .blaze, .at = at, .by = by });
    burst(scene, k, lands_high);
    scene.parts.burst(.clod, at, 1, 5, 1.4, 1.4);
    const player = scene.player;
    // who stands in it unhurt, still reeling from another blow, has not left it to the turf
    const stood = !player.invulnerable() and
        fixed.overlaps(fixed.box_about(at, fire_box), player.feet());
    const mobs = scene.mobs;
    if (thrown and !stood and mobs.alive(by)) mobs.shield[by].crack();
}

fn burn(scene: Scene, k: usize) bool {
    const things = scene.loose;
    const age = things.age[k];
    if (age >= blaze_hot) return true;
    if (age % 6 == 0) scene.parts.burst(.ember_mote, things.at[k], 5, 1, 0.8, 0.8);
    _ = sears(scene, k, blaze_box, blaze_harm, .blast);
    return true;
}
