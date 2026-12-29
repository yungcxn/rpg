//! the cyborg's fangs in the run: the stuck fang, the pull, the spinner, what the drag tows

// a move of this arm was made since the last reset: only then anything here can be live
awake: bool = false,
// the foes a fang sticks in: the light uses the first, the drag one, at the top level two
stuck: [2]Stuck = @splat(.{}),
// turns made in this spinner, the facing he came with, the ticks since it ended
turn: u8 = 0,
faces: SheetStrip.Dir = .right,
spins: bool = false,
// the drum still turns: the brake is yet to be heard; blows the ring landed in this spinner
whirs: bool = false,
grinds: u8 = 0,
// ticks into this stretch of a foe's drag over the ground, 0: none is dragged
ploughed: u8 = 0,
// the ring let these fly, they are not down yet
airborne: Mobs.Set = .empty,
// foes hit since the last blow's start, each at most once a blow
struck: Mobs.Set = .empty,
// the thrown fang: its tick, where it left and where it is (subpixels), out while it flies
flight: Flight = .{},
// where the pull or the leap began, for its streak
from: @Vector(2, i32) = .{ 0, 0 },
// his feet the tick before: held he turns the way he runs
feet: @Vector(2, i32) = .{ 0, 0 },
// the shell's last spots on the ground, newest at `next_spot`; a new one takes the oldest's place
spots: [spot_most]Spot = @splat(.{}),
next_spot: u8 = 0,
// the last blow landed: where, when, how great
mark: Mark = .{},
ring: Grind = .{},
clash: Clash = .{},
// the tick two were slung at each other; `calls`: the scream before they meet has begun
slung: u32 = 0,
calls: bool = false,

const Fangs = @This();

const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const Mobs = @import("../../entity/Mobs.zig");
const fight_form_cyborg_fangs = @import("../../fight/form/cyborg/fangs.zig");
const recipe = @import("recipe");
const fight_hit = @import("../fight/hit.zig");
const Context = @import("Context.zig");
const Scene = @import("../Scene.zig");
const foe = @import("foe.zig");
const Grind = @import("Fangs/Grind.zig");
const Clash = @import("Fangs/Clash.zig");
const winch = @import("Fangs/winch.zig");

const Stuck = struct { live: bool = false, mob: u8 = 0, left: u16 = 0, strays: u8 = 0 };
const Flight = struct { live: bool = false, tick: u32 = 0, at: @Vector(2, i32) = .{ 0, 0 } };
pub const Spot = struct { live: bool = false, tick: u32 = 0, x: f32 = 0, y: f32 = 0 };
pub const Mark = struct { live: bool = false, tick: u32 = 0, x: f32 = 0, y: f32 = 0, big: u8 = 0 };
const spot_most = 48;

/// ticks a fang stays in a foe without the next press
const stuck_ticks = 90;
/// px: the jaws before him, a throw's way, the ring's edge, the line in tow, round a big foe
const jaws_at = 22;
const jaws_half = 14;
const throw_far = 72;
pub const ring_px = 26;
const leash_px = 30;
const round_px = 30;
const pull_reach = 110;

// hp and poise of a blow by level
const Harm = struct { hp: [3]u16, poise: u8 = 1, weight: combat.Weight = .light };
const bite_harm: Harm = .{ .hp = .{ 5, 4, 5 } };
const through_harm: Harm = .{ .hp = .{ 8, 9, 11 }, .poise = 2 };
const grind_harm: Harm = .{ .hp = .{ 3, 3, 4 } };
const throw_harm: Harm = .{ .hp = .{ 5, 6, 7 } };
const hook_harm: Harm = .{ .hp = .{ 6, 7, 8 }, .poise = 2 };
const tow_harm: Harm = .{ .hp = .{ 2, 2, 3 } };
const sling_harm: Harm = .{ .hp = .{ 16, 20, 26 }, .poise = 3, .weight = .heavy };
const leg_harm: Harm = .{ .hp = .{ 14, 18, 24 }, .poise = 5, .weight = .heavy };

