//! the vampire's Shadow: the jaws his shadow snaps, the pool that holds, the crescent, the abyss

// the jaws under way, each on its own clock (the chain sends the next before the last one shut);
// a new one takes the oldest's place, as a new crescent does
jaws: [jaw_most]Jaw = @splat(.{}),
next_jaw: u8 = 0,
// the held light's pools, one a level; the ticks its palm lies on the ground
pools: [pool_most]Pool = @splat(.{}),
knelt: u16 = 0,
crescents: [crescent_most]Crescent = @splat(.{}),
next_crescent: u8 = 0,
abyss: Abyss = .{},
// the blows landed lately, drawn as the mockups drew them
marks: [mark_most]Mark = @splat(.{}),
next_mark: u8 = 0,
// ticks the wings were held, 0 while none are
charged: u16 = 0,
// the wings cut short (a hit, a warp): where and when the coat fell shut
torn: Torn = .{},
// the dark focus was opened wider for the leap, set back once it is gone
widened: bool = false,

const Shadow = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Status = @import("../../entity/Status.zig");
const Dummy = @import("../../entity/Dummy.zig");
const Player = @import("../../Player.zig");
const Focus = @import("../../fx/Focus.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_vampire_shadow = @import("../../fight/form/vampire/shadow.zig");
const health = @import("../../player/health.zig");
const wings = @import("../../art/form/vampire/shadow/wings.zig");
const game_overworld = @import("../../overworld.zig");
const world_grid = @import("../../world/grid.zig");
const fight_hit = @import("../fight/hit.zig");
const Scene = @import("../Scene.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");

pub const none = std.math.maxInt(u8);
// a drawn frame of the mockups
const tick_frames = 2;

// the held pools reach this far for a mob ahead; with none they open this far ahead (px, his feet
// to its ground)
const reach = 96;
const bare_reach = 48;

// his shadow running straight ahead, never steered (the user 2026-12-22), then the jaw snapped up
// under the first foe it met, or at its reach's end
const Jaw = struct {
    tick: u32 = 0,
    live: bool = false,
    level: u2 = 1,
    dir: SheetStrip.Dir = .right,
    // still on its way; the ticks it ran once it snapped
    running: bool = false,
    run: u8 = 0,
    mob: u8 = none,
    // it bit: the mob jolts and bleeds
    bit: bool = false,
    hp: u16 = 0,
    from: [2]f32 = .{ 0, 0 },
    at: [2]f32 = .{ 0, 0 },
};
const jaw_most = 4;

// a blow on a mob: how it was struck, its middle and ground then (px)
pub const Mark = struct {
    tick: u32 = 0,
    live: bool = false,
    kind: enum { jaw, chew, cut, slap } = .jaw,
    mob: u8 = none,
    felled: bool = false,
    from_left: bool = true,
    x: f32 = 0,
    ground: f32 = 0,
    bleeds: particle_kind.Bleed = .blood,
};
const mark_most = 12;
/// a mark is drawn this long
pub const mark_ticks = 48;
// ticks past the snap its look is gone
const jaw_ticks = 40;
// px a tick it runs, from so far before his feet, px it runs at most by level
const run_px = 7;
const run_start = 10;
const jaw_reaches = [3]f32{ 80, 94, 108 };
const jaw_hold = 24;
/// px either side of the jaw's middle, across the screen and up it, by level: what it bites
pub const jaw_halves = [3][2]f32{ .{ 14, 10 }, .{ 16, 12 }, .{ 18, 14 } };
// what stands in a held pool that opened on a spot is caught
const pool_half = [2]f32{ 10, 8 };
// px either side of his way a held pool spreads over
const pool_lane = 24;

// a pool the held palm sends: it spreads to a mob, sinks and holds it, or lies open for one
pub const Pool = struct {
    tick: u32 = 0,
    live: bool = false,
    mob: u8 = none,
    // the tick it took its mob
    caught: u32 = 0,
    // let go (or its mob fell): it closes from this tick on
    closing: bool = false,
    closed: u32 = 0,
    from: [2]f32 = .{ 0, 0 },
    at: [2]f32 = .{ 0, 0 },
};
const pool_most = 3;
/// ticks from the light's press to the palm down and the pool leaving it, on to the mob
pub const palm_down = 18;
pub const spread_ticks = 14;
const closing_ticks = 12;
const bite_every = 30;
const bite_hp = 5;
// ticks a point of mana holds what is caught
const mana_every = 12;
const hold_ticks = 3;

// the crescent torn off the stroke: its feet and shoulder at the throw, its stage's size and range
pub const Crescent = struct {
    tick: u32 = 0,
    live: bool = false,
    stage: u8 = 0,
    dir: SheetStrip.Dir = .right,
    feet: [2]f32 = .{ 0, 0 },
    // frames it flies before it falls apart, or broke on a wall
    ends: f32 = 0,
    damage: u16 = 0,
    struck: Mobs.Set = .empty,
    dummied: bool = false,
};
const crescent_most = 2;

pub const Stage = struct { size: f32, frames: f32, shards: u8, damage: u16, jars: combat.Weight };
pub const stages = [3]Stage{
    .{ .size = 0.75, .frames = 11, .shards = 5, .damage = 16, .jars = .light },
    .{ .size = 1, .frames = 18, .shards = 7, .damage = 24, .jars = .light },
    .{ .size = 1.3, .frames = 24, .shards = 9, .damage = 34, .jars = .heavy },
};
const crescent_poise = 4;
// px of its front that cut, and half its lane across his way (squashed flat from the side)
const crescent_depth = 14;
const crescent_push = fixed.sub(1.6);

const Torn = struct { tick: u32 = 0, live: bool = false, at: [2]f32 = .{ 0, 0 } };
const torn_ticks = 20;

// the abyss from the let go: where he sprang off, which way, how far the leap carries him
pub const Abyss = struct {
    tick: u32 = 0,
    live: bool = false,
    dir: SheetStrip.Dir = .right,
    feet: [2]f32 = .{ 0, 0 },
    from: @Vector(2, i32) = .{ 0, 0 },
    // px to the landing spot, shorter before a wall, water or the map's edge
    leap: f32 = 0,
};
const leap_px = 80;
/// ticks the hole he rose out of stays, healing
pub const abyss_ticks = 150;
/// the splash area: half its width and depth (px)
pub const splash = [2]f32{ 28, 18 };
const throw_speed = fixed.sub(3.2);
const clap_shake = 14;
const clap_impact = fight_hit.impact_ticks;
// px round him the focus leaves clear, and round the leap
const focus_wide = 42;
const focus_after = 6;
// px over the feet the focus stands
const focus_up = 14;

/// a respawn: nothing of a move left over (flags cleared, no copy of the whole)
pub fn reset(self: *Shadow, context: Context) void {
    self.still_focus(context.scene);
    for (&self.jaws) |*jaw| jaw.live = false;
    for (&self.pools) |*pool| pool.live = false;
    for (&self.crescents) |*crescent| crescent.live = false;
    for (&self.marks) |*struck| struck.live = false;
    self.abyss.live = false;
    self.torn.live = false;
    self.knelt = 0;
    self.charged = 0;
}

pub fn step(self: *Shadow, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    if (player.form != .vampire or player.mode == .morph) return self.reset(context);
    self.running(context);
    self.flying(context);
    self.leaping(context);
    if (self.widened and scene.juice.focus.strength == 0) self.still_focus(scene);
    const held = context.held == .shadow and player.mode == .attack;
    const motion: ?combat.Motion = if (held) player.spec().motion else null;
    self.kneeling(context, motion);
    self.charging(context, motion);
    if (!held) return;
    const own = player.spec().cast == .own;
    if (own and player.spec().motion == .jaws and player.mode_ticks == player.spec().windup) {
        self.send(scene);
    }
    if (player.spec().motion == .stroke) self.striking(scene);
    if (player.move == .finisher and player.mode_ticks == 0) self.dive(scene);
}

/// the riposte bites the opened mob with his own hand on it: the jaw at once, no run
pub fn cut(self: *Shadow, context: Context, blow: Blow) void {
    if (!blow.went_in) return;
    const scene = context.scene;
    const at = ground_of(scene.mobs, blow.mob);
    self.open_jaw(.{
        .tick = scene.tick,
        .live = true,
        .level = scene.player.gain + 1,
        .mob = blow.mob,
        .bit = true,
        .from = at,
        .at = at,
    });
    self.mark(scene, blow.mob, .jaw);
    wound(scene, blow.mob);
}

// ---- the jaws

fn open_jaw(self: *Shadow, jaw: Jaw) void {
    self.jaws[self.next_jaw] = jaw;
    self.next_jaw = (self.next_jaw + 1) % jaw_most;
}

/// his shadow leaves his feet along his way
fn send(self: *Shadow, scene: Scene) void {
    const from = feet_of(scene.player);
    self.open_jaw(.{
        .tick = scene.tick,
        .live = true,
        .level = scene.player.gain + 1,
        .dir = scene.player.dir,
        .running = true,
        .hp = combat.leveled(scene.player.spec().damage, scene.player.gain),
        .from = from,
        .at = from,
    });
    scene.play_at(.vamp_shadow_run, scene.player.feet_middle()[0]);
}

fn running(self: *Shadow, context: Context) void {
    const scene = context.scene;
    const mobs = scene.mobs;
    for (&self.jaws) |*jaw| {
        if (!jaw.live) continue;
        const age = scene.tick -% jaw.tick;
        if (jaw.running) {
            self.run_on(scene, jaw, age);
            continue;
        }
        if (age >= jaw.run + @as(u32, jaw_ticks)) {
            jaw.live = false;
            continue;
        }
        const follows = jaw.mob != none and mobs.alive(jaw.mob);
        if (follows and age <= jaw.run + @as(u32, jaw_hold)) jaw.at = ground_of(mobs, jaw.mob);
    }
}

// a step further: it snaps on the first foe its front meets, before a wall or at its reach's end
fn run_on(self: *Shadow, scene: Scene, jaw: *Jaw, age: u32) void {
    const half = jaw_halves[jaw.level - 1];
    const reached = jaw_reaches[jaw.level - 1];
    const front = @min(reached, run_start + run_px * @as(f32, @floatFromInt(age)));
    const next = on_way(jaw.dir, jaw.from, front);
    const blocked = walled(next);
    if (!blocked) jaw.at = next;
    const met = in_jaw(scene.mobs, jaw.at, half, jaw.from);
    const box = about(jaw.at, half);
    const at_dummy = fixed.overlaps(box, Dummy.body(game_overworld.built.dummy));
    if (met == null and !at_dummy and !blocked and front < reached) return;
    jaw.running = false;
    jaw.run = @intCast(age);
    scene.play_at(.vamp_shadow_jaw, fixed.from_float(jaw.at[0]));
    cut_objects(scene, box);
    const i = met orelse {
        if (at_dummy) {
            const dummy = Dummy.feet(game_overworld.built.dummy);
            const side: i8 = if (fixed.float_of(dummy[0]) < jaw.from[0]) -1 else 1;
            fight_hit.hit_dummy(scene, side, jaw.hp, .flown);
        }
        return;
    };
    jaw.mob = i;
    jaw.at = ground_of(scene.mobs, i);
    jaw.bit = true;
    bite(scene, i, jaw.hp, jaw_hold);
    self.mark(scene, i, .jaw);
}

// from below no shell turns it: the mob is torn out of its guard first, then bitten and held
fn bite(scene: Scene, i: u8, hp: u16, ticks: u16) void {
    const from = scene.player.feet_middle();
    scene.mobs.grab(i, scene.mobs.middle(i), ticks);
    _ = fight_hit.hit_mob(scene, i, .flown, hp, 1, from, .vamp_shadow_bite);
    scene.player.landed = true;
    wound(scene, i);
    scene.mobs.pin(i, ticks);
}

fn mark(self: *Shadow, scene: Scene, i: u8, kind: @FieldType(Mark, "kind")) void {
    const at = ground_of(scene.mobs, i);
    self.marks[self.next_mark] = .{
        .tick = scene.tick,
        .live = true,
        .kind = kind,
        .mob = i,
        .felled = !scene.mobs.alive(i),
        .from_left = feet_of(scene.player)[0] <= at[0],
        .x = at[0],
        .ground = at[1],
        .bleeds = scene.mobs.row(i).bleeds,
    };
    self.next_mark = (self.next_mark + 1) % mark_most;
}

fn wound(scene: Scene, i: usize) void {
    if (!scene.mobs.alive(i)) return;
    _ = scene.statuses.inflict(i, .wound, Status.max_for(scene.mobs.kind[i], .wound), 1);
}

// the mob standing within `half` px of `at`, the one nearest `from`
fn in_jaw(mobs: *const Mobs, at: [2]f32, half: [2]f32, from: [2]f32) ?u8 {
    var best: ?u8 = null;
    var best_far = std.math.floatMax(f32);
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const ground = ground_of(mobs, i);
        const off = [2]f32{ @abs(ground[0] - at[0]), @abs(ground[1] - at[1]) };
        const body = @as(f32, @floatFromInt(mobs.row(i).body[2])) / 2;
        if (off[0] > half[0] + body or off[1] > half[1]) continue;
        const far = distance(from, ground);
        if (far >= best_far) continue;
        best = @intCast(i);
        best_far = far;
    }
    return best;
}

