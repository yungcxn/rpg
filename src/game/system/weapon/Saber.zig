//! the cyborg's saber in the run: each cut's bites, the four heavies, what a drawing needs of them

// a move of this arm was made since the last reset: only then anything here can be live
awake: bool = false,
// the bites of the running cut so far, how many of them met a body
nth: u8 = 0,
fed: u8 = 0,
// how far the held heavy let the blade grow
notch: u2 = 0,
// whom the bite before this one struck
struck: Shots.Struck = .empty,
// the small foes on the blade
stuck: Mobs.Set = .empty,
// the move its system went on into by itself: any other one lets go of all
own: ?combat.Move = null,
// a pressed heavy whose key is still down: as its wind up ends it goes on into the hold
waits: bool = false,
// px he is over the ground
lift: f32 = 0,
splinters: Splinters = .{},
leap: UpDown = .{},
wheel: SawRoll = .{},
row: Row = .{},
pins: Pins = .{},
wire: LiveWire = .{},
// ticks he has sawed with nobody on the blade
idles: u16 = 0,
// px the lance's dash has carried him, its last tick
dashed: i32 = 0,
dash_tick: u32 = 0,
// the body it shows in place of the move's own is this arm's
steady: bool = false,
tosses: Tosses = .{},
smears: [smears_most]Smear = @splat(.{}),
next_smear: u8 = 0,
marks: [marks_most]Mark = @splat(.{}),
next_mark: u8 = 0,
// the move's tick acted on last: a slowed one stands still
seen: ?Seen = null,
// how the cut stood in the last tick, and as the move before this one ended
latest: ?Moment = null,
before: ?Moment = null,