/// a respawn or a change back: nothing of a move left over
pub fn reset(self: *Fangs, _: Context) void {
    self.awake = false;
    self.let_go();
    self.spins = false;
    self.whirs = false;
    self.ploughed = 0;
    self.airborne = .empty;
    self.calls = false;
    self.flight.live = false;
    self.mark.live = false;
    self.ring.clear();
    self.clash = .{};
    for (&self.spots) |*spot| spot.live = false;
}

fn let_go(self: *Fangs) void {
    for (&self.stuck) |*fang| fang.live = false;
}

pub fn step(self: *Fangs, context: Context, _: ?[4]i32) void {
    const player = context.scene.player;
    if (player.in_hand() != .fangs) {
        if (self.awake) self.reset(context);
        return;
    }
    self.age_fangs(context);
    if (self.awake) self.landings(context);
    if (self.spins and !in_spinner(player.move, player.mode == .attack)) {
        if (self.whirs) self.brake(context.scene);
        self.spins = false;
        self.ring.clear();
        if (player.mode != .roll) player.dir = self.faces;
    }
    if (player.mode != .attack) return;
    self.awake = true;
    if (player.mode_ticks == 0) self.start(context);
    for (own) |row| if (row.move == player.move) return row.runs(self, context, player.mode_ticks);
    if (self.spins) self.spinning(context, player.mode_ticks);
}

/// who flies comes down: alone, on another, or two in one point
fn landings(self: *Fangs, context: Context) void {
    const scene = context.scene;
    var flown = self.airborne.iterator(.{});
    while (flown.next()) |i| {
        if (context.knocks.flying.isSet(i)) continue;
        self.airborne.unset(i);
        winch.say(scene, "land");
    }

    const meet_at = self.slung + flight_ticks - winch.hit_lead[winch.level_of(scene)];
    if (scene.tick == meet_at and self.clash.both_fly(context)) {
        winch.say(scene, "hit_great");
        self.calls = true;
    }
    if (self.clash.step(context)) |at| {
        // the jaws shut on the two and on who stands there
        self.struck = .empty;
        for (self.clash.flung) |one| self.struck.set(one.mob);
        const there = self.met(context, around(at, 16));
        _ = self.strike(context, there, leg_harm, 3, winch.id(scene, "hit1"));
    }
    for (self.clash.hits) |one| {
        if (!one.live or one.tick != scene.tick) continue;
        switch (one.kind) {
            .lands => winch.say(scene, "land"),
            .breaks => winch.say(scene, "hit1"),
            .claps => if (!self.calls) winch.say(scene, "last"),
        }
    }
}
/// a slung foe's way until it is as slow as one that lands
const flight_ticks = 11;

const Own = struct { move: combat.Move, runs: *const fn (*Fangs, Context, u32) void };
const own = [_]Own{
    .{ .move = fight_form_cyborg_fangs.bites, .runs = biting },
    .{ .move = fight_form_cyborg_fangs.pulls, .runs = pulling },
    .{ .move = fight_form_cyborg_fangs.swings, .runs = swinging },
    .{ .move = fight_form_cyborg_fangs.throws, .runs = throwing },
    .{ .move = fight_form_cyborg_fangs.lets_fly, .runs = throwing },
    .{ .move = .heavy, .runs = tapped },
    .{ .move = fight_form_cyborg_fangs.drags, .runs = dragging },
    .{ .move = fight_form_cyborg_fangs.slings, .runs = slinging },
};

fn tapped(self: *Fangs, context: Context, ticks: u32) void {
    self.towing(context, ticks -| fight_form_cyborg_fangs.leap_windup, ticks);
}

fn dragging(self: *Fangs, context: Context, ticks: u32) void {
    self.towing(context, ticks, null);
}

fn in_spinner(move: combat.Move, attacks: bool) bool {
    if (!attacks) return false;
    for (fight_form_cyborg_fangs.turns) |turn| if (turn == move) return true;
    return false;
}

