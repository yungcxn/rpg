//! the cyborg's drill in the run: the thrusts, the bit in the foe, the flight, the way below

// a move of this arm was made since the last reset: only then anything here can be live
awake: bool = false,
burrow: Burrow = .{},
tosses: Tosses = .{},
// whom this blow struck
struck: Shots.Struck = .empty,
// the bit stands in a foe: it stays at its tip
bored: bool = false,
// bites of the held bit so far
bites: u8 = 0,
// the flight: how many it threw up, a big one ended it before its time
threw: u8 = 0,
stopped: bool = false,
// its great last blow was heard
ended: bool = false,
// blows heard so far: which take the next one plays
takes: u8 = 0,
// the bit turned in his hand as he was seen last
turns: bool = false,
// px he is over the ground, below 0 in it: the drawing cuts him off at the grass
height: f32 = 0,
blade: Blade = .{},
flown: Flown = .{},
marks: [marks_most]Mark = @splat(.{}),
next_mark: u8 = 0,
// the move's tick acted on last: a hit stop holds his tick, not the systems'
seen: ?Seen = null,

const Drill = @This();

const std = @import("std");
const ease = @import("engine:ease.zig");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const combat = @import("../../fight/combat.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Shots = @import("../../entity/Shots.zig");
const Player = @import("../../Player.zig");
const fight_form_cyborg_drill = @import("../../fight/form/cyborg/drill.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const Staff = @import("Staff.zig");
const Tosses = @import("Tosses.zig");
const foe = @import("foe.zig");
const point = @import("point.zig");
const spun = @import("spun.zig");
const loose_earth = @import("../../art/form/cyborg/drill/loose_earth.zig");
const Burrow = @import("Drill/Burrow.zig");
const motor = @import("Drill/motor.zig");
const fight_hit = @import("../fight/hit.zig");

const Seen = struct { move: combat.Move, ticks: u32 };

const marks_most = 16;
pub const mark_ticks = 80;
/// refused: water or boards under him, he does not go down; dug: the hole he went in by
pub const Kind = enum { thrust, bite, land, last, passed, stopped, refused, dug, burst, struck };

/// what went off lately, the oldest one's place taken: px where it is seen and its ground under it
pub const Mark = struct {
    live: bool = false,
    kind: Kind = .thrust,
    tick: u32 = 0,
    at: [2]f32 = .{ 0, 0 },
    ground: f32 = 0,
    dir: SheetStrip.Dir = .right,
    level: u2 = 0,
    // burst: 1 the leap's, less a hop's; bite: which one; struck: 0 without forks of light
    size: f32 = 0,
    seed: u8 = 0,
};

/// the blade of light on the way he drew (level 3): `tick` he burst out
pub const Blade = struct { live: bool = false, tick: u32 = 0 };

/// the last flight, px on the grass: scorched under him
const Flown = struct {
    live: bool = false,
    tick: u32 = 0,
    from: [2]f32 = .{ 0, 0 },
    to: [2]f32 = .{ 0, 0 },
    dir: SheetStrip.Dir = .right,
    level: u2 = 0,
};

/// px from his feet the tip strikes and how far to each side
pub const tip_px = 38;
const side_px = 10;
/// what the bit stands in is kept so far ahead of him
const bored_px = 35;
const push_px = 6;
const shoves = 4 * fixed.one;
const slips_off = 24 * fixed.one;
const thrust_px = [2]f32{ 16, 9 };
const step_px = [2]f32{ 14, 9 };
const steps_down = 24;
// the bit bores on in it until it flings it off
const bores_on = [_]u32{ 26, 32 };
const brake_px = 13;
const slides_px = 24;
// heard so long before he takes off: it is at its height as he does, on whom he meets first
pub const winds_up = 6;
// he strikes who is so far behind to so far ahead as he flies
const flight_back = -8;
const flight_ahead = 22;
const flight_lift = 3;
// before a big one he stops
const stands_off = 12;
const chest = 8;
// whom the last blow throws, and px a tick on and aside as it whirls off
const Throw = struct { px: f32, up: f32, ticks: u16 };
const thrown = [3]Throw{
    .{ .px = 8, .up = 0, .ticks = 1 },
    .{ .px = 14, .up = 12, .ticks = 30 },
    .{ .px = 28, .up = 12, .ticks = 30 },
};
// up or down the screen they go to his left and right in turn: else they hide him
const thrown_aside: Throw = .{ .px = 38, .up = 12, .ticks = 30 };
const aside_way: @Vector(2, f32) = .{ -0.3, 0.45 };
// who is thrown last still comes down so far behind where he stands then
const clear_px = 48;
const flung_way = [3]@Vector(2, f32){ .{ 0.55, -0.17 }, .{ -0.3, -0.14 }, .{ -0.5, -0.03 } };
const dive_px = 14;
const dig_px = 24;
// of a leap's burst a tap's is so much, drawn and struck alike
const hop_size = 0.55;
const aslant = 1.7;
const leap_high = 26;
const hop_high = 14;
const burst_throw: Throw = .{ .px = 23, .up = 24, .ticks = 42 };
const hop_throw: Throw = .{ .px = 28, .up = 16, .ticks = 34 };
const burst_way = 0.45;
const tumbling_most = 4;
// so long after the first foe thrown up the second is heard
const second_after = 2;
const blade_harm = 8;
const blade_wide = 11;
// light cuts higher than the bit
const cuts_bend = Mixer.pitch_of(4);

/// a respawn or a change back: nothing of a move left over, he is not below any more
pub fn reset(self: *Drill, context: Context) void {
    if (!self.awake) return;
    self.awake = false;
    if (self.burrow.since != null) context.scene.player.set_mode(.idle);
    self.burrow.leave();
    self.tosses.clear();
    self.blade.live = false;
    self.flown.live = false;
    self.height = 0;
    self.seen = null;
    self.turns = false;
    context.scene.sounds.held[motor.voice] = .{};
    for (&self.marks) |*one| one.live = false;
}

/// px mob i is over the ground: thrown up, or standing on its coils
pub fn height_of(self: *const Drill, i: usize, tick: u32) f32 {
    return self.tosses.height(i, tick);
}

/// whole turns end over end mob i has made in the air, back over as it flies left; null: it does
/// not tumble
pub fn tumble_of(self: *const Drill, i: usize, tick: u32) ?f32 {
    for (&self.tosses.list) |*toss| {
        if (toss.mob != i or !tumbles(toss.*, tick)) continue;
        const age: f32 = @floatFromInt(tick -| toss.tick);
        const share = age / @as(f32, @floatFromInt(toss.ticks));
        return if (toss.way[0] < 0) -share else share;
    }
    return null;
}

fn tumbles(toss: anytype, tick: u32) bool {
    return toss.live and toss.turns == null and toss.ticks > 1 and tick < toss.tick + toss.ticks;
}

/// from the hop into the ground until he is out of it again
pub fn digs_in(player: *const Player) bool {
    if (player.mode != .attack or player.in_hand() != .drill) return false;
    const move = player.move;
    return move == fight_form_cyborg_drill.dives or move == fight_form_cyborg_drill.digs or
        move == fight_form_cyborg_drill.burrows or air_of(move) != null;
}

/// below no other key starts anything; pressed as he digs himself out it waits till he has landed
pub fn press(_: *Drill, context: Context, _: Player.Pressed) bool {
    return context.scene.player.move == fight_form_cyborg_drill.burrows;
}

pub fn step(self: *Drill, context: Context, _: ?[4]i32) void {
    const player = context.scene.player;
    const fights = context.held == .drill and player.mode == .attack;
    if (!self.awake and !fights) return;
    self.awake = true;
    comes_down(context.scene, self.tosses.step(context.scene));
    self.runs_the_way(context);
    self.height = 0;
    if (!fights) {
        self.burrow.leave();
        self.seen = null;
        // changed or with another arm in his hand it is just gone
        const stands = context.held == .drill and player.mode != .morph;
        if (self.turns and stands) motor.say(context.scene, "stop", 0);
        self.turns = false;
        return;
    }
    const now: Seen = .{ .move = player.move, .ticks = player.mode_ticks };
    // a hurt with a press waiting goes straight on into another move
    if (now.move != fight_form_cyborg_drill.burrows and now.move != fight_form_cyborg_drill.digs)
        self.burrow.leave();
    if (!std.meta.eql(self.seen, now)) self.acts(context, player.mode_ticks);
    // a move it turned into begins in this same tick
    const then: Seen = .{ .move = player.move, .ticks = player.mode_ticks };
    const turned = player.mode == .attack and then.move != now.move;
    if (turned) self.acts(context, player.mode_ticks);
    self.seen = .{ .move = player.move, .ticks = player.mode_ticks };
    if (player.mode != .attack) return;
    self.turns = motor.turns_in(player.move);
    self.holds_up(player);
}

/// what turns or rumbles is heard, also in a tick that slows him
pub fn after_mobs(self: *Drill, context: Context) void {
    motor.hums(self, context.scene);
}

// one that whirls is heard as it does (spun/humming.zig), the others fall on the grass
fn comes_down(scene: Scene, landed: Mobs.Set) void {
    var each = landed.iterator(.{});
    while (each.next()) |i| if (!scene.statuses.spin.on(.mob(i))) {
        return motor.heard(scene, "land", fixed.px_float(scene.mobs.feet(i)), 0);
    };
}

fn hits(self: *Drill, scene: Scene, comptime word: []const u8) void {
    motor.say(scene, word, self.takes);
    self.takes +%= 1;
}

// each tick, one a hit stop holds too: how high he is, whether he can be struck, seen at all
fn holds_up(self: *Drill, player: *Player) void {
    const ticks = player.mode_ticks;
    self.height = high_now(player);
    player.arms.lift = fixed.from_float(@max(0, self.height));
    player.arms.deep = @max(0, -self.height);
    player.niche.gone = self.burrow.since != null;
    // coming out and in the flight nobody's claw is quick enough, falling he can be struck
    const air = air_of(player.move);
    const leaping = if (air) |own| ticks < own * 6 / 10 else flies(player);
    if (leaping) player.arms.guard.answer = .catches;
}

// the ticks a leap out of the ground is in the air, null: no leap
fn air_of(move: combat.Move) ?u32 {
    if (move == fight_form_cyborg_drill.leaps) return fight_form_cyborg_drill.leap_air;
    if (move == fight_form_cyborg_drill.hops) return fight_form_cyborg_drill.hop_air;
    return null;
}

fn high_now(player: *const Player) f32 {
    const ticks = player.mode_ticks;
    if (player.move == fight_form_cyborg_drill.dives) return Burrow.dive_height(ticks);
    if (air_of(player.move)) |air| {
        const hop = player.move == fight_form_cyborg_drill.hops;
        return Burrow.leap_height(ticks, air, if (hop) hop_high else leap_high);
    }
    return if (flies(player)) flight_lift else 0;
}

fn flies(player: *const Player) bool {
    if (player.gain == 0 or !is_last(player.move)) return false;
    const ticks = player.mode_ticks;
    return ticks >= fight_form_cyborg_drill.gathers and ticks < fight_form_cyborg_drill.lands;
}

fn is_last(move: combat.Move) bool {
    return move == .light3 or move == fight_form_cyborg_drill.lasts;
}

fn acts(self: *Drill, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const begins = if (self.seen) |was| was.move != player.move or ticks < was.ticks else true;
    if (begins) {
        self.struck = .empty;
        self.bored = false;
        self.stopped = false;
        self.ended = false;
        self.threw = 0;
        self.bites = 0;
    }
    const move = player.move;
    if (move == .light1 or move == .light2) {
        self.thrusts(context, ticks);
    } else if (move == fight_form_cyborg_drill.bores) {
        self.bore(context, ticks);
    } else if (is_last(move)) {
        if (player.gain == 0) self.steps_through(context, ticks) else self.flies_through(
            context,
            ticks,
        );
    } else if (move == fight_form_cyborg_drill.dives) {
        self.dives(scene, ticks);
    } else if (move == fight_form_cyborg_drill.digs) {
        self.short_way(scene, ticks);
    } else if (move == fight_form_cyborg_drill.burrows) {
        self.burrows(scene);
    } else if (air_of(move)) |air| self.comes_out(context, ticks, air);
}

fn comes_out(self: *Drill, context: Context, ticks: u32, air: u32) void {
    const scene = context.scene;
    const hop = scene.player.move == fight_form_cyborg_drill.hops;
    if (ticks == 0) if (hop) motor.say(scene, "burst", 0) else motor.say(scene, "burst_great", 0);
    if (ticks == air) motor.say(scene, "land", 0);
    if (ticks == fight_form_cyborg_drill.bursts) {
        self.bursts(context);
        if (self.struck.count() > 0) self.hits(scene, "hit1");
    } else if (ticks == fight_form_cyborg_drill.bursts + second_after) {
        if (self.struck.count() > 1) self.hits(scene, "hit2");
    }
}

// a tap: so far on below, then out
fn short_way(self: *Drill, scene: Scene, ticks: u32) void {
    const over = fight_form_cyborg_drill.digs_ticks;
    if (ticks < over) {
        self.goes(scene, dig_px / @as(f32, over));
        return self.burrow.step(scene);
    }
    self.burrow.leave();
    scene.player.follow(fight_form_cyborg_drill.hops);
}

// a share of `px` this tick, `ticks` from its first on, quick at first; a big one stops him
fn lunges(self: *Drill, scene: Scene, ticks: u32, from: u32, over: u32, px: f32) void {
    if (ticks < from or ticks >= from + over) return;
    const n: f32 = @floatFromInt(over);
    const k: f32 = @floatFromInt(ticks - from);
    const share = ease.out(.cubic, (k + 1) / n) - ease.out(.cubic, k / n);
    self.goes(scene, px * share);
}

fn goes(self: *Drill, scene: Scene, px: f32) void {
    const player = scene.player;
    if (self.burrow.since == null and before_big(scene) != null) return;
    const far: @Vector(2, i32) = @splat(fixed.from_float(px));
    player.move_by(player.dir.way() * far, scene.solid);
}

// the big one, or the dummy, he would run into
fn before_big(scene: Scene) ?point.Target {
    const box = Staff.ahead_of(scene.player, 0, stands_off, chest);
    var passed: Shots.Struck = .empty;
    while (first_of(scene, box, passed)) |target| {
        if (point.stops(scene, target)) return target;
        passed.set(point.bit(target));
    }
    return null;
}

// the first in `box` that no wall hides from him
fn first_of(scene: Scene, box: [4]i32, passed: Shots.Struck) ?point.Target {
    var met = passed;
    while (point.nearest(scene, box, scene.player.dir, met)) |target| {
        if (in_the_open(scene, target)) return target;
        met.set(point.bit(target));
    }
    return null;
}

// straight from his feet to its own, or ahead until he is beside it, no wall stands
fn in_the_open(scene: Scene, target: point.Target) bool {
    const dir = scene.player.dir;
    const from = fixed.px_float(scene.player.feet_middle());
    const off = fixed.px_float(point.ground(scene, target)) - from;
    const ahead = @reduce(.Add, off * @as(@Vector(2, f32), @floatFromInt(dir.way())));
    if (ahead > 0 and point.free_way(scene, from, dir, ahead) >= ahead) return true;
    return clear_line(scene, from, off);
}

fn clear_line(scene: Scene, from: @Vector(2, f32), off: @Vector(2, f32)) bool {
    const px = @ceil(@reduce(.Max, @abs(off)));
    const each = off / @as(@Vector(2, f32), @splat(@max(1, px)));
    var at = from;
    var gone: f32 = 0;
    while (gone < px) : (gone += 1) {
        at += each;
        if (point.walled(scene, at)) return false;
    }
    return true;
}

fn thrusts(self: *Drill, context: Context, ticks: u32) void {
    const scene = context.scene;
    const which: usize = if (scene.player.move == .light1) 0 else 1;
    const from = fight_form_cyborg_drill.thrust_from[which];
    self.lunges(scene, ticks, from, 8, thrust_px[which]);
    if (ticks == 0 and which == 0) motor.say(scene, "spin", 0);
    if (ticks == from) motor.say(scene, "swing", which);
    if (ticks != fight_form_cyborg_drill.thrust_blow[which]) return;
    self.leaves_ahead(scene, .thrust, @floatFromInt(13 + 2 * which));
    if (self.strikes(context, scene.player.spec().damage, .light) > 0) {
        if (which == 0) self.hits(scene, "hit1") else self.hits(scene, "hit2");
    }
    for (0..scene.mobs.n) |i| if (self.struck.isSet(i)) pushes(scene, i);
}

// back to where the next thrust finds it
fn pushes(scene: Scene, i: usize) void {
    if (!spun.may_whirl(scene.mobs, i) or !foe.gripped(scene.mobs, i)) return;
    const way = scene.player.dir.way();
    const off = (scene.mobs.feet(i) - scene.player.feet_middle()) * way;
    const short = @max(push_px * fixed.one, bored_px * fixed.one - @reduce(.Add, off));
    _ = scene.mobs.hurl(i, way * @as(@Vector(2, i32), @splat(Mobs.push_for(short))));
}

// who stands before the bit, one more a level; how many it met
fn strikes(self: *Drill, context: Context, harm: u16, weight: combat.Weight) usize {
    const scene = context.scene;
    const player = scene.player;
    const box = Staff.ahead_of(player, 0, tip_px, side_px);
    self.struck = .empty;
    fight_hit.hit_objects(scene, box, weight);
    for (0..@as(usize, player.gain) + 1) |nth| {
        const target = first_of(scene, box, self.struck) orelse return nth;
        self.struck.set(point.bit(target));
        self.blow(context, target, harm, weight);
        // nothing goes through a big one
        if (point.stops(scene, target)) return nth + 1;
    }
    return @as(usize, player.gain) + 1;
}

fn blow(
    self: *Drill,
    context: Context,
    target: point.Target,
    harm: u16,
    weight: combat.Weight,
) void {
    const scene = context.scene;
    const at = fixed.px_float(point.ground(scene, target));
    // forks would hide whom the bit stands in, and him as he bursts out
    const move = scene.player.move;
    const plain = move == fight_form_cyborg_drill.bores or air_of(move) != null;
    const size: f32 = if (plain) 0 else 1;
    self.leave(scene, .struck, .{ at[0], at[1] - chest }, at[1], size);
    // no shell shuts on a drill
    const small = target == .mob and spun.may_whirl(scene.mobs, target.mob);
    if (small) scene.mobs.grab(target.mob, scene.player.feet_middle(), Mobs.stagger_ticks);
    point.strike(context, target, .{
        .harm = harm,
        .poise = scene.player.spec().poise,
        .weight = weight,
        .from = scene.player.feet_middle(),
    });
}

// held: the bit stays in, he shoves on whom it stands in; a big one it turns bite by bite
fn bore(self: *Drill, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    self.lunges(scene, ticks, 0, 8, thrust_px[1]);
    if (ticks == 0) motor.say(scene, "swing", 1);
    // his own steps stop before a big one as well
    if (before_big(scene) != null) {
        const ahead = (player.pos - player.prev_pos) * player.dir.way();
        if (@reduce(.Add, ahead) > 0) player.pos = player.prev_pos;
    }
    const bites = ticks == fight_form_cyborg_drill.first_bite or
        (ticks > 0 and ticks % fight_form_cyborg_drill.bite_every == 0);
    if (bites) {
        const met = self.strikes(context, player.spec().damage, .light);
        self.bored = met > 0;
        if (met > 0) {
            const first = ticks == fight_form_cyborg_drill.first_bite;
            if (first) self.hits(scene, "hit2") else motor.say(scene, "bite", self.bites);
            self.bites +|= 1;
            self.leaves_ahead(scene, .bite, @floatFromInt(self.bites));
            self.turns_big(scene, @min(self.bites, player.gain + 1));
        }
    }
    self.shoves_on(scene);
}

// whom the bit stands in stays at its tip
fn shoves_on(self: *Drill, scene: Scene) void {
    if (!self.bored) return;
    const player = scene.player;
    const way = player.dir.way();
    for (0..scene.mobs.n) |i| {
        if (!self.struck.isSet(i) or !scene.mobs.alive(i)) continue;
        if (!foe.light(scene.mobs, i)) continue;
        const off = (scene.mobs.feet(i) - player.feet_middle()) * way;
        const short = @max(0, bored_px * fixed.one - @reduce(.Add, off));
        const to = scene.mobs.middle(i) + way * @as(@Vector(2, i32), @splat(short));
        foe.hold(scene, i, to, shoves);
        // it goes its own way or something took it off the tip: the bit is out of it
        const far = @reduce(.Add, off) > bored_px * fixed.one + slips_off;
        if (far or !foe.gripped(scene.mobs, i)) self.struck.unset(i);
    }
    self.bored = self.struck.count() > 0;
}

fn turns_big(self: *const Drill, scene: Scene, stacks: u8) void {
    for (0..scene.mobs.n) |i| {
        if (self.struck.isSet(i) and !spun.may_whirl(scene.mobs, i))
            spun.give(scene, i, .{ .stacks = stacks });
    }
}

// level 1: a long step, the bit bores the foe on, then it lets it go whirling
fn steps_through(self: *Drill, context: Context, ticks: u32) void {
    const scene = context.scene;
    self.lunges(scene, ticks, fight_form_cyborg_drill.gathers, 8, step_px[0]);
    self.lunges(scene, ticks, fight_form_cyborg_drill.gathers + 8, 16, step_px[1]);
    const harm = scene.player.spec().damage;
    if (ticks == fight_form_cyborg_drill.steps_blow) {
        self.leaves_ahead(scene, .land, 13);
        self.bored = self.strikes(context, harm / 3, .light) > 0;
        if (self.bored) self.hits(scene, "hit3");
    }
    if (ticks == fight_form_cyborg_drill.gathers) motor.say(scene, "swing", 0);
    if (ticks == steps_down) motor.say(scene, "land", 0);
    for (bores_on, 0..) |bite, nth| {
        if (ticks == bite and self.in_somebody(scene)) motor.say(scene, "bite", nth);
    }
    if (ticks < fight_form_cyborg_drill.flings) return self.shoves_on(scene);
    if (ticks > fight_form_cyborg_drill.flings) {
        if (self.stopped) slides_back(scene, ticks, fight_form_cyborg_drill.flings + 1);
        return;
    }
    self.bored = false;
    self.leaves_ahead(scene, .last, 18);
    if (!self.lets_go(context, harm - harm / 3)) return;
    var each = self.struck.iterator(.{});
    while (each.next()) |i| if (i < scene.mobs.n) self.whirls_one(context, i, 1);
    self.stopped = !self.tore_loose(scene);
    if (self.stopped) motor.say(scene, "last", 0) else motor.say(scene, "last_great", 0);
}

// whom the bit stands in it flings, else who is before it now; false: nobody
fn lets_go(self: *Drill, context: Context, harm: u16) bool {
    const scene = context.scene;
    for (0..scene.mobs.n) |i| if (self.struck.isSet(i) and scene.mobs.alive(i)) {
        self.blow(context, .{ .mob = @intCast(i) }, harm, .heavy);
        return true;
    };
    return self.strikes(context, harm, .heavy) > 0;
}

// the bit still has a living one at its tip
fn in_somebody(self: *const Drill, scene: Scene) bool {
    if (!self.bored) return false;
    for (0..scene.mobs.n) |i| if (self.struck.isSet(i) and scene.mobs.alive(i)) return true;
    return self.struck.isSet(Shots.dummy_bit);
}

// a small one was struck; a big one and the dummy stay where they are
fn tore_loose(self: *const Drill, scene: Scene) bool {
    for (0..scene.mobs.n) |i| if (self.struck.isSet(i) and foe.light(scene.mobs, i)) return true;
    return false;
}

// whom the last blow struck: a small one thrown and whirling, a big one turned
fn whirls_one(self: *Drill, context: Context, i: usize, stacks: u8) void {
    const scene = context.scene;
    if (!scene.mobs.alive(i)) return;
    const level = scene.player.gain;
    const dir: @Vector(2, f32) = @floatFromInt(scene.player.dir.way());
    const aside = @Vector(2, f32){ @abs(dir[1]), @abs(dir[0]) };
    const upright = level > 0 and dir[0] == 0;
    const side: f32 = if (upright and self.threw % 2 == 0) -1 else 1;
    var own = if (upright) aside_way * @Vector(2, f32){ 1, side } else flung_way[level];
    var how = if (upright) thrown_aside else thrown[level];
    const clear = clear_px + 8 * @as(f32, @floatFromInt(self.threw % 4)) - behind_him(scene, i);
    if (level > 0 and !upright and clear > how.px) {
        how.px = clear;
        // not all of them onto one spot
        if (self.threw % 2 == 1) own[1] = -own[1];
    }
    const way = scaled(dir, own[0]) + scaled(aside, own[1]);
    const flown = how.up > 0 and self.throws(context, i, how, way);
    spun.give(scene, i, .{
        .stacks = stacks,
        .way = way,
        .waits = if (flown) how.ticks else 0,
        .shoves = !flown,
    });
}

// px mob i would be behind him as he has flown to the end and braked
fn behind_him(scene: Scene, i: usize) f32 {
    const player = scene.player;
    const left: f32 = @floatFromInt(fight_form_cyborg_drill.lands -| player.mode_ticks);
    const flies_on = fight_form_cyborg_drill.flight_px[player.gain] * left /
        fight_form_cyborg_drill.flies;
    const off = fixed.to_float(scene.mobs.feet(i) - player.feet_middle());
    const ahead = @reduce(.Add, off * @as(@Vector(2, f32), @floatFromInt(player.dir.way())));
    return flies_on + brake_px - ahead;
}

// a small one up and off along `way`; false: nothing lifts it as it stands
fn throws(self: *Drill, context: Context, i: usize, how: Throw, way: @Vector(2, f32)) bool {
    const scene = context.scene;
    if (!spun.may_whirl(scene.mobs, i)) return false;
    scene.mobs.grab(i, scene.player.feet_middle(), how.ticks);
    if (!foe.gripped(scene.mobs, i)) return false;
    var in_the_air: usize = 0;
    for (&self.tosses.list) |toss| in_the_air += @intFromBool(tumbles(toss, scene.tick));
    self.tosses.fling(context, @intCast(i), .{
        .way = fixed.unit_or(fixed.from_floats(way), .{ 0, 0 }),
        .px = how.px,
        .up = how.up,
        .ticks = how.ticks,
        // a turned one is drawn px by px: past these the others show their four sides
        .turns = if (in_the_air < tumbling_most) null else .plain,
    });
    return true;
}

// level 2, 3: he is the drill; whom he passes he throws up, a big one ends it
fn flies_through(self: *Drill, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const from = fight_form_cyborg_drill.gathers;
    if (ticks == from - winds_up) motor.say(scene, "throw", 0);
    if (ticks < from) return;
    const at = fixed.px_float(player.feet_middle());
    if (ticks == from) {
        self.flown = .{
            .live = true,
            .tick = scene.tick,
            .from = at,
            .dir = player.dir,
            .level = player.gain,
        };
    }
    if (ticks < fight_form_cyborg_drill.turns_round) self.flown.to = at;
    if (ticks < fight_form_cyborg_drill.lands) {
        const px = fight_form_cyborg_drill.flight_px[player.gain];
        if (before_big(scene) != null) return self.runs_into(context);
        self.goes(scene, px / @as(f32, fight_form_cyborg_drill.flies));
        const before = self.threw;
        self.passes(context);
        if (self.threw > before) self.tears(scene, ticks, before);
        return;
    }
    if (ticks == fight_form_cyborg_drill.lands and !self.stopped) {
        motor.say(scene, "land", 0);
        // who was to be the last got out of his way
        if (self.threw > 0 and !self.ended) self.ends(scene);
    }
    if (self.stopped) slides_back(scene, ticks, fight_form_cyborg_drill.lands) else self.lunges(
        scene,
        ticks,
        fight_form_cyborg_drill.lands,
        fight_form_cyborg_drill.brakes,
        brake_px,
    );
    // he turns round to those he left behind
    const looks_back = ticks == fight_form_cyborg_drill.turns_round and self.threw > 0;
    if (looks_back and !self.stopped) player.dir = opposite(player.dir);
}

fn opposite(dir: SheetStrip.Dir) SheetStrip.Dir {
    return switch (dir) {
        .left => .right,
        .right => .left,
        .up => .down,
        .down => .up,
    };
}

fn passes(self: *Drill, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const box = Staff.ahead_of(player, flight_back, flight_ahead, side_px + 2);
    fight_hit.hit_objects(scene, box, .flown);
    var met = self.struck;
    while (first_of(scene, box, met)) |target| {
        met.set(point.bit(target));
        if (point.stops(scene, target)) continue;
        self.struck.set(point.bit(target));
        // one stop a flight, else it is more standing still than flying
        self.blow(context, target, player.spec().damage, if (self.threw == 0) .heavy else .flown);
        const at = fixed.px_float(point.ground(scene, target));
        self.leave(scene, .passed, .{ at[0], at[1] - chest }, at[1], @floatFromInt(self.threw));
        self.whirls_one(context, target.mob, player.gain + 1);
        self.threw +|= 1;
    }
}

// the last one on his way is the great blow, those before it lead up to it
fn tears(self: *Drill, scene: Scene, ticks: u32, before: u8) void {
    const player = scene.player;
    const left: f32 = @floatFromInt(fight_form_cyborg_drill.lands - 1 - ticks);
    const px = fight_form_cyborg_drill.flight_px[player.gain];
    const way: i32 = @intFromFloat(px * left / fight_form_cyborg_drill.flies);
    const box = Staff.ahead_of(player, flight_back, way + flight_ahead, side_px + 2);
    const more = first_of(scene, box, self.struck) != null;
    if (!more and !self.ended) return self.ends(scene);
    if (before % 2 == 0) self.hits(scene, "hit3") else self.hits(scene, "hit4");
}

fn ends(self: *Drill, scene: Scene) void {
    self.ended = true;
    motor.say(scene, "last_great", 0);
}

fn runs_into(self: *Drill, context: Context) void {
    const player = context.scene.player;
    const target = before_big(context.scene).?;
    self.stopped = true;
    self.bangs_on(context.scene, target);
    motor.say(context.scene, "last", 0);
    if (!self.struck.isSet(point.bit(target))) {
        self.struck.set(point.bit(target));
        self.blow(context, target, player.spec().damage, if (self.threw == 0) .heavy else .flown);
        switch (target) {
            .mob => |i| self.whirls_one(context, i, player.gain + 1),
            .dummy, .object => {},
        }
    }
    player.mode_ticks = fight_form_cyborg_drill.lands;
}

// on the side of it he came from
fn bangs_on(self: *Drill, scene: Scene, target: point.Target) void {
    const way: @Vector(2, f32) = @floatFromInt(scene.player.dir.way());
    const on = @as(@Vector(2, f32), fixed.px_float(point.ground(scene, target)));
    const at = on - way * @Vector(2, f32){ half_wide(scene, target), 4 };
    self.leave(scene, .stopped, .{ at[0], at[1] - chest }, at[1], 18);
}

// off what the bit could not throw, out of the ring of its coils
fn slides_back(scene: Scene, ticks: u32, from: u32) void {
    if (ticks < from or ticks >= from + fight_form_cyborg_drill.brakes) return;
    const over: f32 = fight_form_cyborg_drill.brakes;
    const k: f32 = @floatFromInt(ticks - from);
    const share = ease.out(.cubic, (k + 1) / over) - ease.out(.cubic, k / over);
    const player = scene.player;
    const far: @Vector(2, i32) = @splat(fixed.from_float(-slides_px * share));
    player.move_by(player.dir.way() * far, scene.solid);
}

fn dives(self: *Drill, scene: Scene, ticks: u32) void {
    const player = scene.player;
    if (ticks == 0 and !Burrow.earth(scene)) return self.refuses(scene);
    if (ticks == 0) {
        scene.vitals.spend(player.spec().stamina);
        motor.say(scene, "spin", 0);
    }
    const from = fight_form_cyborg_drill.jumps;
    const under = fight_form_cyborg_drill.under;
    const drops = Burrow.opens_at;
    if (ticks >= from and ticks < drops) {
        const start = player.pos;
        self.goes(scene, dive_px / @as(f32, drops - from));
        Burrow.keeps_to_earth(scene, start);
    }
    if (ticks == drops and Burrow.earth(scene)) self.opens(scene);
    if (ticks < under) return;
    if (!Burrow.earth(scene)) return self.refuses(scene);
    self.goes_under(scene);
    player.follow(fight_form_cyborg_drill.digs);
}

fn refuses(self: *Drill, scene: Scene) void {
    const at = fixed.px_float(scene.player.feet_middle());
    self.leave(scene, .refused, at, at[1], 0);
    motor.say(scene, "stop", 0);
    self.turns = false;
    scene.player.set_mode(.idle);
}

fn goes_under(self: *Drill, scene: Scene) void {
    const start = scene.player.pos;
    Burrow.round_the_big(scene);
    Burrow.keeps_to_earth(scene, start);
    self.burrow.enter(scene);
    motor.say(scene, "below", 0);
}

// the hole is there before he falls into it
fn opens(self: *Drill, scene: Scene) void {
    const at = fixed.px_float(scene.player.feet_middle());
    self.leave(scene, .dug, at, at[1], 0);
    motor.say(scene, "dive", 0);
}

fn burrows(self: *Drill, scene: Scene) void {
    const player = scene.player;
    if (self.burrow.since == null) {
        if (!Burrow.earth(scene)) return self.refuses(scene);
        self.goes_under(scene);
        return;
    }
    self.burrow.step(scene);
    const gone = player.pos - player.prev_pos;
    // he comes out looking the way he went last
    if (@reduce(.Max, @abs(gone)) >= fixed.one) player.dir = SheetStrip.facing(gone);
    // a roll below: up first
    if (player.buffered != .roll) return;
    player.buffered = .none;
    player.hold = false;
}

// out of the ground: who stands over him flies up, a big one beside him is turned
fn bursts(self: *Drill, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const hop = player.move == fight_form_cyborg_drill.hops;
    const level = player.gain;
    const size: f32 = if (hop) hop_size else 1;
    const reach: f32 = @floatCast(loose_earth.burst_px(level, size));
    const how = if (hop) hop_throw else burst_throw;
    const middle = player.feet_middle();
    const at = fixed.px_float(middle);
    self.leave(scene, .burst, at, at[1], size);
    fight_hit.hit_objects_near(scene, middle, fixed.from_float(reach), .heavy);
    self.struck = .empty;
    const spec = player.spec();
    for (0..scene.mobs.n + 1) |i| {
        const target: point.Target =
            if (i == scene.mobs.n) .dummy else .{ .mob = @intCast(i) };
        if (target == .mob and (!scene.mobs.alive(i) or scene.mobs.aloft(i))) continue;
        const off = fixed.to_float(point.ground(scene, target) - middle);
        const flat = off * @Vector(2, f32){ 1, aslant };
        const big = point.stops(scene, target);
        // he comes up before a big one: it stands a step off
        const wide: f32 = if (big) @max(reach, Burrow.before_px + 6) else reach;
        const far = @sqrt(@reduce(.Add, flat * flat));
        if (far > wide + half_wide(scene, target)) continue;
        if (!clear_line(scene, at, off)) continue;
        self.struck.set(point.bit(target));
        self.blow(context, target, spec.damage, .heavy);
        if (target == .dummy or !scene.mobs.alive(i)) continue;
        // out to its own side; behind him if it stood right over him
        const behind = -@as(@Vector(2, f32), @floatFromInt(player.dir.way()));
        const out = if (hop or far < 4) behind else scaled(off, 1 / @max(1, length(off)));
        const flown = self.throws(context, i, how, out);
        // a big one slides a step
        if (big) self.tosses.fling(context, @intCast(i), .{
            .way = fixed.unit_or(fixed.from_floats(out), .{ 0, 0 }),
            .px = how.px,
            .up = 0,
            .ticks = 1,
        });
        spun.give(scene, i, .{
            .stacks = if (spun.may_whirl(scene.mobs, i)) level else @as(u8, level) + 1,
            .way = out * @as(@Vector(2, f32), @splat(burst_way)),
            .waits = if (flown) how.ticks else 0,
        });
    }
    if (level == 2 and !hop) self.blade = .{ .live = true, .tick = scene.tick };
}

// px from its middle to its side: what the spikes touch they strike
fn half_wide(scene: Scene, target: point.Target) f32 {
    return switch (target) {
        .dummy => 8,
        .mob => |i| @floatFromInt(@divTrunc(scene.mobs.row(i).body[2], 2)),
        .object => unreachable,
    };
}

fn scaled(way: @Vector(2, f32), by: f32) @Vector(2, f32) {
    return way * @as(@Vector(2, f32), @splat(by));
}

fn length(way: @Vector(2, f32)) f32 {
    return @sqrt(@reduce(.Add, way * way));
}

/// its head is still on the way, not only its tail
pub fn blade_runs(self: *const Drill, tick: u32) bool {
    return tick <= self.blade.tick + Burrow.blade_after + Burrow.blade_lap;
}

/// the spots of the way the blade stands on now: from the tail to the head, null: none
pub fn blade_on(self: *const Drill, tick: u32) ?[2]usize {
    if (!self.blade.live) return null;
    const age = (tick -| self.blade.tick) -| Burrow.blade_after;
    if (tick < self.blade.tick + Burrow.blade_after or age >= Burrow.blade_life) return null;
    const n: f32 = @floatFromInt(self.burrow.n);
    const now: f32 = @floatFromInt(age + 1);
    const head = n * @min(1, now / Burrow.blade_lap);
    const fades = (Burrow.blade_life - now) / (Burrow.blade_life - Burrow.blade_lap);
    const long = n * Burrow.blade_share * @min(1, fades);
    return .{ @intFromFloat(@max(0, head - long)), @intFromFloat(head) };
}

// level 3: a blade of light runs once along the way he drew, it cuts each foe on it once
fn runs_the_way(self: *Drill, context: Context) void {
    const scene = context.scene;
    if (!self.blade.live) return;
    if (scene.tick >= self.blade.tick + Burrow.blade_after + Burrow.blade_life) {
        self.blade.live = false;
        return;
    }
    if (scene.tick == self.blade.tick + Burrow.blade_after) motor.say(scene, "ring", 0);
    const on = self.blade_on(scene.tick) orelse return;
    for (on[0]..on[1]) |k| {
        const at = fixed.from_floats(self.burrow.spot(k).at);
        fight_hit.hit_objects_near(scene, at, fixed.sub(blade_wide), .flown);
    }
    for (0..scene.mobs.n) |i| {
        if (self.struck.isSet(i) or !scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        if (self.tosses.height(i, scene.tick) > 0) continue;
        const feet = fixed.px_float(scene.mobs.feet(i));
        for (on[0]..on[1]) |k| {
            const from: @Vector(2, f32) = self.burrow.spot(k).at;
            const off = (feet - from) * @Vector(2, f32){ 1, aslant };
            if (@reduce(.Add, off * off) > blade_wide * blade_wide) continue;
            self.struck.set(i);
            motor.heard(scene, "hit1", feet, cuts_bend);
            const at = @Vector(2, f32){ feet[0], feet[1] - chest };
            self.leave(scene, .struck, at, feet[1], 0);
            point.strike(context, .{ .mob = @intCast(i) }, .{
                .harm = blade_harm,
                .poise = 1,
                .weight = .flown,
                .from = fixed.from_floats(from),
            });
            break;
        }
    }
}

fn leaves_ahead(self: *Drill, scene: Scene, kind: Kind, size: f32) void {
    const player = scene.player;
    const way: @Vector(2, f32) = @floatFromInt(player.dir.way());
    const feet = fixed.px_float(player.feet_middle());
    const at = feet + way * @as(@Vector(2, f32), @splat(tip_px - 4));
    self.leave(scene, kind, .{ at[0], at[1] - chest }, at[1], size);
}

fn leave(self: *Drill, scene: Scene, kind: Kind, at: [2]f32, ground: f32, size: f32) void {
    self.marks[self.next_mark] = .{
        .live = true,
        .kind = kind,
        .tick = scene.tick,
        .at = at,
        .ground = ground,
        .dir = scene.player.dir,
        .level = scene.player.gain,
        .size = size,
        .seed = self.next_mark,
    };
    self.next_mark = (self.next_mark + 1) % marks_most;
}

test {
    _ = @import("test_drill.zig");
    _ = @import("test_drill_edges.zig");
    _ = @import("test_drill_heard.zig");
}
