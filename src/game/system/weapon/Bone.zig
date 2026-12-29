//! the werewolf's bone in the run: swings sharpen it, a lunge breaks it, buried the grave answers

const Bone = @This();

// it was in his mouth since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
traces: Traces = .{},
lifts: Lifts = .{},
grave: Grave = .{},
/// who the grave has now, and who its arm draws down
held: Mobs.Set = .empty,
dragged: Mobs.Set = .empty,
bits: [bits_most]Bit = @splat(.{}),
next_bit: u8 = 0,
// the bone a tick ago, the tugs of the last hold
count: u2 = 0,
pulled: u2 = 0,

const std = @import("std");
const trig = @import("engine:trig.zig");
const fresh = @import("fresh.zig");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_wolf_bone = @import("../../fight/form/wolf/bone.zig");
const wolf_pack = @import("../../art/form/wolf/pack.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Status = @import("../../entity/Status.zig");
const Player = @import("../../Player.zig");
const player_form_wolf = @import("../../player/form/wolf.zig");
const system_fx_particle = @import("../fx/particle.zig");
const fight_hit = @import("../fight/hit.zig");
const foe = @import("foe.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const Blow = @import("Blow.zig");
const Bite = @import("Bite.zig");
const Beat = @import("Beat.zig");
const Lifts = @import("Lifts.zig");
const weapon_marks = @import("marks.zig");
const bone_din = @import("Bone/din.zig");
const Grave = @import("Bone/Grave.zig");
const Bit = @import("Bone/Bit.zig");
const Staff = @import("Staff.zig");

const Traces = weapon_marks.Of(.bonefx, 40);
const Fx = wolf_pack.Of(.bonefx);
// over this the oldest goes
const bits_most = 48;

/// px over the ground a foe hangs in the hand, and px to each side of the hole it is crowded into
const hangs = 5;
const crowded = 10;
/// subpixels a tick the hand draws who it has in, and the arm at its quickest
const hand_pull = fixed.sub(1.5);
const arm_pull = fixed.sub(7);
/// px from the hole on that what the arm draws is under it
const under_at = 8;
/// px ahead of his feet, and nearer the eye, where the point breaks off by level
const point_across = [wolf_pack.levels][2]i32{ .{ 34, 6 }, .{ 43, 17 }, .{ 68, 3 } };
const point_down = [wolf_pack.levels]i32{ 24, 36, 40 };
const point_up = [wolf_pack.levels]i32{ -24, -31, -48 };

pub fn reset(self: *Bone, context: Context) void {
    if (self.awake) fresh.put(self);
    if (context.held == .bone) context.scene.player.beast.how.count = 0;
}

/// px mob i is off the ground: thrown, or up in the hand
pub fn height(self: *const Bone, i: usize, tick: u32) f32 {
    if (self.held.isSet(i)) return hangs * self.grave.risen();
    return self.lifts.height(i, tick);
}

/// what a blow of his reaches, on its own ticks
pub fn blade(_: *Bone, context: Context, box: ?[4]i32) ?[4]i32 {
    const player = context.scene.player;
    if (context.held != .bone or player.mode != .attack) return box;
    const blow = fight_form_wolf_bone.blow_at(player.move, player.mode_ticks, player.gain) orelse
        return null;
    const at = fixed.px(player.feet_middle());
    const side = blow.side;
    // up and down the field is seen shorter
    const deep = @divTrunc(blow.reach * 3, 4);
    return switch (player.dir) {
        .right => .{ at[0], at[1] - side - 4, blow.reach, 2 * side },
        .left => .{ at[0] - blow.reach, at[1] - side - 4, blow.reach, 2 * side },
        .down => .{ at[0] - side, at[1], 2 * side, deep },
        .up => .{ at[0] - side, at[1] - deep, 2 * side, deep },
    };
}

/// a chipped one cuts: twice as much
pub fn bite(_: *const Bone, context: Context, base: u16, _: ?usize, _: @Vector(2, i32)) Bite {
    const player = context.scene.player;
    const swings = player.move != fight_form_wolf_bone.lunges;
    const count = if (swings) player.beast.how.count else fight_form_wolf_bone.sharp;
    return .{
        .damage = if (swings) fight_form_wolf_bone.harm(base, count) else base,
        .sound = bone_din.hit_id(count, player.gain),
    };
}

pub fn cut(self: *Bone, context: Context, blow: Blow) void {
    if (!blow.went_in) return;
    const scene = context.scene;
    const player = scene.player;
    const i = blow.mob;
    const through = player.move == fight_form_wolf_bone.lunges;
    const blunt = player.beast.how.count == fight_form_wolf_bone.blunt;
    if (through) {
        self.gash(scene, i, .thru);
        self.gash(scene, i, .thrust);
    } else if (blunt) {
        self.gash(scene, i, .throw);
    } else {
        self.gash(scene, i, .cut);
        self.gash(scene, i, .slash);
    }
    const middle = scene.mobs.middle(i);
    const foot = scene.mobs.foot_y(i);
    const up = fixed.float_of(foot - middle[1]);
    self.chips(scene, .{ middle[0], foot }, up, .{ .count = 4, .power = 1.3, .spread = 1.6 });
    self.wisps(scene, .{ middle[0], foot }, up, 2);
    if (!through and blunt and scene.mobs.alive(i) and foe.light(scene.mobs, i)) {
        self.lifts.up(i, scene.tick, 7, 22);
    }
}

// a blow's picture on the body of mob i, the way he struck
fn gash(self: *Bone, scene: Scene, i: usize, strip: Fx.Move) void {
    const middle = scene.mobs.middle(i);
    const foot = scene.mobs.foot_y(i);
    const dir = scene.player.dir;
    // the cut itself is drawn from one side alone
    const one_side = strip == .slash or strip == .crush;
    self.traces.leave(scene, .{
        .strip = strip,
        .at = .{ middle[0], foot },
        .up = @divTrunc(foot - middle[1], fixed.one),
        .facing = if (one_side) .right else weapon_marks.facing_of(dir),
        .flip = dir == .left,
    });
}

pub fn step(self: *Bone, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .wolf and context.held == .bone;
    if (!self.awake and !his) return;
    self.awake = true;
    const news = self.beat.step(player, his);
    if (news.ended) |move| self.leaves(scene, move);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.act(scene, span.move, @intCast(tick));
    };
    self.traces.step();
    for (&self.bits) |*bit| bit.step();
    self.lies_there(context);
    if (!his) return;
    self.sharpens(scene);
    self.lives(scene);
}

// it splits as it gets sharper, it breaks when it is too sharp
fn sharpens(self: *Bone, scene: Scene) void {
    const player = scene.player;
    const count = player.beast.how.count;
    defer self.count = count;
    if (player.mode != .attack or count == self.count) return;
    if (count == fight_form_wolf_bone.stump) return self.breaks(scene);
    if (count < self.count) return;
    bone_din.chips(scene, count);
    const gnaws = player.move == fight_form_wolf_bone.gnaws;
    const long: f32 = @floatFromInt(fight_form_wolf_bone.reach[player.gain]);
    const ahead: f32 = if (gnaws) 20 else 12 + long * 0.7;
    const at = ahead_of(player, @intFromFloat(ahead));
    self.chips(scene, at, if (gnaws) 4 else 9, .{ .count = 6, .power = 1.2, .spread = 2.1 });
}

// the point meets the ground: a piece of it stays standing in the turf
fn breaks(self: *Bone, scene: Scene) void {
    const player = scene.player;
    const gain = player.gain;
    bone_din.say(scene, "breaks");
    const off: @Vector(2, i32) = switch (player.dir) {
        .right => point_across[gain],
        .left => .{ -point_across[gain][0], point_across[gain][1] },
        .down => .{ 0, point_down[gain] },
        .up => .{ 0, point_up[gain] },
    };
    const at = player.feet_middle() + fixed.from_px(off);
    self.traces.lie(scene, .dents0, at, player.dir);
    self.traces.leave(scene, .{
        .strip = .point,
        .at = at,
        .up = 0,
        .facing = weapon_marks.facing_of(player.dir),
        .flip = player.dir == .left,
    });
    self.chips(scene, at, 5, .{ .count = 9, .power = 1.2, .spread = 2.1 });
    earth(scene, at, 3);
    scene.juice.hit_stop = @max(scene.juice.hit_stop, 4);
    shake(scene, 4);
}

fn act(self: *Bone, scene: Scene, move: combat.Move, tick: u32) void {
    const player = scene.player;
    const gain = player.gain;
    switch (fight_form_wolf_bone.act_of(move) orelse return) {
        .swing1, .swing2 => self.airs(scene, move, tick),
        .lunges => {
            self.airs(scene, move, tick);
            const back = player.dir.way() * @as(@Vector(2, i32), @splat(-8));
            const at = player.feet_middle() + fixed.from_px(back);
            if (tick == fight_form_wolf_bone.lands_at(.lunge, gain)) earth(scene, at, 4);
            if (tick != fight_form_wolf_bone.ticks_of(.lunge, gain) or !player.landed) return;
            self.traces.lie(scene, .dents1, ahead_of(player, 4), player.dir);
        },
        .mends => {
            if (tick == 0 and gain < 2) self.traces.leave(scene, .{
                .strip = .whirl,
                .at = player.feet_middle(),
                .up = 0,
                .facing = weapon_marks.facing_of(player.dir),
                .flip = player.dir == .left,
            });
            const at = fight_form_wolf_bone.mended_at(gain);
            if (tick == at - 4) bone_din.say(scene, "mends");
            if (tick != at) return;
            self.chips(scene, ahead_of(player, 10), 14, .{ .count = 4, .power = 0.4, .lift = 1 });
            self.wisps(scene, ahead_of(player, -30), 8, 3);
        },
        .gnaws => self.grinds(scene, tick),
        .rests => {},
        .buries => {
            const at = fight_form_wolf_bone.buried_at(gain);
            if (tick < at) return;
            if (tick == at) {
                self.opens(scene, .open);
                self.grave.fed = fight_form_wolf_bone.parts_of(move).?;
                self.grave.parts = fight_form_wolf_bone.parts_at(move, gain);
            }
            const paws = tick - at;
            if (paws < fight_form_wolf_bone.waits_below and paws % 6 == 2) throws_back(scene);
            if (tick == fight_form_wolf_bone.out_at(move, gain)) {
                self.grave.taken = true;
                self.chips(scene, self.grave.at, 4, .{ .count = 3, .power = 0.6, .lift = 1.2 });
                earth(scene, self.grave.at, 4);
            }
        },
        .pulls => {
            const at = fight_form_wolf_bone.pulled_from(gain);
            if (tick < at) return;
            if (tick == at) {
                self.pulled = 0;
                self.opens(scene, .tugged);
            }
            const paws = tick - at;
            if (paws < fight_form_wolf_bone.waits_below and paws % 6 == 2) throws_back(scene);
            self.tugs(scene, tick);
        },
        .heaves => {
            if (tick == 0) {
                bone_din.say(scene, "heaves");
                if (self.grave.state == .none) self.opens(scene, .arm_up);
                self.grave.opens(.arm_up, self.grave.at, player.dir);
                self.grave.taken = true;
                self.chips(scene, self.grave.at, 6, .{ .count = 5, .power = 0.8, .lift = 1.3 });
            }
            if (tick < 16 and tick % 4 == 0) earth(scene, self.grave.at, 2);
        },
    }
}

fn airs(_: *const Bone, scene: Scene, move: combat.Move, tick: u32) void {
    const ahead = tick + bone_din.swing_ahead;
    const blow = fight_form_wolf_bone.blow_at(move, ahead, scene.player.gain) orelse return;
    if (blow.at == ahead) bone_din.say(scene, "swing");
}

// a jerk of the head each ten ticks, what he grinds off flies
fn grinds(self: *Bone, scene: Scene, tick: u32) void {
    const player = scene.player;
    const down = 14;
    if (tick < down) return;
    const gnawed = tick - down;
    if (gnawed % bone_din.gnaws_again == 0) bone_din.say(scene, "gnaws");
    if (gnawed % 10 != 4) return;
    const at = ahead_of(player, 20);
    self.chips(scene, at, 4, .{ .count = 2, .power = 1.2, .spread = 1, .lift = 1.2 });
    scene.parts.burst(.spark, at, 4, 2 + @as(usize, player.gain), 1.1, 0.8);
}

// the hole before his feet, the bone in it
fn opens(self: *Bone, scene: Scene, state: Grave.State) void {
    const player = scene.player;
    const at = ahead_of(player, fight_form_wolf_bone.hole_ahead);
    self.grave = .{ .level = player.gain + 1 };
    self.grave.opens(state, at, player.dir);
    self.held = .empty;
    self.dragged = .empty;
    if (state == .arm_up) return;
    bone_din.say(scene, "buries");
    self.traces.lie(scene, .dents1, at, .right);
    earth(scene, at, 5);
    scene.juice.hit_stop = @max(scene.juice.hit_stop, 3);
    shake(scene, 5);
}

fn tugs(self: *Bone, scene: Scene, tick: u32) void {
    const gain = scene.player.gain;
    const from = fight_form_wolf_bone.tugs_from(gain);
    if (tick < from) return;
    const most = fight_form_wolf_bone.most[gain];
    self.pulled = fight_form_wolf_bone.tugs(tick, gain);
    const long = fight_form_wolf_bone.tug_ticks;
    const starts = (tick - from) % long == 0;
    if (self.pulled == most) {
        if (starts and tick == from + long * @as(u32, most)) shake(scene, 4);
        return;
    }
    if (gain == 2) self.grave.tug(self.pulled);
    if (!starts) return;
    if (self.pulled > 0) shake(scene, 4);
    if (gain == 2 and self.pulled > 0) bone_din.comes(scene, self.pulled - 1, 3, self.grave.at);
    bone_din.tugs(scene, self.pulled);
    earth(scene, self.grave.at, 2 + @as(usize, self.pulled));
}

// a bury or a hold is over, or broken off: the bone is out of the ground
fn leaves(self: *Bone, scene: Scene, move: combat.Move) void {
    const player = scene.player;
    if (self.grave.state == .none or self.grave.taken) return;
    switch (fight_form_wolf_bone.act_of(move) orelse return) {
        .buries => {},
        .pulls => {
            const heaves = player.mode == .attack and player.move == fight_form_wolf_bone.heaves;
            if (heaves) return;
            self.grave.lets_go();
        },
        .swing1, .swing2, .lunges, .mends, .gnaws, .rests, .heaves => return,
    }
    self.grave.taken = true;
    // what was in the ground comes out of it blunt, left there or not
    if (player.beast.held.set == .bone) player.beast.how.count = fight_form_wolf_bone.blunt;
}

// what lies there goes on by itself, whatever he does
fn lies_there(self: *Bone, context: Context) void {
    const scene = context.scene;
    const grave = &self.grave;
    if (grave.state == .none) return;
    switch (grave.step()) {
        .none, .gone => {},
        .comes => {
            bone_din.comes(scene, grave.part, grave.level, grave.at);
            earth(scene, grave.at, 5);
            shake(scene, 3 + 2 * @as(usize, grave.part));
        },
        .shut => self.shuts(scene),
        .arm_down => self.falls(context),
        .sinks => if (!grave.arm_out() or grave.brow > 0) {
            bone_din.say_from(scene, "sinks", grave.level, grave.at);
        },
    }
    if (grave.state == .rises and grave.age % 6 == 0) {
        if (grave.part == 2) self.heaves_land(scene) else earth(scene, grave.at, 2);
    }
    if (grave.brow > 0 and grave.brow_sinks == 0 and grave.state == .tugged and
        scene.tick % 6 == 0) self.heaves_land(scene);
    if (grave.holds()) self.grips(scene) else self.held = .empty;
    // they lie under the hand till its fingers draw
    if (grave.state == .arm_lies) self.lie(scene);
    if (grave.state == .arm_back) self.draws(scene);
    if (grave.level < 3 or grave.state == .none) return;
    if (scene.tick % 12 == 0) {
        const off = scene.parts.range(-12, 12);
        self.light(.wisp, .{ x_of(grave.at, off), fixed.float_of(grave.at[1]), 2 }, 0);
    }
    if (grave.brow_up() and scene.tick % 14 == 0) {
        const side: f32 = if (scene.tick % 28 == 0) 1 else -1;
        const at = grave.brow_at();
        const off = side * scene.parts.range(40, 56);
        self.light(.wisp, .{ x_of(at, off), fixed.float_of(at[1]) + 3, 0 }, side * 0.07);
    }
}

fn x_of(at: @Vector(2, i32), off: f32) f32 {
    return fixed.float_of(at[0]) + off;
}

// sods roll off his brow, the land goes up behind him
fn heaves_land(self: *const Bone, scene: Scene) void {
    const at = self.grave.brow_at();
    shake(scene, 3);
    for ([_]f32{ -1, 1 }) |side| {
        const inner = fixed.from_floats(.{ side * scene.parts.range(10, 52), 3 });
        const outer = fixed.from_floats(.{ side * scene.parts.range(38, 58), 3 });
        scene.parts.burst(.clod, at + inner, 2, 2, 0.8, 0.5);
        scene.parts.burst(.leaf_lime, at + outer, 3, 2, 0.8, 0.8);
        scene.parts.burst(.dust, at + fixed.from_floats(.{ side * 48, 4 }), 1, 2, 0.6, 0.2);
    }
}

// bone fingers have it: whatever it was at, it comes along, walls stop it
fn drags(scene: Scene, i: usize, to: @Vector(2, i32), pace: i32) void {
    const far = fixed.distance(to, scene.mobs.middle(i));
    scene.mobs.reel(i, to, @min(far, pace), 3, scene.solid);
}

fn reached(self: *const Bone, scene: Scene, i: usize) bool {
    const reach = self.grave.reach();
    const off = @abs(ground(scene, i) - fixed.px(self.grave.at));
    return off[0] < reach[0] and off[1] < reach[1];
}

// who stands there is held; a big one is, but not drawn in
fn grips(self: *Bone, scene: Scene) void {
    const hole = self.grave.at;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) {
            self.held.unset(i);
            continue;
        }
        if (!self.held.isSet(i) and !self.reached(scene, i)) continue;
        const middle = scene.mobs.middle(i);
        if (!foe.light(scene.mobs, i)) {
            if (self.reached(scene, i)) foe.hold(scene, i, middle, 0);
            continue;
        }
        self.held.set(i);
        const across = std.math.clamp(
            middle[0] - hole[0],
            -crowded * fixed.one,
            crowded * fixed.one,
        );
        const feet = hole + @Vector(2, i32){ across, fixed.one };
        drags(scene, i, feet + middle - scene.mobs.feet(i), hand_pull);
    }
}