// ---- the held palm

fn kneeling(self: *Shadow, context: Context, motion: ?combat.Motion) void {
    const scene = context.scene;
    const player = scene.player;
    const kneels = motion == .jaws_hold;
    if (!kneels) {
        const was = self.knelt;
        self.knelt = 0;
        if (was > 0) self.let_go(scene, was);
        return self.close_old(scene);
    }
    self.knelt = @intCast(player.mode_ticks);
    if (player.mode_ticks < palm_down) return;
    if (player.mode_ticks == palm_down) {
        scene.play_at(.vamp_shadow_sink, player.feet_middle()[0]);
    }
    self.close_old(scene);
    for (0..@as(usize, player.gain) + 1) |k| self.spread(scene, k);
    var holds = false;
    for (&self.pools, 0..) |*pool, k| {
        if (!pool.live or pool.closing) continue;
        self.holding(scene, pool, k);
        holds = holds or pool.mob != none and scene.tick -% pool.tick >= spread_ticks;
    }
    if (!holds or player.mode_ticks % mana_every != 0) return;
    if (scene.vitals.mana < health.in_parts(1)) {
        player.events.no_mana = true;
        self.knelt = 0;
        self.let_go(scene, player.mode_ticks);
        return;
    }
    scene.vitals.mana -= health.in_parts(1);
}

