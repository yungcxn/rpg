//! On its Cable in the run: where the old screen is, whom it sweeps, who hangs and runs out of it

const Telly = @This();

// it was in his hands since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
cord: Cord = .{},
/// px it still is from where its picture has it: it glides there, it never jumps
lag: [2]f32 = .{ 0, 0 },
/// the ground it was over on the last tick, world px, and the strip it was in
was: ?[2]f32 = null,
/// where it was in the last frames of a swing, the newest first
path: [path_most]Spot = @splat(.{}),
path_n: u8 = 0,
/// px to the right it went on this tick
pace: f32 = 0,
strip: u32 = 0,
/// ticks till it may meet that foe again
rests: [entity_mob.max]u8 = @splat(0),
dummy_rests: u8 = 0,
/// ticks what its glass touched is snow itself
snows: [entity_mob.max]u8 = @splat(0),
/// px it was dragged since it last tore the ground
dragged: f32 = 0,
/// who hangs out of the glass, as it was when the stage began
from: guest.Look = .hidden,
look: guest.Look = .hidden,
stage: u2 = 0,
/// whom its hands have
held: [2]?Grip = @splat(null),
faces: [faces_most]Face = @splat(.{}),
runners: [runners_most]Runner = @splat(.{}),
marks: [marks_most]Mark = @splat(.{}),
next_mark: u8 = 0,
/// ticks the glass is white: it was struck, or one came home
flash: u8 = 0,
lifts: Lifts = .{},
din: TellyDin = .{},

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const form_pack = @import("form_pack");
const foe = @import("foe.zig");
const fresh = @import("fresh.zig");
const Beat = @import("Beat.zig");
const Context = @import("Context.zig");
const Knocks = @import("Knocks.zig");
const Lifts = @import("Lifts.zig");
pub const Cord = @import("Telly/Cord.zig");
pub const Runner = @import("Telly/Runner.zig");
const TellyDin = @import("Telly/Din.zig");
const Player = @import("../../Player.zig");
const Scene = @import("../Scene.zig");
const Dummy = @import("../../entity/Dummy.zig");
const game_overworld = @import("../../overworld.zig");
const Mobs = @import("../../entity/Mobs.zig");
const entity_mob = @import("../../entity/mob.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_zombie_telly = @import("../../fight/form/zombie/telly.zig");
const zombie_pack = @import("../../art/form/zombie/pack.zig");
const zombie_tube_places = @import("../../art/form/zombie/tube_places.zig");
const tube_glass = @import("../../art/form/zombie/tube_glass.zig");
const guest = @import("../../art/form/zombie/guest.zig");
const player_form_zombie = @import("../../player/form/zombie.zig");
const player_form_zombie_telly = @import("../../player/form/zombie/telly.zig");
const fight_hit = @import("../fight/hit.zig");

pub const Fx = zombie_pack.Tables.Of(.tellyfx);
const Tables = zombie_pack.Tables;
pub const faces_most = 3;
pub const path_most = 7;
pub const runners_most = 3;
pub const marks_most = 24;
/// what is as far down the ground looks nearer
const slant = 0.6;

/// the ground it was over, px of it off the ground, ticks since
pub const Spot = struct { at: [3]f32 = .{ 0, 0, 0 }, age: u8 = 0 };

const Grip = struct { mob: u8, ticks: u8 = 0 };

/// a mark on the ground: where it went in, what a hand tore, a print
pub const Mark = struct {
    move: Fx.Move = .crater,
    level: u2 = 1,
    facing: form_pack.Facing = .right,
    flip: bool = false,
    at: [2]i16 = .{ 0, 0 },
    age: u16 = gone,

    const gone = std.math.maxInt(u16);

    /// null: it is healed
    pub fn at_frame(self: *const Mark) ?*const Tables.Frame {
        if (self.age >= Fx.ticks(self.move, self.level, self.facing)) return null;
        const strip = Fx.strip(self.move, self.level, self.facing);
        return &Tables.frames[strip.first + Tables.frame_at(strip, self.age)];
    }
};

/// the face that jumps out of the glass, flat, till it is only lines
pub const Face = struct {
    nth: u2 = 0,
    level: u2 = 1,
    dir: SheetStrip.Dir = .right,
    waits: u8 = 0,
    age: u8 = gone,
    at: [2]f32 = .{ 0, 0 },
    met: std.StaticBitSet(entity_mob.max) = .empty,

    const gone = 255;
    const moves = [faces_most]Fx.Move{ .picture1, .picture2, .picture3 };
    const strikes_for = 32;

    pub fn at_frame(self: *const Face) ?*const Tables.Frame {
        if (self.waits > 0 or self.age >= Fx.ticks(
            moves[self.nth],
            self.level,
            .right,
        )) return null;
        const strip = Fx.strip(moves[self.nth], self.level, .right);
        return &Tables.frames[strip.first + Tables.frame_at(strip, self.age)];
    }

    fn step(self: *Face, context: Context, din: *TellyDin) void {
        if (self.age == gone) return;
        if (self.waits > 0) {
            self.waits -= 1;
            return;
        }
        const frame = self.at_frame() orelse {
            self.age = gone;
            return;
        };
        const way = self.dir.way();
        const along: f32 = if (way[1] != 0) slant else 1;
        const goes = @as(f32, @floatFromInt(frame.go)) / 10 / @as(f32, @floatFromInt(frame.ticks));
        const aside = ([_]f32{ 0, -0.13, 0.13 })[self.nth] * goes;
        const x: f32 = @floatFromInt(way[0]);
        const y: f32 = @floatFromInt(way[1]);
        self.at[0] += (x * goes - y * aside) * along;
        self.at[1] += (y * goes + x * aside) * along;
        // it may strike on its first tick: it speaks before
        if (self.nth == 0 and self.age == 0) TellyDin.jumps_out(context.scene);
        self.age += 1;
        if (self.age <= strikes_for) self.strikes(context, din);
    }

    fn strikes(self: *Face, context: Context, din: *TellyDin) void {
        const scene = context.scene;
        const mobs = scene.mobs;
        const from = fixed.from_floats(self.at);
        const wide = 8 + 2 * @as(i32, self.level);
        fight_hit.hit_objects(scene, fixed.box_about(from, .{ 2 * wide, 20 }), .light);
        for (0..mobs.n) |i| {
            if (!mobs.alive(i) or mobs.aloft(i) or self.met.isSet(i)) continue;
            const feet = fixed.to_float(mobs.feet(i));
            const half = @as(f32, @floatFromInt(mobs.row(i).base[2])) / 2;
            const near = half + @as(f32, @floatFromInt(wide));
            const past = @abs(feet[0] - self.at[0]) > near;
            if (past or @abs(feet[1] - self.at[1]) > 10) continue;
            self.met.set(i);
            const harm = fight_form_zombie_telly.face_damage(self.level - 1);
            if (!fight_hit.hit_mob(scene, i, .light, harm, 1, from, null)) continue;
            din.hits(scene, 1);
            scene.parts.burst(.shard, mobs.middle(i), 4, 3, 1.2, 1);
            if (!mobs.alive(i) or !foe.light(mobs, i)) continue;
            const out = self.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
            context.knocks.hurl(scene, i, out, fixed.sub(1.8), Knocks.slam_harm(harm));
        }
    }
};

pub fn reset(self: *Telly, _: Context) void {
    if (self.awake) fresh.put(self);
}

pub fn step(self: *Telly, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .zombie and context.held == .telly;
    if (!self.awake and !his) return;
    self.awake = true;
    for (&self.marks) |*mark| mark.age +|= 1;
    for (&self.rests) |*rest| rest.* -|= 1;
    self.dummy_rests -|= 1;
    for (&self.snows) |*left| left.* -|= 1;
    self.flash -|= 1;
    for (&self.faces) |*face| {
        const before = face.met;
        face.step(context, &self.din);
        self.snows_on(face.met.differenceWith(before));
    }
    for (&self.runners) |*one| self.runs(context, one);
    if (!his) {
        self.was = null;
        self.cord.hung = false;
        self.path_n = 0;
        self.stage = 0;
        self.held = @splat(null);
        _ = self.beat.step(player, false);
        return;
    }
    const news = self.beat.step(player, true);
    if (news.ended) |move| if (move == fight_form_zombie_telly.opens) self.shuts();
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(context, span.move, @intCast(tick));
        TellyDin.moves(scene, span.move, @intCast(tick));
    };
    TellyDin.step(scene);
    if (player.mode != .attack and (player.mode != .idle or player.mode_ticks > stows_by)) {
        if (player.zombie.left != .carried) TellyDin.comes_down(scene);
        player.zombie.left = .carried;
    }
    const before = self.was;
    self.glides(player);
    if (before) |from| self.pace = std.math.clamp(self.was.?[0] - from[0], -4, 4);
    self.sheds(scene, before);
    if (scene.tick % 2 == 0) self.cord.step(hand_of(player), self.plug(player), self.long(player));
    const swings = player.mode == .attack and swinging(player);
    self.leaves(player, swings);
    if (swings) if (before) |from| self.sweeps(context, from, self.was.?);
}