fn shuts(self: *Bone, scene: Scene) void {
    const grave = &self.grave;
    const gain: usize = grave.level - 1;
    const harm = fight_form_wolf_bone.shut_harm(grave.fed, gain);
    bone_din.say_from(scene, "shuts", grave.level, grave.at);
    shake(scene, 6 + 2 * @as(usize, grave.parts));
    const wide: @Vector(2, i32) = grave.reach();
    fight_hit.hit_objects(scene, fixed.box_about(grave.at, wide + wide), .big);
    var met = false;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        if (!self.held.isSet(i) and !self.reached(scene, i)) continue;
        met = true;
        self.crushed(scene, i, harm, grave.fed >= fight_form_wolf_bone.shut_kills_from);
    }
    self.held = .empty;
    if (met) scene.juice.hit_stop = @max(scene.juice.hit_stop, 4);
    if (!met) self.wisps(scene, grave.at, 8, 2);
}

// a small one breaks if it `kills`, a big one lies stunned
fn crushed(self: *Bone, scene: Scene, i: usize, harm: u16, kills: bool) void {
    const small = foe.light(scene.mobs, i);
    const taken = if (small and kills) @max(harm, scene.mobs.hp[i]) else harm;
    self.gash(scene, i, .crush);
    self.chips(scene, scene.mobs.feet(i), 8, .{ .count = 5, .power = 1.2, .lift = 1.4 });
    _ = fight_hit.hit_mob(scene, i, .big, taken, 4, self.grave.at, null);
    if (!small and scene.mobs.alive(i)) stuns(scene, i);
}

