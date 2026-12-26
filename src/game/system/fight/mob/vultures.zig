//! the vultures in play: their shadows round the player, who stoops, who lands by a still one

const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
const world_grid = @import("../../../world/grid.zig");
const entity_mob = @import("../../../entity/mob.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const entity_mob_vultures = @import("../../../entity/mob/vultures.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const mob_voice = @import("voice.zig");
const recipe = @import("recipe");

// up and down they go as much nearer as the ground is seen
const squash = 62;
const ring = fixed.sub(84);
// the others draw off while one comes, all come near a dead one
const ring_wide = fixed.sub(108);
const ring_dead = fixed.sub(62);
// hundredths of a radian a tick the shadows go round
const round_speed = 3;
const angle_steps = 628;

/// ticks he has to have stood still to be dead to them
const dead_after = 40;
// ticks between two that come, each crack takes some off; over a dead one they run faster
const rest_ticks = 96;
const rest_less = 14;
const dead_haste = 2;
// one called off by a wall: the next looks for its own way so soon
const retry_ticks = 12;

const most_pack = 8;
// so far from home their shadows go after him
const follows_to = fixed.sub(300);

// each of the three by its own gullet
const gullets = 3;
const words = [gullets][3]recipe.Id{
    .{ .vultures_far_1, .vultures_far_1_b, .vultures_far_1_c },
    .{ .vultures_far_2, .vultures_far_2_b, .vultures_far_2_c },
    .{ .vultures_far_3, .vultures_far_3_b, .vultures_far_3_c },
};
const folds = [gullets]recipe.Id{ .vultures_folds_1, .vultures_folds_2, .vultures_folds_3 };
const falls = [gullets]recipe.Id{ .vultures_dives_1, .vultures_dives_2, .vultures_dives_3 };
const lands = [gullets]recipe.Id{ .vultures_lands_1, .vultures_lands_2, .vultures_lands_3 };
const pulls = [gullets]recipe.Id{ .vultures_pulls_1, .vultures_pulls_2, .vultures_pulls_3 };
const pulls_brief = [gullets]recipe.Id{
    .vultures_pulls_1_brief, .vultures_pulls_2_brief, .vultures_pulls_3_brief,
};
const yelps = [gullets]recipe.Id{ .vultures_yelps_1, .vultures_yelps_2, .vultures_yelps_3 };
const walks = [_]recipe.Id{ .vultures_walks_1, .vultures_walks_2, .vultures_walks_3 };
const lifts = [_]recipe.Id{ .vultures_lifts, .vultures_lifts_b };
const pecks = [_]recipe.Id{ .vultures_pecks, .vultures_pecks_b };
const walk_ticks = 12;
// they talk in turns: one word a round at most, somewhere in its first ticks, over before the next
const word_round = 24;
const word_late = 7;
// the longest of their words; the next one who comes has the last
const word_ticks = 16;
// ticks a pull up is heard for with what comes after the choke
const retches_ticks = 12;

fn gullet_of(mobs: *const Mobs, i: usize) usize {
    return mobs.rank(i) % gullets;
}

const Pack = struct {
    birds: [most_pack]u8 = undefined,
    n: usize = 0,

    fn all(self: *const Pack) []const u8 {
        return self.birds[0..self.n];
    }
};

/// he stirs as little as the dead
fn still(scene: Scene) bool {
    const drift = scene.mobs.target_drift;
    return scene.player.mode == .idle and @reduce(.And, drift == @Vector(2, i32){ 0, 0 });
}

/// what a pack makes of the player, the count on each row: nobody near; alive, the next one comes
/// in earnest; one has come down on him, he may be dead
const Takes = enum(i8) { gone, alive, fallen };

fn takes(mobs: *const Mobs, i: usize) Takes {
    return @fromBackingInt(mobs.own.of(i).count);
}

fn dead_to(mobs: *const Mobs, i: usize) bool {
    return takes(mobs, i) == .fallen and mobs.own.of(i).clock >= dead_after;
}

/// once a tick, before the mobs' turns: what each pack knows, where its shadows go, who comes
pub fn lead(scene: Scene) void {
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (mobs.kind[i] != .vultures or mobs.asleep(i) or !mobs.alive(i)) continue;
        const first = for (0..i) |j| {
            if (mobs.same_pack(i, j) and mobs.alive(j) and !mobs.asleep(j)) break false;
        } else true;
        if (first) lead_pack(scene, i);
    }
}