// what never stops: snow falls out of the glass, sparks where the cable goes in, rust off its
// edges; and the ground it is dragged over
fn sheds(self: *Telly, scene: Scene, before: ?[2]f32) void {
    const player = scene.player;
    if (player.zombie.borne) return;
    const gain = gain_of(player);
    const parts = scene.parts;
    const at = self.foot(player);
    const spot = fixed.from_floats(at);
    if (since(.{ 114, 86, 62 }, scene.tick, gain) < 2) {
        const in = self.plug(player);
        parts.burst(
            .spark,
            fixed.from_floats(.{ in[0], in[1] }),
            in[2],
            2 + @as(usize, gain),
            1.1,
            0.8,
        );
    }
    const lit = switch (self.shows(player)) {
        .snow, .who, .near, .white => true,
        .dark, .line => false,
    };
    if (lit and since(.{ 18, 14, 10 }, scene.tick, gain) == 0) {
        const pane = self.glass(player);
        const middle = fixed.from_floats(
            .{ pane.at[0] + parts.range(-4, 4), pane.at[1] + pane.low },
        );
        parts.emit(.fleck, middle, pane.low, .{ parts.range(-0.2, 0.2), 0, 0 });
    }
    if (gain > 0 and since(.{ 38, 38, 26 }, scene.tick, gain) == 0) {
        const half = @as(f32, @floatFromInt(fight_form_zombie_telly.wide[gain])) * 0.4;
        const under = fixed.from_floats(.{ at[0] + parts.range(-half, half), at[1] + 1 });
        parts.emit(.rust_flake, under, 5, .{ 0, 0, 0 });
    }
    const was = before orelse return;
    const lies = switch (player.mode) {
        .walk, .run, .roll => gain > 0,
        .attack => player.move == fight_form_zombie_telly.opens and self.stage > 0,
        .idle, .swap, .morph => false,
    };
    if (!lies) return;
    self.dragged += @abs(at[0] - was[0]) + @abs(at[1] - was[1]);
    const tears_every = 6;
    if (self.dragged < tears_every) return;
    self.dragged = 0;
    parts.burst(.clod, spot, 1, 1 + @as(usize, gain), 0.7, 0.7);
}