/// the palm lifts: every pool closes; past its spread the hold ends in its own move, never in
/// another bite
fn let_go(self: *Shadow, scene: Scene, was: u32) void {
    var held = false;
    for (&self.pools) |*pool| {
        if (!pool.live or pool.closing) continue;
        held = held or pool.mob != none;
        close(scene, pool);
    }
    if (held) scene.play_at(.vamp_shadow_free, scene.player.feet_middle()[0]);
    const player = scene.player;
    if (was >= palm_down and player.mode == .attack and player.fighter() == .shadow) {
        player.follow(.channeled);
    }
}

fn close(scene: Scene, pool: *Pool) void {
    pool.closing = true;
    pool.closed = scene.tick;
}

fn close_old(self: *Shadow, scene: Scene) void {
    for (&self.pools) |*pool| {
        if (!pool.live or !pool.closing) continue;
        if (scene.tick -% pool.closed >= closing_ticks) pool.live = false;
    }
}

// pool `k` leaves the palm for the nearest mob none of the others has; the first with no mob in
// reach opens on a spot
fn spread(self: *Shadow, scene: Scene, k: usize) void {
    const pool = &self.pools[k];
    if (pool.live) return;
    var taken: u32 = 0;
    for (self.pools) |other| {
        if (other.live and other.mob != none) taken |= @as(u32, 1) << @intCast(other.mob);
    }
    const from = feet_of(scene.player);
    const mob = self.nearest_ahead(scene, taken);
    if (mob == null and (k > 0 or taken != 0)) return;
    pool.* = .{
        .tick = scene.tick,
        .live = true,
        .mob = mob orelse none,
        .from = from,
        .at = if (mob) |i| ground_of(scene.mobs, i) else bare_spot(scene, from),
    };
}

