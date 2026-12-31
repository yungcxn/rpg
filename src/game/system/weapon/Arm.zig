//! It Holds On in the run: whom his arm hangs on, drags, swings and beats with, its way back home

const Arm = @This();

// it was in his hand since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
bones: Bones = .{},
/// whom it has: it hangs on him, or he is in the hand that is in his hand again
on: ?u8 = null,
/// ticks he was off from where it has him
strays: u8 = 0,
/// foot, belt, throat, and how far it is on its way there
climbed: u2 = 0,
hang: f32 = 0,
climb_from: f32 = 0,
climb_tick: u8 = climb_ticks,
/// ticks it has hung on him
hung: u16 = 0,
/// ticks since it got hold higher up: light runs down it
spark: u8 = 200,
/// how he lies in its hand: degrees he is turned over, px he is off the ground
turned: f32 = 0,
lifted: f32 = 0,
/// px the hand is ahead of where he stands: it is quicker than any body
apart: [2]f32 = .{ 0, 0 },
/// ticks he drags
drags: u16 = 0,
/// whom who it drags or swings ran down already
met: Mobs.Set = .empty,
/// on whom it comes down next, null: into the ground
target: ?u8 = null,
/// he calls it: it comes faster
called: bool = false,
dig: Dig = .{},
lifts: Lifts = .{},
din: ArmDin = .{},

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const foe = @import("foe.zig");
const fresh = @import("fresh.zig");
const Beat = @import("Beat.zig");
const Context = @import("Context.zig");
const Knocks = @import("Knocks.zig");
const Lifts = @import("Lifts.zig");
pub const Bones = @import("Arm/Bones.zig");
pub const Dig = @import("Arm/Dig.zig");
const ArmDin = @import("Arm/Din.zig");
const Player = @import("../../Player.zig");
const Scene = @import("../Scene.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Dummy = @import("../../entity/Dummy.zig");
const Status = @import("../../entity/Status.zig");
const game_overworld = @import("../../overworld.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_zombie_arm = @import("../../fight/form/zombie/arm.zig");
const driven = @import("../../fight/form/zombie/driven.zig");
const loose_arm = @import("../../art/form/zombie/loose_arm.zig");
const number = @import("../../art/base/number.zig");
const player_form_zombie_arm = @import("../../player/form/zombie/arm.zig");
const fight_hit = @import("../fight/hit.zig");

const climb_ticks = fight_form_zombie_arm.climb_ticks;
/// what is as far down the ground looks nearer
const slant = 0.6;
const deg = std.math.pi / 180.0;
/// px from his feet to who it hangs on past which it lets go
const loses_at = 230;
/// a body in the hand is held by its middle, so far beyond the wrist
const in_palm = 6;

pub fn reset(self: *Arm, context: Context) void {
    if (!self.awake) return;
    fresh.put(self);
    context.scene.player.zombie.arm = .{};
}

pub fn step(self: *Arm, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .zombie and context.held == .arm;
    if (!self.awake and !his) return;
    self.awake = true;
    self.dig.step();
    self.spark +|= 1;
    if (!his) {
        _ = self.beat.step(player, false);
        self.is_back(player);
        self.bones.known = false;
        return;
    }
    const news = self.beat.step(player, true);
    if (news.ended) |move| self.ended(context, move);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(context, span.move, @intCast(tick));
        ArmDin.moves(scene, span.move, @intCast(tick));
    };
    self.goes(context);
    const wrist = self.bones.joints.wrist();
    self.din.step(scene, if (self.bones.how == .crawls) narrow(.{ wrist[0], wrist[1] }) else null);
    self.tells(scene);
}

/// the set's level less one: a player's own gain is that of his last blow, with any weapon
fn gain_of(player: *const Player) u2 {
    return player_form_zombie_arm.level_of(player) - 1;
}

// at once in his hand again, whoever it had is free
fn is_back(self: *Arm, player: *Player) void {
    self.drops();
    if (player.zombie.arm.where != .in_hand) player.zombie.arm.returns();
    self.bones.how = .in_hand;
}

fn drops(self: *Arm) void {
    self.on = null;
    self.apart = .{ 0, 0 };
    self.turned = 0;
    self.lifted = 0;
    self.strays = 0;
}

// cut short by a dash, a blow taken, or over
fn ended(self: *Arm, context: Context, move: combat.Move) void {
    const player = context.scene.player;
    switch (fight_form_zombie_arm.act_of(move) orelse return) {
        .drags => {
            const goes_on = player.mode == .attack and player.move == fight_form_zombie_arm.lets_go;
            if (!goes_on) self.falls_off(context);
        },
        .lets_go, .smashes => if (player.zombie.arm.where == .in_hand) self.drops(),
        .reaches, .takes, .shoulders, .butts, .calls => {},
    }
}

fn acts(self: *Arm, context: Context, move: combat.Move, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    switch (fight_form_zombie_arm.act_of(move) orelse return) {
        .reaches => self.reaches(context, tick, false),
        .takes => {
            // it leaves the big one it hung on
            if (tick == 0 and player.zombie.arm.where != .in_hand) self.into_hand(player);
            self.reaches(context, tick, true);
            const small = if (self.on) |i| can_lift(scene, i) else false;
            const reached = tick + 1 == fight_form_zombie_arm.reach_ticks;
            if (reached and small) player.follow(fight_form_zombie_arm.smashes);
        },
        .shoulders, .butts => {
            if (tick == fight_form_zombie_arm.bumps_at) self.bumps(context, move);
        },
        .drags => self.drags_on(context, tick),
        .lets_go => switch (gain_of(player)) {
            0 => if (tick == 0) self.lets_lie(context),
            1 => self.slings(context, tick),
            2, 3 => self.hurls(context, tick),
        },
        .smashes => self.smashes(context, tick),
        .calls => if (tick == fight_form_zombie_arm.calls_at) {
            if (self.on != null) self.falls_off(context);
            self.called = true;
        },
    }
}

fn can_lift(scene: Scene, i: usize) bool {
    return foe.light(scene.mobs, i) and !foe.slips(scene.mobs, i);
}

fn into_hand(self: *Arm, player: *Player) void {
    player.zombie.arm.returns();
    self.bones.turns(.in_hand);
    self.bones.known = true;
    self.drops();
}

// nobody has it: it falls, lies a moment, comes home
fn falls_off(self: *Arm, context: Context) void {
    const own = &context.scene.player.zombie.arm;
    ArmDin.lets_go(context.scene);
    self.drops();
    own.where = .away;
    self.called = false;
    self.bones.turns(.fallen);
}

fn feet_of(scene: Scene, i: usize) [2]f64 {
    const at = fixed.to_float(scene.mobs.feet(i));
    return .{ at[0], at[1] };
}

fn his_feet(player: *const Player) [2]f64 {
    const at = fixed.to_float(player.feet_middle());
    return .{ at[0], at[1] };
}

// px on the ground, which is seen from above at a slant
fn far_of(a: [2]f64, b: [2]f64) f64 {
    return trig.hypot(a[0] - b[0], (a[1] - b[1]) / slant);
}

fn narrow(at: [2]f64) [2]f32 {
    return .{ @floatCast(at[0]), @floatCast(at[1]) };
}

// the hand is out: it shuts on who is there, a small one first if he wants one to beat with
fn reaches(self: *Arm, context: Context, tick: u32, wants_small: bool) void {
    const scene = context.scene;
    const player = scene.player;
    if (player.zombie.arm.where != .in_hand or self.on != null) return;
    if (tick < fight_form_zombie_arm.meets_at or tick >= fight_form_zombie_arm.meets_till) return;
    const gain = gain_of(player);
    const damage = fight_form_zombie_arm.moves.light1.damage + gain;
    const reach: i32 = @intFromFloat(loose_arm.long(gain + 1) + loose_arm.hand_long[gain] + 8);
    const box = swept(player, reach);
    if (tick == fight_form_zombie_arm.meets_at) {
        if (strikes_things(scene, box, damage, .light)) self.din.grips(scene);
    }
    const i = nearest(scene, box, wants_small) orelse return;
    if (!fight_hit.hit_mob(scene, i, .light, damage, 1, player.feet_middle(), null)) return;
    self.din.grips(scene);
    self.claps(scene, i, 0.8);
    if (!scene.mobs.alive(i)) return;
    self.on = @intCast(i);
    self.climbed = 0;
    self.hang = 0;
    self.climb_tick = climb_ticks;
    self.hung = 0;
    self.strays = 0;
    player.zombie.arm.where = .on_foe;
    player.zombie.arm.butts_next = false;
    self.bones.turns(.on_foe);
    reels(scene, i, fight_form_zombie_arm.grip_ticks);
}

// a small one it has neither rolls away under the blow nor strikes back at once
fn reels(scene: Scene, i: usize, ticks: u16) void {
    if (!scene.mobs.alive(i) or !can_lift(scene, i)) return;
    scene.mobs.grab(i, scene.player.feet_middle(), ticks);
}

// the hand comes round from above: it takes who stands a little beside too
fn swept(player: *const Player, reach: i32) [4]i32 {
    const beside = 6;
    const box = driven.box_of(fixed.px(player.feet_middle()), player.dir, reach);
    return switch (player.dir) {
        .right, .left => .{ box[0], box[1] - beside, box[2], box[3] + 2 * beside },
        .up, .down => .{ box[0] - beside, box[1], box[2] + 2 * beside, box[3] },
    };
}

fn nearest(scene: Scene, box: [4]i32, wants_small: bool) ?usize {
    const from = his_feet(scene.player);
    var set: Mobs.Set = .empty;
    var each = scene.mobs.meet(box, .body, &set);
    var best: ?usize = null;
    var least = std.math.inf(f64);
    while (each.next()) |i| {
        if (scene.mobs.aloft(i)) continue;
        // with none to lift it takes hold of the big one
        const heavier: f64 = if (wants_small and !can_lift(scene, i)) 1000 else 0;
        const far = far_of(from, feet_of(scene, i)) + heavier;
        if (far >= least) continue;
        least = far;
        best = i;
    }
    return best;
}

// pots, bushes, rocks and the dummy; true: the dummy was there
fn strikes_things(scene: Scene, box: [4]i32, damage: u16, weight: combat.Weight) bool {
    fight_hit.hit_objects(scene, box, weight);
    const dummy = Dummy.body(game_overworld.built.dummy);
    if (!fixed.overlaps(box, dummy)) return false;
    const left = fixed.middle(dummy)[0] < scene.player.feet_middle()[0];
    fight_hit.hit_dummy(scene, if (left) -1 else 1, damage, weight);
    return true;
}

// five fingers thrown open on him
fn claps(self: *Arm, scene: Scene, i: usize, size: f32) void {
    const player = scene.player;
    const level = gain_of(player) + 1;
    const at = narrow(feet_of(scene, i));
    const high = scene.mobs.size_px(i) * 0.4;
    self.dig.put(.clap, at, .{ .level = level, .dir = player.dir, .up = high });
    const count: usize = @intFromFloat(@round(6 * size));
    scene.parts.burst(.shard, scene.mobs.feet(i), high, count, 1.6, 1.2);
    scene.juice.shake = @max(scene.juice.shake, 1);
}

// his shoulder, his head: who is ahead is struck, and it climbs on him it has
fn bumps(self: *Arm, context: Context, move: combat.Move) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = gain_of(player);
    const own = &player.zombie.arm;
    own.butts_next = !own.butts_next;
    const damage = switch (gain) {
        inline 0...2 => |level| fight_form_zombie_arm.damage_of(move, level),
        3 => unreachable,
    };
    const from = player.feet_middle();
    const box = driven.box_of(fixed.px(from), player.dir, fight_form_zombie_arm.bump_reach);
    var is_met = strikes_things(scene, box, damage, .light);
    var set: Mobs.Set = .empty;
    var each = scene.mobs.meet(box, .body, &set);
    while (each.next()) |_| {}
    // it pulls him it has onto the shoulder
    if (self.on) |i| if (own.where == .on_foe and own.in_reach) set.set(i);
    var all = set.iterator(.{});
    while (all.next()) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        if (!fight_hit.hit_mob(scene, i, .light, damage, 2, from, null)) continue;
        is_met = true;
        self.claps(scene, i, 1);
        const has_him = self.on != null and self.on.? == i;
        if (has_him) reels(scene, i, fight_form_zombie_arm.reels_for);
        if (has_him or !scene.mobs.alive(i) or !foe.light(scene.mobs, i)) continue;
        const out = player.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
        context.knocks.hurl(scene, i, out, fixed.sub(1.4), Knocks.slam_harm(damage));
    }
    if (is_met) self.din.rams(scene);
    if (self.on == null or own.where != .on_foe) return;
    if (self.climbed >= fight_form_zombie_arm.climbs_most[gain]) return;
    self.climbed += 1;
    self.climb_from = self.hang;
    self.climb_tick = 0;
}