/// ticks since the last of what comes every so often, by its level
fn since(comptime every: [3]u32, tick: u32, gain: u2) u32 {
    return switch (gain) {
        inline 0...2 => |own| tick % every[own],
        3 => unreachable,
    };
}

const stows_by = 20;

fn swinging(player: *const Player) bool {
    const ticks = fight_form_zombie_telly.swings(player.move) orelse return false;
    return player.mode_ticks >= ticks[0] and player.mode_ticks < ticks[1];
}

// every frame of two ticks it stays behind in the air
fn leaves(self: *Telly, player: *const Player, swings: bool) void {
    for (self.path[0..self.path_n]) |*spot| spot.age += 1;
    const oldest = 2 * (path_most - 1);
    while (self.path_n > 0 and self.path[self.path_n - 1].age > oldest) self.path_n -= 1;
    if (!swings or player.mode_ticks % 2 != 0) return;
    const kept = @min(self.path_n, path_most - 1);
    std.mem.copyBackwards(Spot, self.path[1 .. kept + 1], self.path[0..kept]);
    const at = self.foot(player);
    self.path[0] = .{ .at = .{ at[0], at[1], off_ground(player) } };
    self.path_n = kept + 1;
}

/// the set's level less one: a player's own gain is that of his last blow, with any weapon
fn gain_of(player: *const Player) u2 {
    return player_form_zombie_telly.level_of(player) - 1;
}

/// a place of the set's picture in the world, px
fn on_world(self: *const Telly, player: *const Player, off: [2]f64) [2]f32 {
    const feet = fixed.to_float(player.feet_middle());
    const side: f32 = if (player_form_zombie_telly.flips(player)) -1 else 1;
    return .{
        feet[0] + side * @as(f32, @floatCast(off[0])) + self.lag[0],
        feet[1] + @as(f32, @floatCast(off[1])) + self.lag[1],
    };
}

fn set_of(player: *const Player) *const zombie_tube_places.Set {
    return player_form_zombie_telly.held(player).set();
}

/// the ground it is over
pub fn foot(self: *const Telly, player: *const Player) [2]f32 {
    return self.on_world(player, zombie_tube_places.in_px(2, set_of(player).foot));
}