fn age_fangs(self: *Fangs, context: Context) void {
    for (&self.stuck) |*fang| {
        if (!fang.live) continue;
        fang.left -|= 1;
        const alive = context.scene.mobs.alive(fang.mob);
        if (fang.left == 0 and alive) winch.say(context.scene, "land");
        if (fang.left == 0 or !alive) fang.live = false;
    }
}

/// a move's first tick: a stuck fang turns the light into the pull, none turns the pull into a bite
fn start(self: *Fangs, context: Context) void {
    const player = context.scene.player;
    self.from = player.feet_middle();
    if (player.move == .heavy) self.let_go();
    if (player.move == fight_form_cyborg_fangs.slings and player.niche.held_ticks < tap_until) {
        // let go before the line was tight: the tap's own way on
        const held = player.niche.held_ticks;
        player.follow(.heavy);
        player.mode_ticks = fight_form_cyborg_fangs.leap_windup + held;
        return;
    }
    if (player.move == fight_form_cyborg_fangs.lets_fly) {
        player.mode_ticks = @min(player.niche.held_ticks, throw_done);
        return;
    }
    if (in_spinner(player.move, true)) {
        if (!self.spins) {
            self.turn = 0;
            self.grinds = 0;
            self.faces = player.dir;
        } else self.turn +|= 1;
        self.spins = true;
        return;
    }
    const lights = player.move == fight_form_cyborg_fangs.bites or
        player.move == fight_form_cyborg_fangs.pulls;
    if (!lights) return;
    self.struck = .empty;
    const fang = self.stuck[0];
    const mobs = context.scene.mobs;
    const reached = fang.live and
        fixed.len(mobs.middle(fang.mob) - player.feet_middle()) < pull_reach * fixed.one;
    const pull = if (foe.light(mobs, fang.mob))
        fight_form_cyborg_fangs.pulls
    else
        fight_form_cyborg_fangs.swings;
    const move = if (reached) pull else fight_form_cyborg_fangs.bites;
    if (player.move != move) player.follow(move);
}
const throw_done = fight_form_cyborg_fangs.throw_at + 10;

fn biting(self: *Fangs, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const windup = fight_form_cyborg_fangs.shut_at;
    const last_bite: u32 = if (player.gain > 0) windup + 10 else windup;
    if (ticks == windup - winch.swing_lead) winch.say(scene, "swing");
    if (ticks == last_bite + stick_after and self.sits_since(ticks)) winch.say(scene, "stick");
    if (ticks == windup) player.move_by(ahead(player.dir, 6), scene.solid);
    if (ticks != windup and ticks != last_bite) return;
    self.struck = .empty;
    const caught = self.met(context, around(before(player, jaws_at), jaws_half));
    if (ticks == last_bite and caught.count() > 0) {
        const mob = self.strike(context, caught, bite_harm, 2, winch.id(scene, "bite_great"));
        if (mob) |one| self.stick(0, one);
        return winch.say(scene, "bite_great");
    }
    const mob = self.strike(context, caught, bite_harm, 2, winch.id(scene, "bite"));
    if (mob) |one| self.stick(0, one);
    winch.say(scene, "bite");
}
/// ticks after the jaws shut they part again and leave the fang behind
const stick_after = 3;

// the first fang went in within the last `ticks`
fn sits_since(self: *const Fangs, ticks: u32) bool {
    const fang = self.stuck[0];
    return fang.live and fang.left + ticks > stuck_ticks;
}