// where it is this tick, by who has it
fn goes(self: *Arm, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const own = &player.zombie.arm;
    if (self.on) |i| if (!scene.mobs.alive(i)) switch (own.where) {
        .on_foe, .dragged => self.falls_off(context),
        .in_hand, .away => self.drops(),
    };
    switch (own.where) {
        .in_hand => {
            self.bones.how = .in_hand;
            self.bones.held(player);
            self.carries(context);
        },
        .on_foe => self.hangs_on(context),
        .dragged => self.trails(context),
        .away => self.comes_home(scene),
    }
}

fn hangs_on(self: *Arm, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const i = self.on.?;
    self.hung +|= 1;
    if (self.climb_tick < climb_ticks) {
        self.climb_tick += 1;
        const share = @as(f32, @floatFromInt(self.climb_tick)) / climb_ticks;
        const eased = share * share * (3 - 2 * share);
        const to: f32 = @floatFromInt(self.climbed);
        self.hang = self.climb_from + (to - self.climb_from) * eased;
        if (self.climb_tick == ArmDin.climbs_at) ArmDin.climbs(scene, self.climbed);
        if (self.climb_tick == climb_ticks) self.spark = 0;
    }
    self.slows(scene, i);
    const at = feet_of(scene, i);
    if (far_of(at, his_feet(player)) > loses_at) return self.falls_off(context);
    const climbs = self.climb_tick < climb_ticks - 6;
    self.bones.hangs(gain_of(player) + 1, self.grip_on(scene, i), climbs, null, 0);
}