fn stuns(scene: Scene, i: usize) void {
    const max = Status.max_for(scene.mobs.kind[i], .stun);
    _ = scene.statuses.stun(.mob(i), max, max);
}

/// px mob i stands from the hole along the arm's line, and to its side
fn along_arm(self: *const Bone, scene: Scene, i: usize) [2]i32 {
    const off = ground(scene, i) - fixed.px(self.grave.at);
    // up and down the field is seen shorter
    return switch (self.grave.dir) {
        .right => .{ off[0], off[1] },
        .left => .{ -off[0], off[1] },
        .down => .{ @divTrunc(off[1] * 4, 3), off[0] },
        .up => .{ @divTrunc(-off[1] * 4, 3), off[0] },
    };
}

// the arm is down: at the first level it throws them, later they lie under its hand
fn falls(self: *Bone, context: Context) void {
    const scene = context.scene;
    const grave = &self.grave;
    const gain: usize = grave.level - 1;
    const long = fight_form_wolf_bone.arm_long[gain];
    const harm = fight_form_wolf_bone.arm_harm(self.pulled, gain);
    bone_din.say_from(scene, "arm", grave.level, grave.at);
    shake(scene, 12 + 3 * gain);
    const line = grave.dir.way() * @Vector(2, i32){ 4, 3 };
    const share: @Vector(2, i32) = @splat(@divTrunc(long, 5));
    const hand = grave.at + fixed.from_px(line * share);
    // both stand behind what lies there
    const lower = @Vector(2, i32){ 0, 4 * fixed.one };
    self.traces.leave(scene, .{
        .strip = .wall,
        .at = grave.at - lower,
        .up = -4,
        .facing = weapon_marks.facing_of(grave.dir),
        .flip = grave.mirrored(),
    });
    self.traces.leave(scene, .{ .strip = .crown, .at = hand - lower, .up = -4 });
    self.traces.lie(scene, .dents2, hand, grave.dir);
    earth(scene, hand, 8);
    self.wisps(scene, hand, 6, 4);
    const side = fight_form_wolf_bone.arm_side;
    fight_hit.hit_objects(scene, Staff.ahead_at(grave.at, grave.dir, 0, long, side), .big);
    var met = false;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        const off = self.along_arm(scene, i);
        if (off[0] <= -8 or off[0] >= long + 8) continue;
        if (@abs(off[1]) >= side) continue;
        met = true;
        const small = foe.light(scene.mobs, i);
        if (small and gain >= fight_form_wolf_bone.arm_drags_from) {
            self.pinned(scene, i, harm);
            continue;
        }
        self.crushed(scene, i, harm, false);
        if (!small or !scene.mobs.alive(i)) continue;
        self.lifts.up(i, scene.tick, 16, 28);
        const way = grave.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
        context.knocks.hurl(scene, i, way, fixed.sub(2.6), harm / 2);
    }
    scene.juice.hit_stop = @max(scene.juice.hit_stop, @as(u8, if (met) 6 else 3));
}