fn pulling(self: *Fangs, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const windup = 6;
    const flies = 8;
    // the drum hauls before he lifts off: a near foe is hit on the first tick of his flight
    if (ticks == 0) winch.say(scene, "pull");
    if (ticks == windup + flies) winch.say(scene, "land");
    if (ticks < windup or ticks >= windup + flies) return;
    const fang = &self.stuck[0];
    if (fang.live) {
        const way = scene.mobs.middle(fang.mob) - player.feet_middle();
        if (ticks == windup) player.dir = facing(way, player.dir);
        const past = way + ahead(player.dir, 22);
        const left: i32 = @intCast(windup + flies - ticks);
        const by = switch (left) {
            inline 1...flies => |n| @divTrunc(past, @as(@Vector(2, i32), @splat(n))),
            else => unreachable,
        };
        player.move_by(by, scene.solid);
    }
    // through several foes is one great blow, the others are bitten on the way
    const first = self.struck.count() == 0;
    const sound = if (first) winch.id(scene, "last") else winch.id(scene, "hit1");
    const passed = self.met(context, around(player.feet_middle(), 14));
    _ = self.strike(context, passed, through_harm, 3, sound);
    if (ticks + 1 == windup + flies) fang.live = false;
}

/// the fang in its leg is an anchor: round it along the ground into its back
fn swinging(self: *Fangs, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const fang = &self.stuck[0];
    const windup = 6;
    const round = 26;
    if (!fang.live or ticks < windup or ticks > windup + round) return;
    const leg = scene.mobs.middle(fang.mob);
    const both = self.stuck[1].live;
    if (ticks == windup) winch.say(scene, "pull");
    const left = windup + round - ticks;
    if (both and left == winch.last_lead[winch.level_of(scene)]) winch.say(scene, "last_great");
    if (!both and left == winch.swing_lead) winch.say(scene, "swing");
    if (ticks == windup) self.from = leg - player.feet_middle();
    const u = @as(f64, @floatFromInt(ticks - windup)) / round;
    const start_at = fixed.to_float(-self.from);
    const turned = trig.atan2(start_at[1], start_at[0]) + -3.14159 * u * (0.7 + 0.3 * u);
    const to = leg + fixed.from_floats(.{
        @floatCast(trig.cos(turned) * round_px),
        @floatCast(trig.sin(turned) * round_px),
    });
    player.move_by(capped(to - player.feet_middle(), 7 * fixed.one), scene.solid);
    if (ticks != windup + round) return;
    player.dir = facing(leg - player.feet_middle(), player.dir);
    self.struck = .empty;
    // the great blow began to sound before it: here his feet come down
    const sound = if (both) winch.id(scene, "land") else winch.id(scene, "last");
    self.hit(context, fang.mob, if (both) leg_harm else through_harm, 3, sound);
    fang.live = false;
    self.stuck[1].live = false;
}

const quarters = [_]SheetStrip.Dir{ .right, .up, .left, .down };

/// a turn: the ring grinds twice what it touches; he walks on, his body goes round by its facings
fn spinning(self: *Fangs, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const spec = player.spec();
    const now = spin_of(self.turn, player.gain, spec, ticks);
    player.dir = quarters[(quarter_of(self.faces) + now.quarter) % quarters.len];
    // the first slow turn still holds what the ring has: a late tap goes on with it
    const slow = fight_form_cyborg_fangs.spin_out[player.gain][0];
    if (ticks < spec.active + slow) {
        self.whirs = true;
        winch.whir(scene);
        self.ring.turn(scene);
    }
    if (ticks == spec.active + slow) {
        self.stops(context);
        // who flies off is heard first, the brake as the last turn ends
        if (self.airborne.count() == 0) self.brake(scene);
    }
    const stands_in = spec.total() -| ticks;
    if (self.whirs and stands_in == winch.brake_lead[winch.level_of(scene)]) self.brake(scene);
    if (ticks >= spec.active) return;
    if (ticks == 0) winch.say(scene, "turn");
    const carried: i32 = if (self.turn == 0) @intCast(6 -| ticks / 3) else 1;
    const pace = @divTrunc(carried * fixed.one, 2);
    player.move_by(fixed.scale(way_of(self.faces), pace), scene.solid);
    if (ticks == 0 or ticks == spec.active / 2) self.struck = .empty;
    self.grind(context, self.met(context, ring_box(player)));
    self.ring.touch(scene, self.struck);
}