fn holding(self: *Shadow, scene: Scene, pool: *Pool, k: usize) void {
    const mobs = scene.mobs;
    const age = scene.tick -% pool.tick;
    if (pool.mob == none) {
        if (age < spread_ticks) return;
        const i = in_jaw(mobs, pool.at, pool_half, pool.at) orelse return;
        for (self.pools) |other| if (other.live and other.mob == i) return;
        pool.mob = i;
        pool.tick = scene.tick -% spread_ticks;
    }
    const i = pool.mob;
    if (!mobs.alive(i)) return close(scene, pool);
    pool.at = ground_of(mobs, i);
    if (age < spread_ticks) return;
    if (age == spread_ticks or pool.caught == 0) {
        pool.caught = scene.tick;
        mobs.grab(i, mobs.middle(i), hold_ticks);
    }
    mobs.pin(i, hold_ticks);
    // the pools chew in turn, not all at once
    const chew = (scene.tick -% pool.caught + bite_every - k * 4) % bite_every;
    if (chew != 0) return;
    bite(scene, i, combat.leveled(bite_hp, scene.player.gain), hold_ticks);
    self.mark(scene, i, .chew);
}

// ---- the wings

/// the crescent's stage after `held` ticks: the second from the first level on, the third from
/// the second
pub fn stage_of(held: u32, gain: u2) u8 {
    if (gain > 0 and held >= fight_form_vampire_shadow.stages[1]) return 2;
    return @intFromBool(held >= fight_form_vampire_shadow.stages[0]);
}

