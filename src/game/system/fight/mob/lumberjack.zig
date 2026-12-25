//! the lumberjack in play: he plants his trees, runs, saws, trips; his own saw ends him

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const particle_kind = @import("../../../fx/particle/kind.zig");
const world_grid = @import("../../../world/grid.zig");
const Grove = @import("../../../entity/Grove.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Status = @import("../../../entity/Status.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_lumberjack = @import("../../../entity/mob/lumberjack.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const hurt = @import("../hurt.zig");
const mob_voice = @import("voice.zig");
const recipe = @import("recipe");

const run = entity_mob_lumberjack.run;
const poison = Status.rules.get(.poison);

const step_ticks = 16;
const foot_px = 8;
const blow_sparks = 6;
const tree_harm = 26;
/// px over the ground his saw goes in at
pub const cut_high = 11;
const crown = 38;

// his trees, tiles off the one his home's middle is in
const plot = [Grove.each]struct { kind: Grove.Kind, off: [2]i32 }{
    .{ .kind = .pine, .off = .{ -5, -1 } },
    .{ .kind = .apple, .off = .{ 1, -4 } },
    .{ .kind = .birch, .off = .{ 5, 1 } },
    .{ .kind = .pine, .off = .{ -1, 4 } },
};

// by the rows of teeth out of his chain: the snarl gets its gaps
const revving = [_]recipe.Id{
    .lumberjack_revs_1, .lumberjack_revs_2, .lumberjack_revs_3, .lumberjack_revs_4,
};
const running = [_]recipe.Id{
    .lumberjack_runs_1, .lumberjack_runs_2, .lumberjack_runs_3, .lumberjack_runs_4,
};
const teeth = [_]recipe.Id{ .lumberjack_teeth_1, .lumberjack_teeth_2, .lumberjack_teeth_3 };
const slaps = [_]recipe.Id{ .lumberjack_slaps, .lumberjack_slaps_b, .lumberjack_slaps_c };
const leaps = [_]recipe.Id{ .lumberjack_leaps, .lumberjack_leaps_b };
const steps = [_]recipe.Id{ .lumberjack_step, .lumberjack_step_b };
// whole, then torn: from the second row on
const biting = [_]recipe.Id{ .lumberjack_bites, .lumberjack_bites_torn };
const crawling = [_]recipe.Id{ .lumberjack_crawls, .lumberjack_crawls_torn };
const frees = [_]recipe.Id{ .lumberjack_frees, .lumberjack_frees_torn };
const brakes = [_]recipe.Id{ .lumberjack_brakes, .lumberjack_brakes_torn };
const digging = [_]recipe.Id{ .lumberjack_digs, .lumberjack_digs_torn };
const slap_every = 9;
// ticks in a trunk until the bite has died and the links only crawl
const crawls_after = 12;
// ticks before he is through that the chain runs again
const frees_at = 8;

fn torn(scene: Scene, i: usize) usize {
    return @intFromBool(scene.mobs.shield[i].cracks > 1);
}

/// the player's blow has teeth fly off the chain
pub fn teeth_out(scene: Scene, i: usize) void {
    mob_voice.say(scene, i, teeth[scene.mobs.shield[i].cracks - 1]);
}

/// after his turn: the run and what it meets, the saw in the trunk, how he ends
pub fn turned(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    if (!scene.grove.has(i)) plant(scene, i);
    if (mobs.state[i] == .down) return ends(scene, i);
    // through: down it goes
    if (event == .slam) scene.grove.fell(entity_mob_lumberjack.tree_of(mobs, i));
    const cracks = mobs.shield[i].cracks;
    if (event == .alert) mob_voice.say(scene, i, .lumberjack_notice);
    if (event == .windup) mob_voice.say(scene, i, revving[cracks]);
    // he ran past all of it
    if (mobs.state[i] == .recover and mobs.timer[i] == run.recover)
        mob_voice.say(scene, i, brakes[torn(scene, i)]);
    if (event == .lunge) scene.parts.burst(.dust, feet, 1, 8, 1.3, 0.2);
    switch (entity_mob_lumberjack.phase_of(mobs, i)) {
        .runs => {
            runs(scene, i);
            // what stops him ends the snarl
            const still = mobs.state[i] == .lunge;
            if (still) mob_voice.hold(scene, i, running[cracks], .once);
            if (still and mobs.timer[i] % slap_every == 0) mob_voice.say_one(scene, i, &slaps);
        },
        .stuck => heaves(scene, i),
        .saws => saws(scene, i),
        .trips => falls_over(scene, i),
        .lies => digs(scene, i),
        .stalks => {
            const after = mobs.state[i] == .chase or mobs.state[i] == .recover;
            const stuck = after and in_solid(scene, i);
            if (stuck and entity_mob_lumberjack.steps_out(mobs, i)) return;
            if (mobs.state[i] == .windup) return revs(scene, i);
            if (!mobs.walked[i] or scene.tick % step_ticks != 0) return;
            const left = scene.tick / step_ticks % 2 == 0;
            const side: i32 = if (left) -foot_px else foot_px;
            scene.parts.burst(.dust, feet + fixed.from_px(.{ side, 0 }), 1, 4, 0.6, 0.15);
            mob_voice.say(scene, i, steps[@intFromBool(left)]);
        },
    }
}

fn in_solid(scene: Scene, i: usize) bool {
    return world_grid.Tiles.first_solid_in(scene.solid, scene.mobs.base_of(i)) != null;
}

fn plant(scene: Scene, i: usize) void {
    const middle = fixed.px(scene.mobs.home_middle(i));
    const grove = scene.grove;
    if (grove.n + Grove.each > Grove.max) return;
    for (plot) |tree| {
        const tile = [2]i32{
            @divFloor(middle[0], Mobs.tile_px) + tree.off[0],
            @divFloor(middle[1], Mobs.tile_px) + tree.off[1],
        };
        if (world_grid.Tiles.is_solid_in(scene.solid, tile[0], tile[1])) continue;
        const k = grove.n;
        grove.add(tree.kind, tile, i);
        if (fixed.overlaps(grove.box(k), scene.player.feet())) {
            grove.drop(k);
            continue;
        }
        scene.solid.set(Mobs.tile_index(tile));
    }
}

/// a tick of every tree: one that comes down hurts who stands there; gone when he sleeps
pub fn trees(scene: Scene) void {
    const grove = scene.grove;
    const mobs = scene.mobs;
    var k: usize = 0;
    while (k < grove.n) {
        const by = grove.by[k];
        const his = by < mobs.n and mobs.kind[by] == .lumberjack and !mobs.asleep(by);
        if (!his) {
            scene.solid.unset(Mobs.tile_index(grove.tile[k]));
            grove.drop(k);
            continue;
        }
        if (grove.step(k)) comes_down(scene, k);
        if (grove.state[k] == .falls and grove.age[k] < Grove.falls_ticks and grove.age[k] % 2 == 1)
            scene.parts.burst(.leaf, grove.feet(k), crown, 1, 1.2, 0.5);
        k += 1;
    }
}

fn comes_down(scene: Scene, k: usize) void {
    const grove = scene.grove;
    const mobs = scene.mobs;
    const box = grove.lands_on(k);
    const from = grove.feet(k);
    const thirds = @divTrunc(box[2], 3);
    for (0..3) |third| {
        const across = box[0] + thirds * @as(i32, @intCast(third)) + @divTrunc(thirds, 2);
        const at = fixed.from_px(.{ across, box[1] + @divTrunc(box[3], 2) });
        scene.parts.burst(.leaf, at, 5, 7, 1.9, 1.2);
        scene.parts.burst(.dust, at, 1, 5, 1.4, 0.2);
        scene.parts.burst(.clod, at, 1, 2, 1.4, 1.3);
    }
    scene.juice.shake = 2 * fight_hit.shake_ticks;
    scene.play_from(.lumberjack_tree, from, 0);
    for (0..mobs.n) |j| {
        if (j == grove.by[k] or !mobs.alive(j) or !fixed.overlaps(box, mobs.base_of(j))) continue;
        fight_hit.mob_blow(scene, j, tree_harm, from, blow_sparks);
    }
    if (!fixed.overlaps(box, scene.player.feet()) or !hurt.allowed(scene)) return;
    if (!hurt.by_mob(scene, tree_harm, from, .blast)) return;
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
}

const rev_every = 6;

fn revs(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const left = mobs.timer[i];
    if (left % rev_every != 0) return;
    scene.parts.burst(.huff, mobs.feet(i), 44, 2, 0.4, 0.7);
    if (left < 2 * rev_every) scene.parts.burst(.dust, mobs.feet(i), 1, 4, 1.1, 0.2);
}

// px off his way a tree still draws the saw, a stump his foot; how far before him
const draws_aside = fixed.sub(24);
const draws_from = fixed.sub(110);
const trip_ahead = fixed.sub(5);

fn runs(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const grove = scene.grove;
    const feet = mobs.feet(i);
    const aim = mobs.aim[i];
    if (mobs.timer[i] < run.active and !mobs.walked[i]) return crashes(scene, i);
    if (!in_solid(scene, i)) entity_mob_lumberjack.stood(mobs, i);
    kicks_up(scene, i);
    sweeps(scene, i);
    const ahead = fixed.px(fixed.scale(fixed.unit(aim), trip_ahead));
    const base = mobs.base_of(i);
    const next = [4]i32{ base[0] + ahead[0], base[1] + ahead[1], base[2], base[3] };
    for (0..grove.n) |k| {
        if (grove.state[k] == .stands or !fixed.overlaps(next, grove.box(k))) continue;
        if (blind(scene, i)) return over(scene, i, k);
        steps_over(scene, i, fixed.scale(fixed.unit(aim), trip_ahead));
        break;
    }
    const k = drawn_to(scene, i) orelse return;
    const way = SheetStrip.facing(mobs.face[i]);
    if (grove.state[k] != .stands) {
        mobs.aim[i] = fixed.unit(grove.feet(k) - feet);
        return;
    }
    const left = bite_spot(grove, k, way) - feet;
    if (fixed.len(left) > run.speed) {
        mobs.aim[i] = fixed.unit(left);
        return;
    }
    mobs.pos[i] += left;
    bites(scene, i, k, way);
}

fn bite_spot(grove: *const Grove, k: usize, way: SheetStrip.Dir) @Vector(2, i32) {
    const from: @Vector(2, i32) = entity_mob_lumberjack.bite_from.get(way);
    const under = @Vector(2, i32){ 0, entity_mob_lumberjack.drawn_under };
    return grove.feet(k) + fixed.from_px(from - under);
}

// undone, or with no tree left to see, he runs into the stumps
fn blind(scene: Scene, i: usize) bool {
    return scene.mobs.shield[i].hot() or !scene.grove.any_stands(i);
}

// over a stump, not round it: they give way for this step alone
fn steps_over(scene: Scene, i: usize, step: @Vector(2, i32)) void {
    const grove = scene.grove;
    for (grove.tile[0..grove.n], grove.state[0..grove.n]) |tile, state|
        if (state != .stands) scene.solid.unset(Mobs.tile_index(tile));
    scene.mobs.move(i, step, scene.solid);
    for (grove.tile[0..grove.n]) |tile| scene.solid.set(Mobs.tile_index(tile));
}

// the nearest tree on his way, or the nearest stump once he is blind
fn drawn_to(scene: Scene, i: usize) ?usize {
    const mobs = scene.mobs;
    const grove = scene.grove;
    const face = fixed.unit(mobs.face[i]);
    const to_stumps = blind(scene, i);
    var best: ?usize = null;
    var nearest: i32 = draws_from;
    for (0..grove.n) |k| {
        if (to_stumps == (grove.state[k] == .stands)) continue;
        const off = grove.feet(k) - mobs.feet(i);
        const along: i32 = @intCast(@divTrunc(fixed.dot(off, face), fixed.one));
        const aside: i32 = @intCast(@divTrunc(fixed.cross(off, face), fixed.one));
        if (along <= 0 or along >= nearest or @abs(aside) > draws_aside) continue;
        nearest = along;
        best = k;
    }
    return best;
}

fn kicks_up(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const back = mobs.feet(i) - fixed.scale(fixed.unit(mobs.aim[i]), fixed.sub(12));
    scene.parts.burst(.blade, back, 1, 1, 1.2, 1);
    if (scene.tick % 2 == 0) scene.parts.burst(.clod, back, 1, 1, 1.2, 1.1);
    if (scene.tick % 4 == 0) scene.parts.burst(.dust, back, 1, 4, 0.9, 0.2);
}

// px about his drawn feet the saw and what carries it sweep: a box, left, top, w, h
const swath = std.EnumArray(SheetStrip.Dir, [4]i32).init(.{
    .right = .{ 0, -10, 42, 14 },
    .left = .{ -42, -10, 42, 14 },
    .down = .{ -22, -6, 34, 20 },
    .up = .{ -12, -30, 34, 24 },
});

fn sweeps(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    const at = fixed.px(feet) + @Vector(2, i32){ 0, entity_mob_lumberjack.drawn_under };
    const about = swath.get(SheetStrip.facing(mobs.face[i]));
    const box = [4]i32{ at[0] + about[0], at[1] + about[1], about[2], about[3] };
    for (0..mobs.n) |j| {
        if (j == i or !mobs.alive(j) or !fixed.overlaps(box, mobs.base_of(j))) continue;
        if (scene.tick % 8 == 0) fight_hit.mob_blow(scene, j, run.harm, feet, blow_sparks);
    }
    const meets = fixed.overlaps(box, scene.player.feet());
    if (!meets or entity_mob_lumberjack.is_spent(mobs, i) or !hurt.allowed(scene)) return;
    entity_mob_lumberjack.spend(mobs, i);
    if (!hurt.by_mob(scene, run.harm, feet, .claw)) return;
    hurt.afflict(scene, .poison, poison.ticks, poison.max);
    scene.parts.burst(.blood, scene.player.feet_middle(), 11, 14, 2.2, 1.5);
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    scene.juice.shake = fight_hit.shake_ticks;
}

fn crashes(scene: Scene, i: usize) void {
    scene.parts.burst(.dust, scene.mobs.feet(i), 1, 10, 1.6, 0.3);
    scene.juice.shake = fight_hit.shake_ticks;
    mob_voice.say(scene, i, .lumberjack_crash);
    entity_mob_lumberjack.stops(scene.mobs, i);
}

fn bites(scene: Scene, i: usize, k: usize, way: SheetStrip.Dir) void {
    const grove = scene.grove;
    grove.way[k] = way;
    grove.cut[k] = 3;
    grove.shake[k] = 14;
    entity_mob_lumberjack.bites(scene.mobs, i, k);
    _ = scene.statuses.stun(.mob(i), Status.max_for(.lumberjack, .stun), 1);
    chips(scene, k, 10);
    scene.parts.burst(.spark, grove.feet(k), cut_high, 8, 1.8, 1.2);
    scene.parts.burst(.leaf, grove.feet(k), crown, 14, 1.8, 0.8);
    scene.juice.hit_stop = 2 * fight_hit.hit_stop_ticks;
    scene.juice.impact = fight_hit.impact_ticks;
    scene.juice.shake = 2 * fight_hit.shake_ticks;
    mob_voice.say(scene, i, biting[torn(scene, i)]);
}

fn chips(scene: Scene, k: usize, n: u32) void {
    const kind: particle_kind.Id = switch (scene.grove.kind[k]) {
        .pine, .birch => .leaf_sand,
        .apple => .leaf_rust,
    };
    scene.parts.burst(kind, scene.grove.feet(k), cut_high, n, 1.7, 1.2);
}

/// ticks between two heaves at the saw
pub const heave_ticks = 9;

fn heaves(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.timer[i] <= entity_mob_lumberjack.stuck_ticks - crawls_after)
        mob_voice.hold(scene, i, crawling[torn(scene, i)], .once);
    if (mobs.timer[i] % heave_ticks != 0) return;
    const k = entity_mob_lumberjack.tree_of(mobs, i);
    scene.grove.shake[k] = 6;
    scene.parts.burst(.leaf, scene.grove.feet(k), crown, 2, 1.2, 0.5);
    scene.parts.burst(.huff, mobs.feet(i), 44, 3, 0.4, 0.8);
    scene.parts.burst(.dust, mobs.feet(i), 1, 3, 0.8, 0.2);
    mob_voice.say_one(scene, i, &leaps);
}

fn saws(scene: Scene, i: usize) void {
    if (scene.mobs.timer[i] == frees_at) mob_voice.say(scene, i, frees[torn(scene, i)]);
    const k = entity_mob_lumberjack.tree_of(scene.mobs, i);
    const left = @min(scene.mobs.timer[i], Grove.through);
    scene.grove.cut[k] = @max(scene.grove.cut[k], Grove.through - @as(u8, @intCast(left)));
    scene.grove.shake[k] = 4;
    chips(scene, k, 3);
    scene.juice.shake = @max(scene.juice.shake, 2);
}

const flight = fixed.sub(3.7);

fn over(scene: Scene, i: usize, k: usize) void {
    entity_mob_lumberjack.trips(scene.mobs, i);
    scene.parts.burst(.leaf_sand, scene.grove.feet(k), 8, 12, 2, 1.4);
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    scene.juice.shake = fight_hit.shake_ticks;
    mob_voice.say(scene, i, .lumberjack_trips);
}

fn falls_over(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    steps_over(scene, i, fixed.scale(fixed.unit(mobs.aim[i]), flight));
    if (mobs.timer[i] != 1) return;
    const feet = mobs.feet(i);
    scene.parts.burst(.clod, feet, 1, 14, 2, 1.6);
    scene.parts.burst(.dust, feet, 1, 14, 1.8, 0.2);
    scene.juice.shake = 2 * fight_hit.shake_ticks;
    mob_voice.say(scene, i, .lumberjack_falls);
}

// on his face the chain still runs: it digs
fn digs(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    mob_voice.hold(scene, i, digging[torn(scene, i)], .over);
    if (scene.tick % 3 != 0) return;
    const out: i32 = if (mobs.face[i][0] < 0) -42 else 42;
    const at = mobs.feet(i) + fixed.from_px(.{ out, 6 });
    scene.parts.burst(.clod, at, 1, 1, 1.5, 1.5);
    scene.parts.burst(.blade, at, 1, 1, 1.3, 1.3);
}

/// his end by its ticks: the saw is torn off and flies over him, comes down on its own chain, goes
/// round, runs home and up the stump of him, through and away; the top of him tips off the legs
pub const End = struct {
    pub const lands = 15;
    const turns = lands + 3;
    const homes = turns + 11;
    const climbs = homes + 5;
    pub const cuts = climbs + 4;
    pub const parted = cuts + 11;
    pub const tips = parted + 5;
    pub const down = tips + 12;
    pub const dark = down + 11;
    /// somebody sits down on it, as on any stump
    pub const sits = down + 15;
    const runs_off = parted + 9;
    /// the chain leaves the bar and pours; its last link
    const pours = parted + 2;
    const last = down + 43;
    // px along the way he looks the saw is by then, and down from his feet
    const far = 62;
    const low = 34;
    const cut_at = 12;

    pub fn gone(mobs: *const Mobs, i: usize) u16 {
        return entity_mob_lumberjack.row.death - mobs.timer[i];
    }

    /// x: px the way he looks, y: px down from his feet, up: px over the ground
    const Saw = struct {
        x: f32,
        y: f32,
        up: f32 = 0,
        away: bool = true,
        upright: bool = false,
    };

    pub fn saw(at: u16) Saw {
        const tick: f32 = @floatFromInt(at);
        if (at < lands) {
            const share = (tick + 1) / lands;
            const high = 10 * (1 - share) + 4 * 42 * share * (1 - share);
            return .{ .x = -24 + (far - 4 + 24) * share, .y = low * share, .up = high };
        }
        if (at < turns) return .{ .x = far - 4 + 1.5 * (tick - lands), .y = low, .up = 2 };
        if (at < homes) {
            const angle = std.math.pi * (0.5 - (tick - turns + 1) / (homes - turns));
            const back = at - turns >= 8;
            return .{
                .x = @floatCast(far + 32 * trig.cos(angle)),
                .y = @floatCast(low / 2 + low / 2 * trig.sin(angle)),
                .away = !back,
                .upright = at - turns >= 3 and !back,
            };
        }
        const from_home = tick - homes + 1;
        if (at < climbs) return .{ .x = far - 4.4 * from_home, .y = 0, .away = false };
        if (at < cuts) return .{
            .x = far - 4.4 * from_home,
            .y = 0,
            .up = cut_at * (tick - climbs + 1) / (cuts - climbs),
            .away = false,
        };
        const x_cut = far - 4.4 * @as(f32, cuts - homes);
        if (at < parted) return .{
            .x = x_cut - 2.4 * (tick - cuts + 1),
            .y = 3,
            .up = cut_at,
            .away = false,
        };
        const x_out = x_cut - 2.4 * @as(f32, parted - cuts);
        if (at < runs_off) {
            const share = (tick - parted + 1) / (runs_off - parted);
            const up = cut_at * (1 - share * share);
            return .{ .x = x_out - 34 * share, .y = 3, .up = up, .away = false };
        }
        return .{ .x = x_out - 34 - 4.6 * (tick - runs_off + 1), .y = 3, .away = false };
    }
};

fn ends(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.timer[i] == 0) return;
    const gone = End.gone(mobs, i);
    const feet = mobs.feet(i);
    if (gone <= 1) {
        // the saw flies the way his back was
        const turned_round: i32 = if (mobs.face[i][0] > 0) -fixed.one else fixed.one;
        mobs.face[i] = .{ turned_round, 0 };
        scene.parts.burst(.spark, feet, 18, 16, 2.4, 1.6);
    }
    const looks: f32 = if (mobs.face[i][0] < 0) -1 else 1;
    const saw = End.saw(gone);
    const saw_at = feet + fixed.from_floats(.{ saw.x * looks, saw.y });
    if (gone >= End.lands and gone < End.cuts or gone >= End.parted) {
        if (saw.up < 3) scene.parts.burst(.blade, saw_at, 1, 1, 1.4, 1.2);
        if (saw.up < 3 and gone % 2 == 0) scene.parts.burst(.clod, saw_at, 1, 1, 1.4, 1.2);
    }
    if (gone >= End.cuts and gone < End.parted) {
        scene.parts.burst(.spark, saw_at, 14, 4, 2.4, 1.3);
        scene.parts.burst(.ember, feet, 14, 1, 1.2, 1);
        scene.juice.shake = @max(scene.juice.shake, 2);
    }
    if (gone == End.lands) {
        scene.parts.burst(.dust, saw_at, 1, 8, 1.4, 0.2);
        scene.play_from(.lumberjack_round, saw_at, 0);
    }
    if (gone == End.cuts) {
        scene.juice.hit_stop = fight_hit.hit_stop_ticks;
        scene.juice.impact = fight_hit.impact_ticks;
        mob_voice.say(scene, i, .lumberjack_through);
    }
    if (gone == End.down) {
        const at = feet - fixed.from_floats(.{ 40 * looks, 0 });
        scene.parts.burst(.scrap, at, 5, 14, 2.2, 1.8);
        scene.parts.burst(.dust, at, 1, 12, 1.8, 0.2);
        scene.juice.shake = 2 * fight_hit.shake_ticks;
        mob_voice.say(scene, i, .lumberjack_down);
    }
    if (gone == End.pours) scene.play_from(.lumberjack_pours, saw_at, 0);
    if (gone == End.last) scene.play_from(.lumberjack_last, saw_at, 0);
}
