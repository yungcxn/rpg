//! the cyborg's thrower in the run: the foe in his hand, the one that hangs on, the tower

// a move of this arm was made since the last reset: only then anything here can be live
awake: bool = false,
// the foe he swings, the one that hangs on behind it, the one that falls into his hand next
weapon: ?u8 = null,
hooked: ?u8 = null,
falling: ?u8 = null,
// the tick it is there
lands_at: u32 = 0,
// px both are over the ground
weapon_up: f32 = 0,
hooked_up: f32 = 0,
// ticks each is away from where he holds it (Thrower/club.zig)
weapon_strays: u8 = 0,
hooked_strays: u8 = 0,
// the held one broke in this move, the next one is in his hand since
caught: bool = false,
// whom this blow struck
struck: Shots.Struck = .empty,
tower: Tower = .{},
// px from his feet to the end of the one that fell last, in this move
fallen_px: i32 = 0,
tosses: Tosses = .{},
// they came off his palm: each is heard as it lands
tumbling: Mobs.Set = .empty,
// two foes long is what he swings in this blow
long: bool = false,
// how hot the dragged shell runs, 0 to 1
heat: f32 = 0,
// where in the grass his hand is as his heels go round it
post: [2]f32 = .{ 0, 0 },
marks: [marks_most]Mark = @splat(.{}),
next_mark: u8 = 0,
// where the dragged one went over the grass
spots: [spots_most]Spot = @splat(.{}),
next_spot: u8 = 0,
// the ratchet holds what the hand shut on, until it is swung, stacked or dragged
grips: bool = false,
// blows heard so far: which take the next one plays
takes: u8 = 0,
// the move's tick acted on last: a hit stop holds his tick, not the systems'
seen: ?Seen = null,