/// whether the hold ends in the abyss: the third level and its mana there
pub fn may_dive(player: *const Player, mana: u32) bool {
    return player.gain >= 2 and mana >= health.in_parts(fight_form_vampire_shadow.abyss.mana);
}

fn charging(self: *Shadow, context: Context, motion: ?combat.Motion) void {
    const scene = context.scene;
    const player = scene.player;
    const unfurls = motion == .stroke and player.mode_ticks < fight_form_vampire_shadow.unfurled;
    if (self.torn.live and scene.tick -% self.torn.tick >= torn_ticks) self.torn.live = false;
    if (motion != .wings and !unfurls) {
        if (self.charged > rope_out and player.mode != .attack) {
            self.torn = .{ .tick = scene.tick, .live = true, .at = feet_of(player) };
        }
        self.charged = 0;
        return;
    }
    const held = player.mode_ticks;
    self.charged = @intCast(held);
    const x = player.feet_middle()[0];
    if (held == rope_out) scene.play_at(.vamp_shadow_unfurl, x);
    if (motion != .wings) return;
    const dives = may_dive(player, scene.vitals.mana);
    const last = stage_of(held - 1, player.gain);
    if (stage_of(held, player.gain) != last) {
        const pitch = stage_pitch * @as(i8, @intCast(last));
        scene.play_pitched(.vamp_shadow_stage, x, Mixer.full, pitch);
    }
    if (held % murmur_every == 0) scene.play_at(.vamp_shadow_murmur, x);
    if (!dives) return;
    if (held == fight_form_vampire_shadow.full) scene.play_at(.vamp_shadow_full, x);
    player.niche.taut = held >= fight_form_vampire_shadow.full;
    const from = fight_form_vampire_shadow.stages[1] - focus_lead;
    if (held < from) return;
    const share = @as(f32, @floatFromInt(held - from)) / (fight_form_vampire_shadow.full - from);
    self.dim(scene, feet_of(player), @min(1, share * share), 0);
}

const rope_out = 5;
const stage_pitch = 32;
const murmur_every = 36;
const focus_lead = 10;

fn striking(self: *Shadow, scene: Scene) void {
    const player = scene.player;
    const x = player.feet_middle()[0];
    const unfurled = fight_form_vampire_shadow.unfurled;
    if (player.mode_ticks < unfurled) return;
    const after = player.mode_ticks - unfurled;
    if (after == 2) scene.play_at(.vamp_shadow_crescent, x);
    if (after == fight_form_vampire_shadow.thrown_after) self.throw(scene);
    if (after == toss_after) scene.play_at(.vamp_shadow_toss, x);
    // the coat back on, a step cuts the setting of the collar short
    const steps = scene.held.contains(.left) or scene.held.contains(.right) or
        scene.held.contains(.up) or scene.held.contains(.down);
    if (after >= fight_form_vampire_shadow.worn_after + 2 and steps) player.set_mode(.idle);
}

const toss_after = 9;

fn throw(self: *Shadow, scene: Scene) void {
    const player = scene.player;
    const stage = stage_of(player.niche.held_ticks, player.gain);
    self.crescents[self.next_crescent] = .{
        .tick = scene.tick,
        .live = true,
        .stage = stage,
        .dir = player.dir,
        .feet = feet_of(player),
        .ends = stages[stage].frames,
        .damage = combat.leveled(stages[stage].damage, player.gain),
    };
    self.next_crescent = (self.next_crescent + 1) % crescent_most;
    scene.juice.shake = @max(scene.juice.shake, 2 + 2 * stage);
}