fn lead_pack(scene: Scene, first: usize) void {
    const mobs = scene.mobs;
    var pack: Pack = .{};
    for (first..mobs.n) |i| {
        if (!mobs.same_pack(first, i) or !mobs.alive(i) or mobs.asleep(i)) continue;
        if (pack.n == most_pack) break;
        entity_mob_vultures.acted(mobs, i, null);
        pack.birds[pack.n] = @intCast(i);
        pack.n += 1;
    }
    const at = scene.player.feet_middle();
    const own = mobs.own.at(first);
    const hunted = takes(mobs, first) != .gone;
    const reach = if (hunted) follows_to else entity_mob_vultures.row.senses.spot;
    const hunts = fixed.within(at, mobs.home_middle(first), reach);
    if (!hunts) own.count = @backingInt(Takes.gone) else {
        // who strikes is alive
        const strikes = scene.player.mode == .attack;
        if (!hunted or strikes) own.count = @backingInt(Takes.alive);
    }
    own.clock = if (hunts and still(scene)) own.clock +| 1 else 0;
    if (hunts and !hunted) {
        own.rest = rest_ticks;
        mob_voice.say(scene, first, .vultures_notice);
    }
    own.rest -|= if (dead_to(mobs, first)) dead_haste else 1;
    for (pack.all()[1..]) |i| {
        const one = mobs.own.at(i);
        one.count = own.count;
        one.clock = own.clock;
        one.rest = own.rest;
    }
    if (hunts and own.rest == 0) comes(scene, pack.all(), at);
    if (hunts) gossips(scene, pack.all());
    places(scene, pack.all(), if (hunts) at else mobs.home_middle(first), hunts);
}

/// ticks until the next one may come
fn free_ticks(mobs: *const Mobs, i: usize) u16 {
    return mobs.own.of(i).rest / @as(u16, if (dead_to(mobs, i)) dead_haste else 1);
}

// what they say about him from up there, never while one is on its way down or on the ground
fn gossips(scene: Scene, pack: []const u8) void {
    const mobs = scene.mobs;
    const round = scene.tick / word_round;
    const roll = Rng.mix(round, pack[0]);
    if (scene.tick % word_round != roll % word_late or roll >> 8 & 3 == 0) return;
    if (free_ticks(mobs, pack[0]) < word_ticks) return;
    for (pack) |i| {
        const busy = entity_mob_vultures.stoops(mobs, i) or
            entity_mob_vultures.does(mobs, i, .lands) or entity_mob_vultures.does(mobs, i, .walks);
        if (busy or (mobs.state[i] == .windup and !mobs.aloft(i))) return;
    }
    // ten bits of the roll as a share of the pack
    const who = pack[(roll >> 10 & 0x3ff) * pack.len >> 10];
    // in turn: rolled, one of nine words came right after itself
    mob_voice.say(scene, who, words[gullet_of(mobs, who)][round % words[0].len]);
}

fn rested(mobs: *Mobs, pack: []const u8, ticks: u16) void {
    for (pack) |i| mobs.own.at(i).rest = ticks;
}

// whether any of them is on its way down or on the ground
fn any_down(mobs: *const Mobs, pack: []const u8) bool {
    for (pack) |i| if (!entity_mob_vultures.does(mobs, i, .rounds)) return true;
    return false;
}