// it lies flat under the hand and lives: what kills it waits in the hole
fn pinned(self: *Bone, scene: Scene, i: usize, harm: u16) void {
    self.gash(scene, i, .crush);
    const taken = @min(harm, scene.mobs.hp[i] - 1);
    if (taken > 0) _ = fight_hit.hit_mob(scene, i, .big, taken, 4, self.grave.at, null);
    if (scene.mobs.alive(i)) self.dragged.set(i);
}

fn lie(self: *const Bone, scene: Scene) void {
    for (0..scene.mobs.n) |i| {
        if (self.dragged.isSet(i) and scene.mobs.alive(i)) drags(scene, i, scene.mobs.middle(i), 0);
    }
}

// the fingers hook into the turf, all under them goes back into the hole with them
fn draws(self: *Bone, scene: Scene) void {
    const grave = &self.grave;
    const gain: usize = grave.level - 1;
    if (gain < fight_form_wolf_bone.arm_drags_from) return;
    const long: f32 = @floatFromInt(fight_form_wolf_bone.arm_long[gain]);
    const share = grave.out();
    const way = grave.dir.way();
    const reach: i32 = @intFromFloat(long * share);
    if (grave.age % 6 == 2) {
        const far: @Vector(2, i32) = .{ reach, @divTrunc(reach * 3, 4) };
        const at = grave.at + fixed.from_px(way * far);
        self.traces.lie(scene, .dents0, at, grave.dir);
        earth(scene, at, 2);
    }
    for (0..scene.mobs.n) |i| {
        if (!self.dragged.isSet(i)) continue;
        if (!scene.mobs.alive(i)) {
            self.dragged.unset(i);
            continue;
        }
        const off = self.along_arm(scene, i)[0];
        if (off < under_at or grave.age >= draws_ticks) {
            self.dragged.unset(i);
            self.crushed(scene, i, fight_form_wolf_bone.arm_harm(self.pulled, gain), true);
            shake(scene, 5);
            continue;
        }
        // the hand has it by where it lies: no further out than the fingers are
        const far = @min(off, @max(reach, 0));
        const to = grave.at + fixed.from_px(way * @Vector(2, i32){ far, @divTrunc(far * 3, 4) });
        const middle = scene.mobs.middle(i);
        drags(scene, i, to + middle - scene.mobs.feet(i), arm_pull);
    }
}
// the hand is gone after them: who hung on something goes down where it is
const draws_ticks = 25;