// the ring's blows: each of the first four another one, then the two heavy ones in turn; who is
// marked or picked up for the first time is heard as that
fn grind(self: *Fangs, context: Context, touched: Mobs.Set) void {
    if (touched.count() == 0) return;
    const scene = context.scene;
    if (self.ring.takes(scene, touched)) {
        const marks = scene.player.gain == 1;
        const sound = if (marks) winch.id(scene, "mark") else winch.id(scene, "hook");
        _ = self.strike(context, touched, grind_harm, 1, sound);
        if (marks) winch.say_tuned(scene, "mark");
        return;
    }
    const nth = if (self.grinds < 4) self.grinds else 2 + self.grinds % 2;
    const sound = switch (nth) {
        0 => winch.id(scene, "hit1"),
        1 => winch.id(scene, "hit2"),
        2 => winch.id(scene, "hit3"),
        else => winch.id(scene, "hit4"),
    };
    self.grinds +%= 1;
    _ = self.strike(context, touched, grind_harm, 1, sound);
}

fn brake(self: *Fangs, scene: Scene) void {
    self.whirs = false;
    winch.say(scene, "stop");
}

// the turns end: every mark bursts, who was carried round flies off
fn stops(self: *Fangs, context: Context) void {
    const scene = context.scene;
    var marked = self.ring.scarred.iterator(.{});
    const bursts = winch.id(scene, "fall_great");
    while (marked.next()) |i| {
        if (scene.mobs.alive(i)) self.hit(context, i, through_harm, 3, bursts);
    }
    for (self.ring.carried) |one| {
        if (!one.live or !scene.mobs.alive(one.mob)) continue;
        const off = scene.mobs.middle(one.mob) - scene.player.feet_middle();
        const way = fixed.unit_or(off, way_of(self.faces));
        const harm = through_harm.hp[scene.player.gain];
        context.knocks.hurl(scene, one.mob, way, fixed.sub(4), harm);
        if (!context.knocks.flying.isSet(one.mob)) continue;
        self.airborne.set(one.mob);
        winch.say(scene, "throw");
    }
    self.ring.clear();
}

pub const Now = struct { age: usize, pace: usize, quarter: usize, slow: u8 };

/// where in its turn the spinner is, in strip frames; `slow`: 0 on a tap's turn, then 1 and 2
pub fn spin_of(_: u8, gain: usize, spec: combat.Spec, ticks: u32) Now {
    const slow = fight_form_cyborg_fangs.spin_out[@min(gain, 2)];
    var at = ticks;
    var long: u32 = spec.active;
    var part: u8 = 0;
    while (at >= long and part < 2) {
        at -= long;
        long = slow[part];
        part += 1;
    }
    at = @min(at, long - 1);
    var quarter: u32 = 0;
    for (1..4) |k| quarter += @intFromBool(at * 4 >= long * k);
    return .{ .age = at / 2, .pace = long / 2, .quarter = quarter, .slow = part };
}

fn throwing(self: *Fangs, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const throw_at = fight_form_cyborg_fangs.throw_at;
    if (ticks == 1) self.let_go();
    if (ticks == throw_at) {
        self.struck = .empty;
        winch.say(scene, "throw");
        self.flight = .{ .live = true, .tick = scene.tick, .at = player.feet_middle() };
    }
    if (!self.flight.live or ticks < throw_at) return;
    self.flight.at += ahead(player.dir, throw_far / 10);
    const hits = self.met(context, around(self.flight.at, 9));
    const further = player.gain == 1 and self.struck.count() + hits.count() < 2;
    const sound = if (further) winch.id(scene, "hit1") else winch.id(scene, "stick");
    if (self.strike(context, hits, throw_harm, 2, sound)) |mob| {
        // at level 2 through the first into the one behind it, the last one keeps the fang
        self.stick(0, mob);
        if (!further) self.flight.live = false;
    }
    if (player.gain == 2 and ticks == throw_at) {
        const back = self.met(context, around(before(player, -throw_far / 2), throw_far / 2));
        const behind = winch.id(scene, "stick");
        if (self.strike(context, back, throw_harm, 2, behind)) |mob| self.stick(1, mob);
    }
    if (ticks < throw_done or !self.flight.live) return;
    self.flight.live = false;
    // the line has run out: it holds in the one it went through, or the drum brakes on nothing
    if (self.stuck[0].live) winch.say(scene, "stick") else winch.say(scene, "stop");
}