// one of those going round, another from time to time: down beside a dead one to eat once a blow
// ends it, else at him
fn comes(scene: Scene, pack: []const u8, at: @Vector(2, i32)) void {
    const mobs = scene.mobs;
    const eats = mobs.shield[pack[0]].hot() and dead_to(mobs, pack[0]);
    if (eats and any_down(mobs, pack)) return;
    const from = Rng.mix(scene.tick, pack[0]);
    for (0..most_pack) |k| {
        const at_k = (from +% k) % most_pack;
        if (at_k >= pack.len) continue;
        const i = pack[at_k];
        if (!entity_mob_vultures.does(mobs, i, .rounds)) continue;
        const off = mobs.feet(i) - at;
        if (!fixed.within(off, .{ 0, 0 }, entity_mob_vultures.stoop.reach)) continue;
        if (eats) {
            const spot = lands_at(scene, i, at) orelse continue;
            entity_mob_vultures.lands(mobs, i, spot);
        } else {
            entity_mob_vultures.tears(mobs, i, -off);
            mob_voice.say(scene, i, folds[gullet_of(mobs, i)]);
        }
        const cracks: u16 = mobs.shield[i].cracks;
        return rested(mobs, pack, rest_ticks - rest_less * cracks);
    }
    rested(mobs, pack, retry_ticks);
}

const beside_px = [_]@Vector(2, i32){ .{ 52, 0 }, .{ -52, 0 }, .{ 0, 40 }, .{ 0, -40 } };

// a free spot beside him, his side of its shadow first
fn lands_at(scene: Scene, i: usize, at: @Vector(2, i32)) ?@Vector(2, i32) {
    const right = scene.mobs.feet(i)[0] > at[0];
    for (beside_px) |off| {
        const spot = at + fixed.from_px(if (right) off else -off);
        if (free_at(scene, i, spot)) return spot;
    }
    return null;
}

fn free_at(scene: Scene, i: usize, spot: @Vector(2, i32)) bool {
    const base = scene.mobs.row(i).base;
    const box = fixed.box_about(spot, .{ base[2], base[3] });
    return world_grid.Tiles.first_solid_in(scene.solid, box) == null;
}

fn places(scene: Scene, pack: []const u8, about: @Vector(2, i32), hunts: bool) void {
    const mobs = scene.mobs;
    const down = any_down(mobs, pack);
    const far = far: {
        if (!hunts) break :far ring;
        if (down) break :far ring_wide;
        break :far if (dead_to(mobs, pack[0])) ring_dead else ring;
    };
    for (pack, 0..) |i, k| {
        const own = mobs.own.at(i);
        if (entity_mob_vultures.does(mobs, i, .rounds)) {
            const angle = scene.tick * round_speed + @as(u32, @intCast(k)) * angle_steps / 3;
            const way = fixed.scale(Mobs.way_of(angle), far);
            own.place = about + @Vector(2, i32){ way[0], fixed.hundredths(way, squash)[1] };
        }
        const told = entity_mob_vultures.stoop.windup - entity_mob_vultures.stoop.lock;
        const aims = mobs.state[i] == .windup and mobs.timer[i] > told;
        if (aims and entity_mob_vultures.stoops(mobs, i))
            own.place = about - fixed.scale(mobs.aim[i], entity_mob_vultures.tears_in);
    }
}

const stoop_recover = entity_mob_vultures.stoop.recover;
const plume_ticks = 5;
const wing_high = 22;