// as long as it hangs on him; at the throat a small one gets no further, and no breath
fn slows(self: *Arm, scene: Scene, i: usize) void {
    const renews_every = 60;
    if (self.hung % renews_every == 1 or self.climb_tick == 1) {
        const kind = scene.mobs.kind[i];
        const most = @min(fight_form_zombie_arm.slows(self.climbed), Status.max_for(kind, .slow));
        for (0..most) |_| scene.statuses.add(.mob(i), .slow, 3 * renews_every, most);
    }
    const at_throat = 1.6;
    if (self.hang < at_throat or !can_lift(scene, i)) return;
    foe.hold(scene, i, scene.mobs.middle(i), 0);
    foe.wind(scene, i, 2);
}

fn grip_on(self: *const Arm, scene: Scene, i: usize) loose_arm.Grip {
    const at = feet_of(scene, i);
    const his = his_feet(scene.player);
    const level = gain_of(scene.player) + 1;
    const way = [2]f64{ his[0] - at[0], his[1] - at[1] };
    var grip = loose_arm.on_foe(level, !can_lift(scene, i), self.hang, way);
    grip.at[0] += at[0];
    grip.at[1] += at[1];
    grip.at[2] = @max(2, grip.at[2] + self.lifted);
    return grip;
}

// the hand let go and lies, or walks home on its fingers
fn comes_home(self: *Arm, scene: Scene) void {
    const lies_for = 14;
    const player = scene.player;
    const level = gain_of(player) + 1;
    if (self.bones.how == .fallen) {
        self.bones.falls(level);
        if (self.bones.ticks >= lies_for) self.bones.turns(.crawls);
        return;
    }
    const off = player_form_zombie_arm.climbs_in_at(player);
    const his = his_feet(player);
    const goal = [2]f64{ his[0] + off[0], his[1] + off[1] + 0.5 };
    const before = self.bones.joints.wrist();
    const far = far_of(goal, .{ before[0], before[1] });
    // the further he went from it the more it hurries
    const speed = @max(1.3, far / 40) * @as(f64, if (self.called) 2 else 1);
    if (self.bones.crawls(level, goal, speed)) {
        player.zombie.arm.comes_home();
        self.bones.turns(.in_hand);
        self.called = false;
        ArmDin.is_back(scene);
        scene.parts.burst(.clod, fixed.from_floats(narrow(goal)), 1, 3, 0.8, 0.8);
        return;
    }
    const now = self.bones.joints.wrist();
    const went = [2]f64{ now[0] - before[0], now[1] - before[1] };
    self.dig.ruts(self.bones.ticks, narrow(.{ now[0], now[1] + 1 }), went, level);
}