const Thrower = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const Shots = @import("../../entity/Shots.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Player = @import("../../Player.zig");
const fight_form_cyborg_thrower = @import("../../fight/form/cyborg/thrower.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const Staff = @import("Staff.zig");
const Tosses = @import("Tosses.zig");
const arm_sound = @import("arm_sound.zig");
const foe = @import("foe.zig");
const point = @import("point.zig");
const club = @import("Thrower/club.zig");
const Tower = @import("Thrower/Tower.zig");
const fight_hit = @import("../fight/hit.zig");

const Seen = struct { move: combat.Move, ticks: u32 };

// px before him his hand takes a foe from, to each side
const hand_px = 30;
const hand_side = 10;
/// how far past the held one each of the four blows strikes, to each side of it
const past = [4]i32{ 19, 32, 32, 19 };
const sides = [4]i32{ 10, 16, 10, 12 };
// the heels: round the hand 15 px ahead
const heels_near = -10;
const heels_far = 40;
const shoulder_far = 17;
const shoulder_beat = 24;
/// the tower's fall: a body strikes a big one after the other
const fell_beat = fight_form_cyborg_thrower.fell_beat;
/// and they spring up again, one after the other, the farther the higher
const wave_beat = 2;
const crack_px = 30;
/// a big one under it slides so far at most between the bodies' blows
const slid_px = 30;
// nobody in the hand: the first press, then his heels
const follows_most = 2;
/// one hopping to his hand is caught no farther off
const caught_near = 40 * fixed.one;
const quick = 16 * fixed.one;
const pulls = 4 * fixed.one;
/// px ahead his hand holds the grass as his heels go round it, and how far off it he goes
const post_px = 15;
const heeled_px = [3]f64{ 9, 3, 5 };
// he leans away from what he swings round himself
const leans_px = 3;
// how strong a blow shows: the four with the held one, his heels, his shoulder
const blow_sizes = [4]f32{ 13, 14, 17, 18 };
const heels_size = 15;
const shoulder_size = 11;
const hot_ticks = 56;

/// the held voice the ratchet sounds on
const grip_voice = 1;
/// ticks before a blow its swing is heard, between two scrapes of the dragged shell
const swing_early = 4;
const scrape_beat = 24;
/// from this body on a shell sets down deeper
const deep_from = 2;

const thud_shake = 3;

const marks_most = 20;
pub const mark_ticks = 80;
const spots_most = 28;
pub const spot_ticks = 104;
const spot_px = 4;

/// post: his hand in the grass; felled: `size` px of tower lie ahead of `at`; landed: `size` how
/// hard, 0 only dust
pub const Kind = enum { grabbed, caught, picked, struck, broke, post, felled, landed };

/// what went off lately, the oldest one's place taken: px where it is seen and its ground under it
pub const Mark = struct {
    live: bool = false,
    kind: Kind = .grabbed,
    tick: u32 = 0,
    at: [2]f32 = .{ 0, 0 },
    ground: f32 = 0,
    dir: SheetStrip.Dir = .right,
    level: u2 = 0,
    size: f32 = 0,
    seed: u8 = 0,
};

pub const Spot = struct { live: bool = false, tick: u32 = 0, at: [2]f32 = .{ 0, 0 } };

/// under the tower he strikes no light, runs with nobody and lifts nothing else (Game.hands)
pub fn hands(self: *const Thrower, player: *const Player, input: Player.Input) Player.Input {
    if (!self.bears_any()) return input;
    var out = input;
    out.run = false;
    if (out.press == .light and player.mode != .attack) out.press = .none;
    return out;
}

pub fn bears_any(self: *const Thrower) bool {
    return self.tower.n > 0;
}

/// a respawn or a change back: nothing of a move left over
pub fn reset(self: *Thrower, context: Context) void {
    if (!self.awake) return;
    self.awake = false;
    stands_free(context.scene.player);
    self.lets_go();
    self.tower.clear();
    self.tosses.clear();
    self.tumbling = .empty;
    self.seen = null;
    for (&self.marks) |*one| one.live = false;
    for (&self.spots) |*one| one.live = false;
}

/// px mob i is held or thrown over the ground now
pub fn height(self: *const Thrower, i: usize, tick: u32) f32 {
    if (self.weapon == @as(u8, @intCast(i))) return self.weapon_up;
    if (self.hooked == @as(u8, @intCast(i))) return self.hooked_up;
    if (self.tower.has(i)) |k| if (k >= self.tower.sprang) return self.tower.up[k];
    return self.tosses.height(i, tick);
}

pub fn step(self: *Thrower, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    if (player.form != .cyborg or player.mode == .morph) return self.reset(context);
    const holds = context.held == .thrower;
    if (!self.awake and !(holds and player.mode == .attack)) return;
    self.awake = true;
    self.touches_down(scene, self.tosses.step(scene));
    if (!self.tower.lies_felled) self.tower.drops_dead(scene);
    self.frees_dead(scene);
    // hurt he lets go, though the next press is on its way
    if (!holds or player.mode != .attack or player.flinching()) self.lets_go();
    if (self.tower.n > 0 and shaken(player, holds)) self.breaks_off(context, holds);
    const fights = holds and player.mode == .attack;
    if (fights) {
        const now: Seen = .{ .move = player.move, .ticks = player.mode_ticks };
        if (!std.meta.eql(self.seen, now)) self.acts(context, player.mode_ticks);
        // a move it turned into begins in this same tick, the next one he sees is its second
        for (0..follows_most) |_| {
            const then: Seen = .{ .move = player.move, .ticks = player.mode_ticks };
            if (player.mode != .attack or std.meta.eql(then, self.seen orelse now)) break;
            if (std.meta.eql(then, now)) break;
            self.seen = then;
            self.acts(context, player.mode_ticks);
        }
        self.seen = .{ .move = player.move, .ticks = player.mode_ticks };
    } else self.seen = null;
    if (fights and blow_of(player.move) != null) self.shoves(scene);
    self.guides(scene);
    self.swings(context);
    self.floors(scene);
    self.bears(scene);
    self.creaks(scene);
    if (self.grips) scene.sounds.held[grip_voice] = .{
        .loop = @backingInt(arm_sound.id("cyborg_thrower_grab_hold", 0, 0)),
        .gain = arm_sound.set_gain,
    };
}

// what is dead is out of his hand; the one that hung on behind it is the one he holds now
fn frees_dead(self: *Thrower, scene: Scene) void {
    if (self.hooked) |mob| if (!scene.mobs.alive(mob)) {
        self.hooked = null;
    };
    if (self.falling) |mob| if (!scene.mobs.alive(mob)) {
        self.falling = null;
    };
    if (self.weapon) |mob| if (!scene.mobs.alive(mob)) self.loses_first();
}

fn loses_first(self: *Thrower) void {
    self.weapon = self.hooked;
    self.weapon_up = self.hooked_up;
    self.weapon_strays = 0;
    self.hooked = null;
}

// dust where each one comes down, clods and a thud of those off his palm
fn touches_down(self: *Thrower, scene: Scene, landed: Mobs.Set) void {
    var each = landed.iterator(.{});
    while (each.next()) |mob| {
        if (self.falling == @as(u8, @intCast(mob))) continue;
        const fell = self.tumbling.isSet(mob);
        self.tumbling.unset(mob);
        const feet = fixed.px_float(scene.mobs.feet(mob));
        self.leave(scene, .{
            .kind = .landed,
            .at = feet,
            .ground = feet[1],
            .size = if (fell) 1 else 0,
        });
        if (!fell) continue;
        say(scene, "stack", self.takes);
        self.takes +%= 1;
        scene.juice.shake = @max(scene.juice.shake, thud_shake);
    }
}

fn say(scene: Scene, comptime name: []const u8, nth: usize) void {
    arm_sound.play(scene.sounds, "cyborg_thrower_" ++ name, level_of(scene.player), nth);
}

fn hits(self: *Thrower, scene: Scene, comptime name: []const u8) void {
    say(scene, name, self.takes);
    self.takes +%= 1;
}

fn grip_shuts(self: *Thrower, scene: Scene, nth: usize) void {
    self.grips = true;
    say(scene, "grab", nth);
}

// the tower: each shell as it sets down, a creak a sway, a bright note as it may be let go
fn creaks(self: *Thrower, scene: Scene) void {
    const tower = &self.tower;
    for (tower.taken[0..tower.n], 0..) |taken, k| {
        if (scene.tick -| taken != fight_form_cyborg_thrower.rises) continue;
        self.grips = false;
        if (k < deep_from) say(scene, "stack", k) else say(scene, "stack2", k - deep_from);
    }
    const since = tower.sways orelse return;
    if (tower.n == 0) return;
    const player = scene.player;
    if (player.mode == .attack and player.move != fight_form_cyborg_thrower.sways) return;
    const ripe = tower.ripe(scene.tick);
    const was = scene.tick > since and tower.ripe(scene.tick - 1);
    if (scene.tick == since or (was and !ripe)) say(scene, "creak", 0);
    if (ripe and !was) say(scene, "rim", 0);
}

// what throws the tower off his palm: a blow, a roll, another arm or shape
fn shaken(player: *const Player, holds: bool) bool {
    if (!holds or player.flinching()) return true;
    return switch (player.mode) {
        .roll, .morph, .swap => true,
        .idle, .walk, .run, .attack => false,
    };
}

// on the grass already it is done with, else it comes off his palm; a blow lays him under it
fn breaks_off(self: *Thrower, context: Context, holds: bool) void {
    if (self.tower.lies_felled) {
        while (self.tower.sprang < self.tower.n) self.springs(context);
        return self.tower.clear();
    }
    self.topples(context);
    const player = context.scene.player;
    if (!holds or !player.flinching()) return;
    player.set_mode(.attack);
    player.follow(fight_form_cyborg_thrower.drops);
    player.mode_ticks = fight_form_cyborg_thrower.floored;
}

fn acts(self: *Thrower, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const move = player.move;
    if (ticks == 0) self.struck = .empty;
    if (move == .light1) {
        self.first(context, ticks);
    } else if (blow_of(move)) |which| {
        // the one he held is dead or was never there: he takes another one
        if (ticks == 0) {
            self.caught = false;
            self.long = self.hooked != null;
            if (self.weapon == null) {
                // the drag let go of nobody, no press asks for the next one
                if (move == fight_form_cyborg_thrower.throws) return player.set_mode(.idle);
                return player.follow(.light1);
            }
        }
        const at = fight_form_cyborg_thrower.blows[which];
        if (ticks + swing_early == at) {
            self.grips = false;
            say(scene, "swing", which);
        }
        if (ticks == at) self.strikes(context, which);
        if (which == 2 and ticks == fight_form_cyborg_thrower.taken_tick) self.catches(scene);
    } else if (move == fight_form_cyborg_thrower.drags) {
        self.drags(context, ticks);
    } else if (move == fight_form_cyborg_thrower.heels) {
        if (ticks == fight_form_cyborg_thrower.heels_blow) self.heels(context);
        if (ticks == 0) self.holds_grass(scene);
        if (ticks == fight_form_cyborg_thrower.heels_from) say(scene, "spin", 0);
        const over = fight_form_cyborg_thrower.heels_from + fight_form_cyborg_thrower.heels_ticks;
        if (ticks == over) say(scene, "stop", 0);
        if (ticks == fight_form_cyborg_thrower.heels_catch) self.catches(scene);
    } else self.stacks(context, ticks);
}

// the first press takes the foe before him, nobody near his heels go round
fn first(self: *Thrower, context: Context, ticks: u32) void {
    const player = context.scene.player;
    if (ticks == 0) {
        self.falling = null;
        // no other blow under the tower
        if (self.tower.n > 0) return player.set_mode(.idle);
        if (self.weapon != null) return player.follow(fight_form_cyborg_thrower.brings);
        if (in_hand(context.scene) == null) return player.follow(fight_form_cyborg_thrower.heels);
    }
    if (ticks != fight_form_cyborg_thrower.grab_tick) return;
    self.grabs(context.scene);
    const mob = self.weapon orelse return;
    self.leaves_between(context.scene, mob);
    self.grip_shuts(context.scene, 0);
    player.follow(fight_form_cyborg_thrower.brings);
}

fn grabs(self: *Thrower, scene: Scene) void {
    self.falling = null;
    if (self.weapon != null) return;
    const mob = in_hand(scene) orelse return;
    if (self.takes_hold(scene, mob)) self.caught = false;
}

fn takes_hold(self: *Thrower, scene: Scene, mob: u8) bool {
    if (!foe.takes(scene, mob)) return false;
    self.tosses.forget(mob);
    self.weapon = mob;
    self.weapon_up = 0;
    self.weapon_strays = 0;
    self.heat = 0;
    return true;
}

// the nearest small one his hand reaches
fn in_hand(scene: Scene) ?u8 {
    const box = Staff.ahead_of(scene.player, 0, hand_px, hand_side);
    var passed: Shots.Struck = .empty;
    while (point.nearest(scene, box, scene.player.dir, passed)) |target| {
        if (small_one(scene, target)) |mob| return mob;
        passed.set(point.bit(target));
    }
    return null;
}

fn small_one(scene: Scene, target: point.Target) ?u8 {
    if (point.stops(scene, target) or foe.slips(scene.mobs, target.mob)) return null;
    return @intCast(target.mob);
}

/// which of the four blows with the held one a move is; null: none
pub fn blow_of(move: combat.Move) ?usize {
    if (move == fight_form_cyborg_thrower.throws) return 3;
    for (fight_form_cyborg_thrower.swings, 0..) |own, which| {
        if (move == own) return which;
    }
    return null;
}

// down the screen they would hang before his chest: farther, lower, and his reach goes with them
const farther_down = 6;
const lower_down = 0.7;
// on the grass so far before his feet at least, he goes on after them
const lands_ahead = 32;
const Weights = struct { px: f32, up: f32, ticks: u16, lies: u16 = 12 };
const thrown = [4]Weights{
    .{ .px = 23, .up = 10, .ticks = 30 },
    .{ .px = 17, .up = 9, .ticks = 28 },
    .{ .px = 4, .up = 10, .ticks = 30 },
    .{ .px = 60, .up = 17, .ticks = 40, .lies = 30 },
};
// the round blow's first one goes up, there the blow from below finds it
const sent_up: Weights = .{ .px = 14, .up = 22, .ticks = 46 };

// the held one comes down on everybody before it
fn strikes(self: *Thrower, context: Context, which: usize) void {
    const scene = context.scene;
    const player = scene.player;
    const held = self.weapon orelse return;
    const level = level_of(player);
    const spec = player.spec();
    const longer: f64 = if (self.hooked != null) club.second_px else 0;
    const swung = club.swung(player.move, player.mode_ticks, false);
    const at = club.place(swung, longer, player.dir);
    const tip: i32 = @intFromFloat(at.ahead);
    self.struck = .empty;
    self.struck.set(held);
    if (self.hooked) |mob| self.struck.set(mob);
    const near = @max(0, tip - 16 - @as(i32, @intFromFloat(longer)));
    const farther: i32 = if (player.dir == .down) farther_down else 0;
    const box = Staff.ahead_of(player, near, tip + past[which] + farther, sides[which]);
    fight_hit.hit_objects(scene, box, if (which == 3) .heavy else .light);
    var nth: usize = 0;
    while (point.nearest(scene, box, player.dir, self.struck)) |target| : (nth += 1) {
        self.struck.set(point.bit(target));
        self.leaves_at(scene, target, blow_sizes[which]);
        point.strike(context, target, .{
            .harm = spec.damage,
            .poise = spec.poise,
            .weight = if (which == 3) .heavy else .light,
            .from = player.feet_middle(),
        });
        const mob = switch (target) {
            .mob => |i| i,
            .dummy, .object => continue,
        };
        const small = foe.light(scene.mobs, mob) and scene.mobs.alive(mob);
        if (level == 2 and which == 0 and self.hooked == null and small) {
            self.hooked = @intCast(mob);
            self.hooked_strays = 0;
            continue;
        }
        if (level == 1 and which == 2 and self.falling == null and small) {
            self.falls_to_him(context, @intCast(mob), fight_form_cyborg_thrower.falls_ticks);
            continue;
        }
        const how = if (which == 1 and nth == 0) sent_up else thrown[which];
        self.throw(context, @intCast(mob), how, if (which == 3) spec.damage / 2 else 0);
    }
    // over his head it comes down on the grass if on nobody, a round in the air costs it nothing
    const lands = nth > 0 or which == 0 or which == 3;
    if (lands) switch (which) {
        0 => self.hits(scene, "hit1"),
        1 => self.hits(scene, "hit2"),
        2 => self.hits(scene, "hit3"),
        else => say(scene, "last_great", 0),
    };
    const spent = which == 3 or (which == 2 and level == 1 and nth > 0);
    if (!spent) {
        if (lands) wears(context, held, spec.damage / 2);
        return;
    }
    // at the first level the shell holds
    if (level > 0) self.breaks(scene, self.hooked orelse held);
    if (level == 1) say(scene, "break", which);
    if (level == 2) say(scene, "burst", 0);
    self.weapon = null;
    wears(context, held, spec.damage);
    self.throw(context, held, thrown[3], spec.damage / 2);
    if (self.hooked) |mob| {
        self.hooked = null;
        wears(context, mob, spec.damage);
        self.throw(context, mob, thrown[3], spec.damage / 2);
    }
}

// what the held one takes of the blow it deals
fn wears(context: Context, mob: u8, harm: u16) void {
    if (!context.scene.mobs.alive(mob)) return;
    point.strike(context, .{ .mob = mob }, .{
        .harm = @max(1, harm),
        .poise = 0,
        .weight = .light,
        .from = context.scene.player.feet_middle(),
    });
}

// the farther one's shell goes where it struck
fn breaks(self: *Thrower, scene: Scene, mob: u8) void {
    const feet = fixed.px_float(scene.mobs.feet(mob));
    const high = self.height(mob, scene.tick) + 8;
    self.leave(scene, .{ .kind = .broke, .at = .{ feet[0], feet[1] - high }, .ground = feet[1] });
}

fn throw(self: *Thrower, context: Context, mob: u8, how: Weights, harm: u16) void {
    const player = context.scene.player;
    const down = player.dir == .down;
    const farther: f32 = if (down) farther_down else 0;
    const off = (context.scene.mobs.feet(mob) - player.feet_middle()) * player.dir.way();
    const lands = lands_ahead + farther - fixed.float_of(@reduce(.Add, off));
    self.tosses.fling(context, mob, .{
        .way = ahead_of(player),
        .px = @max(how.px + farther, lands),
        .up = if (down) how.up * lower_down else how.up,
        .ticks = how.ticks,
        .lies = how.lies,
        .harm = harm,
    });
}

fn ahead_of(player: *const Player) @Vector(2, i32) {
    return player.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
}

// up over him and down to where his hand will be
fn falls_to_him(self: *Thrower, context: Context, mob: u8, ticks: u16) void {
    const player = context.scene.player;
    const off = player.feet_middle() + ahead_of(player) * @as(@Vector(2, i32), @splat(hand_ahead)) -
        context.scene.mobs.feet(mob);
    self.falling = mob;
    self.lands_at = context.scene.tick + ticks;
    self.tosses.fling(context, mob, .{
        .way = fixed.unit_or(off, -ahead_of(player)),
        .px = fixed.float_of(fixed.len(off)),
        .up = 24,
        .ticks = ticks,
    });
}

// over whoever lies between, to where his hand is by now
fn guides(self: *const Thrower, scene: Scene) void {
    const mob = self.falling orelse return;
    const player = scene.player;
    const hand = player.feet_middle() + ahead_of(player) * @as(@Vector(2, i32), @splat(hand_ahead));
    const to = hand + scene.mobs.middle(mob) - scene.mobs.feet(mob);
    const left = @min(self.lands_at -| scene.tick, shares.len - 1);
    const far: f32 = @floatFromInt(fixed.len(hand - scene.mobs.feet(mob)));
    foe.hold(scene, mob, to, @intFromFloat(far * shares[left]));
}

const longest_fall = @max(
    fight_form_cyborg_thrower.falls_ticks,
    fight_form_cyborg_thrower.hop_ticks,
);
// the part of the way a tick takes with so many left
const shares = blk: {
    var out: [longest_fall + 1]f32 = undefined;
    for (&out, 0..) |*share, left| share.* = 1.0 / @as(f32, @floatFromInt(@max(1, left)));
    break :blk out;
};

const hand_ahead = 17;

fn catches(self: *Thrower, scene: Scene) void {
    const mob = self.falling orelse return;
    self.falling = null;
    const off = scene.mobs.feet(mob) - scene.player.feet_middle();
    if (!fixed.within(off, .{ 0, 0 }, caught_near) or !self.takes_hold(scene, mob)) return;
    self.caught = true;
    self.grip_shuts(scene, 1);
    self.leaves_ahead(scene, .caught, 14, 19);
}

// behind him on the grass; who stands in the way is run down with his shoulder
fn drags(self: *Thrower, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    if (ticks == 0) {
        if (self.tower.n == 0) self.grabs(scene);
    }
    if (self.weapon == null) return player.set_mode(.idle);
    self.heat = @floatCast(club.part(ticks, 0, hot_ticks));
    self.grips = false;
    const goes = ticks == 0 or @reduce(.Or, player.pos != player.prev_pos);
    if (goes and ticks % scrape_beat == 0) say(scene, "drag", ticks / scrape_beat);
    if (self.weapon) |mob| self.scratches(scene, fixed.px_float(scene.mobs.feet(mob)));
    if (ticks % shoulder_beat == 0) self.struck = .empty;
    if (self.weapon) |mob| self.struck.set(mob);
    if (self.hooked) |mob| self.struck.set(mob);
    const box = Staff.ahead_of(player, 2, shoulder_far, 8);
    fight_hit.hit_objects(scene, box, .light);
    while (point.nearest(scene, box, player.dir, self.struck)) |target| {
        self.struck.set(point.bit(target));
        self.leaves_at(scene, target, shoulder_size);
        const second = ticks / shoulder_beat % 2 == 1;
        if (second) self.hits(scene, "hit5") else self.hits(scene, "hit4");
        point.strike(context, target, .{
            .harm = player.spec().damage,
            .poise = player.spec().poise,
            .weight = .light,
            .from = player.feet_middle(),
        });
        switch (target) {
            .mob => |i| self.throw(context, @intCast(i), .{ .px = 30, .up = 11, .ticks = 32 }, 0),
            .dummy, .object => {},
        }
    }
}

// halfway round: all about his hand, the first small one hops to him
fn heels(self: *Thrower, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const box = Staff.ahead_of(player, heels_near, heels_far, hand_side);
    fight_hit.hit_objects(scene, box, .light);
    while (point.nearest(scene, box, player.dir, self.struck)) |target| {
        self.struck.set(point.bit(target));
        if (self.struck.count() == 1) self.hits(scene, "hit1");
        self.leaves_at(scene, target, heels_size);
        point.strike(context, target, .{
            .harm = player.spec().damage,
            .poise = player.spec().poise,
            .weight = .light,
            .from = player.feet_middle(),
        });
        const mob: u8 = switch (target) {
            .mob => |i| @intCast(i),
            .dummy, .object => continue,
        };
        const small = foe.light(scene.mobs, mob) and scene.mobs.alive(mob);
        if (small and self.falling == null) {
            self.falls_to_him(context, mob, fight_form_cyborg_thrower.hop_ticks);
        } else self.throw(context, mob, thrown[1], 0);
    }
}

// the heavy
fn stacks(self: *Thrower, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const tower = &self.tower;
    const level = level_of(player);
    if (player.move == fight_form_cyborg_thrower.picks) {
        if (ticks == 0) self.lets_go();
        if (ticks == 0) tower.sways = null;
        if (ticks == fight_form_cyborg_thrower.picked) self.picks_up(scene);
    } else if (player.move == fight_form_cyborg_thrower.sways) {
        // the press that goes on into the hold takes one more first
        if (ticks == 0 and tower.sways == null) self.picks_up(scene);
        if (tower.n == 0) return player.set_mode(.idle);
        if (tower.sways != null) return;
        const lies = scene.tick -| tower.taken[tower.n - 1];
        if (lies >= fight_form_cyborg_thrower.rises) tower.sways = scene.tick;
    } else if (player.move == fight_form_cyborg_thrower.fells) {
        if (ticks == 0) {
            if (tower.n == 0) return player.set_mode(.idle);
            if (!tower.ripe(scene.tick)) return player.follow(fight_form_cyborg_thrower.drops);
            tower.leaned = tower.lean(level, scene.tick);
            self.fallen_px = 0;
            say(scene, "fall", 0);
        }
        if (ticks < fight_form_cyborg_thrower.falls) return;
        const after = ticks - fight_form_cyborg_thrower.falls;
        if (tower.n == 0) return;
        if (after % fell_beat == 0) self.fallen(context, after / fell_beat);
        // each has the fall in its bones at once: a hit stop a body would tear the wave
        if (after == 0) for (tower.mobs[0..tower.n]) |mob| {
            wears(context, mob, player.spec().damage);
        };
        tower.lies_felled = true;
        if (after % wave_beat == 0 and tower.sprang < tower.n) self.springs(context);
        if (after >= fell_beat * @as(u32, tower.n - 1)) tower.clear();
    } else if (player.move == fight_form_cyborg_thrower.drops) {
        if (ticks == 0 and tower.n == 0) return player.set_mode(.idle);
        if (ticks == fight_form_cyborg_thrower.floored) self.topples(context);
    }
}

// free again
fn springs(self: *Thrower, context: Context) void {
    const tower = &self.tower;
    const mob = tower.mobs[tower.sprang];
    const far: f32 = @floatFromInt(tower.sprang);
    tower.sprang += 1;
    self.throw(context, mob, .{
        .px = 6 + 6 * far,
        .up = 7 + 4 * far,
        .ticks = @intFromFloat(24 + 5 * far),
    }, 0);
}

fn picks_up(self: *Thrower, scene: Scene) void {
    if (self.tower.n >= Tower.holds[level_of(scene.player)]) return;
    var passed: Shots.Struck = .empty;
    for (self.tower.mobs[0..self.tower.n]) |mob| passed.set(mob);
    const box = Staff.ahead_of(scene.player, 0, hand_px, hand_side);
    while (point.nearest(scene, box, scene.player.dir, passed)) |target| {
        passed.set(point.bit(target));
        const mob = small_one(scene, target) orelse continue;
        if (!foe.takes(scene, mob)) continue;
        self.tosses.forget(mob);
        self.leaves_ahead(scene, .picked, 11, 9);
        self.grip_shuts(scene, self.tower.n);
        return self.tower.add(mob, scene.tick);
    }
}

// its whole length lies on them: the small ones once, a big one a blow a body
fn fallen(self: *Thrower, context: Context, nth: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const tower = &self.tower;
    const spec = player.spec();
    const level = level_of(player);
    const crack: i32 = if (level == 2) crack_px else 0;
    const slid: i32 = if (nth > 0) slid_px else 0;
    const box = Staff.ahead_of(player, 4, tower.length() + crack + slid, 12);
    fight_hit.hit_objects(scene, box, .heavy);
    if (nth == 0) {
        self.leaves_felled(scene);
        say(scene, "fell_great", 0);
        if (level == 2) say(scene, "scorch", 0);
    }
    var struck: Shots.Struck = .empty;
    for (tower.mobs[0..tower.n]) |mob| struck.set(mob);
    while (point.nearest(scene, box, player.dir, struck)) |target| {
        struck.set(point.bit(target));
        // whom the first body met lies under all of them
        const big = point.stops(scene, target);
        if (nth > 0 and !(big and self.struck.isSet(point.bit(target)))) continue;
        self.struck.set(point.bit(target));
        if (nth % 2 == 1) self.hits(scene, "hit1") else if (nth > 0) self.hits(scene, "hit2");
        point.strike(context, target, .{
            .harm = if (nth == 0) spec.damage else spec.damage / 2,
            .poise = spec.poise,
            .weight = .heavy,
            .from = player.feet_middle(),
        });
        if (big and nth + 1 < tower.n) continue;
        switch (target) {
            .mob => |i| self.throw(context, @intCast(i), thrown[3], spec.damage / 2),
            .dummy, .object => {},
        }
    }
}

const Tumble = struct { ahead: i32, across: i32, px: f32, up: f32, ticks: u16 };
/// off his palm, the lowest one first, each to a side of its own
const tumbles = [Tower.most]Tumble{
    .{ .ahead = 5, .across = 8, .px = 28, .up = 3, .ticks = 12 },
    .{ .ahead = 5, .across = -8, .px = 32, .up = 6, .ticks = 17 },
    .{ .ahead = 1, .across = 8, .px = 38, .up = 9, .ticks = 22 },
    .{ .ahead = 8, .across = -2, .px = 42, .up = 10, .ticks = 27 },
};
/// and they lie until he is on his feet again and past
const lie_until = 84;

// as he goes ahead between two blows who lies before his feet goes with him, never under him
fn shoves(self: *const Thrower, scene: Scene) void {
    const player = scene.player;
    const way = player.dir.way();
    for (&self.tosses.list) |*toss| {
        if (!toss.live or self.falling == toss.mob or !scene.mobs.alive(toss.mob)) continue;
        if (!foe.gripped(scene.mobs, toss.mob)) continue;
        const off = scene.mobs.feet(toss.mob) - player.feet_middle();
        const ahead = @reduce(.Add, off * way);
        const aside = @reduce(.Add, @abs(off)) - @abs(ahead);
        if (ahead < -shoved_px / 2 or ahead > shoved_px or aside > shoved_px) continue;
        scene.mobs.aim[toss.mob] = way * @as(@Vector(2, i32), @splat(shoves_by));
    }
}

const shoved_px = 22 * fixed.one;
const shoves_by = 3 * fixed.one;

// off his palm, unhurt by it, and he is off his feet
fn topples(self: *Thrower, context: Context) void {
    const tower = &self.tower;
    if (tower.n == 0) return;
    self.grips = false;
    say(context.scene, "stop", 1);
    const way = context.scene.player.dir.way();
    const across = @Vector(2, i32){ @intCast(@abs(way[1])), @intCast(@abs(way[0])) };
    for (tower.mobs[0..tower.n], tower.up[0..tower.n], tumbles[0..tower.n]) |mob, up, tumble| {
        const out = way * @as(@Vector(2, i32), @splat(tumble.ahead * fixed.one)) +
            across * @as(@Vector(2, i32), @splat(tumble.across * fixed.one));
        self.tosses.fling(context, mob, .{
            .way = fixed.unit(out),
            .px = tumble.px,
            .from = up,
            .up = tumble.up,
            .ticks = tumble.ticks,
            .lies = lie_until - tumble.ticks,
        });
        self.tumbling.set(mob);
    }
    tower.clear();
}

const thrown_px = 14;
const thrown_ticks = 12;
const thrown_up = 6;

// under the tower that came down on him he goes over backwards
fn floors(_: *const Thrower, scene: Scene) void {
    const player = scene.player;
    if (player.mode != .attack or player.move != fight_form_cyborg_thrower.drops) return;
    if (player.in_hand() != .thrower) return;
    const from = fight_form_cyborg_thrower.floored;
    if (player.mode_ticks < from or player.mode_ticks >= from + thrown_ticks) return;
    const back = player.dir.way() * @as(@Vector(2, i32), @splat(-fixed.one));
    player.move_by(fixed.scale(back, thrown_px * fixed.one / thrown_ticks), scene.solid);
    const u = club.part(player.mode_ticks, from, thrown_ticks);
    player.arms.lift = @intFromFloat(thrown_up * fixed.one * trig.sin(u * std.math.pi));
}

fn lets_go(self: *Thrower) void {
    self.weapon = null;
    self.hooked = null;
    self.falling = null;
    self.caught = false;
    self.grips = false;
}

// the held one follows his hand, he turns with it or with his heels
fn swings(self: *Thrower, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    if (player.mode == .attack and player.move == fight_form_cyborg_thrower.heels) {
        self.wheels(player);
    }
    const held = self.weapon orelse return;
    const how = club.swung(player.move, player.mode_ticks, self.caught);
    if (how.flat) {
        const way = player.dir.ahead();
        const back: f32 = @floatCast(@round(trig.cos(how.turn) * leans_px));
        player.arms.aside = .{ -way[0] * back, -way[1] * back };
        player.arms.looks = club.turned_to(how.turn, player.dir);
    }
    // his hand is on it a moment, it comes up to his hand, then goes as fast as he swings
    const brought = player.move == fight_form_cyborg_thrower.brings;
    const gripped = !brought or player.mode_ticks >= club.grips_for;
    const early = brought and player.mode_ticks < club.grips_for + 8;
    const hops = player.move == fight_form_cyborg_thrower.heels;
    const comes: i32 = if (early or hops) pulls else quick;
    const speed: i32 = if (gripped) comes else 0;
    const share: f32 = @floatCast(club.part(player.mode_ticks, club.grips_for, 6));
    const raised: f32 = if (brought) share else 1;
    const side = club.side_of(how.turn, player.dir);
    const at = club.place(how, 0, player.dir);
    self.weapon_up = at.height() * raised;
    if (self.hooked) |mob| {
        const next = club.place(how, club.second_px, player.dir);
        self.hooked_up = next.height();
        const has = club.holds(scene, mob, next, side, speed, &self.hooked_strays);
        if (!has) self.hooked = null;
    }
    if (!club.holds(scene, held, at, side, speed, &self.weapon_strays)) self.loses_first();
}

fn holds_grass(self: *Thrower, scene: Scene) void {
    self.leaves_ahead(scene, .post, post_px, 0);
    const feet = fixed.px_float(scene.player.feet_middle());
    const way = scene.player.dir.ahead();
    self.post = .{ feet[0] + way[0] * post_px, feet[1] + way[1] * post_px * club.depth };
}

// his body goes round his hand
fn wheels(self: *const Thrower, player: *Player) void {
    const round = club.heeled(player.dir, player.mode_ticks) orelse return;
    const feet = fixed.px_float(player.feet_middle());
    const mirrored: f64 = if (player.dir == .left) -1 else 1;
    const along: f32 = @floatCast(trig.cos(round.turn) * heeled_px[0] * mirrored);
    const near: f32 = @floatCast(trig.sin(round.turn) * heeled_px[1]);
    player.arms.aside = .{ self.post[0] + along - feet[0], self.post[1] + near - feet[1] };
    player.arms.lift = @intFromFloat(heeled_px[2] * round.up * fixed.one);
}

// the shell of the dragged one in the grass, a spot every few px
fn scratches(self: *Thrower, scene: Scene, at: [2]f32) void {
    const last = &self.spots[(self.next_spot + spots_most - 1) % spots_most];
    const off = [2]f32{ @abs(at[0] - last.at[0]), @abs(at[1] - last.at[1]) };
    if (last.live and @max(off[0], off[1]) < spot_px) return;
    self.spots[self.next_spot] = .{ .live = true, .tick = scene.tick, .at = at };
    self.next_spot = (self.next_spot + 1) % spots_most;
}

// `px` before his feet and `high` over the grass
fn leaves_ahead(self: *Thrower, scene: Scene, kind: Kind, px: f32, high: f32) void {
    const feet = fixed.px_float(scene.player.feet_middle());
    const way = scene.player.dir.ahead();
    const ground = feet[1] + way[1] * px * club.depth;
    self.leave(scene, .{
        .kind = kind,
        .at = .{ feet[0] + way[0] * px, ground - high },
        .ground = ground,
    });
}

// between his hand and the one it shuts on
fn leaves_between(self: *Thrower, scene: Scene, mob: u8) void {
    const feet = fixed.px_float(scene.mobs.feet(mob));
    const way = scene.player.dir.ahead();
    const at = [2]f32{ feet[0] - 8 * way[0], feet[1] - 8 * way[1] - 9 };
    self.leave(scene, .{ .kind = .grabbed, .at = at, .ground = feet[1] });
}

// on the side of the struck one he came from
fn leaves_at(self: *Thrower, scene: Scene, target: point.Target, size: f32) void {
    const feet = fixed.px_float(point.ground(scene, target));
    const way = scene.player.dir.ahead();
    const up = switch (target) {
        .mob => |i| self.height(i, scene.tick),
        .dummy, .object => 0,
    };
    self.leave(scene, .{
        .kind = .struck,
        .at = .{ feet[0] - 5 * way[0], feet[1] - 5 * way[1] - 11 - up },
        .ground = feet[1],
        .size = size,
    });
}

fn leaves_felled(self: *Thrower, scene: Scene) void {
    self.leaves_ahead(scene, .felled, Tower.first_px, 0);
    const last = &self.marks[(self.next_mark + marks_most - 1) % marks_most];
    last.size = @floatFromInt(self.tower.length() - Tower.first_px);
    self.fallen_px = self.tower.length();
}

fn leave(self: *Thrower, scene: Scene, how: Mark) void {
    const mark = &self.marks[self.next_mark];
    const seed = mark.seed +% self.next_mark +% 3;
    mark.* = how;
    mark.live = true;
    mark.tick = scene.tick;
    mark.dir = scene.player.dir;
    mark.level = level_of(scene.player);
    mark.seed = seed;
    self.next_mark = (self.next_mark + 1) % marks_most;
}

fn bears(self: *Thrower, scene: Scene) void {
    const player = scene.player;
    const tower = &self.tower;
    if (tower.n == 0) return stands_free(player);
    const level = level_of(player);
    const fights = player.mode == .attack;
    if (fights and player.move == fight_form_cyborg_thrower.fells) {
        stands_free(player);
        return tower.comes_down(scene, level, player.mode_ticks);
    }
    tower.carries(scene, level, sunk(player));
    if (tower.n == 0) return stands_free(player);
    // picking up he has a body of his own
    if (fights and player.move != fight_form_cyborg_thrower.sways) return stands_free(player);
    const lean = tower.lean(level, scene.tick);
    player.arms.stance = .bears;
    if (lean > 0.15) player.arms.stance = .leans_ahead;
    if (lean < -0.15) player.arms.stance = .leans_back;
}

// how far his knees are bent under it
fn sunk(player: *const Player) f64 {
    if (player.mode != .attack) return 0;
    const ticks = player.mode_ticks;
    if (player.move == fight_form_cyborg_thrower.drops) return club.part(ticks, 0, 6);
    if (player.move != fight_form_cyborg_thrower.picks) return 0;
    return club.part(ticks, 0, 3) * (1 - club.part(ticks, bent_for, 4));
}

// ticks he is down for the next one (art/form/cyborg/thrower.zig picks)
const bent_for = 9;

// the stances of another arm are not its to end
fn stands_free(player: *Player) void {
    switch (player.arms.stance) {
        .bears, .leans_back, .leans_ahead => player.arms.stance = .none,
        .none, .leads, .stands, .backs, .sidles, .caught, .braced, .heels => {},
    }
}

fn level_of(player: *const Player) u2 {
    return @min(player.gain, 2);
}

test {
    _ = @import("test_thrower.zig");
}