/// the middle of its glass on the view, and px that is over the ground
pub fn glass(self: *const Telly, player: *const Player) struct { at: [2]f32, low: f32 } {
    const set = set_of(player);
    const low = zombie_tube_places.in_px(1, .{set.low})[0];
    return .{
        .at = self.on_world(player, zombie_tube_places.in_px(2, set.middle)),
        .low = @floatCast(low),
    };
}

// what jumps from one strip to the next stays where it was and glides over
fn glides(self: *Telly, player: *const Player) void {
    const strip = player_form_zombie_telly.held(player).strip.first;
    const far_px = 90;
    for (&self.lag) |*axis| axis.* *= fades;
    if (self.was) |was| if (strip != self.strip) {
        const now = self.foot(player);
        for (&self.lag, was, now) |*axis, a, b| axis.* += a - b;
        if (@abs(self.lag[0]) + @abs(self.lag[1]) > far_px) self.lag = .{ 0, 0 };
    };
    for (&self.lag) |*axis| if (@abs(axis.*) < 0.3) {
        axis.* = 0;
    };
    self.strip = strip;
    self.was = self.foot(player);
}
const fades = 0.8;

/// px its foot is over the ground
pub fn off_ground(player: *const Player) f32 {
    const plug_high: f32 = @floatCast(zombie_tube_places.in_px(1, .{set_of(player).plug_high})[0]);
    // the cable goes in a third of its height up
    return @max(
        0,
        plug_high - 0.3 * @as(f32, @floatFromInt(fight_form_zombie_telly.tall[gain_of(player)])),
    );
}

/// both ends of its cable: his hand, where it goes in
pub fn ends(self: *const Telly, player: *const Player) struct { hand: [3]f32, plug: [3]f32 } {
    return .{ .hand = hand_of(player), .plug = self.plug(player) };
}

fn hand_of(player: *const Player) [3]f32 {
    const feet = fixed.to_float(player.feet_middle());
    const mark = player_form_zombie.shown(player).frame().mark(.hand);
    const x: f32 = @floatFromInt(mark[0]);
    const side: f32 = if (player_form_zombie.flips(player)) -1 else 1;
    return .{ feet[0] + side * x, feet[1], @floatFromInt(-@as(i32, mark[1])) };
}

fn plug(self: *const Telly, player: *const Player) [3]f32 {
    const set = set_of(player);
    const high: f32 = @floatCast(zombie_tube_places.in_px(1, .{set.plug_high})[0]);
    const at = self.on_world(player, zombie_tube_places.in_px(2, set.plug));
    return .{ at[0], at[1] + high, high };
}

fn long(_: *const Telly, player: *const Player) f32 {
    return fight_form_zombie_telly.cable_at_rest[gain_of(player)];
}

fn acts(self: *Telly, context: Context, move: combat.Move, tick: u32) void {
    const scene = context.scene;
    const own = &scene.player.zombie;
    const gain = gain_of(scene.player);
    switch (fight_form_zombie_telly.act_of(move) orelse return) {
        .winds => if (tick == 0) {
            own.cable = 1;
            self.lets_out(scene, false);
        },
        .comes_back => if (tick == 0) {
            own.cable = @min(fight_form_zombie_telly.cable_most, own.cable +| 1);
            self.lets_out(scene, true);
        },
        .goes_again => if (tick == 0) {
            own.cable = @min(fight_form_zombie_telly.cable_most, own.cable +| 1);
            self.lets_out(scene, false);
        },
        .whirls => {},
        .slows => {
            const back = fight_form_zombie_telly.ends_back(
                own.swung_back,
                scene.player.niche.held_ticks,
                gain,
            );
            own.left = if (back) .back else .there;
        },
        .slams => {
            own.left = .taken;
            if (tick == fight_form_zombie_telly.slams_at(gain)) self.slams(context);
        },
        .opens => self.opens(context, tick),
        .frees => {
            own.left = .taken;
            if (tick == 0) self.frees(scene);
        },
    }
}

fn lets_out(self: *Telly, scene: Scene, back: bool) void {
    scene.player.zombie.swung_back = back;
    scene.player.zombie.left = if (back) .back else .there;
    self.rests = @splat(0);
    self.dummy_rests = 0;
}

// things where it is
fn breaks_things(scene: Scene, at: [2]f32, reach: f32, weight: combat.Weight) void {
    const size: i32 = @intFromFloat(2 * reach);
    const box = fixed.box_about(fixed.from_floats(at), .{ size, @divFloor(size * 2, 3) });
    fight_hit.hit_objects(scene, box, weight);
}