fn tells(self: *const Arm, scene: Scene) void {
    const player = scene.player;
    const own = &player.zombie.arm;
    own.in_reach = false;
    own.on_big = false;
    const i = self.on orelse return;
    if (own.where != .on_foe) return;
    // as far up and down the screen as to its sides, as the hand reached for him
    const reach = loose_arm.long(gain_of(player) + 1) + 18;
    const at = feet_of(scene, i);
    const his = his_feet(player);
    own.in_reach = trig.hypot(at[0] - his[0], at[1] - his[1]) < reach;
    own.on_big = !can_lift(scene, i);
}

// he looks on as he does unless who is at `at` stands behind him
fn faced(player: *const Player, at: [2]f64) SheetStrip.Dir {
    const his = his_feet(player);
    const off = [2]f64{ at[0] - his[0], at[1] - his[1] };
    const way = player.dir.way();
    const across = off[0] * @as(f64, @floatFromInt(way[0]));
    const down = off[1] * @as(f64, @floatFromInt(way[1]));
    return if (across + down > 0) player.dir else Dig.toward(off);
}

fn back_of(dir: SheetStrip.Dir) SheetStrip.Dir {
    return switch (dir) {
        .up => .down,
        .down => .up,
        .left => .right,
        .right => .left,
    };
}

fn degrees_of(dir: SheetStrip.Dir) f64 {
    return switch (dir) {
        .right => 0,
        .down => 90,
        .left => 180,
        .up => -90,
    };
}