/// frames since the crescent was thrown
pub fn flown(tick: u32, crescent: *const Crescent) f32 {
    return @as(f32, @floatFromInt(tick -% crescent.tick)) / tick_frames;
}

fn flying(self: *Shadow, context: Context) void {
    const scene = context.scene;
    for (&self.crescents) |*crescent| {
        if (!crescent.live) continue;
        const age = flown(scene.tick, crescent);
        if (age >= crescent.ends + wings.apart_frames) crescent.live = false;
        if (age >= crescent.ends) continue;
        const stage = stages[crescent.stage];
        const front: f32 = @floatCast(wings.crescent_front(age) + wings.crescent_r * stage.size);
        const tip = on_way(crescent.dir, crescent.feet, front);
        if (walled(tip) or age + 0.5 >= crescent.ends) {
            crescent.ends = @min(crescent.ends, age + 0.5);
            scene.play_at(.vamp_shadow_apart, fixed.from_float(tip[0]));
        }
        self.cleave(context, crescent, tip, stage);
    }
}

// a wall it cannot pass (trees, houses, cliffs: what blocks sight), or off the map
fn walled(at: [2]f32) bool {
    const px = [2]i32{ @intFromFloat(@floor(at[0])), @intFromFloat(@floor(at[1])) };
    const size = [2]i32{ world_grid.w * tile, world_grid.h * tile };
    if (px[0] < 0 or px[1] < 0 or px[0] >= size[0] or px[1] >= size[1]) return true;
    return game_overworld.grids.cover.isSet(game_overworld.tile_index(px));
}

const tile = @import("engine:shader/layout.zig").tile_px;

// what its front meets this tick, each once: it passes through
fn cleave(
    self: *Shadow,
    context: Context,
    crescent: *Crescent,
    tip: [2]f32,
    stage: Stage,
) void {
    const scene = context.scene;
    const wide: f32 = @floatCast(wings.crescent_r * stage.size);
    const flat: f32 = @floatCast(wings.crescent_squash);
    const side = crescent.dir == .left or crescent.dir == .right;
    const middle = on_way(crescent.dir, tip, -crescent_depth / 2);
    const half = [2]f32{
        if (side) crescent_depth / 2 else wide, if (side) wide * flat else crescent_depth / 2,
    };
    // the blade flies at his shoulder's height, over the ground its lane lies on
    const lane = about(.{ middle[0], middle[1] - lane_up }, half);
    const from = fixed.from_floats(crescent.feet);
    var met = scene.mobs.meet(lane, .body, &crescent.struck);
    while (met.next()) |i| {
        const sound: recipe.Id = .vamp_shadow_cut;
        const hp = crescent.damage;
        const went_in = fight_hit.hit_mob(scene, i, .flown, hp, crescent_poise, from, sound);
        self.mark(scene, @intCast(i), .cut);
        if (!went_in) continue;
        scene.player.landed = true;
        if (crescent.struck.count() == 1) fight_hit.jar(scene, stage.jars);
        wound(scene, i);
        const push = crescent_push * (@as(i32, crescent.stage) + 1);
        const way = crescent.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
        context.knocks.hurl(scene, i, way, push, 0);
        scene.juice.shake = @max(scene.juice.shake, 3);
    }
    if (!crescent.dummied and fixed.overlaps(lane, Dummy.body(game_overworld.built.dummy))) {
        crescent.dummied = true;
        const push: i8 = if (crescent.feet[0] < tip[0]) 1 else -1;
        fight_hit.hit_dummy(scene, push, crescent.damage, .flown);
    }
    cut_objects(scene, lane);
}

const lane_up = 8;

// ---- the abyss

fn dive(self: *Shadow, scene: Scene) void {
    const player = scene.player;
    const from = player.feet_middle();
    const way = player.dir.way() * @as(@Vector(2, i32), @splat(leap_px * fixed.one));
    // how far he could walk that way: the leap goes no further
    const stood = player.pos;
    player.move_to(stood + way, scene.solid);
    const leap = fixed.float_of(fixed.distance(from, player.feet_middle()));
    player.pos = stood;
    self.abyss = .{
        .tick = scene.tick,
        .live = true,
        .dir = player.dir,
        .feet = feet_of(player),
        .from = player.pos,
        .leap = leap,
    };
    scene.play_at(.vamp_shadow_dive, from[0]);
}

