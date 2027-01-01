//! Turned Under in the run: the plough that trails him, whom it turns under, the wheat's burst

const Plough = @This();

// it was on his rope since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
/// it lies where he is
held: bool = false,
share: Share = .{},
/// the way he looked on the last tick
dir: SheetStrip.Dir = .down,
does: Does = .follows,
/// ticks it has done so
ticks: u16 = 0,
/// where it began: along its way, across it
from: [2]f64 = .{ 0, 0 },
/// where its furrow will end, along it
ends: f64 = 0,
/// how far open its ribs are as it comes out of the ground
live: f64 = 0,
/// the furrow it tears now
opened: ?u8 = null,
fields: Fields = .{},
/// whom this blow of it has turned under
met: Mobs.Set = .empty,
met_dummy: bool = false,
tosses: Tosses = .{},
/// stacks of the stun who is thrown up gets as he comes down
stuns: [entity_mob.max]u3 = @splat(0),
din: PloughDin = .{},

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const foe = @import("foe.zig");
const fresh = @import("fresh.zig");
const Beat = @import("Beat.zig");
const Context = @import("Context.zig");
const Tosses = @import("Tosses.zig");
pub const Share = @import("Plough/Share.zig");
pub const Fields = @import("Plough/Fields.zig");
const PloughDin = @import("Plough/Din.zig");
const Player = @import("../../Player.zig");
const Scene = @import("../Scene.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Dummy = @import("../../entity/Dummy.zig");
const Status = @import("../../entity/Status.zig");
const entity_mob = @import("../../entity/mob.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_zombie_plough = @import("../../fight/form/zombie/plough.zig");
const player_form_zombie_plough = @import("../../player/form/zombie/plough.zig");
const number = @import("../../art/base/number.zig");
const ploughshare = @import("../../art/form/zombie/ploughshare.zig");
const fight_hit = @import("../fight/hit.zig");
const game_overworld = @import("../../overworld.zig");
const world_grid = @import("../../world/grid.zig");
const opposite = @import("../../player/form/zombie/candelabra.zig").opposite;

const own_fight = fight_form_zombie_plough;

/// what moves it, else it slides after him
const Does = enum { follows, leaps, drags, rises, hauls, falls_back };

/// px he is torn away at most before it lies anew behind him
const jumps_px = 130;
/// px ahead of its share and behind it who stands there is turned under
const share_px = 7;

pub fn reset(self: *Plough, context: Context) void {
    if (!self.awake) return;
    fresh.put(&self.beat);
    for (&self.fields.all) |*field| field.live = false;
    self.tosses.clear();
    self.stuns = @splat(0);
    self.put_away();
    self.awake = false;
    context.scene.player.zombie.plough = .{};
}

pub fn step(self: *Plough, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .zombie and context.held == .plough;
    if (!self.awake and !his) return;
    self.awake = true;
    self.fields.step(scene.tick);
    self.withers(scene);
    self.shoots(context);
    self.holds(scene);
    self.sheds(scene);
    self.come_down(scene);
    const news = self.beat.step(player, his);
    if (!his) return self.put_away();
    self.takes_up(scene);
    if (news.ended) |move| self.ended(scene, move);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(scene, span.move, @intCast(tick));
        PloughDin.moves(scene, span.move, @intCast(tick), self.fields.any_bare());
    };
    self.goes(context);
    self.din.step(scene, self.does == .drags);
    self.breathes(scene);
    if (scene.tick % 2 == 0) {
        const told = player_form_zombie_plough.told(player);
        self.share.frames(feet_of(player), .{ told.at[0], 0, -told.at[1] });
    }
}

fn put_away(self: *Plough) void {
    if (!self.held) return;
    self.held = false;
    self.din = .{};
    self.does = .follows;
    self.opened = null;
    self.share.round = null;
    self.share.traces = 0;
    self.fields.lets_be();
}

fn gain_of(player: *const Player) u2 {
    return player_form_zombie_plough.level_of(player) - 1;
}

fn feet_of(player: *const Player) [2]f64 {
    const at = fixed.to_float(player.feet_middle());
    return .{ at[0], at[1] };
}

fn narrow(at: [2]f64) @Vector(2, i32) {
    return fixed.from_floats(.{ @floatCast(at[0]), @floatCast(at[1]) });
}

fn is_upright(dir: SheetStrip.Dir) bool {
    return dir == .up or dir == .down;
}

// 1 or -1: the way he looks, along the furrow
fn way_of(dir: SheetStrip.Dir) f64 {
    return if (dir == .right or dir == .down) 1 else -1;
}

// it is in his hands from this tick on, or he was torn away from it, or he turned round
fn takes_up(self: *Plough, scene: Scene) void {
    const player = scene.player;
    const him = feet_of(player);
    const level = player_form_zombie_plough.level_of(player);
    const own = &player.zombie.plough;
    own.since_turned +|= 1;
    const torn = self.share.far_from(him) > jumps_px;
    if (!self.held or torn or self.share.lies.level != level) {
        self.put_away();
        self.held = true;
        self.dir = player.dir;
        self.share.put(level, him, player.dir);
        return;
    }
    if (player.dir == self.dir) return;
    const whole = player.dir == opposite(self.dir);
    self.dir = player.dir;
    if (!whole or player.mode == .attack) return;
    self.begins(.follows);
    own.since_turned = 0;
    self.share.heaves(him, player.dir, player_form_zombie_plough.turn_ticks);
}

fn begins(self: *Plough, does: Does) void {
    self.does = does;
    self.ticks = 0;
}

fn acts(self: *Plough, scene: Scene, move: combat.Move, tick: u32) void {
    const player = scene.player;
    const gain = gain_of(player);
    switch (own_fight.act_of(move) orelse return) {
        .tears => {
            if (tick == 0) self.is_drawn_taut(player);
            if (tick == own_fight.leaps_at) self.tears_open(scene, .leaps);
        },
        .pulls => if (tick == own_fight.drags_from) self.tears_open(scene, .drags),
        .lets_go => {},
        .stamps => if (tick == own_fight.stamps_at) self.stamps(scene, 0),
        .hauls => {
            if (tick == 0) self.begins(.hauls);
            const whole: f64 = @floatFromInt(own_fight.stages[gain]);
            const gone = @as(f64, @floatFromInt(tick + 1)) / own_fight.stage_ticks;
            const press = @min(whole, gone);
            self.live = press / whole;
            self.fields.presses(scene.tick, @floatCast(press));
            const reaches = (tick + 1) % own_fight.stage_ticks == 0 and gone <= whole;
            if (reaches) scene.juice.shake = @max(scene.juice.shake, 2);
            self.rattles(scene, tick);
        },
        .bursts => if (tick == own_fight.bursts_at) {
            const held = own_fight.stage(player.niche.held_ticks, gain);
            self.stamps(scene, held);
            self.begins(.falls_back);
        },
    }
}

fn is_drawn_taut(self: *Plough, player: *const Player) void {
    if (self.does == .leaps or self.does == .drags) return;
    self.begins(.follows);
    self.share.straightens(feet_of(player), player.dir, own_fight.taut_ticks);
}

// the share bites: from here on it tears a furrow, up to him or as long as he goes
fn tears_open(self: *Plough, scene: Scene, does: Does) void {
    const player = scene.player;
    const upright = is_upright(player.dir);
    self.begins(does);
    self.share.round = null;
    self.from = Fields.along_across(upright, self.share.at);
    self.opened = self.fields.opens(.{
        .tick = scene.tick,
        .level = self.share.lies.level,
        .upright = upright,
        .at = self.from,
        .way = way_of(player.dir),
    });
    self.met = .empty;
    self.met_dummy = false;
    self.live = if (does == .leaps) 1 else 0.8;
    if (does == .leaps) PloughDin.tears(scene);
}

fn goes(self: *Plough, context: Context) void {
    const scene = context.scene;
    const him = feet_of(scene.player);
    const lies = &self.share.lies;
    const ticks: f64 = @floatFromInt(self.ticks);
    self.ticks +|= 1;
    lies.live = self.live;
    switch (self.does) {
        .follows => {
            lies.live = 0;
            if (!self.share.steps_round(him)) return self.share.follows(him, scene.solid);
            lies.pitch = ploughshare.slides;
            lies.sunk = 0;
            if (scene.tick % 6 != 0) return;
            scene.parts.burst(.dust, narrow(self.share.at), 1, 2, 0.8, 0.3);
        },
        .leaps => self.leaps(context),
        .drags => self.drags(context),
        .rises, .falls_back => {
            const gone = (ticks + 1) / own_fight.rises;
            lies.lift = 0;
            lies.live = self.live * (1 - gone);
            if (self.does == .rises) {
                lies.sunk = 2 * (1 - gone);
                lies.pitch = number.mix(-4, ploughshare.slides, gone);
            } else lies.pitch = ploughshare.slides * gone;
            if (self.ticks >= own_fight.rises) self.begins(.follows);
        },
        .hauls => lies.pitch = ploughshare.slides + 30 * self.live,
    }
}

fn along_of(player: *const Player) [2]f64 {
    return Fields.along_across(is_upright(player.dir), feet_of(player));
}

// the whole rope in a third of a second, up to him, and under who stands between
fn leaps(self: *Plough, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gone = @as(f64, @floatFromInt(self.ticks)) / own_fight.leap_ticks;
    const eased = gone * gone * (3 - 2 * gone);
    const way = way_of(player.dir);
    const him = along_of(player);
    const down: f64 = if (is_upright(player.dir)) ploughshare.slant else 1;
    const left = player_form_zombie_plough.left_to_go(player) / down;
    const gap: f64 = switch (player.dir) {
        .right, .left => own_fight.gap.across,
        .down => own_fight.gap.down,
        .up => own_fight.gap.up,
    };
    const goal = him[0] + way * (left - gap);
    self.ends = goal;
    const lies = &self.share.lies;
    lies.sunk = 2;
    lies.pitch = -4;
    lies.lift = 3 * trig.sin(eased * std.math.pi);
    self.share.streaks = 3;
    self.cuts(context, .{
        number.mix(self.from[0], goal, eased),
        number.mix(self.from[1], him[1], eased),
    });
    if (self.ticks < own_fight.leap_ticks) return;
    lies.lift = 0;
    const level: u8 = lies.level;
    scene.juice.shake = @max(scene.juice.shake, 2 + level);
    scene.parts.burst(.dust, narrow(self.share.at), 1, 6, 1.2, 0.4);
    PloughDin.stops(scene);
    self.opened = null;
    self.begins(.rises);
}

// it gains on him till it is close, then stays as far behind
fn drags(self: *Plough, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = gain_of(player);
    const way = way_of(player.dir);
    const him = along_of(player);
    const catches = own_fight.catches_up[gain];
    const ticks: f64 = @floatFromInt(self.ticks);
    const went = @min(catches, ticks * own_fight.drags_px * own_fight.pace[gain]);
    const share = went / catches;
    const gap: f64 = switch (player.dir) {
        .right, .left => own_fight.drag_gap,
        .down => own_fight.gap.down - 2,
        .up => own_fight.gap.up - 2,
    };
    // what it lay behind him as he began: his way since then is `went`
    const was = Share.behind_px;
    const closes = share * (0.9 + 0.1 * share);
    const behind = was + went - (catches - gap + was) * closes;
    // it goes on past whom it meets
    self.ends = him[0];
    const lies = &self.share.lies;
    lies.sunk = 2;
    lies.lift = 0;
    lies.pitch = -4 + 1.6 * trig.sin(ticks * 0.35);
    self.cuts(context, .{
        him[0] - way * behind,
        number.mix(self.from[1], him[1], @min(1, share * 1.4)),
    });
    if (self.ticks % 14 == 1) {
        scene.parts.burst(.dust, player.feet_middle(), 1, 3, 0.9, 0.3);
        scene.juice.shake = @max(scene.juice.shake, 1);
    }
}

fn tears_at(scene: Scene, at: [2]f64) bool {
    const spot = narrow(at);
    const ground = fixed.px(spot);
    if (scene.wetness.is_water(ground)) return false;
    if (game_overworld.grids.surface[game_overworld.tile_index(ground)] == .wood) return false;
    return world_grid.Tiles.first_solid_in(scene.solid, fixed.box_about(spot, @splat(2))) == null;
}

// the share through the ground to there: never back along its way
fn cuts(self: *Plough, context: Context, to: [2]f64) void {
    const scene = context.scene;
    const player = scene.player;
    const upright = is_upright(player.dir);
    const way = way_of(player.dir);
    const was = Fields.along_across(upright, self.share.at);
    const goal = [2]f64{ if ((to[0] - was[0]) * way < 0) was[0] else to[0], to[1] };
    const nth = self.opened orelse return;
    const field = &self.fields.all[nth];
    self.share.lies.yaw = Share.angle_of(player.dir);
    self.share.goes(field.world(goal[0], goal[1]));
    if (!field.cut(scene.tick, goal, scene, tears_at)) {
        // it is full: the next one goes on from there
        self.opened = self.fields.opens(.{
            .tick = scene.tick,
            .level = field.level,
            .upright = upright,
            .at = goal,
            .way = way,
        });
    }
    self.throws_earth(scene, @abs(goal[0] - was[0]));
    self.turns_under(context, .{
        .upright = upright,
        .least = @min(was[0], goal[0]) - share_px,
        .most = @max(was[0], goal[0]) + share_px,
        .across = goal[1],
        .wide = own_fight.turns_under[self.share.lies.level - 1],
    });
}

fn throws_earth(self: *const Plough, scene: Scene, far: f64) void {
    if (far < 0.3 or !tears_at(scene, self.share.at)) return;
    const at = narrow(self.share.at);
    const hard: f32 = @floatCast(far);
    const quick = far > 1.5;
    if (quick or scene.parts.chance(3)) scene.parts.burst(.clod, at, 1, 1, 0.8 + hard / 5, 1.2);
    if (quick or scene.parts.chance(4)) scene.parts.burst(.straw, at, 2, 1, 0.9, 1.2);
    if (self.share.lies.level > 1 and self.ticks % 10 == 0) {
        scene.parts.burst(.dust, at, 2, 2, 0.6, 0.5);
    }
}

const Lane = struct {
    upright: bool,
    least: f64,
    most: f64,
    across: f64,
    wide: f64,

    fn meets(lane: Lane, ground: [2]f32) bool {
        const at = Fields.along_across(lane.upright, .{ ground[0], ground[1] });
        return at[0] >= lane.least and at[0] <= lane.most and
            @abs(at[1] - lane.across) <= lane.wide;
    }
};

// the share under a foe's feet: a small blow, he stumbles into the bare furrow and climbs out
fn turns_under(self: *Plough, context: Context, lane: Lane) void {
    const scene = context.scene;
    const harm = own_fight.tear_damage(gain_of(scene.player));
    fight_hit.hit_objects_where(scene, .light, lane, Lane.meets);
    const dummy = fixed.to_float(Dummy.feet(game_overworld.built.dummy));
    if (!self.met_dummy and lane.meets(dummy)) {
        self.met_dummy = true;
        fight_hit.hit_dummy(scene, if (dummy[0] < self.share.at[0]) -1 else 1, harm, .light);
        self.din.hits(scene);
    }
    const from = narrow(self.share.at);
    for (0..scene.mobs.n) |i| {
        if (self.met.isSet(i) or !scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        const its: [2]f32 = fixed.to_float(scene.mobs.feet(i));
        if (!lane.meets(its)) continue;
        self.met.set(i);
        if (!fight_hit.hit_mob(scene, i, .light, harm, 1, from, null)) continue;
        self.din.hits(scene);
        if (!scene.mobs.alive(i) or !foe.light(scene.mobs, i)) continue;
        self.stumbles(context, @intCast(i), its);
    }
}

fn stumbles(self: *Plough, context: Context, i: u8, its: [2]f32) void {
    // a stun that waited for him to land is not this one's
    self.stuns[i] = 0;
    const field = &self.fields.all[self.opened orelse return];
    const in = field.way_in(.{ its[0], its[1] });
    // a step on, never onto its very end, where no wheat grows
    const way_on = way_of(context.scene.player.dir);
    const at = field.inside(.{ its[0], its[1] })[0];
    const rim = 7;
    const left = (self.ends - at) * way_on - rim;
    const past = (at - self.from[0]) * way_on - rim;
    const on = way_on * @max(@min(5, left), -past);
    const upright = field.upright;
    const way = [2]f64{
        in[0] + if (upright) 0 else on,
        in[1] + if (upright) on * ploughshare.slant else 0,
    };
    self.tosses.fling(context, i, .{
        .way = fixed.unit_or(narrow(way), .{ fixed.one, 0 }),
        .px = @floatCast(trig.hypot(way[0], way[1])),
        .up = 5,
        .ticks = 14,
        .lies = own_fight.lies,
    });
}

// his heel or his fists go down, and it runs out of every bare furrow away from him
fn stamps(self: *Plough, scene: Scene, held: u2) void {
    const player = scene.player;
    const way = player.dir.way();
    const ahead: f64 = if (held == 0) -9 else 8;
    const him = feet_of(player);
    const at = narrow(.{
        him[0] + ahead * @as(f64, @floatFromInt(way[0])),
        him[1] + ahead * ploughshare.slant * @as(f64, @floatFromInt(way[1])),
    });
    scene.parts.burst(.clod, at, 1, 4 + 2 * @as(usize, held), 1.2, 1.2);
    scene.parts.burst(.dust, at, 1, 7, 1.3, 0.4);
    const any = self.fields.sprouts(scene.tick, him, held);
    if (held == 0) self.din.stamps(scene, any) else PloughDin.bursts(scene, any);
    const bursts: u8 = if (held > 0) 5 + @as(u8, held) else 3;
    const shakes = if (any) bursts else 1;
    scene.juice.shake = @max(scene.juice.shake, shakes);
}

// held: the earth of every bare furrow swells and rattles
fn rattles(self: *const Plough, scene: Scene, tick: u32) void {
    if (tick % 4 != 0) return;
    const hard: f32 = @floatFromInt(@min(tick / own_fight.stage_ticks, 2));
    for (&self.fields.all) |*field| {
        if (!field.bare()) continue;
        const along = scene.parts.range(@floatFromInt(field.from), @floatFromInt(field.to));
        if (field.is_whole(field.nearest(along))) continue;
        const at = narrow(field.world(along, field.across_at(along)));
        scene.parts.burst(.clod, at, 1, 1, 0.5 + 0.2 * hard, 0.8 + 0.4 * hard);
        if (hard > 0) scene.parts.burst(.straw, at, 2, 1, 0.5, 1 + 0.3 * hard);
    }
}

// the wheat comes up under whom it meets: this is the blow
fn shoots(self: *Plough, context: Context) void {
    const scene = context.scene;
    for (&self.fields.all) |*field| {
        if (!field.live or field.dies != null) continue;
        const wave = field.wave(scene.tick) orelse continue;
        const wheat = field.wheat.?;
        const held: f64 = @floatFromInt(wheat.held);
        self.sprays(scene, field, wave);
        const front: Front = .{
            .field = field,
            .tick = scene.tick,
            .reach = .{ 2.5 + 4 * held, 6 + 4 * held },
        };
        const harm = own_fight.wheat_damage(field.level - 1, wheat.held);
        const weight: combat.Weight = if (wheat.held > 1) .big else .heavy;
        fight_hit.hit_objects_where(scene, weight, front, Front.meets);
        const dummy = fixed.to_float(Dummy.feet(game_overworld.built.dummy));
        if (!field.met_dummy and front.meets(dummy)) {
            field.met_dummy = true;
            const side: i8 = if (dummy[0] < feet_of(scene.player)[0]) -1 else 1;
            fight_hit.hit_dummy(scene, side, harm, weight);
        }
        for (0..scene.mobs.n) |i| {
            if (field.met.isSet(i) or !scene.mobs.alive(i)) continue;
            // who just stumbles into it is met as well
            const high = 6;
            if (self.tosses.height(i, scene.tick) > high or scene.mobs.aloft(i)) continue;
            if (!front.meets(fixed.to_float(scene.mobs.feet(i)))) continue;
            field.met.set(i);
            self.throws_up(context, field, @intCast(i), .{ .harm = harm, .weight = weight });
        }
    }
}

const Front = struct {
    field: *const Fields.Field,
    tick: u32,
    reach: [2]f64,

    fn meets(front: Front, ground: [2]f32) bool {
        return front.field.shoots_under(front.tick, .{ ground[0], ground[1] }, front.reach);
    }
};

const Struck = struct { harm: u16, weight: combat.Weight };

fn throws_up(self: *Plough, context: Context, field: *const Fields.Field, i: u8, how: Struck) void {
    const scene = context.scene;
    const held = field.wheat.?.held;
    const its: [2]f32 = fixed.to_float(scene.mobs.feet(i));
    const from = narrow(field.world(field.wheat.?.from, field.across_at(field.wheat.?.from)));
    const feet = scene.mobs.feet(i);
    scene.parts.burst(.straw, feet, 6, 6 + 2 * @as(usize, held), 1.6, 1.8);
    scene.parts.burst(.clod, feet, 2, 4 + @as(usize, held), 1.2, 1.6);
    const poise = 4 + 2 * @as(u8, held);
    if (!fight_hit.hit_mob(scene, i, how.weight, how.harm, poise, from, null)) return;
    if (!scene.mobs.alive(i)) return;
    const stacks = own_fight.stacks[field.level - 1];
    const stays = !foe.light(scene.mobs, i) or foe.slips(scene.mobs, i);
    if (stays) return stands_stunned(scene, i, stacks);
    self.stuns[i] = stacks;
    const in = field.way_in(.{ its[0], its[1] });
    const beside = trig.hypot(in[0], in[1]);
    // who stands on its rim is blown out of it, who stands in it goes straight up
    const out: f64 = if (beside > 4) -1 else 1;
    const more: f32 = @floatFromInt(held);
    self.tosses.fling(context, i, .{
        .way = fixed.unit_or(narrow(.{ in[0] * out, in[1] * out }), .{ fixed.one, 0 }),
        .px = if (beside > 4) 10 + 4 * more else @floatCast(beside),
        .up = 18 + 3 * @as(f32, @floatFromInt(field.level)) + 9 * more,
        .ticks = 24 + 4 * @as(u16, held),
        .lies = null,
        .turns = if (held > 1) .quick else .plain,
    });
}

fn stands_stunned(scene: Scene, i: usize, stacks: u3) void {
    const most = Status.max_for(scene.mobs.kind[i], .stun);
    _ = scene.statuses.stun(.mob(i), most, stacks);
}

fn come_down(self: *Plough, scene: Scene) void {
    var landed = self.tosses.step(scene).iterator(.{});
    while (landed.next()) |i| {
        const at = scene.mobs.feet(i);
        scene.parts.burst(.clod, at, 1, 3, 1, 1);
        scene.parts.burst(.dust, at, 1, 3, 0.9, 0.3);
        if (self.stuns[i] == 0) continue;
        stands_stunned(scene, i, self.stuns[i]);
        self.stuns[i] = 0;
    }
}

// who walks into the standing wheat is held as well, once by each field
fn holds(self: *Plough, scene: Scene) void {
    for (&self.fields.all) |*field| {
        if (!field.live or field.wheat == null) continue;
        for (0..scene.mobs.n) |i| {
            if (field.met.isSet(i) or !scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
            const its: [2]f32 = fixed.to_float(scene.mobs.feet(i));
            if (!field.holds(scene.tick, .{ its[0], its[1] })) continue;
            field.met.set(i);
            stands_stunned(scene, i, own_fight.stacks[field.level - 1]);
            self.din.takes(scene, its);
            scene.parts.burst(.straw, scene.mobs.feet(i), 5, 4, 1, 1.2);
        }
    }
}

// one that stood its time falls together, dry as it is
fn withers(self: *const Plough, scene: Scene) void {
    for (&self.fields.all) |*field| {
        if (!field.live or field.wheat == null or field.dies != scene.tick) continue;
        const along = @as(f64, @floatFromInt(field.from + field.to)) / 2;
        const at = field.world(along, field.across_at(along));
        PloughDin.withers(scene, .{ @floatCast(at[0]), @floatCast(at[1]) });
    }
}

// few and wide: the wheat is what one sees, not its dust
fn sprays(_: *const Plough, scene: Scene, field: *const Fields.Field, wave: [2]f64) void {
    const wheat = field.wheat.?;
    const held: usize = wheat.held;
    const hard: f32 = @floatFromInt(held);
    const apart: f64 = if (field.level < 3) 5 else 13;
    for ([_]f64{ 1, -1 }) |way| {
        const first = @ceil(wave[0] / apart);
        if (first * apart > wave[1]) continue;
        const along = wheat.from + way * first * apart;
        if (along < @as(f64, @floatFromInt(field.from))) continue;
        if (along > @as(f64, @floatFromInt(field.to))) continue;
        if (field.is_whole(field.nearest(along))) continue;
        const at = narrow(field.world(along, field.across_at(along)));
        scene.parts.burst(.clod, at, 2, 2 + held / 2, 0.8 + 0.3 * hard, 1.4 + 0.4 * hard);
        const ears = 2 + @as(usize, @intFromBool(held > 1));
        scene.parts.burst(.straw, at, 6, ears, 0.6 + 0.3 * hard, 1.6 + 0.4 * hard);
        if (held > 0) scene.parts.burst(.dust, at, 2, 1, 0.8, 0.6);
    }
    scene.juice.shake = @max(scene.juice.shake, 2 + 2 * @as(u8, wheat.held));
}

// the standing wheat by itself: chaff falls off the second one, embers climb out of the third
fn sheds(self: *const Plough, scene: Scene) void {
    for (&self.fields.all) |*field| {
        if (!field.live or field.wheat == null or field.dies != null) continue;
        const due = switch (field.level) {
            0, 1 => false,
            2 => scene.tick % 18 == 0,
            3 => scene.tick % 12 == 0,
        };
        if (!due) continue;
        const along = scene.parts.range(@floatFromInt(field.from), @floatFromInt(field.to));
        const stood = 40;
        const whole = field.is_whole(field.nearest(along));
        if (whole or field.age(along, scene.tick) <= stood) continue;
        const at = narrow(field.world(along, field.across_at(along)));
        if (field.level == 2) {
            scene.parts.burst(.chaff, at, 13, 1, 0.1, 0);
        } else scene.parts.burst(.ember_mote, at, 17, 1, 0.2, 0.3);
    }
}

// cut short by a dash or a blow, or over
fn ended(self: *Plough, scene: Scene, move: combat.Move) void {
    const player = scene.player;
    const act = own_fight.act_of(move) orelse return;
    const next = if (player.mode == .attack) own_fight.act_of(player.move) else null;
    switch (act) {
        .tears => if (self.does == .leaps) self.comes_out(scene),
        .pulls => if (self.does == .drags) self.comes_out(scene),
        .hauls => {
            if (next == .bursts) return;
            self.fields.lets_be();
            self.begins(.falls_back);
        },
        .lets_go, .stamps => {},
        .bursts => if (self.does == .hauls) {
            self.fields.lets_be();
            self.begins(.falls_back);
        },
    }
}

fn comes_out(self: *Plough, scene: Scene) void {
    PloughDin.stops(scene);
    self.opened = null;
    self.begins(.rises);
}

// what it does by itself: rust and straw fall off it, a glint climbs in the last one's ribs
fn breathes(self: *const Plough, scene: Scene) void {
    if (scene.player.zombie.borne) return;
    const lies = &self.share.lies;
    const at = narrow(self.share.at);
    const up: f32 = @floatCast(lies.lift);
    switch (lies.level) {
        0, 1 => if (scene.tick % 62 == 0) scene.parts.burst(.straw, at, 5 + up, 1, 0.3, 0.2),
        2 => if (scene.tick % 46 == 0) scene.parts.burst(.rust_flake, at, 8 + up, 1, 0.4, 0.3),
        3 => if (scene.tick % 24 == 0) scene.parts.burst(.gloom, at, 16 + up, 1, 0.3, 0.4),
    }
}

/// px mob i is off the ground, thrown by it
pub fn height(self: *const Plough, i: usize, tick: u32) f32 {
    return if (self.awake) self.tosses.height(i, tick) else 0;
}

test {
    _ = Share;
    _ = Fields;
    _ = PloughDin;
    _ = @import("test_plough.zig");
    _ = @import("test_plough_heard.zig");
}