// he takes the loose end and turns his back on him
fn drags_on(self: *Arm, context: Context, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const i = self.on orelse return;
    if (tick == 0) {
        if (!foe.takes(scene, i)) {
            self.falls_off(context);
            return player.set_mode(.idle);
        }
        player.zombie.arm.where = .dragged;
        player.dir = back_of(faced(player, feet_of(scene, i)));
        self.bones.turns(.dragged);
        self.drags = 0;
        self.strays = 0;
        self.met = .empty;
        self.met.set(i);
        return;
    }
    if (tick % fight_form_zombie_arm.drag_every != 0) return;
    fight_hit.mob_bump(scene, i, fight_form_zombie_arm.drag_harm, player.feet_middle(), 0);
}

// who it has slides after him on his back, a little aside so that he does not hide him
fn trails(self: *Arm, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const i = self.on.?;
    const level = gain_of(player) + 1;
    self.drags +|= 1;
    const his = his_feet(player);
    const at = feet_of(scene, i);
    const off = [2]f64{ at[0] - his[0], (at[1] - his[1]) / slant };
    const down: f64 = @floatFromInt(player.dir.way()[1]);
    const goal = degrees_of(back_of(player.dir)) - 35 * @abs(down);
    const own = trig.atan2(off[1], off[0]) / deg;
    const turns_by = 0.05;
    const angle = (own + (number.past(goal - own + 180, 360) - 180) * turns_by) * deg;
    const shy: f64 = if (level == 1) 15 else 6;
    const reach = loose_arm.long(level) * 0.86 + shy;
    const is = trig.hypot(off[0], off[1]);
    const far = if (is > reach) number.mix(is, reach, 0.3) else is;
    const to = [2]f64{
        his[0] + far * trig.cos(angle),
        his[1] + far * trig.sin(angle) * slant,
    };
    const step_most = fixed.sub(4);
    const spot = middle_for(scene, i, to);
    if (!foe.keeps(scene, i, spot, step_most, &self.strays, foe.strays_most)) {
        self.falls_off(context);
        return player.set_mode(.idle);
    }
    const side: f32 = if (at[0] >= his[0]) 1 else -1;
    self.turned += (150 * side - self.turned) * 0.08;
    const thrown: f64 = @min(1, @as(f64, @floatFromInt(self.drags)) / 18);
    self.lifted = @floatCast(3 * trig.sin(thrown * std.math.pi));
    self.bones.hangs(level, self.grip_on(scene, i), false, player, -0.5 * down);
    const settles_in = 14;
    if (self.drags <= settles_in) return;
    const went = [2]f64{ to[0] - at[0], to[1] - at[1] };
    if (@abs(went[0]) + @abs(went[1]) > 0.2) {
        self.din.drags();
        self.dig.ruts(self.drags, narrow(.{ at[0], at[1] + 1 }), went, level);
        const each = 8;
        if (self.drags % each == 0) scene.parts.burst(.clod, scene.mobs.feet(i), 1, 2, 0.8, 0.8);
    }
    self.runs_down(context, i);
}

// the middle of a foe whose feet are to be there
fn middle_for(scene: Scene, i: usize, feet: [2]f64) @Vector(2, i32) {
    return scene.mobs.middle(i) + fixed.from_floats(narrow(feet)) - scene.mobs.feet(i);
}

fn runs_down(self: *Arm, context: Context, dragged: usize) void {
    const scene = context.scene;
    const at = feet_of(scene, dragged);
    fight_hit.hit_objects(scene, fixed.box_about(scene.mobs.feet(dragged), .{ 30, 18 }), .graze);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i) or self.met.isSet(i)) continue;
        const its = feet_of(scene, i);
        if (@abs(its[0] - at[0]) >= 15 or @abs(its[1] - at[1]) >= 9) continue;
        self.met.set(i);
        self.throws(context, i, .{
            .way = .{ its[0] - at[0], its[1] - at[1] },
            .speed = 1.6,
            .up = 8,
            .damage = fight_form_zombie_arm.swept_harm,
            .heard = true,
        });
    }
}

const Throw = struct {
    way: [2]f64,
    speed: f32,
    up: f32,
    damage: u16,
    /// false: what throws him is louder
    heard: bool = false,
};

fn throws(self: *Arm, context: Context, i: usize, how: Throw) void {
    const scene = context.scene;
    const from = scene.player.feet_middle();
    if (!fight_hit.hit_mob(scene, i, .light, how.damage, 3, from, null)) return;
    if (how.heard) self.din.flings(scene);
    self.claps(scene, i, 0.8);
    if (!scene.mobs.alive(i) or !foe.light(scene.mobs, i)) return;
    const out = fixed.unit_or(fixed.from_floats(narrow(how.way)), .{ fixed.one, 0 });
    const harm = Knocks.slam_harm(how.damage);
    context.knocks.hurl(scene, i, out, fixed.from_float(how.speed), harm);
    self.lifts.up(i, @truncate(scene.tick), how.up, 24);
}