/// the px ahead of his feet the abyss `leap`s to: into the ground, out of it (behind him before a
/// near wall, so the beast still has an arc to fly)
pub fn holes(leap: f32) [2]f32 {
    const burst = @min(burst_px, leap - arc_least);
    return .{ @max(under_px * 0.5, @min(under_px, burst)), burst };
}

const under_px = 18;
const burst_px = 22;
const arc_least = 34;

fn leaping(self: *Shadow, context: Context) void {
    const abyss = &self.abyss;
    if (!abyss.live) return;
    const scene = context.scene;
    const player = scene.player;
    const age = scene.tick -% abyss.tick;
    if (age >= abyss_ticks) {
        abyss.live = false;
        return;
    }
    const own = player.mode == .attack and player.move == .finisher;
    const at = fight_form_vampire_shadow.abyss;
    if (!own) {
        // cut before the beast came down (only a warp can): nothing lands
        if (age < at.clap) abyss.live = false;
        return;
    }
    player.niche.gone = age >= at.dive and age < at.stood;
    const spot = on_way(abyss.dir, abyss.feet, abyss.leap);
    const x = fixed.from_float(spot[0]);
    if (age > at.burst and age <= at.rise) {
        const share = @as(f32, @floatFromInt(age - at.burst)) / (at.rise - at.burst);
        const along = fixed.from_float(abyss.leap * share);
        const to = abyss.from + abyss.dir.way() * @as(@Vector(2, i32), @splat(along));
        player.move_to(to, scene.solid);
    }
    switch (age) {
        at.under => scene.juice.shake = @max(scene.juice.shake, 4),
        at.burst => {
            scene.play_at(.vamp_shadow_leap, player.feet_middle()[0]);
            scene.juice.shake = @max(scene.juice.shake, 6);
        },
        at.clap => {
            scene.play_at(.vamp_shadow_clap, x);
            self.clap(context, spot);
        },
        at.rise => scene.play_at(.vamp_shadow_rise, x),
        else => {},
    }
    const wide = std.math.clamp(@as(f32, @floatFromInt(age -| at.burst)) / 12, 0, 1);
    if (age < at.stood + focus_after) self.dim(scene, self.followed(age), 1, wide);
}

/// what the focus stands round `age` ticks into the abyss: him, the dart, the fin, the beast, him
fn followed(self: *const Shadow, age: u32) [2]f32 {
    const abyss = &self.abyss;
    const at = fight_form_vampire_shadow.abyss;
    const under, const burst = holes(abyss.leap);
    if (age < at.dive) return abyss.feet;
    const now: f32 = @floatFromInt(age);
    const dived = @min(1, (now - at.dive) / (at.under - at.dive));
    const swum = std.math.clamp((now - at.under) / (at.burst - at.under), 0, 1);
    const flown_share = std.math.clamp((now - at.burst) / 16, 0, 1);
    const ahead = under * dived + (burst - under) * swum + (abyss.leap - burst) * flown_share;
    return on_way(abyss.dir, abyss.feet, ahead);
}

/// the beast slaps down: everything in the splash area once, thrown out of its middle
fn clap(self: *Shadow, context: Context, spot: [2]f32) void {
    const scene = context.scene;
    const move_spec = scene.player.spec();
    const damage = combat.leveled(move_spec.damage, scene.player.gain);
    const middle = fixed.from_floats(spot);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !in_splash(ground_of(scene.mobs, i), spot)) continue;
        _ = fight_hit.hit_mob(scene, i, .heavy, damage, move_spec.poise, middle, .vamp_shadow_slap);
        self.mark(scene, @intCast(i), .slap);
        const out = scene.mobs.middle(i) - middle;
        const way = fixed.unit_or(.{ out[0], 0 }, scene.player.dir.way() * unit);
        context.knocks.hurl(scene, i, way, throw_speed, damage / 4);
    }
    const dummy = Dummy.feet(game_overworld.built.dummy);
    const at = fixed.to_float(dummy);
    if (in_splash(at, spot)) {
        fight_hit.hit_dummy(scene, if (at[0] > spot[0]) 1 else -1, damage, .heavy);
    }
    cut_objects(scene, about(spot, splash));
    scene.juice.shake = @max(scene.juice.shake, clap_shake);
    scene.juice.impact = @max(scene.juice.impact, clap_impact);
}