// from where it was to where it is: what is drawn hits
fn sweeps(self: *Telly, context: Context, from: [2]f32, to: [2]f32) void {
    const scene = context.scene;
    const mobs = scene.mobs;
    const gain = gain_of(scene.player);
    const whirls = scene.player.move == fight_form_zombie_telly.whirls;
    const cable = if (whirls) fight_form_zombie_telly.cable_most else scene.player.zombie.cable;
    const damage = fight_form_zombie_telly.swing_damage(gain, cable);
    const half = @as(f32, @floatFromInt(fight_form_zombie_telly.wide[gain])) / 2;
    const feet = scene.player.feet_middle();
    breaks_things(scene, to, half, .light);
    if (self.dummy_rests == 0) {
        const dummy = fixed.to_float(fixed.middle(Dummy.body(game_overworld.built.dummy)));
        if (passes(from, to, dummy, half + 8)) {
            self.dummy_rests = fight_form_zombie_telly.hits_every;
            fight_hit.hit_dummy(scene, if (dummy[0] < to[0]) -1 else 1, damage, .light);
            self.din.hits(scene, cable);
        }
    }
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.aloft(i) or self.rests[i] > 0) continue;
        const wide = @as(f32, @floatFromInt(mobs.row(i).base[2])) * 0.6;
        const at = fixed.to_float(mobs.feet(i));
        const by_set = passes(from, to, at, half + wide);
        if (!by_set and !lashes(fixed.to_float(feet), from, to, at, wide)) continue;
        self.rests[i] = fight_form_zombie_telly.hits_every;
        const poise = if (by_set) fight_form_zombie_telly.swing_poise(cable) else 1;
        const harm = if (by_set) damage else damage / 2;
        if (!fight_hit.hit_mob(scene, i, .light, harm, poise, feet, null)) continue;
        self.din.hits(scene, if (by_set) cable else 1);
        self.snows[i] = @max(self.snows[i], if (by_set) 24 + 8 * @as(u8, cable) else 14);
        if (!by_set) {
            scene.parts.burst(.shard, mobs.middle(i), 6, 2, 1, 1);
            continue;
        }
        self.flash = @max(self.flash, 3);
        scene.parts.burst(.shard, mobs.middle(i), 6, 3 + 2 * @as(usize, cable), 1.4, 1.2);
        scene.juice.shake = @max(scene.juice.shake, 1 + @as(u8, cable));
        if (!mobs.alive(i) or !foe.light(mobs, i)) continue;
        // it takes them along the way it goes
        const way = fixed.from_floats(.{ to[0] - from[0], to[1] - from[1] });
        const out = fixed.unit_or(way, .{ fixed.one, 0 });
        const speed = 1.1 + 0.5 * @as(f32, @floatFromInt(cable));
        context.knocks.hurl(scene, i, out, fixed.from_float(speed), Knocks.slam_harm(damage));
        self.lifts.up(i, @truncate(scene.tick), 4 + 5 * @as(f32, @floatFromInt(cable)), 24);
    }
}

// who stands nearer than the set comes round is met by the cable between it and his hand
fn lashes(hand: [2]f32, from: [2]f32, to: [2]f32, at: [2]f32, wide: f32) bool {
    const steps = 4;
    for (1..steps + 1) |step_| {
        const share = @as(f32, @floatFromInt(step_)) / steps;
        const x = from[0] + (to[0] - from[0]) * share - hand[0];
        const y = (from[1] + (to[1] - from[1]) * share - hand[1]) / slant;
        const off = [2]f32{ at[0] - hand[0], (at[1] - hand[1]) / slant };
        const reach = x * x + y * y;
        if (reach == 0) continue;
        const along = std.math.clamp((off[0] * x + off[1] * y) / reach, 0, 1);
        const gap = [2]f32{ off[0] - along * x, off[1] - along * y };
        if (gap[0] * gap[0] + gap[1] * gap[1] < wide * wide) return true;
    }
    return false;
}

// the ground is seen from above at a slant
fn passes(from: [2]f32, to: [2]f32, at: [2]f32, reach: f32) bool {
    const steps = 4;
    for (1..steps + 1) |step_| {
        const share = @as(f32, @floatFromInt(step_)) / steps;
        const x = from[0] + (to[0] - from[0]) * share - at[0];
        const y = (from[1] + (to[1] - from[1]) * share - at[1]) / slant;
        if (x * x + y * y < reach * reach) return true;
    }
    return false;
}