/// after its turn: the dive and whom it finds, the wind of its wings, the feathers, the end
pub fn turned(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    if (!mobs.alive(i)) return ends(scene, i);
    const feet = mobs.feet(i);
    if (entity_mob_vultures.stoops(mobs, i) and mobs.state[i] == .lunge) dives(scene, i, event);
    const came_down = mobs.state[i] == .recover and mobs.timer[i] >= stoop_recover - 1 and
        mobs.strike(i).recover == stoop_recover;
    if (came_down) for (0..mobs.n) |j| {
        if (mobs.same_pack(i, j)) mobs.own.at(j).count = @backingInt(Takes.fallen);
    };
    const on_foot = !mobs.aloft(i) and !entity_mob_vultures.stoops(mobs, i);
    if (event == .windup and on_foot) mob_voice.say(scene, i, .vultures_draws);
    if (event == .lunge and on_foot) mob_voice.say_one(scene, i, &pecks);
    if (entity_mob_vultures.just_down(mobs, i))
        mob_voice.say(scene, i, lands[gullet_of(mobs, i)]);
    if (entity_mob_vultures.starts_up(mobs, i)) mob_voice.say_one(scene, i, &lifts);
    if (entity_mob_vultures.does(mobs, i, .lands))
        mob_voice.hold(scene, i, .vultures_comes, .once);
    if (mobs.state[i] != .own) return;
    const left = mobs.timer[i];
    switch (entity_mob_vultures.phase_of(mobs, i)) {
        .rounds => {},
        .lifts => {
            if (left == entity_mob_vultures.lift_ticks - 1) beats(scene, i);
            if (left % plume_ticks == 0) plumes(scene, feet, wing_high, 1);
        },
        .lands => {
            // he stirred: not dead after all
            if (mobs.aloft(i) and !dead_to(mobs, i)) entity_mob_vultures.calls_off(mobs, i);
            if (left < entity_mob_vultures.fall_ticks and left % plume_ticks == 0)
                plumes(scene, feet, wing_high, 1);
            if (left == 1) beats(scene, i);
        },
        .walks => if (!dead_to(mobs, i)) {
            entity_mob_vultures.lifts(mobs, i, -mobs.face[i]);
            mob_voice.say_one(scene, i, &lifts);
        } else if (left % walk_ticks == 0) mob_voice.say_one(scene, i, &walks),
    }
}

fn dives(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    if (event == .lunge) {
        const end = mobs.feet(i) + fixed.scale(
            mobs.aim[i],
            entity_mob_vultures.stoop.speed * entity_mob_vultures.stoop.active,
        );
        // nowhere to come down
        if (!free_at(scene, i, end) or !free_at(scene, i, mobs.feet(i)))
            return entity_mob_vultures.calls_off(mobs, i);
    }
    mob_voice.hold(scene, i, falls[gullet_of(mobs, i)], .once);
    if (!fixed.overlaps(mobs.strike_box(i), scene.player.feet())) return;
    if (!dead_to(mobs, i)) return;
    entity_mob_vultures.passes(mobs, i);
    beats(scene, i);
    const whole = free_ticks(mobs, i) >= retches_ticks;
    mob_voice.say(scene, i, (if (whole) &pulls else &pulls_brief)[gullet_of(mobs, i)]);
    plumes(scene, scene.player.feet_middle(), wing_high, 5);
    scene.juice.shake = fight_hit.shake_ticks;
}

fn beats(scene: Scene, i: usize) void {
    const feet = scene.mobs.feet(i);
    scene.parts.burst(.dust, feet, 1, 10, 1.7, 0.2);
    scene.parts.burst(.tuft, feet, 1, 4, 1.2, 0.8);
}

fn plumes(scene: Scene, at: @Vector(2, i32), high: f32, n: usize) void {
    scene.parts.burst(.plume, at, high, n, 1.4, 0.6);
}

/// a blow that did not end it
pub fn struck(scene: Scene, i: usize) void {
    mob_voice.say(scene, i, yelps[gullet_of(scene.mobs, i)]);
    plumes(scene, scene.mobs.feet(i), wing_high, 3);
}

/// ticks of the end it is thrown, then what is left lies there
pub const falls_ticks = 9;

fn ends(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.timer[i] == 0) return;
    const gone = entity_mob_vultures.row.death - mobs.timer[i];
    const feet = mobs.feet(i);
    if (gone == 1) {
        // what is left is drawn from the side alone
        mobs.face[i] = .{ if (mobs.face[i][0] < 0) -fixed.one else fixed.one, 0 };
        plumes(scene, feet, wing_high, 16);
        scene.parts.burst(.blood, feet, 14, 14, 2.2, 1.4);
    }
    if (gone != falls_ticks) return;
    scene.parts.burst(.dust, feet, 1, 12, 1.5, 0.2);
    plumes(scene, feet, 6, 8);
}