const leap_ticks = 10;
const tap_until = 20;
const tap_free = 36;

/// the leap past its flank, a fang in it, then what hangs on the line comes after him; `tap`: the
/// tap's own tick, it slings by itself
fn towing(self: *Fangs, context: Context, ticks: u32, tap: ?u32) void {
    const scene = context.scene;
    const player = scene.player;
    if (tap) |now| if (now < fight_form_cyborg_fangs.leap_windup) return;
    if (ticks == 0) {
        self.struck = .empty;
        self.ploughed = 0;
        winch.say(scene, "step");
    }
    const caught = self.stuck[0].live;
    if (ticks == leap_ticks and !caught) winch.say(scene, "land");
    if (ticks == leap_ticks and caught and !self.anchored(scene.mobs)) winch.say(scene, "tear");
    if (ticks < leap_ticks) {
        self.feet = player.feet_middle();
        const room: i32 = if (self.anchored(scene.mobs)) 0 else 4;
        player.move_by(ahead(player.dir, room), scene.solid);
        const before_blow = self.struck;
        const flank = self.met(context, around(before(player, 8), 15));
        const free = self.free_fang(player.gain) != null;
        const sound = if (free) winch.id(scene, "hook") else winch.id(scene, "hit1");
        _ = self.strike(context, flank, hook_harm, 2, sound);
        var fresh = self.struck.differenceWith(before_blow).iterator(.{});
        while (fresh.next()) |mob| if (scene.mobs.alive(mob)) {
            if (self.free_fang(player.gain)) |k| self.stick(k, mob);
        };
        return;
    }
    if (self.anchored(scene.mobs)) {
        self.stuck[1].live = true;
        self.stuck[1].mob = self.stuck[0].mob;
        self.stuck[1].left = stuck_ticks;
        player.follow(fight_form_cyborg_fangs.swings);
        return;
    }
    if (tap != null and ticks < tap_until) player.move_by(ahead(player.dir, 2), scene.solid);
    if (tap != null and ticks < tap_free) self.hauls(scene, tap_free - ticks, true);
    if (tap != null and ticks == tap_free) return self.sling(context);
    if (tap != null and ticks > tap_free) return;
    if (tap != null and ticks > tap_free - past_ticks) return self.pass(context);
    if (tap == null) player.dir = facing(player.feet_middle() - self.feet, player.dir);
    self.feet = player.feet_middle();
    self.tow(context, ticks);
}

// a fang still in his hands: the first, at the top level the other one too
fn free_fang(self: *const Fangs, gain: usize) ?usize {
    const fangs: usize = if (gain == 2) 2 else 1;
    for (self.stuck[0..fangs], 0..) |fang, k| if (!fang.live) return k;
    return null;
}

fn anchored(self: *const Fangs, mobs: *const Mobs) bool {
    return self.stuck[0].live and !foe.light(mobs, self.stuck[0].mob);
}

fn tow(self: *Fangs, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const feet = player.feet_middle();
    self.plough(scene);
    for (&self.stuck, 0..) |*fang, k| {
        if (!fang.live) continue;
        fang.left = stuck_ticks;
        const at = scene.mobs.middle(fang.mob);
        const chain = k == 1 and player.gain == 1 and self.stuck[0].live;
        const holder = if (chain) scene.mobs.middle(self.stuck[0].mob) else feet;
        const away = at - holder;
        const loose = @min(fixed.len(away), leash_px * fixed.one);
        const to = holder + fixed.scale(fixed.unit_or(away, .{ 0, 0 }), loose);
        if (!drawn(scene, fang, to, 6)) continue;
        if (ticks % 2 == 0) self.leave_spot(scene.tick, scene.mobs, fang.mob);
        if (ticks % 12 != 0) continue;
        // what it is dragged into is hit; at level 2 the first small one hangs on too
        self.struck = .empty;
        for (self.stuck) |held| if (held.live) self.struck.set(held.mob);
        const box = self.met(context, around(at, 12));
        const next = box.findLastSet() orelse continue;
        const strings = player.gain == 1 and !self.stuck[1].live and foe.light(scene.mobs, next);
        const sound = if (strings) winch.id(scene, "hook") else winch.id(scene, "hit1");
        const into = self.strike(context, box, tow_harm, 1, sound) orelse continue;
        const free = player.gain == 1 and !self.stuck[1].live;
        if (free and foe.light(scene.mobs, into)) self.stick(1, into);
    }
}