fn marks_it(self: *Telly, scene: Scene, move: Fx.Move, level: u2, at: [2]f32) void {
    const dir = scene.player.dir;
    self.marks[self.next_mark] = .{
        .move = move,
        .level = level,
        .facing = player_form_zombie.facing(scene.player),
        .flip = dir == .left,
        .at = .{ @intFromFloat(@round(at[0])), @intFromFloat(@round(at[1])) },
        .age = 0,
    };
    self.next_mark = (self.next_mark + 1) % marks_most;
}

// over him and down, one corner first; the face in it jumps out
fn slams(self: *Telly, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = gain_of(player);
    const at = self.foot(player);
    const spot = fixed.from_floats(at);
    self.marks_it(scene, .crater, gain + 1, .{ at[0], at[1] + 1 });
    self.flash = 10;
    scene.juice.shake = @max(scene.juice.shake, 6 + @as(u8, gain));
    scene.parts.burst(.shard, spot, 6, 7 + 2 * @as(usize, gain), 1.6, 1.4);
    scene.parts.burst(.dust, spot, 2, 10, 1.4, 0.4);
    const reach = @as(f32, @floatFromInt(fight_form_zombie_telly.wide[gain])) / 2 + 9;
    const damage = fight_form_zombie_telly.slam_damage(gain);
    breaks_things(scene, at, reach, .heavy);
    const dummy = fixed.to_float(fixed.middle(Dummy.body(game_overworld.built.dummy)));
    if (passes(at, at, dummy, reach + 8)) {
        fight_hit.hit_dummy(
            scene,
            if (dummy[0] < fixed.to_float(player.feet_middle())[0]) -1 else 1,
            damage,
            .heavy,
        );
    }
    for (0..scene.mobs.n) |i| {
        const mobs = scene.mobs;
        if (!mobs.alive(i) or mobs.aloft(i)) continue;
        const wide = @as(f32, @floatFromInt(mobs.row(i).base[2])) / 2;
        if (!passes(at, at, fixed.to_float(mobs.feet(i)), reach + wide)) continue;
        self.snows[i] = 60;
        _ = fight_hit.hit_mob(scene, i, .heavy, damage, 4, player.feet_middle(), null);
    }
    for (self.faces[0 .. @as(usize, gain) + 1], 0..) |*face, nth| face.* = .{
        .nth = @intCast(nth),
        .level = gain + 1,
        .dir = player.dir,
        .waits = @intCast(nth * fight_form_zombie_telly.faces_apart),
        .age = 0,
        .at = .{ at[0], at[1] },
    };
}

fn opens(self: *Telly, context: Context, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = gain_of(player);
    if (tick == 0) {
        self.look = .hidden;
        self.held = @splat(null);
    }
    if (tick == fight_form_zombie_telly.stands_at) {
        const spot = fixed.from_floats(self.foot(player));
        scene.parts.burst(.dust, spot, 1, 6 + 2 * @as(usize, gain), 1.2, 0.3);
        scene.juice.shake = @max(scene.juice.shake, 3 + @as(u8, gain));
        self.flash = 4;
        self.makes_room(context);
    }
    const stage = fight_form_zombie_telly.stage_of(tick, gain);
    if (stage != self.stage) {
        self.from = self.look;
        self.stage = stage;
        TellyDin.comes_out(scene, stage);
        if (stage > 0) {
            self.flash = 2;
            scene.juice.shake = @max(scene.juice.shake, 1 + @as(u8, stage));
            const at = self.glass(player);
            scene.parts.burst(
                .shard,
                fixed.from_floats(.{ at.at[0], at.at[1] + at.low }),
                at.low,
                6,
                1,
                1,
            );
        }
    }
    if (stage == 0) return;
    self.claws(context, tick, stage);
}

// who stands where it comes down is shoved on ahead of it, unhurt
fn makes_room(self: *Telly, context: Context) void {
    const scene = context.scene;
    const mobs = scene.mobs;
    const player = scene.player;
    const at = self.foot(player);
    const half = @as(f32, @floatFromInt(fight_form_zombie_telly.wide[gain_of(player)])) / 2;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.aloft(i) or !foe.light(mobs, i)) continue;
        const wide = @as(f32, @floatFromInt(mobs.row(i).base[2])) / 2;
        if (!passes(at, at, fixed.to_float(mobs.feet(i)), half + wide)) continue;
        const ahead = player.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
        context.knocks.hurl(scene, i, ahead, fixed.sub(3), 0);
    }
}

/// degrees on the ground its guest leans out to: from the side as it was picked, else as the glass
/// looks
pub fn way_of(player: *const Player) f64 {
    const trig = @import("engine:trig.zig");
    if (player.dir == .right or player.dir == .left) return 0;
    const out = zombie_tube_places.in_px(2, set_of(player).looks);
    return trig.atan2(out[1], out[0]) * 180 / std.math.pi;
}