/// what no body keeps up with is made up for as he is drawn
pub fn after_mobs(self: *Arm, context: Context) void {
    const scene = context.scene;
    self.apart = .{ 0, 0 };
    const i = self.on orelse return;
    if (scene.player.zombie.arm.where != .in_hand) return;
    const to = self.palm();
    const at = feet_of(scene, i);
    self.apart = narrow(.{ to[0] - at[0], to[1] - at[1] });
}

// the ground under its open hand
fn palm(self: *const Arm) [2]f64 {
    const wrist = self.bones.joints.wrist();
    const points = self.bones.hand.degrees * deg;
    return .{ wrist[0] + in_palm * trig.cos(points), wrist[1] };
}

/// ticks a wall or a post may keep him from the hand before he falls out of it
const snags_after = 6;

// who hangs in the hand goes where it goes
fn carries(self: *Arm, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const i = self.on orelse return;
    const wrist = self.bones.joints.wrist();
    const his = his_feet(player);
    const to = self.palm();
    // as fast as the arm goes round him
    const step_most = fixed.sub(12);
    const spot = middle_for(scene, i, to);
    if (!foe.keeps(scene, i, spot, step_most, &self.strays, snags_after)) {
        return self.drops();
    }
    const high: f32 = @floatCast(@max(0, wrist[2] - 7));
    self.lifted += (high - self.lifted) * 0.5;
    const over_him = 22;
    const side: f32 = if (wrist[0] < his[0]) -1 else 1;
    const lies: f32 = if (wrist[2] > over_him) 172 else 60;
    self.turned += (lies * side - self.turned) * 0.23;
}

// the first level's: he opens his hand, it opens too
fn lets_lie(self: *Arm, context: Context) void {
    const scene = context.scene;
    if (self.on) |i| self.brought_down(scene, i, fight_form_zombie_arm.dropped_harm, 0.8);
    self.falls_off(context);
}

// down on the ground out of its hand
fn brought_down(self: *Arm, scene: Scene, i: usize, harm: u16, size: f32) void {
    if (!scene.mobs.alive(i)) return;
    const at = scene.mobs.feet(i);
    self.lifted = 0;
    self.turned = 0;
    _ = fight_hit.hit_mob(scene, i, .heavy, harm, 4, scene.player.feet_middle(), null);
    scene.parts.burst(.dust, at, 1, @intFromFloat(@round(6 * size)), 1.2 * size, 0.3);
    scene.parts.burst(.clod, at, 1, @intFromFloat(@round(5 * size)), size, 1);
    scene.juice.shake = @max(scene.juice.shake, @as(u8, @intFromFloat(@round(3 * size))));
}

// once round him, what is in its hand is what it hits with
fn slings(self: *Arm, context: Context, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const sling = fight_form_zombie_arm.sling;
    if (tick == 0) {
        player.dir = back_of(player.dir);
        self.swings_from(player);
    }
    if (tick < sling.begins) return;
    const own = &player.zombie.arm;
    const from = degrees_of(own.swung_from);
    if (tick < sling.ends) {
        const gone = @as(f64, @floatFromInt(tick - sling.begins + 1)) /
            @as(f64, @floatFromInt(sling.ends - sling.begins));
        const angle = from + 180 * gone * gone * (3 - 2 * gone);
        const round = [2]f64{ trig.cos(angle * deg), trig.sin(angle * deg) };
        player.dir = Dig.toward(round);
        if (tick % 6 == 0) {
            const wrist = self.bones.joints.wrist();
            const along = [2]f64{ -round[1], round[0] };
            self.dig.put(.rut1, narrow(.{ wrist[0], wrist[1] }), .{
                .level = 2,
                .dir = Dig.toward(along),
            });
        }
        return self.sweeps(context, angle);
    }
    if (tick != sling.ends) return;
    player.dir = back_of(own.swung_from);
    if (self.on) |i| {
        self.din.flings(scene);
        self.brought_down(scene, i, sling.harm, 1.2);
    }
    self.drops();
}

fn swings_from(self: *Arm, player: *Player) void {
    const had = self.on;
    const turned = self.turned;
    const lifted = self.lifted;
    self.into_hand(player);
    self.on = had;
    self.turned = turned;
    self.lifted = lifted;
    self.met = .empty;
    if (had) |i| self.met.set(i);
    player.zombie.arm.swung_from = player.dir;
}