fn ahead_of(player: *const Player, px: i32) @Vector(2, i32) {
    const far: @Vector(2, i32) = .{ px, @divTrunc(px * 3, 4) };
    return player.feet_middle() + fixed.from_px(player.dir.way() * far);
}

fn ground(scene: Scene, i: usize) @Vector(2, i32) {
    return fixed.px(.{ scene.mobs.middle(i)[0], scene.mobs.foot_y(i) });
}

fn shake(scene: Scene, amount: usize) void {
    scene.juice.shake = @max(scene.juice.shake, @as(u8, @intCast(amount)));
}

fn earth(scene: Scene, at: @Vector(2, i32), count: usize) void {
    if (!scene.wetness.is_water(fixed.px(at))) scene.parts.burst(.clod, at, 1, count, 1.1, 1.5);
    system_fx_particle.kick_up_ground(
        scene.parts,
        scene.wetness,
        at,
        0,
        std.math.pi,
        1 + count / 2,
    );
}

// both paws by turns, the earth goes out behind him
fn throws_back(scene: Scene) void {
    const player = scene.player;
    const at = ahead_of(player, 15);
    const way = way_of(player.dir);
    const back: f32 = @floatCast(trig.atan2(-way[1], -way[0]));
    system_fx_particle.kick_up_ground(scene.parts, scene.wetness, at, back, 0.5, 5);
    if (scene.wetness.is_water(fixed.px(at))) return;
    scene.parts.spray(.clod, at, 1, 4, back, 0.5, 1.5, 1.5);
}