fn claws(self: *Telly, context: Context, tick: u32, stage: u2) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = gain_of(player);
    const at = self.glass(player);
    const rounds = fight_form_zombie_telly.claws_gone(tick);
    const comes = @min(
        1,
        @as(f64, @floatFromInt(fight_form_zombie_telly.stage_age(tick, gain) + 1)) / 18,
    );
    const eased = comes * comes * (3 - 2 * comes);
    var look = self.from.mix(guest.claws(gain + 1, stage, rounds, at.low), eased);
    self.takes_hold(scene, look, stage);
    const degrees = way_of(player);
    for (&self.held, [_]guest.Hand{ .near, .far }) |*slot, hand| {
        const grip = if (slot.*) |*own| own else continue;
        const i = grip.mob;
        if (!scene.mobs.alive(i)) {
            slot.* = null;
            continue;
        }
        grip.ticks +|= 1;
        foe.hold(scene, i, scene.mobs.middle(i), 0);
        const share = @min(1, @as(f64, @floatFromInt(grip.ticks)) / 6);
        look = look.holds(hand, self.place_of(scene, i, degrees), share);
    }
    self.look = look;
    const was = fight_form_zombie_telly.claws_gone(tick -| 1);
    const down = @mod(rounds, 1) >= guest.down_from and @mod(was, 1) < guest.down_from;
    if (!down or stage == 1 or self.held[0] != null) return;
    const hand = look.near orelse return;
    const spot = on_ground(at.at, at.low, hand, degrees, player.dir == .left);
    self.marks_it(scene, .scrape1, gain + 1, spot);
    TellyDin.claws(scene, @trunc(rounds));
    scene.parts.burst(.clod, fixed.from_floats(spot), 1, 3, 0.8, 0.8);
    scene.juice.shake = @max(scene.juice.shake, 1);
}

/// the ground under a place of the guest's
fn on_ground(middle: [2]f32, low: f32, place: [3]f64, degrees: f64, flip: bool) [2]f32 {
    const trig = @import("engine:trig.zig");
    const turn = degrees * std.math.pi / 180;
    const x = place[0] * trig.cos(turn) - place[2] * trig.sin(turn);
    const y = (place[0] * trig.sin(turn) + place[2] * trig.cos(turn)) * slant;
    const side: f64 = if (flip) -1 else 1;
    return .{
        middle[0] + @as(f32, @floatCast(side * x)),
        middle[1] + low + @as(f32, @floatCast(y)),
    };
}

// where a foe is as seen from the glass
fn place_of(self: *const Telly, scene: Scene, i: usize, degrees: f64) [3]f64 {
    const trig = @import("engine:trig.zig");
    const player = scene.player;
    const at = self.glass(player);
    const feet = fixed.to_float(scene.mobs.feet(i));
    const flip: f64 = if (player.dir == .left) -1 else 1;
    const x = flip * (feet[0] - at.at[0]);
    const y = @as(f64, feet[1] - at.at[1] - at.low) / slant;
    const turn = degrees * std.math.pi / 180;
    const half = @as(f64, @floatFromInt(scene.mobs.row(i).base[2])) / 2;
    const ahead = x * trig.cos(turn) + y * trig.sin(turn);
    const high = @as(f64, scene.mobs.size_px(i)) * 0.35;
    return .{ ahead - half * 0.7, at.low - high, y * trig.cos(turn) - x * trig.sin(turn) };
}

// who comes into its reach is taken hold of and stands there, nobody is struck
fn takes_hold(self: *Telly, scene: Scene, look: guest.Look, stage: u2) void {
    const gain = gain_of(scene.player);
    const hands: usize = if (gain == 2 and stage == 3) 2 else 1;
    const reach = if (look.near) |hand| hand[0] + 5 else return;
    const degrees = way_of(scene.player);
    for (self.held[0..hands]) |*slot| {
        if (slot.* != null) continue;
        for (0..scene.mobs.n) |i| {
            if (!scene.mobs.alive(i) or scene.mobs.aloft(i) or self.has(i)) continue;
            const at = self.place_of(scene, i, degrees);
            if (at[0] < -4 or at[0] > reach or @abs(at[2]) > 14) continue;
            if (!foe.takes(scene, i)) continue;
            slot.* = .{ .mob = @intCast(i) };
            TellyDin.takes(scene);
            scene.juice.shake = @max(scene.juice.shake, 2);
            self.flash = 2;
            break;
        }
    }
}

