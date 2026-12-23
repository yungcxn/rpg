//! the cyborg's fangs in the run: the stuck fang, the pull, the spinner, what the drag tows

// a move of this arm was made since the last reset: only then anything here can be live
awake: bool = false,
// the foes a fang sticks in: the light uses the first, the drag one, at the top level two
stuck: [2]Stuck = @splat(.{}),
// turns made in this spinner, the facing he came with, the ticks since it ended
turn: u8 = 0,
faces: SheetStrip.Dir = .right,
spins: bool = false,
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

const Fangs = @This();

const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const Mobs = @import("../../entity/Mobs.zig");
const fight_form_cyborg_fangs = @import("../../fight/form/cyborg/fangs.zig");
const recipe = @import("recipe");
const fight_hit = @import("../fight/hit.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Context = @import("Context.zig");
const foe = @import("foe.zig");
const Grind = @import("Fangs/Grind.zig");
const Clash = @import("Fangs/Clash.zig");

const Stuck = struct { live: bool = false, mob: u8 = 0, left: u16 = 0 };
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
    if (self.awake) if (self.clash.step(context)) |at| {
        // the jaws shut on the two and on who stands there
        say(context, .cyborg_fangs_clap, 0.5, 0);
        self.struck = .empty;
        for (self.clash.flung) |one| self.struck.set(one.mob);
        _ = self.strike(context, around(at, 16), leg_harm, 3);
    };
    if (self.spins and !in_spinner(player.move, player.mode == .attack)) {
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
        if (fang.left == 0 or !context.scene.mobs.alive(fang.mob)) fang.live = false;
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
    const player = context.scene.player;
    const windup = fight_form_cyborg_fangs.shut_at;
    if (ticks == windup) player.move_by(ahead(player.dir, 6), context.scene.solid);
    const second = player.gain > 0 and ticks == windup + 10;
    if (ticks != windup and !second) return;
    self.struck = .empty;
    const pitch: f32 = if (second) 3 else 0;
    say(context, .cyborg_fangs_clap, 0.46, pitch);
    if (second) say(context, by_level(context, maws), 0.5, 0);
    const box = around(before(player, jaws_at), jaws_half);
    if (self.strike(context, box, bite_harm, 2)) |mob| self.stick(0, mob);
}

fn pulling(self: *Fangs, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const windup = 6;
    const flies = 8;
    if (ticks < windup or ticks >= windup + flies) return;
    if (ticks == windup) {
        say(context, .cyborg_fangs_zip, 0.4, 0);
        say(context, by_level(context, strains), 0.24, 0);
    }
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
    _ = self.strike(context, around(player.feet_middle(), 14), through_harm, 3);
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
    if (ticks == windup) say(context, .cyborg_fangs_zip, 0.4, 0);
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
    self.hit(context, fang.mob, if (self.stuck[1].live) leg_harm else through_harm, 3);
    fang.live = false;
    self.stuck[1].live = false;
}

const quarters = [_]SheetStrip.Dir{ .right, .up, .left, .down };

/// a turn: the ring grinds twice what it touches; he walks on, his body goes round by its facings
fn spinning(self: *Fangs, context: Context, ticks: u32) void {
    const player = context.scene.player;
    const spec = player.spec();
    const now = spin_of(self.turn, player.gain, spec, ticks);
    player.dir = quarters[(quarter_of(self.faces) + now.quarter) % quarters.len];
    // the first slow turn still holds what the ring has: a late tap goes on with it
    const slow = fight_form_cyborg_fangs.spin_out[player.gain][0];
    if (ticks == spec.active + slow) self.stops(context);
    if (ticks < spec.active + slow) self.ring.turn(context.scene);
    if (ticks >= spec.active) return;
    if (ticks == 0) {
        const high = turn_steps[@min(self.turn, turn_steps.len - 1)];
        say(context, .cyborg_fangs_air, 0.36, high);
        say(context, by_level(context, rounds), 0.2, high);
    }
    const carried: i32 = if (self.turn == 0) @intCast(6 -| ticks / 3) else 1;
    const pace = @divTrunc(carried * fixed.one, 2);
    player.move_by(fixed.scale(way_of(self.faces), pace), context.scene.solid);
    if (ticks == 0 or ticks == spec.active / 2) self.struck = .empty;
    _ = self.strike(context, ring_box(player), grind_harm, 1);
    self.ring.touch(context.scene, self.struck);
}

// the turns end: every mark bursts, who was carried round flies off
fn stops(self: *Fangs, context: Context) void {
    const scene = context.scene;
    var marked = self.ring.scarred.iterator(.{});
    while (marked.next()) |i| if (scene.mobs.alive(i)) self.hit(context, i, through_harm, 3);
    for (self.ring.carried) |one| {
        if (!one.live or !scene.mobs.alive(one.mob)) continue;
        const off = scene.mobs.middle(one.mob) - scene.player.feet_middle();
        const way = fixed.unit_or(off, way_of(self.faces));
        const harm = through_harm.hp[scene.player.gain];
        context.knocks.hurl(scene, one.mob, way, fixed.sub(4), harm);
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
        say(context, .cyborg_fangs_flung, 0.4, 0);
        self.flight = .{ .live = true, .tick = scene.tick, .at = player.feet_middle() };
    }
    if (!self.flight.live or ticks < throw_at) return;
    self.flight.at += ahead(player.dir, throw_far / 10);
    if (self.strike(context, around(self.flight.at, 9), throw_harm, 2)) |mob| {
        const further = player.gain == 1 and self.struck.count() < 2;
        // at level 2 through the first into the one behind it, the last one keeps the fang
        self.stick(0, mob);
        if (!further) self.flight.live = false;
    }
    if (player.gain == 2 and ticks == throw_at) {
        const back = around(before(player, -throw_far / 2), throw_far / 2);
        if (self.strike(context, back, throw_harm, 2)) |mob| self.stick(1, mob);
    }
    if (ticks >= throw_done) self.flight.live = false;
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
        say(context, .cyborg_fangs_lunge, 0.23, 0);
    }
    if (ticks == leap_ticks and self.stuck[0].live) say(context, .cyborg_fangs_plucked, 0.4, 0);
    if (ticks < leap_ticks) {
        self.feet = player.feet_middle();
        const room: i32 = if (self.anchored(scene.mobs)) 0 else 4;
        player.move_by(ahead(player.dir, room), scene.solid);
        const before_blow = self.struck;
        _ = self.strike(context, around(before(player, 8), 15), hook_harm, 2);
        var met = self.struck.differenceWith(before_blow).iterator(.{});
        while (met.next()) |mob| if (scene.mobs.alive(mob)) self.hook(context, mob);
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
    if (tap != null and ticks == tap_free) return self.sling(context);
    if (tap != null and ticks > tap_free) return;
    if (tap != null and ticks > tap_free - past_ticks) return self.pass(context);
    if (tap == null) player.dir = facing(player.feet_middle() - self.feet, player.dir);
    self.feet = player.feet_middle();
    self.tow(context, ticks);
}

// a free fang into mob i: the first, at the top level the other one too
fn hook(self: *Fangs, context: Context, i: usize) void {
    const fangs: usize = if (context.scene.player.gain == 2) 2 else 1;
    for (self.stuck[0..fangs], 0..) |fang, k| {
        if (fang.live) continue;
        say(context, .cyborg_fangs_hooked, 0.5, 0);
        return self.stick(k, i);
    }
}

fn anchored(self: *const Fangs, mobs: *const Mobs) bool {
    return self.stuck[0].live and !foe.light(mobs, self.stuck[0].mob);
}

fn tow(self: *Fangs, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const feet = player.feet_middle();
    for (&self.stuck, 0..) |*fang, k| {
        if (!fang.live) continue;
        fang.left = stuck_ticks;
        const at = scene.mobs.middle(fang.mob);
        const chain = k == 1 and player.gain == 1 and self.stuck[0].live;
        const holder = if (chain) scene.mobs.middle(self.stuck[0].mob) else feet;
        const away = at - holder;
        const loose = @min(fixed.len(away), leash_px * fixed.one);
        const to = holder + fixed.scale(fixed.unit_or(away, .{ 0, 0 }), loose);
        foe.hold(scene, fang.mob, to, 6 * fixed.one);
        if (ticks % 2 == 0) self.leave_spot(scene.tick, scene.mobs, fang.mob);
        if (ticks % 12 != 0) continue;
        // what it is dragged into is hit; at level 2 the first small one hangs on too
        self.struck = .empty;
        for (self.stuck) |held| if (held.live) self.struck.set(held.mob);
        const met = self.strike(context, around(at, 12), tow_harm, 1) orelse continue;
        const strings = player.gain == 1 and !self.stuck[1].live and foe.light(scene.mobs, met);
        if (strings) self.stick(1, met);
    }
}

fn slinging(self: *Fangs, context: Context, ticks: u32) void {
    if (ticks < sling_at - past_ticks) return self.tow(context, ticks + 1);
    if (ticks < sling_at) return self.pass(context);
    if (ticks == sling_at) self.sling(context);
}
const sling_at = 18;
const past_ticks = 9;

/// hauled past him on the near side before it flies
fn pass(self: *Fangs, context: Context) void {
    const scene = context.scene;
    const aside = fixed.from_px(.{ 0, 8 });
    const to = before(scene.player, 20) + aside;
    for (self.stuck) |fang| if (fang.live) foe.hold(scene, fang.mob, to, 7 * fixed.one);
}

/// past him and off ahead; two on two fangs meet in one point
fn sling(self: *Fangs, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const target = before(player, 60);
    for (&self.stuck, 0..) |*fang, k| {
        if (!fang.live) continue;
        self.struck.unset(fang.mob);
        const way = fixed.unit_or(target - scene.mobs.middle(fang.mob), way_of(player.dir));
        self.hit(context, fang.mob, sling_harm, 3);
        say(context, .cyborg_fangs_flung, 0.24, 0);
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

/// every foe in the box (whole px) once a blow; the last one hit
fn strike(self: *Fangs, context: Context, box: [4]i32, harm: Harm, big: u8) ?usize {
    const mobs = context.scene.mobs;
    var last: ?usize = null;
    for (0..mobs.n) |i| {
        if (self.struck.isSet(i) or !mobs.alive(i)) continue;
        if (!fixed.overlaps(box, mobs.body_of(i))) continue;
        self.hit(context, i, harm, big);
        if (mobs.alive(i)) last = i;
    }
    return last;
}

fn hit(self: *Fangs, context: Context, i: usize, harm: Harm, big: u8) void {
    const scene = context.scene;
    self.struck.set(i);
    const from = scene.player.feet_middle();
    const hp = harm.hp[@min(scene.player.gain, 2)];
    _ = fight_hit.hit_mob(scene, i, harm.weight, hp, harm.poise, from, if (big > 2)
        .cyborg_fangs_home
    else
        .cyborg_fangs_snap);
    say(context, if (big > 2) .cyborg_fangs_deep else .cyborg_fangs_grit, 0.45, 0);
    if (big == 2) say(context, .cyborg_fangs_driven, 0.42, 0);
    const at = fixed.to_float(scene.mobs.middle(i));
    self.mark = .{ .live = true, .tick = scene.tick, .x = at[0], .y = at[1], .big = big };
}

// semitones of the turns, each a major step over the one before
const turn_steps = [_]f32{ 0, 2, 4, 7, 9, 12, 14 };
const maws = [3]recipe.Id{ .cyborg_fangs_maw1, .cyborg_fangs_maw2, .cyborg_fangs_maw3 };
const strains = [3]recipe.Id{ .cyborg_fangs_pull1, .cyborg_fangs_pull2, .cyborg_fangs_pull3 };
const rounds = [3]recipe.Id{ .cyborg_fangs_turn1, .cyborg_fangs_turn2, .cyborg_fangs_turn3 };

fn by_level(context: Context, sounds: [3]recipe.Id) recipe.Id {
    return sounds[@min(context.scene.player.gain, 2)];
}

/// `share` of full gain, `up` semitones over the recipe
fn say(context: Context, sound: recipe.Id, share: f32, up: f32) void {
    const scene = context.scene;
    const pitch = Mixer.pitch_of(up);
    scene.play_pitched(sound, scene.player.feet_middle()[0], Mixer.gain_of(share), pitch);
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
}