/// `power` px a tick along the way he looks, `lift` up, `spread` radians in all
const Throw = struct { count: usize, power: f32, lift: f32 = 1.1, spread: f32 = 2.1 };

/// what splits off flies ahead
fn chips(self: *Bone, scene: Scene, at: @Vector(2, i32), up: f32, throw: Throw) void {
    const parts = scene.parts;
    const x, const y = fixed.to_float(at);
    const way = way_of(scene.player.dir);
    for (0..throw.count) |nth| {
        const angle = parts.range(-0.5, 0.5) * throw.spread;
        const power = throw.power * parts.range(0.5, 1.2);
        const ahead = @as(f32, @floatCast(trig.cos(angle))) * power;
        const rise: f32 = @floatCast(trig.sin(angle));
        const aside = parts.range(-0.35, 0.35);
        self.put(.{
            .at = .{ x, y + parts.range(-1, 1), @max(0, up) },
            .way = .{
                way[0] * ahead + way[1] * aside,
                (way[1] * ahead + way[0] * aside * 0.5) * 0.75,
                throw.lift * parts.range(0.4, 1.2) + rise * power * 0.5,
            },
            .shape = @intCast(nth & 3),
            .flip = scene.player.dir == .left,
            .level = scene.player.gain + 1,
            .age = 0,
        });
    }
}