fn sweeps(self: *Arm, context: Context, angle: f64) void {
    const scene = context.scene;
    const sling = fight_form_zombie_arm.sling;
    const round: Round = .{ .his = his_feet(scene.player), .angle = angle };
    fight_hit.hit_objects_where(scene, .light, round, Round.meets);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i) or self.met.isSet(i)) continue;
        if (!round.has(feet_of(scene, i))) continue;
        self.met.set(i);
        const out = (angle + 70) * deg;
        self.throws(context, i, .{
            .way = .{ trig.cos(out), trig.sin(out) * slant },
            .speed = 2.4,
            .up = 13,
            .damage = sling.harm,
            .heard = true,
        });
        scene.juice.shake = @max(scene.juice.shake, 3);
    }
}

// where what he slings is, `angle` round him
const Round = struct {
    his: [2]f64,
    angle: f64,

    fn has(round: Round, its: [2]f64) bool {
        const sling = fight_form_zombie_arm.sling;
        if (far_of(its, round.his) >= sling.reach) return false;
        const off = [2]f64{ its[0] - round.his[0], (its[1] - round.his[1]) / slant };
        const own = trig.atan2(off[1], off[0]) / deg;
        return @abs(number.past(own - round.angle + 180, 360) - 180) < sling.wide;
    }

    fn meets(round: Round, ground: [2]f32) bool {
        return round.has(.{ ground[0], ground[1] });
    }
};

// the ground about where it comes down
const About = struct {
    at: [2]f64,
    far: f64,

    fn meets(about: About, ground: [2]f32) bool {
        return far_of(.{ ground[0], ground[1] }, about.at) < about.far;
    }
};

// over himself and down behind him
fn hurls(self: *Arm, context: Context, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const hurl = fight_form_zombie_arm.hurl;
    if (tick == 0) {
        player.dir = back_of(player.dir);
        self.swings_from(player);
    }
    const own = &player.zombie.arm;
    const behind = back_of(own.swung_from);
    if (tick == fight_form_zombie_arm.hurl.over_at) player.dir = behind;
    if (tick != hurl.lands_at) return;
    const his = his_feet(player);
    const far = loose_arm.long(3) + 10;
    const way = behind.way();
    const at = [2]f64{
        his[0] + far * @as(f64, @floatFromInt(way[0])),
        his[1] + far * @as(f64, @floatFromInt(way[1])) * slant,
    };
    self.dig.put(.palmbig, narrow(.{ at[0], at[1] + 2 }), .{ .level = 3, .dir = behind });
    self.dig.put(.hurled, narrow(at), .{ .level = 3, .dir = behind, .up = 6 });
    scene.juice.shake = @max(scene.juice.shake, 6);
    const size: i32 = 2 * hurl.beside;
    const spot = fixed.from_floats(narrow(at));
    _ = strikes_things(scene, fixed.box_about(spot, .{ 30, 20 }), hurl.harm, .heavy);
    const about: About = .{ .at = at, .far = hurl.beside };
    fight_hit.hit_objects_where(scene, .heavy, about, About.meets);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        if (self.on) |had| if (had == i) continue;
        const its = feet_of(scene, i);
        if (far_of(its, at) * 2 >= size) continue;
        self.throws(context, i, .{
            .way = .{ @floatFromInt(way[0]), @floatFromInt(way[1]) },
            .speed = 2.2,
            .up = 12,
            .damage = hurl.beside_harm,
        });
    }
    if (self.on) |i| self.brought_down(scene, i, hurl.harm, 1.6);
    self.drops();
}

// up over his head and down on who has the least life left, or into the ground
fn smashes(self: *Arm, context: Context, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = gain_of(player);
    if (tick == 0) {
        const i = self.on orelse return;
        player.dir = faced(player, feet_of(scene, i));
        self.swings_from(player);
        self.target = null;
    }
    const now = fight_form_zombie_arm.smash_of(tick, gain);
    const last = fight_form_zombie_arm.smashes_most[gain] - 1;
    // the last level's first one goes into the ground
    const nth: u2 = fight_form_zombie_arm.round_of(tick);
    const on_ground = nth < last;
    if (tick == 0 or tick == fight_form_zombie_arm.first_ends) {
        self.target = if (on_ground) null else self.weakest(scene);
    }
    if (nth > last) return;
    const lands = fight_form_zombie_arm.smash_lands;
    if (now == null or now.?.tick < lands) return self.steps_to(scene);
    if (now.?.tick == lands) self.comes_down(context, nth == last);
}

/// where it comes down
fn lands_at(player: *const Player) [2]f64 {
    const off = player_form_zombie_arm.smashes_at(player);
    const his = his_feet(player);
    return .{ his[0] + off[0], his[1] + off[1] };
}