// what hangs on the tight line is heard as long as it is dragged over the ground, then the brake
fn plough(self: *Fangs, scene: Scene) void {
    const feet = scene.player.feet_middle();
    const near = if (self.stuck[0].live) self.stuck[0] else self.stuck[1];
    const away = scene.mobs.middle(near.mob) - feet;
    const tight = near.live and fixed.len(away) > leash_px * fixed.one + fixed.one / 2;
    if (tight) {
        if (self.ploughed == plough_ticks[winch.level_of(scene)]) self.ploughed = 0;
        if (self.ploughed == 0) winch.say(scene, "drag");
        self.ploughed += 1;
        return;
    }
    if (self.ploughed > 0) winch.say(scene, "stop");
    self.ploughed = 0;
}
/// by level: the next stretch of the drag before the one that sounds has died
const plough_ticks = [3]u8{ 14, 17, 20 };

fn slinging(self: *Fangs, context: Context, ticks: u32) void {
    if (ticks < sling_at) self.hauls(context.scene, sling_at - ticks, false);
    if (ticks < sling_at - past_ticks) return self.tow(context, ticks + 1);
    if (ticks < sling_at) return self.pass(context);
    if (ticks == sling_at) self.sling(context);
}
const sling_at = 18;
const past_ticks = 9;

/// `left` ticks before the sling the drum screams up to its blow; two that will meet and a tapped
/// one get the lesser blow, an empty line only the swing
fn hauls(self: *const Fangs, scene: Scene, left: u32, by_itself: bool) void {
    const level = winch.level_of(scene);
    const two = self.stuck[0].live and self.stuck[1].live;
    if (!self.stuck[0].live and !self.stuck[1].live) {
        if (left == winch.swing_lead) winch.say(scene, "swing");
    } else if (by_itself or two) {
        if (left == winch.last_lead[level]) winch.say(scene, "last_great");
    } else if (left == winch.hit_lead[level]) winch.say(scene, "hit_great");
}

/// hauled past him on the near side before it flies
fn pass(self: *Fangs, context: Context) void {
    const scene = context.scene;
    const aside = fixed.from_px(.{ 0, 8 });
    const to = before(scene.player, 20) + aside;
    for (&self.stuck) |*fang| if (fang.live) {
        _ = drawn(scene, fang, to, 7);
    };
}

// `px` a tick on the line to `to`; false: what does not come along the fang falls out of
fn drawn(scene: Scene, fang: *Stuck, to: @Vector(2, i32), px: i32) bool {
    const step_px = px * fixed.one;
    if (foe.keeps(scene, fang.mob, to, step_px, &fang.strays, foe.strays_most)) return true;
    fang.live = false;
    winch.say(scene, "land");
    return false;
}

/// past him and off ahead; two on two fangs meet in one point
fn sling(self: *Fangs, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const target = before(player, 60);
    self.slung = scene.tick;
    self.calls = false;
    for (&self.stuck, 0..) |*fang, k| {
        if (!fang.live) continue;
        self.struck.unset(fang.mob);
        const way = fixed.unit_or(target - scene.mobs.middle(fang.mob), way_of(player.dir));
        self.hit(context, fang.mob, sling_harm, 3, winch.id(scene, "throw"));
        const harm = sling_harm.hp[@min(player.gain, 2)];
        context.knocks.hurl(scene, fang.mob, way, fixed.sub(7.0), harm);
        self.clash.sling(context, k, fang.mob);
        fang.live = false;
    }
}