const Saber = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Shots = @import("../../entity/Shots.zig");
const Player = @import("../../Player.zig");
const fight_form_cyborg = @import("../../fight/form/cyborg.zig");
const fight_form_cyborg_saber = @import("../../fight/form/cyborg/saber.zig");
const bite_ticks = @import("../../art/form/cyborg/saber/bite_ticks.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const Tosses = @import("Tosses.zig");
const foe = @import("foe.zig");
const biting = @import("Saber/biting.zig");
const hew = @import("Saber/hew.zig");
const Splinters = @import("Saber/Splinters.zig");
const UpDown = @import("Saber/UpDown.zig");
const SawRoll = @import("Saber/SawRoll.zig");
const Row = @import("Saber/Row.zig");
const Pins = @import("Saber/Pins.zig");
const LiveWire = @import("Saber/LiveWire.zig");

const Seen = struct { move: combat.Move, ticks: u32 };

/// all that says where the blade is in a cut
pub const Moment = struct {
    move: combat.Move,
    ticks: u32,
    // ticks the whole move has
    total: u32,
    dir: SheetStrip.Dir,
    gain: u2,
    nth: u8,
    fed: u8,
    notch: u2,
    waits: bool,
};

const smears_most = 6;
const marks_most = 32;
/// ticks a smear hangs on once its last bite let it go, a mark is seen
pub const smear_ticks = 18;
pub const mark_ticks = 90;

/// one a cut: the blade's own light. `born` with the swing, `bitten` lit again by the bite before
/// this many ticks, `ended` let go; `tick` the move's as he drew it last, so its sweep is known
pub const Smear = struct {
    live: bool = false,
    move: combat.Move = .light1,
    born: u32 = 0,
    bitten: u32 = 0,
    ended: ?u32 = null,
    tick: u32 = 0,
    fed: u8 = 0,
    // ticks the world stood still at its last bite
    stop: u8 = 0,
    // his feet in px, how high he is
    at: [2]f32 = .{ 0, 0 },
    up: f32 = 0,
    dir: SheetStrip.Dir = .right,
    level: u2 = 0,
    notch: u2 = 0,
};

/// last: the bite that lets go; soil: the blade in the ground; burst: a crown flies apart; ball: a
/// shell on a shell; torn: out of the ground again; freed: a pinned foot; thrown_off: the wheel;
/// leaps, lands, slides, heels: what his own feet do to the grass; rut: the wheel's rim
pub const Kind = enum {
    bite,
    last,
    soil,
    spear,
    crown,
    burst,
    rip,
    pin,
    torn,
    freed,
    ring,
    boot,
    ball,
    thrown_off,
    leaps,
    lands,
    slides,
    heels,
    rut,
};

/// what went off lately, the oldest one's place taken: px where it is seen, its ground under it
pub const Mark = struct {
    live: bool = false,
    kind: Kind = .bite,
    move: combat.Move = .light1,
    tick: u32 = 0,
    at: [2]f32 = .{ 0, 0 },
    ground: f32 = 0,
    // where the struck one's feet were
    foot: [2]f32 = .{ 0, 0 },
    dir: SheetStrip.Dir = .right,
    level: u2 = 0,
    // whom it struck, ticks the world stood still for it
    mob: ?u8 = null,
    stop: u8 = 0,
    // held to the last notch
    full: bool = false,
    // which bite of its cut, px it is long
    nth: u8 = 0,
    size: f32 = 0,
    seed: u8 = 0,
};

/// a respawn or a change back: nothing of a move left over
pub fn reset(self: *Saber, context: Context) void {
    if (!self.awake) return;
    context.scene.sounds.held[LiveWire.voice] = .{};
    self.awake = false;
    self.lets_go();
    self.splinters = .{};
    self.row = .{};
    self.pins.feet = .empty;
    self.wire = .{};
    self.tosses.clear();
    self.forgets();
    for (&self.marks) |*one| one.live = false;
    for (&self.smears) |*one| one.live = false;
}

/// ticks his heavy has been held so far, null: he holds none
pub fn held_for(player: *const Player) ?u32 {
    if (player.mode != .attack or player.in_hand() != .saber) return null;
    for ([_]combat.Move{
        fight_form_cyborg_saber.sinks, fight_form_cyborg_saber.crouches,
        fight_form_cyborg_saber.coils, fight_form_cyborg_saber.twists,
    }) |move| if (player.move == move) return player.mode_ticks;
    return null;
}

/// how far the blade has grown in the hold that still runs
pub fn notch_now(player: *const Player) u2 {
    return bite_ticks.notch_of(held_for(player) orelse 0);
}

/// px mob i is held on the blade or thrown over the ground now
pub fn height(self: *const Saber, i: usize, tick: u32) f32 {
    if (self.leap.carried == @as(u8, @intCast(i))) return self.leap.carried_up;
    return self.tosses.height(i, tick);
}

pub fn step(self: *Saber, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const fights = context.held == .saber and player.mode == .attack and !player.flinching();
    if (!self.awake and !fights) return;
    self.awake = true;
    defer self.wire.step(scene);
    if (self.tosses.step(scene).findFirstSet()) |i| {
        LiveWire.heard(scene, "thud", fixed.px_float(scene.mobs.feet(i)), 0);
    }
    self.splinters.step(self, context);
    self.row.step(self, context);
    self.pins.step(self, scene);
    if (!fights) {
        self.leap.lets_fall(scene);
        self.lets_go();
        self.stands(player);
        self.forgets();
        return;
    }
    const now: Seen = .{ .move = player.move, .ticks = player.mode_ticks };
    if (std.meta.eql(self.seen, now)) return;
    self.waits = scene.held.contains(.heavy) and player.niche.held_ticks == 0 and
        !combat.is_light(player.move) and player.mode_ticks < player.spec().windup;
    self.stands(player);
    self.acts(context);
    self.blade_light(scene);
    if (player.mode != .attack) return self.forgets();
    self.remembers(player);
    self.seen = .{ .move = player.move, .ticks = player.mode_ticks };
    player.arms.lift = @intFromFloat(@round(@max(0, self.lift) * fixed.one));
    // what stands on the ground does not reach him up there
    if (self.lift >= safe_px) player.arms.guard.answer = .catches;
}

fn forgets(self: *Saber) void {
    self.seen = null;
    self.latest = null;
    self.before = null;
}

fn remembers(self: *Saber, player: *const Player) void {
    const now = self.moment(player);
    const anew = if (self.latest) |last| last.move != now.move or now.ticks < last.ticks else true;
    if (anew) self.before = self.latest;
    self.latest = now;
}

pub fn moment(self: *const Saber, player: *const Player) Moment {
    return .{
        .move = player.move,
        .ticks = player.mode_ticks,
        .total = player.spec().total(),
        .dir = player.dir,
        .gain = @intCast(@min(player.gain, 2)),
        .nth = self.nth,
        .fed = self.fed,
        .notch = if (held_for(player)) |held| bite_ticks.notch_of(held) else self.notch,
        .waits = self.waits,
    };
}

const safe_px = 8;

/// the pinned foot stays where it is, whatever the foe did in this tick
pub fn after_mobs(self: *Saber, context: Context) void {
    if (!self.awake) return;
    const scene = context.scene;
    self.pins.holds(scene);
    self.wire.hums(self, scene);
    // every blow of the tick has fallen: so long the picture runs on while the world stands
    const stop = scene.juice.hit_stop;
    for (&self.marks) |*one| if (one.tick == scene.tick) {
        one.stop = stop;
    };
    for (&self.smears) |*one| if (one.bitten == scene.tick) {
        one.stop = stop;
    };
}

/// the move under way ends or another one begins: nobody stays on the blade
fn lets_go(self: *Saber) void {
    self.stuck = .empty;
    self.waits = false;
    self.own = null;
    self.lift = 0;
    self.nth = 0;
    self.fed = 0;
    self.notch = 0;
    self.leap = .{};
    self.wheel = .{};
    self.dashed = 0;
    self.idles = 0;
    self.ends_smears();
}

fn ends_smears(self: *Saber) void {
    for (&self.smears) |*one| if (one.live and one.ended == null) {
        one.ended = one.bitten;
        // a swing broken off before it cut leaves no light
        if (one.bitten == one.born) one.live = false;
    };
}

// a heavy still held shows no swing at the end of its wind up: he stays drawn back
fn stands(self: *Saber, player: *Player) void {
    const stance = if (self.waits) drawn_back(player.move) else .none;
    if (stance != .none or self.steady) player.arms.stance = stance;
    self.steady = stance != .none;
}

fn drawn_back(move: combat.Move) fight_form_cyborg.Stance {
    if (move == fight_form_cyborg_saber.cleaves) return .braced;
    if (move == fight_form_cyborg_saber.winds) return .leans_back;
    if (move == fight_form_cyborg_saber.hews) return .leans_ahead;
    return .none;
}

/// the running move turns into `move` in this same tick, what is on the blade stays
pub fn goes_on(self: *Saber, context: Context, move: combat.Move) void {
    context.scene.player.follow(move);
    self.ends_smears();
    self.own = move;
    self.nth = 0;
    self.acts(context);
}

fn acts(self: *Saber, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const move = player.move;
    if (player.mode_ticks == 0 and move != self.own) self.begins(player);
    self.stuck = biting.kept(scene, self.stuck, biting.sits_of(self, player));
    if (move == .light1 or move == .light2) return self.chops(context, move == .light2);
    if (move == .light3 or move == .riposte) return self.lances(context);
    if (move == fight_form_cyborg_saber.saws) return self.saws(context);
    if (move == fight_form_cyborg_saber.tears) return self.tears(context);
    if (move == fight_form_cyborg_saber.cleaves) return self.cleaves(context);
    if (move == fight_form_cyborg_saber.rises) return self.leap.rises(self, context);
    if (move == fight_form_cyborg_saber.falls) return self.leap.falls(self, context);
    if (move == fight_form_cyborg_saber.hammers) return self.leap.hammers(self, context);
    if (move == fight_form_cyborg_saber.winds) return self.wheel.winds(self, context);
    if (move == fight_form_cyborg_saber.rolls) return self.wheel.rolls(self, context);
    if (move == fight_form_cyborg_saber.splits) return self.wheel.splits(self, context);
    if (move == fight_form_cyborg_saber.hews) return hew.hews(self, context);
    if (move == fight_form_cyborg_saber.turns) return hew.turns(self, context);
}

// a heavy let go starts where its blade comes round, as long as it has grown
fn begins(self: *Saber, player: *Player) void {
    self.lets_go();
    // the rise still asks whom the lance threw
    if (player.move != fight_form_cyborg_saber.rises) self.struck = .empty;
    if (player.niche.held_ticks == 0 or combat.is_light(player.move)) return;
    if (player.move == fight_form_cyborg_saber.tears) return;
    self.notch = bite_ticks.notch_of(player.niche.held_ticks);
    player.mode_ticks = player.spec().windup - bite_ticks.swings;
}

// the lance ran through under a small one: it comes down behind him, there the rise finds it;
// whether he turned
pub fn turns_to_thrown(self: *const Saber, scene: Scene) bool {
    const player = scene.player;
    if (biting.ahead(scene, turns_px) != null) return false;
    const behind: SheetStrip.Dir = switch (player.dir) {
        .right => .left,
        .left => .right,
        .down => .up,
        .up => .down,
    };
    for (0..scene.mobs.n) |i| {
        if (!self.struck.isSet(i) or !scene.mobs.alive(i)) continue;
        const off = -biting.distance(scene, .{ .mob = @intCast(i) });
        if (off <= 0 or off > turns_px) continue;
        player.dir = behind;
        biting.keeps_down(scene, i, dazed_ticks);
        return true;
    }
    return false;
}

const turns_px = 48;
/// ticks it lies there for him: the crouch, the longest hold, a moment more
const dazed_ticks = 28 + bite_ticks.notches[2] + 20;

fn chops(self: *Saber, context: Context, back: bool) void {
    const player = context.scene.player;
    const gain = player.gain;
    const harm = fight_form_cyborg_saber.chop_harm[gain];
    // whom the chop shoved on he goes after, or the way back would find nobody
    const first = bite_ticks.chop[gain][0];
    if (back and player.mode_ticks + follows_ticks >= first and player.mode_ticks < first) {
        biting.leans_after(context.scene, bite_ticks.sits(gain, 1));
    }
    const bite = biting.cuts(self, context, bite_ticks.chop[gain], null, .{
        .tip = bite_ticks.reach(gain, 1),
        .harm = harm,
    });
    if (bite != .last) return;
    if (self.struck.count() > 0) self.wire.ends(false);
    biting.steps_in(context.scene, light_step);
    if (!back) biting.marks_soil(self, context.scene, bite_ticks.sits(gain, 1));
    biting.throws(self, context, if (back)
        .{ .px = 22 + 3 * @as(f32, @floatFromInt(gain)), .up = 11, .ticks = 26 }
    else
        .{ .px = 14, .up = 5, .ticks = 20 });
}

const light_step = 3;
const follows_ticks = 6;
const lance_most = [bite_ticks.levels]i32{ 26, 32, 38 };
/// px the blade is in the shell as the dash bites
const lance_deep = 5;
const through_px = 30;
const through_ticks = 8;
/// px he stays before a big one, from his middle to its
const before_big = 17;

fn lances(self: *Saber, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    const own = bite_ticks.lance[gain];
    const last = own[own.len - 1];
    const sits = bite_ticks.sits(gain, 1);
    const ticks = player.mode_ticks;
    if (ticks >= own[0] - bite_ticks.dash and ticks < own[0]) {
        const left: i32 = @intCast(own[0] - ticks);
        const most = lance_most[gain];
        const near = biting.ahead(scene, most + sits + lance_deep) orelse most + sits + lance_deep;
        const far = std.math.clamp(near - lance_deep - sits, 0, most);
        const goes = switch (left) {
            inline 1...bite_ticks.dash => |ticks_left| @divTrunc(far + left - 1, ticks_left),
            else => 0,
        };
        self.dashes(scene, goes);
    }
    // each bite pushes one that reels: he leans after it, the point stays in
    if (self.nth > 0 and self.nth < own.len) biting.leans_after(scene, sits);
    const bite = biting.cuts(self, context, own, null, .{
        .tip = bite_ticks.reach(gain, 1),
        .harm = if (player.move == .riposte)
            .{ .small = 2, .last = player.spec().damage }
        else
            fight_form_cyborg_saber.lance_harm[gain],
        .weight = .heavy,
    });
    if (bite == .last) {
        if (self.struck.count() > 0) self.wire.ends(player.move == .riposte);
        // through under it: it goes up and comes down behind him
        biting.throws(self, context, .{ .px = 14, .up = 16, .ticks = 24, .over_him = true });
    }
    // laid open it stays down under every bite, a while past the last one
    if (bite != .none and player.move == .riposte) for (0..scene.mobs.n) |i| {
        if (!self.struck.isSet(i)) continue;
        const left: u16 = @intCast(player.spec().total() - player.mode_ticks);
        const flies = bite == .last and foe.light(scene.mobs, i);
        if (flies) scene.mobs.keep_down(i, left + combat.riposte_lead) else biting.keeps_down(
            scene,
            i,
            left + combat.riposte_lead,
        );
    };
    if (self.nth < own.len or ticks <= last or ticks > last + through_ticks) return;
    if (self.fed == 0) return;
    const free = (biting.ahead_big(scene, through_px + before_big) orelse 999) - before_big;
    if (ticks == last + 1) self.dashed = 0;
    self.dashes(scene, std.math.clamp(free, 0, through_px / through_ticks));
}

fn dashes(self: *Saber, scene: Scene, px: i32) void {
    if (px <= 0) return;
    if (self.dashed == 0) biting.marks_feet(self, scene, .slides);
    self.dashed += px;
    self.dash_tick = scene.tick;
    biting.goes(scene, px);
}

// held: a bite a beat into whatever the blade is in; only that costs him, he stands
fn saws(self: *Saber, context: Context) void {
    const player = context.scene.player;
    const gain = player.gain;
    self.idles +|= 1;
    // a big one is pushed off the point: he leans after it
    biting.leans_after(context.scene, bite_ticks.sits(gain, 1));
    if (player.mode_ticks % bite_ticks.saw_beat == 0) {
        self.wire.deep = 0 < biting.bites(self, context, .{
            .tip = bite_ticks.reach(gain, 1),
            .harm = fight_form_cyborg_saber.saw_harm[gain],
        }, false);
        if (self.wire.deep) self.idles = 0;
    }
    // nobody on it for so long: as if the key were let go
    if (self.idles >= idle_most) player.hold = false;
}

/// ticks he saws on with nobody on the blade
pub const idle_most = 60;

fn tears(self: *Saber, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    const ticks = player.mode_ticks;
    if (ticks == bite_ticks.tear) {
        const met = biting.bites(self, context, .{
            .tip = bite_ticks.reach(gain, 1),
            .harm = fight_form_cyborg_saber.saw_harm[gain],
            .weight = .heavy,
        }, true);
        biting.marks_soil(self, scene, bite_ticks.sits(gain, 1));
        if (met > 0) {
            self.wire.ends(true);
            biting.throws(self, context, .{ .px = 24, .up = 9, .ticks = 26 });
        }
    }
    // what he pushed against throws him back, once
    if (self.fed == 0 or ticks < bite_ticks.slides[0] or ticks >= bite_ticks.slides[1]) return;
    if (ticks == bite_ticks.slides[0]) biting.marks_feet(self, scene, .slides);
    const over = bite_ticks.slides[1] - bite_ticks.slides[0];
    const at = ticks - bite_ticks.slides[0];
    const done = @divFloor(bite_ticks.slides_px * at, over);
    const now = @divFloor(bite_ticks.slides_px * (at + 1), over);
    biting.goes(scene, -@as(i32, @intCast(now - done)));
}

fn cleaves(self: *Saber, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    const harm = biting.harm_of(self, &fight_form_cyborg_saber.cleave_harm[gain]);
    const own = bite_ticks.cleave.of(gain, self.notch);
    if (player.mode_ticks + bite_ticks.swings == own[0] + 1) biting.steps_in(scene, cleave_step);
    const bite = biting.cuts(self, context, own, bite_ticks.cleave.slot, .{
        .tip = biting.reach_of(self, player),
        .harm = harm,
        .poise = biting.breaking,
        .weight = .big,
    });
    if (bite != .last) return;
    biting.marks_soil(self, scene, biting.sits_of(self, player));
    // a big one goes down on its knees
    for (0..scene.mobs.n) |i| if (self.struck.isSet(i) and !foe.light(scene.mobs, i)) {
        biting.keeps_down(scene, i, knees_ticks[gain]);
        self.wire.soon(scene, .knees, fixed.px_float(scene.mobs.feet(i)));
    };
    if (self.fed > 1) self.splinters.leaves(self, context);
    const alone = !self.splinters.spears[0].live;
    const great = alone and self.notch == bite_ticks.full_notch;
    if (self.struck.count() > 0) self.wire.ends(great);
    biting.throws(self, context, .{ .px = 24, .up = 9, .ticks = 28 });
}

const cleave_step = 6;
const knees_ticks = [bite_ticks.levels]u16{ 30, 30, 46 };

// the one smear of the cut follows the blade until its last bite
fn blade_light(self: *Saber, scene: Scene) void {
    const player = scene.player;
    if (player.mode != .attack or self.waits) return;
    const before = biting.swings_from(player);
    const smear = self.running() orelse {
        if (player.mode_ticks < before or self.nth > 0) return;
        self.wire.swings(scene);
        return self.new_smear(scene);
    };
    if (smear.move != player.move) {
        smear.ended = smear.ended orelse scene.tick;
        return;
    }
    smear.tick = player.mode_ticks;
    smear.up = self.lift;
    smear.at = fixed.px_float(player.feet_middle());
}

fn new_smear(self: *Saber, scene: Scene) void {
    const player = scene.player;
    self.smears[self.next_smear] = .{
        .live = true,
        .move = player.move,
        .born = scene.tick,
        .bitten = scene.tick,
        .tick = player.mode_ticks,
        .at = fixed.px_float(player.feet_middle()),
        .up = self.lift,
        .dir = player.dir,
        .level = player.gain,
        .notch = self.notch,
    };
    self.next_smear = (self.next_smear + 1) % smears_most;
}

fn running(self: *Saber) ?*Smear {
    for (&self.smears) |*one| if (one.live and one.ended == null) return one;
    return null;
}

/// a bite feeds the smear of its cut, the last one lets it go
pub fn feeds(self: *Saber, scene: Scene, met: bool, last: bool) void {
    if (self.running() == null) self.new_smear(scene);
    const smear = self.running().?;
    smear.bitten = scene.tick;
    smear.tick = scene.player.mode_ticks;
    smear.fed +|= @intFromBool(met);
    if (last) smear.ended = scene.tick;
}

pub fn leave(self: *Saber, scene: Scene, mark: Mark) void {
    var own = mark;
    own.live = true;
    own.move = scene.player.move;
    own.tick = scene.tick;
    own.dir = scene.player.dir;
    own.level = scene.player.gain;
    own.full = self.notch == bite_ticks.full_notch;
    own.seed = @truncate(scene.tick *% 37 +% self.next_mark);
    self.marks[self.next_mark] = own;
    self.next_mark = (self.next_mark + 1) % marks_most;
}

test {
    _ = @import("test_saber.zig");
    _ = @import("test_saber_heard.zig");
    _ = @import("test_saber_edges.zig");
    _ = @import("test_saber_lifted.zig");
}