const unit: @Vector(2, i32) = @splat(fixed.one);

fn in_splash(at: [2]f32, spot: [2]f32) bool {
    const off = [2]f32{ (at[0] - spot[0]) / splash[0], (at[1] - spot[1]) / splash[1] };
    return off[0] * off[0] + off[1] * off[1] <= 1;
}

// ---- shared

fn dim(self: *Shadow, scene: Scene, at: [2]f32, strength: f32, wide: f32) void {
    const focus = &scene.juice.focus;
    const alone = (Focus{}).clear;
    focus.clear = alone + (focus_wide - alone) * wide;
    focus.hold(.night, .{ at[0], at[1] - focus_up }, strength);
    self.widened = true;
}

fn still_focus(self: *Shadow, scene: Scene) void {
    if (!self.widened) return;
    scene.juice.focus.clear = (Focus{}).clear;
    self.widened = false;
}

/// the nearest live mob on the side he faces, in reach and in sight, `taken` ones left out
fn nearest_ahead(_: *const Shadow, scene: Scene, taken: u32) ?u8 {
    const mobs = scene.mobs;
    const from = scene.player.feet_middle();
    var best: ?u8 = null;
    var best_far: f32 = reach;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or taken >> @intCast(i) & 1 != 0) continue;
        const to = mobs.feet(i);
        const off = fixed.to_float(to - from);
        const forward, const across = switch (scene.player.dir) {
            .right => .{ off[0], @abs(off[1]) },
            .left => .{ -off[0], @abs(off[1]) },
            .down => .{ off[1], @abs(off[0]) },
            .up => .{ -off[1], @abs(off[0]) },
        };
        // the lane before him, narrower right beside him: it spreads ahead, it seeks nobody
        if (forward < 0 or across > @min(forward + 12, pool_lane)) continue;
        const far = @sqrt(off[0] * off[0] + off[1] * off[1]);
        if (far >= best_far) continue;
        const cover = &game_overworld.grids.cover;
        if (!world_grid.Sight.clear(cover, fixed.px(from), fixed.px(to))) continue;
        best = @intCast(i);
        best_far = far;
    }
    return best;
}

// with no mob: a spot ahead, short of a wall
fn bare_spot(scene: Scene, from: [2]f32) [2]f32 {
    var far: f32 = bare_reach;
    while (far > tile and walled(on_way(scene.player.dir, from, far))) far -= tile / 2;
    return on_way(scene.player.dir, from, far);
}

/// the ground under him: his feet's middle, the px his soles stand on
pub fn feet_of(player: *const Player) [2]f32 {
    const at = fixed.px_float(player.feet_middle());
    return .{ at[0], at[1] + sole };
}

const sole = 2;

/// the ground a mob stands on under its middle
pub fn ground_of(mobs: *const Mobs, i: usize) [2]f32 {
    return .{ fixed.float_of(mobs.middle(i)[0]), fixed.float_of(mobs.foot_y(i)) };
}

pub fn on_way(dir: SheetStrip.Dir, from: [2]f32, far: f32) [2]f32 {
    const way = dir.way();
    return .{
        from[0] + far * @as(f32, @floatFromInt(way[0])),
        from[1] + far * @as(f32, @floatFromInt(way[1])),
    };
}

fn distance(a: [2]f32, b: [2]f32) f32 {
    const off = [2]f32{ a[0] - b[0], a[1] - b[1] };
    return @sqrt(off[0] * off[0] + off[1] * off[1]);
}

fn about(at: [2]f32, half: [2]f32) [4]i32 {
    return .{
        @intFromFloat(@round(at[0] - half[0])),
        @intFromFloat(@round(at[1] - half[1])),
        @intFromFloat(@round(2 * half[0])),
        @intFromFloat(@round(2 * half[1])),
    };
}

fn cut_objects(scene: Scene, box: [4]i32) void {
    const built = &game_overworld.built;
    for (built.obj_pos, built.obj_kind, 0..) |spot, kind, i| {
        if (kind == .rock or scene.progress.gone.isSet(i)) continue;
        if (fixed.overlaps(box, fight_hit.object_box(spot))) _ = fight_hit.hit_object(scene, i);
    }
}