fn has(self: *const Telly, i: usize) bool {
    for (self.held) |slot| if (slot) |grip| if (grip.mob == i) return true;
    return false;
}

fn shuts(self: *Telly) void {
    self.held = @splat(null);
    self.look = .hidden;
    self.from = .hidden;
    self.stage = 0;
}

// the cable runs through his fist: who pulled is out
fn frees(self: *Telly, scene: Scene) void {
    const player = scene.player;
    const gain = gain_of(player);
    const stage = @max(1, fight_form_zombie_telly.stage_of(player.niche.held_ticks, gain));
    const at = self.glass(player);
    self.flash = 6;
    scene.juice.shake = @max(scene.juice.shake, 4 + @as(u8, gain));
    const from = [2]f32{ at.at[0], at.at[1] + at.low };
    scene.parts.burst(.shard, fixed.from_floats(from), at.low, 8, 1.4, 1.2);
    const Comes = struct { who: @FieldType(Runner, "who"), waits: u8 = 0, lane: f32 = 0 };
    const all: []const Comes = switch (gain) {
        0 => &.{.{ .who = .pale }},
        1 => &.{.{ .who = .hair }},
        else => &.{
            .{ .who = .black },
            .{ .who = .pale, .waits = 24, .lane = -16 },
            .{ .who = .hair, .waits = 46, .lane = 12 },
        },
    };
    for (
        all[0..if (gain == 2) stage else 1],
        self.runners[0..if (gain == 2) stage else 1],
    ) |own, *one| {
        one.* = .{
            .who = own.who,
            .waits = own.waits,
            .lane = own.lane,
            .dir = player.dir,
            .turns = gain == 1 and stage > 1,
            .from = from,
            .low = at.low,
            .harm = fight_form_zombie_telly.runner_damage(gain, stage),
        };
        one.begin();
    }
}

fn snows_on(self: *Telly, met: Mobs.Set) void {
    var each = met.iterator(.{});
    while (each.next()) |i| self.snows[i] = 44;
}

fn runs(self: *Telly, context: Context, one: *Runner) void {
    const scene = context.scene;
    const before = one.met;
    const news = one.step(context, &self.lifts);
    self.snows_on(one.met.differenceWith(before));
    const at = one.at();
    switch (news) {
        .none => {},
        .comes => self.flash = 6,
        .lands => {
            TellyDin.runs(scene, .treads, at, 0);
            scene.parts.burst(.dust, fixed.from_floats(at), 1, 5, 1, 0.3);
        },
        .falls => TellyDin.runs(scene, .comes_apart, at, 0),
        .fades => TellyDin.runs(scene, .goes_home, at, 0),
        .home => {
            TellyDin.runs(scene, .is_in, at, 0);
            self.flash = 4;
            scene.juice.shake = @max(scene.juice.shake, 2);
        },
    }
    const stride = 18;
    if (one.phase != .runs or one.ticks % (stride / 2) != 0) return;
    TellyDin.runs(scene, .treads, at, one.ticks / (stride / 2));
    const prints = [_]Fx.Move{ .print1, .print2, .print3 };
    const who = @backingInt(one.who);
    self.marks_it(scene, prints[who - 1], if (gain_of(scene.player) == 2) 3 else who, at);
    scene.parts.burst(.clod, fixed.from_floats(at), 0, 2, 0.9, 0.9);
}

/// somebody is out of it: its glass is dark
pub fn is_empty(self: *const Telly) bool {
    for (&self.runners) |*one| if (one.live()) return true;
    return false;
}

/// what its glass shows
pub fn shows(self: *const Telly, player: *const Player) tube_glass.Shows {
    if (self.flash > 0) return .white;
    if (self.is_empty()) return .dark;
    if (player.mode == .attack) {
        const act = fight_form_zombie_telly.act_of(player.move) orelse return .who;
        const gain = gain_of(player);
        switch (act) {
            .winds, .comes_back, .goes_again, .whirls, .slows => return .snow,
            .slams => {
                const at = fight_form_zombie_telly.slams_at(gain);
                if (player.mode_ticks < at) return .snow;
                return if (player.mode_ticks < at + 24) .line else .dark;
            },
            .opens => {
                if (self.stage > 0) return .snow;
                return if (gain == 2) .who else .near;
            },
            .frees => return .dark,
        }
    }
    return .who;
}

test {
    _ = Cord;
    _ = Runner;
    _ = @import("test_telly.zig");
    _ = @import("test_telly_heard.zig");
}