fn way_of(dir: SheetStrip.Dir) [2]f32 {
    return @as(@Vector(2, f32), @floatFromInt(dir.way()));
}

// cold light out of a blow, only the third level has it
fn wisps(self: *Bone, scene: Scene, at: @Vector(2, i32), up: f32, count: usize) void {
    if (scene.player.gain < 2) return;
    const x, const y = fixed.to_float(at);
    for (0..count) |_| {
        const off = scene.parts.range(-7, 7);
        const high = up + scene.parts.range(-3, 5);
        self.light(.wisp, .{ x + off, y, @max(0, high) }, scene.parts.range(-0.3, 0.3));
    }
}

fn light(self: *Bone, kind: Bit.Kind, at: [3]f32, drift: f32) void {
    self.put(.{
        .at = at,
        .way = .{ drift, 0, 0.25 },
        .kind = kind,
        .shape = @intCast(self.next_bit % 3),
        .level = 3,
        .age = 0,
    });
}

fn put(self: *Bone, bit: Bit) void {
    self.bits[self.next_bit] = bit;
    self.next_bit = (self.next_bit + 1) % bits_most;
}

// what falls off it while he only carries it
fn lives(self: *Bone, scene: Scene) void {
    const player = scene.player;
    if (player.mode == .attack or player.mode == .morph) return;
    const x, const y = fixed.to_float(player.feet_middle());
    const mouth = player_form_wolf.shown(player).look().mark(.mouth);
    const mouth_x: f32 = @floatFromInt(mouth[0]);
    const mirrored = player_form_wolf.mirrored(player);
    const side = if (mirrored) -mouth_x else mouth_x;
    const at: [3]f32 = .{ x + side, y + 1, @floatFromInt(-mouth[1]) };
    const way = way_of(player.dir);
    if (player.gain < 2) {
        const falls_now = if (player.gain == 0) scene.tick % 46 == 0 else scene.tick % 26 == 0;
        if (!falls_now) return;
        var bit: Bit = .{
            .at = .{ at[0] + way[0] * 8, at[1] + @max(0, way[1]) * 5, @max(2, at[2] - 4) },
            .way = .{ scene.parts.range(-0.15, 0.15), 0, 0.15 },
            .level = player.gain + 1,
            .age = 0,
        };
        // of the jaw a drop, no tooth
        bit.shape = @intCast(scene.tick & 2);
        self.put(bit);
        return;
    }
    const behind = -way[0] * scene.parts.range(4, 34);
    if (scene.tick % 10 == 0) {
        const up = scene.parts.range(4, 9);
        self.light(.mote, .{ at[0] + behind, at[1] + 2, up }, scene.parts.range(-0.07, 0.07));
    }
    // the end of the spine draws a line behind him
    const goes = player.mode == .walk or player.mode == .run;
    if (!goes or player.hop_lift() > 0 or scene.tick % 8 != 0) return;
    const furrows = [_]Fx.Move{ .furrow0, .furrow1, .furrow2 };
    const spot = ahead_of(player, -26) + fixed.from_px(.{ 0, 3 });
    self.traces.lie(scene, furrows[(scene.tick >> 3) % 3], spot, player.dir);
}

test {
    _ = @import("test_bone.zig");
}