fn stick(self: *Fangs, k: usize, mob: usize) void {
    self.stuck[k] = .{ .live = true, .mob = @intCast(mob), .left = stuck_ticks };
}

fn leave_spot(self: *Fangs, tick: u32, mobs: *const Mobs, mob: usize) void {
    const at = fixed.to_float(.{ mobs.middle(mob)[0], mobs.foot_y(mob) });
    self.spots[self.next_spot] = .{ .live = true, .tick = tick, .x = at[0], .y = at[1] };
    self.next_spot = (self.next_spot + 1) % spot_most;
}

/// a blow on the box (whole px): the things in it struck, the foes it has not hit yet
fn met(self: *const Fangs, context: Context, box: [4]i32) Mobs.Set {
    fight_hit.hit_objects(context.scene, box, .light);
    const mobs = context.scene.mobs;
    var out: Mobs.Set = .empty;
    for (0..mobs.n) |i| {
        if (self.struck.isSet(i) or !mobs.alive(i)) continue;
        if (fixed.overlaps(box, mobs.body_of(i))) out.set(i);
    }
    return out;
}

/// each of these hit; the last one still alive
fn strike(
    self: *Fangs,
    context: Context,
    foes: Mobs.Set,
    harm: Harm,
    big: u8,
    sound: recipe.Id,
) ?usize {
    var last: ?usize = null;
    var each = foes.iterator(.{});
    while (each.next()) |i| {
        self.hit(context, i, harm, big, sound);
        if (context.scene.mobs.alive(i)) last = i;
    }
    return last;
}

fn hit(
    self: *Fangs,
    context: Context,
    i: usize,
    harm: Harm,
    big: u8,
    sound: recipe.Id,
) void {
    const scene = context.scene;
    self.struck.set(i);
    const from = scene.player.feet_middle();
    const hp = harm.hp[winch.level_of(scene)];
    _ = fight_hit.hit_mob(scene, i, harm.weight, hp, harm.poise, from, sound);
    // a felled foe is heard falling, not struck
    if (!scene.mobs.alive(i)) scene.sounds.insert(sound);
    winch.turn_down(scene, sound);
    const at = fixed.to_float(scene.mobs.middle(i));
    self.mark = .{ .live = true, .tick = scene.tick, .x = at[0], .y = at[1], .big = big };
}

fn ring_box(player: anytype) [4]i32 {
    return around(player.feet_middle(), ring_px);
}

fn around(at: @Vector(2, i32), half: i32) [4]i32 {
    const px = @divFloor(at, @as(@Vector(2, i32), @splat(fixed.one)));
    return .{ px[0] - half, px[1] - half, half * 2, half * 2 };
}

fn before(player: anytype, px: i32) @Vector(2, i32) {
    return player.feet_middle() + ahead(player.dir, px);
}

fn way_of(dir: SheetStrip.Dir) @Vector(2, i32) {
    return fixed.from_floats(dir.ahead());
}

fn ahead(dir: SheetStrip.Dir, px: i32) @Vector(2, i32) {
    return way_of(dir) * @as(@Vector(2, i32), @splat(px));
}

fn capped(way: @Vector(2, i32), most: i32) @Vector(2, i32) {
    return fixed.scale(fixed.unit_or(way, .{ 0, 0 }), @min(fixed.len(way), most));
}

fn facing(way: @Vector(2, i32), none: SheetStrip.Dir) SheetStrip.Dir {
    if (way[0] == 0 and way[1] == 0) return none;
    if (@abs(way[0]) >= @abs(way[1])) return if (way[0] > 0) .right else .left;
    return if (way[1] > 0) .down else .up;
}

fn quarter_of(dir: SheetStrip.Dir) usize {
    return switch (dir) {
        .right => 0,
        .up => 1,
        .left => 2,
        .down => 3,
    };
}

test {
    _ = @import("test_fangs.zig");
    _ = @import("test_held.zig");
}