fn weakest(self: *const Arm, scene: Scene) ?u8 {
    const at = lands_at(scene.player);
    var best: ?u8 = null;
    var least: u32 = std.math.maxInt(u32);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        if (self.on) |had| if (had == i) continue;
        const wide = @as(f64, @floatFromInt(scene.mobs.row(i).base[2])) / 2;
        const reach = fight_form_zombie_arm.steps_most + wide;
        if (far_of(feet_of(scene, i), at) >= reach) continue;
        const left = scene.mobs.hp[i];
        if (left >= least) continue;
        least = left;
        best = @intCast(i);
    }
    return best;
}

// he shuffles under his load till it hangs over him he means
fn steps_to(self: *Arm, scene: Scene) void {
    const i = self.target orelse return;
    if (!scene.mobs.alive(i)) {
        self.target = null;
        return;
    }
    const at = lands_at(scene.player);
    const its = feet_of(scene, i);
    const off = fixed.from_floats(narrow(.{ its[0] - at[0], its[1] - at[1] }));
    const most = fixed.sub(0.9);
    const length = @min(fixed.len(off), most);
    if (length == 0) return;
    scene.player.move_by(fixed.scale(fixed.unit_or(off, .{ 0, 0 }), length), scene.solid);
}

fn comes_down(self: *Arm, context: Context, is_last: bool) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = gain_of(player);
    const level = gain + 1;
    const from = player.feet_middle();
    var at = lands_at(player);
    const hits = if (self.target) |i| hits: {
        const wide = @as(f64, @floatFromInt(scene.mobs.row(i).base[2])) / 2;
        break :hits scene.mobs.alive(i) and far_of(feet_of(scene, i), at) < 14 + wide;
    } else false;
    if (hits) at = feet_of(scene, self.target.?);
    const spot = narrow(at);
    const up: f32 = if (hits) 10 else 4;
    self.dig.put(.crater, .{ spot[0], spot[1] + 1 }, .{ .level = if (hits) 1 else level });
    if (!hits) self.dig.put(.palm, .{ spot[0], spot[1] + 3 }, .{
        .level = level,
        .dir = player.dir,
    });
    self.dig.put(.smash, spot, .{ .level = level, .up = up });
    const ground = fixed.from_floats(spot);
    scene.parts.burst(.clod, ground, 1, 5 + 3 * @as(usize, gain), 1.4, 1.4);
    scene.parts.burst(.dust, ground, 1, 8, 1.4, 0.4);
    scene.juice.shake = @max(scene.juice.shake, 4 + @as(u8, gain));
    ArmDin.smashes(scene, is_last);

    const damage = fight_form_zombie_arm.smash_damage(gain, self.climbed);
    _ = strikes_things(scene, fixed.box_about(ground, .{ 26, 18 }), damage, .heavy);
    const about: About = .{ .at = at, .far = fight_form_zombie_arm.beside[gain] };
    fight_hit.hit_objects_where(scene, .heavy, about, About.meets);
    if (hits) _ = fight_hit.hit_mob(scene, self.target.?, .heavy, damage, 4, from, null);
    if (gain > 0) for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        if (self.on) |had| if (had == i) continue;
        if (hits and self.target.? == i) continue;
        const its = feet_of(scene, i);
        if (far_of(its, at) >= fight_form_zombie_arm.beside[gain]) continue;
        self.throws(context, i, .{
            .way = .{ its[0] - at[0], (its[1] - at[1]) * 0.6 },
            .speed = 2,
            .up = 12,
            .damage = fight_form_zombie_arm.beside_damage,
        });
    };
    const i = self.on orelse return;
    self.brought_down(scene, i, fight_form_zombie_arm.held_damage(gain, self.climbed, hits), 1);
    if (!is_last and scene.mobs.alive(i)) return;
    self.drops();
    if (!scene.mobs.alive(i)) return;
    const out = player.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
    context.knocks.hurl(scene, i, out, fixed.sub(1.2), Knocks.slam_harm(damage));
    self.lifts.up(i, @truncate(scene.tick), 9, 24);
}

/// px mob i is off the ground: in the hand, or thrown
pub fn height(self: *const Arm, i: usize, tick: u32) f32 {
    if (self.on) |had| if (had == i) return self.lifted;
    return self.lifts.height(i, tick);
}

/// px off from where mob i stands it is drawn: at the hand that has it
pub fn apart_of(self: *const Arm, i: usize) [2]f32 {
    const had = self.on orelse return .{ 0, 0 };
    return if (had == i) self.apart else .{ 0, 0 };
}

/// how far mob i lies turned over in the hand, in turns
pub fn turn_of(self: *const Arm, i: usize) ?f32 {
    const had = self.on orelse return null;
    return if (had == i) self.turned / 360 else null;
}

test {
    _ = Bones;
    _ = @import("test_arm.zig");
    _ = @import("test_arm_heard.zig");
}
