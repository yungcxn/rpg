//! the cyborg's wheel in the run: out on its cable, driven before him, launched, how hot it is

// a move of this arm was made since the last reset: only then anything here can be live
awake: bool = false,
phase: Phase = .home,
// the tick this phase began and the ticks a way of it takes
since: u32 = 0,
long: u32 = 1,
// its place on the ground, px; where a way began and ends; the way it was sent
at: [2]f32 = .{ 0, 0 },
from: [2]f32 = .{ 0, 0 },
to: [2]f32 = .{ 0, 0 },
dir: SheetStrip.Dir = .right,
// 0 cold steel, 1 orange, 2 yellow, 3 white
heat: f32 = 0,
// the other half of a wheel split in two
half: ?[2]f32 = null,
half_from: [2]f32 = .{ 0, 0 },
// where both were these last ticks, the newest first, their height taken off; the ribbon's way
trail: [2][trail_ticks][2]f32 = @splat(@splat(.{ 0, 0 })),
trail_n: u8 = 0,
// whom the call saws, one after another, and the one it is at
stops: [stops_most]u8 = @splat(0),
stops_n: u8 = 0,
stop: u8 = 0,
// who hangs on the spikes, in the order caught
hooked: [stops_most]?u8 = @splat(null),
next_bite: u32 = 0,
nth: u8 = 0,
// home by its own way, not put away: he stands there a moment with it
caught: bool = false,
// a big one that stops the wheel
against: ?u8 = null,
// foes the loose wheel struck on this way
struck: Mobs.Set = .empty,
flights: [flights_most]Toss = @splat(.{}),
next_flight: u8 = 0,
marks: [marks_most]Mark = @splat(.{}),
next_mark: u8 = 0,
// the ground it went over, a new spot takes the oldest's place
spots: [spots_most]Spot = @splat(.{}),
next_spot: u8 = 0,
// the move's tick acted on last: a hit stop holds his tick, not the systems'
seen: ?Seen = null,
// which of its takes a sound plays
turn: u8 = 0,

const Wheel = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_cyborg_wheel = @import("../../fight/form/cyborg/wheel.zig");
const fight_form_cyborg = @import("../../fight/form/cyborg.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const arm_sound = @import("arm_sound.zig");
const foe = @import("foe.zig");
const course = @import("Wheel/course.zig");
const recall = @import("Wheel/recall.zig");
const drive = @import("Wheel/drive.zig");
const blow = @import("Wheel/blow.zig");

pub const stops_most = 3;
pub const flights_most = 8;
const marks_most = 32;
const spots_most = 96;
pub const trail_ticks = 12;

pub const Phase = enum {
    home,
    // the light: rolls out, sleeps and saws the grass, comes home by its stops
    rolls,
    sleeps,
    comes,
    saws,
    claps,
    returns,
    tows,
    // the heavy: before him, wound up, off on its own, saws at its end; up a big one's front
    drives,
    shoved,
    winds,
    loose,
    grinds,
    climbs,
};

/// by the wheel's warmth, 0 steel to 3 white: a bite, the last one, how far and high it throws
pub const bite_harm = [4]u16{ 3, 4, 5, 6 };
pub const last_harm = [4]u16{ 10, 15, 21, 28 };
pub const drag_harm = [4]u16{ 2, 3, 4, 5 };
pub const hottest = [3]f32{ 1.9, 3, 3 };
/// from here on let go it is launched; from here on its way burns
pub const hot = 1.0;
pub const white = 2.6;

pub const reach_px = 110;
const swing_tick = 4;
pub const sleep_heat = 0.05;
const leash_px = 170;
const leap_up = 16;
pub const saw_beat = 6;
const home_px = 12;
const caught_ticks = 10;

// the heavy: the hub ahead of him, caught within, on the ground after
const ahead_px = 20;
pub const drop_ticks = 8;
pub const drag_step = 5 * fixed.one;
const shove_ticks = 18;
const grind_ticks = 12;
pub const loose_px = 11;
pub const climb_ticks = 14;
const cools_home = 0.05;
const spot_px = 5;
// the held voice the motor sounds on
const motor_voice = 1;

const Seen = struct { move: combat.Move, ticks: u32 };
const Toss = struct { live: bool = false, mob: u8 = 0, tick: u32 = 0, up: f32 = 0, ticks: u16 = 1 };

/// `gnaw`: one more bite in the cut a `bite` opened, it leaves none of its own
pub const Kind = enum {
    bite,
    gnaw,
    last,
    clap,
    drop,
    shove,
    loose,
    caught,
    dies,
    plate,
    fire,
    drinks,
};

/// what went off lately, the oldest one's place taken: its ground, px over it, `lean` the way
/// the saw ran
pub const Mark = struct {
    live: bool = false,
    kind: Kind = .bite,
    // of the heavy: it lands otherwise than one of the light
    driven: bool = false,
    warm: u2 = 0,
    nth: u8 = 0,
    mob: ?u8 = null,
    tick: u32 = 0,
    at: [2]f32 = .{ 0, 0 },
    up: f32 = 0,
    // the ground of the struck one, a big one or not; the way the rim runs there
    foot: [2]f32 = .{ 0, 0 },
    big: bool = false,
    way: [2]f32 = .{ 1, 0 },
    seed: u8 = 0,
    dir: SheetStrip.Dir = .right,
};

pub const mark_ticks = 72;

/// a rut in the grass; `burns` it went over white, `drunk` the tick the wheel took the fire in
pub const Spot = struct {
    live: bool = false,
    tick: u32 = 0,
    at: [2]f32 = .{ 0, 0 },
    burns: bool = false,
    // thrown or drawn, no foe on it: the light's print, else the heavy's rut
    light: bool = false,
    heat: f32 = 0,
    drunk: ?u32 = null,
};

const spot_ticks = 124;

/// a respawn or a change back: nothing of a move left over
pub fn reset(self: *Wheel, context: Context) void {
    if (!self.awake) return;
    self.awake = false;
    context.scene.player.arms.stance = .none;
    self.goes_home();
    self.heat = 0;
    self.seen = null;
    for (&self.flights) |*one| one.live = false;
    for (&self.marks) |*one| one.live = false;
    for (&self.spots) |*one| one.live = false;
}

pub fn goes_home(self: *Wheel) void {
    self.phase = .home;
    self.caught = false;
    self.trail_n = 0;
    self.half = null;
    self.against = null;
    self.stops_n = 0;
    self.hooked = @splat(null);
}

/// the wheel is off his arm: he leads the cable, nothing hangs on his back
pub fn out(self: *const Wheel) bool {
    return self.phase != .home;
}

/// px the hub runs before his feet in the drive
pub fn lead(self: *const Wheel) f32 {
    return course.before(self.dir, ahead_px);
}

/// 0 steel, 1 orange, 2 yellow, 3 white
pub fn warm(self: *const Wheel) u2 {
    return @intFromFloat(@min(3, @floor(self.heat)));
}

/// px mob i is thrown or carried up now
pub fn height(self: *const Wheel, i: usize, tick: u32) f32 {
    for (&self.flights) |*toss| {
        if (!toss.live or toss.mob != i) continue;
        const u = course.share(tick -| toss.tick, toss.ticks);
        return if (u < 1) toss.up * 4 * u * (1 - u) else 0;
    }
    for (self.hooked) |one| if (one == @as(u8, @intCast(i))) return 1;
    return 0;
}

pub fn step(self: *Wheel, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    if (player.form != .cyborg or player.mode == .morph) return self.reset(context);
    const holds = context.held == .wheel;
    const fights = holds and player.mode == .attack;
    if (!self.awake and !fights) return;
    self.awake = true;
    // out of his hand it is on his back again, cold
    if (!holds) {
        player.arms.stance = .none;
        self.goes_home();
        self.heat = 0;
        self.seen = null;
        return;
    }
    if (fights) {
        const ticks = player.mode_ticks;
        const now: Seen = .{ .move = player.move, .ticks = ticks };
        if (!std.meta.eql(self.seen, now)) self.acts(context, ticks);
        self.seen = .{ .move = player.move, .ticks = player.mode_ticks };
    } else self.seen = null;
    // rolled or knocked out of the drive or the tow: the wheel comes after him
    const driven = self.phase == .drives or self.phase == .winds;
    const kept = fights and (player.move == fight_form_cyborg_wheel.drives or
        player.move == fight_form_cyborg_wheel.launches);
    if (driven and !kept) drive.lets_go(self, context);
    const towed = fights and player.move == fight_form_cyborg_wheel.tows;
    if (self.phase == .tows and !towed) recall.called(self, context);
    self.runs(context);
    self.remembers(scene.tick);
    player.arms.stance = self.stance(scene, fights);
    blow.tumbles(self, scene);
    self.hums(scene);
}

// a phase of its own way, or not out: what was before is no ribbon of it
fn remembers(self: *Wheel, tick: u32) void {
    const up = self.climbed(tick);
    if (!self.out() or tick -| self.since == 0) self.trail_n = 0;
    const halves = [2][2]f32{ self.at, self.half orelse self.at };
    for (&self.trail, halves) |*way, at| {
        std.mem.copyBackwards([2]f32, way[1..], way[0 .. trail_ticks - 1]);
        way[0] = .{ at[0], at[1] - up };
    }
    self.trail_n = @min(trail_ticks, self.trail_n + 1);
}

// the body that fits what the wheel does with him
fn stance(self: *const Wheel, scene: Scene, fights: bool) fight_form_cyborg.Stance {
    const player = scene.player;
    if (!fights) {
        if (self.out()) return .leads;
        const now = self.caught and scene.tick -| self.since < caught_ticks;
        return if (now and player.mode == .idle) .caught else .none;
    }
    if (self.phase != .drives or player.move != fight_form_cyborg_wheel.drives) return .none;
    if (scene.tick -| self.since < drop_ticks) return .none;
    const gone = fixed.to_float(player.pos - player.prev_pos);
    const off = course.ahead_across(.{ 0, 0 }, .{ gone[0], gone[1] }, self.dir);
    if (@abs(off[0]) + @abs(off[1]) < 0.2) return .stands;
    if (@abs(off[1]) > @abs(off[0]) * 1.2) return .sidles;
    return if (off[0] < 0) .backs else .none;
}

fn acts(self: *Wheel, context: Context, ticks: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const move = player.move;
    if (move == fight_form_cyborg_wheel.throws) {
        if (ticks == 0) {
            if (self.phase == .sleeps or self.phase == .rolls) {
                player.follow(fight_form_cyborg_wheel.calls);
                return recall.called(self, context);
            }
            if (self.phase != .home) return player.set_mode(.idle);
            // cold it spins up first
            if (self.heat == 0) self.say(scene, "spin", 0) else self.say(scene, "swing", 0);
        }
        const spun = ticks == swing_tick and self.heat == 0;
        if (spun and self.phase == .home) self.say(scene, "swing", 0);
        const leaves = ticks == fight_form_cyborg_wheel.throw_tick;
        if (leaves and self.phase == .home) recall.thrown(self, scene);
    } else if (move == fight_form_cyborg_wheel.calls) {
        const away = self.phase == .sleeps or self.phase == .tows;
        if (ticks == 0 and away) recall.called(self, context);
        if (self.phase == .home and ticks > 4) player.set_mode(.idle);
    } else if (move == fight_form_cyborg_wheel.tows) {
        if (ticks == 0) recall.begins_tow(self, scene);
        recall.towing(self, context, ticks);
    } else if (move == fight_form_cyborg_wheel.drives) {
        if (ticks > 1) return;
        if (self.phase == .drives) return;
        if (self.phase == .home) return self.begins(scene, .drives);
        player.follow(fight_form_cyborg_wheel.calls);
        if (self.phase == .sleeps or self.phase == .rolls) recall.called(self, context);
    } else if (move == fight_form_cyborg_wheel.shoves) {
        if (ticks == 0 and self.phase == .drives) drive.freed(self, context);
    } else if (move == fight_form_cyborg_wheel.launches) {
        if (ticks == fight_form_cyborg_wheel.launch_tick) drive.launched(self, context);
    }
}

pub fn begins(self: *Wheel, scene: Scene, phase: Phase) void {
    self.phase = phase;
    self.since = scene.tick;
    self.from = self.at;
    if (phase != .drives) return;
    self.dir = scene.player.dir;
    self.at = course.along(course.feet_of(scene.player), self.dir, 8);
    self.hooked = @splat(null);
    self.nth = 0;
    self.against = null;
    self.leave(scene, .{ .kind = .drop, .at = self.at });
    self.say(scene, "down", 0);
}

/// what the wheel does by itself this tick
fn runs(self: *Wheel, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const age = scene.tick -| self.since;
    const top = hottest[level_of(scene)];
    switch (self.phase) {
        .home => self.heat = @max(0, self.heat - cools_home),
        .rolls => {
            const u = course.share(age, self.long);
            const v = 1 - (1 - u) * (1 - u) * (1 - u);
            self.at = course.mix(self.from, self.to, v);
            self.trails(scene);
            if (age >= self.long) self.begins(scene, .sleeps);
        },
        .sleeps => {
            self.heat = @min(top, self.heat + sleep_heat);
            _ = blow.cuts_things(self, scene);
            const far = course.apart(self.at, course.feet_of(player));
            if (far > leash_px) recall.called(self, context);
        },
        .comes => {
            const u = course.share(age, self.long);
            const mob = self.stops[self.stop];
            if (!scene.mobs.alive(mob)) return recall.next_way(self, scene);
            self.at = course.mix(self.from, recall.behind(self, scene, mob), u * u);
            if (self.half) |*half| {
                const to = recall.behind(self, scene, self.stops[self.stop + 1]);
                half.* = course.mix(self.half_from, to, u * u);
            }
            if (age < self.long) return;
            self.next_bite = scene.tick;
            self.begins(scene, .saws);
        },
        .saws => recall.sawing(self, context, age),
        .claps => recall.clapping(self, context, age),
        .returns => {
            const u = course.share(age, self.long);
            const to = course.along(course.feet_of(player), player.dir, home_px);
            self.at = course.mix(self.from, to, u * u);
            blow.passes(self, context, -1);
            self.drinks(scene);
            if (age < self.long) return;
            self.goes_home();
            self.since = scene.tick;
            self.caught = true;
            self.at = to;
            self.leave(scene, .{ .kind = .caught, .at = to, .up = 8 });
            self.say(scene, "catch", 0);
        },
        .tows => {
            self.heat = @min(top, self.heat + sleep_heat);
            self.trails(scene);
        },
        .drives => drive.driving(self, context, age),
        .shoved => {
            const far: f32 = @floatFromInt(age);
            const push = if (age < 6) far * 2 else @max(0, 12 - (far - 6) * 1.1);
            const feet = course.feet_of(player);
            self.at = course.free_ahead(scene, feet, self.dir, self.lead() + push);
            self.heat = @max(0, self.heat - 0.2);
            if (age >= shove_ticks) self.goes_home();
        },
        .winds => {
            self.heat = @min(top, self.heat + 0.05);
            const back = 0.3 * @as(f32, @floatFromInt(age));
            const feet = course.feet_of(player);
            self.at = course.free_ahead(scene, feet, self.dir, self.lead() - back);
            drive.drags(self, scene);
        },
        .loose => {
            const u = course.share(age, self.long);
            self.at = course.mix(self.from, self.to, u * (2 - u));
            drive.drags(self, scene);
            self.trails(scene);
            // a big one in its way stops it: it saws up its front
            if (drive.big_here(self, scene)) |big| {
                drive.drops(self, context, 1);
                self.against = big;
                return self.begins(scene, .climbs);
            }
            drive.frees(self, context, age);
            blow.passes(self, context, 1);
            if (age >= self.long) {
                self.struck = .empty;
                self.begins(scene, .grinds);
            }
        },
        .grinds => {
            if (age % saw_beat == 0) {
                self.struck = .empty;
                blow.passes(self, context, 1);
            }
            if (age < grind_ticks) return;
            self.struck = .empty;
            recall.homeward(self, scene);
        },
        .climbs => drive.climbing(self, context, age),
    }
}

/// px the wheel is up on the front of a big one
pub fn climbed(self: *const Wheel, tick: u32) f32 {
    if (self.phase == .climbs) return 20 * course.share(tick -| self.since, climb_ticks);
    if (self.phase != .comes or self.stop == 0) return 0;
    const u = course.share(tick -| self.since, self.long);
    return leap_up * 4 * u * (1 - u);
}

// the rut it leaves, burning when it is white
pub fn trails(self: *Wheel, scene: Scene) void {
    const last = &self.spots[(self.next_spot + spots_most - 1) % spots_most];
    const fresh = last.live and last.tick + 40 > scene.tick;
    if (fresh and course.apart(last.at, self.at) < spot_px) return;
    self.spots[self.next_spot] = .{
        .live = true,
        .tick = scene.tick,
        .at = self.at,
        .burns = self.heat >= white,
        .light = self.phase == .rolls or self.phase == .tows,
        .heat = self.heat,
    };
    self.next_spot = (self.next_spot + 1) % spots_most;
}

// on the way home over its own fire it takes it in and stays white
fn drinks(self: *Wheel, scene: Scene) void {
    var any = false;
    for (&self.spots) |*spot| {
        if (!spot.live or !spot.burns or spot.drunk != null) continue;
        if (scene.tick -| spot.tick > spot_ticks or course.apart(spot.at, self.at) > 9) continue;
        spot.drunk = scene.tick;
        any = true;
    }
    if (!any) return;
    if (self.heat < hottest[level_of(scene)]) self.heat = hottest[level_of(scene)];
    if (scene.tick -| self.since > 2) return;
    self.leave(scene, .{ .kind = .drinks, .at = self.at });
    self.say(scene, "drink", 0);
}

// the motor: a throw's idle, a drive that rises with the heat, a grind in a foe
fn hums(self: *const Wheel, scene: Scene) void {
    const loop = switch (self.phase) {
        .home, .shoved => return,
        .rolls, .sleeps, .returns, .comes, .loose => arm_sound.id("cyborg_wheel_throw_hold", 0, 0),
        .drives, .winds, .tows => arm_sound.id("cyborg_wheel_drive_hold", 0, 0),
        .saws, .claps, .grinds, .climbs => arm_sound.id("cyborg_wheel_grind_hold", 0, 0),
    };
    const near = @max(0.25, 1 - course.apart(self.at, course.feet_of(scene.player)) / 200);
    scene.sounds.held[motor_voice] = .{
        .loop = @backingInt(loop),
        .gain = @intFromFloat(@as(f32, arm_sound.set_gain) * near),
        .pitch = Mixer.pitch_of(5 * self.heat / 3),
    };
}

pub fn leave(self: *Wheel, scene: Scene, how: Mark) void {
    const mark = &self.marks[self.next_mark];
    mark.* = how;
    mark.live = true;
    mark.tick = scene.tick;
    mark.warm = self.warm();
    mark.driven = switch (self.phase) {
        .drives, .shoved, .winds, .loose, .grinds, .climbs => true,
        .home, .rolls, .sleeps, .comes, .saws, .claps, .returns, .tows => false,
    };
    const feet = course.feet_of(scene.player);
    mark.foot = if (how.mob) |mob| fixed.px_float(scene.mobs.feet(mob)) else how.at;
    mark.big = if (how.mob) |mob| !foe.light(scene.mobs, mob) else false;
    const home = course.unit(feet[0] - mark.foot[0], feet[1] - mark.foot[1], self.dir);
    mark.way = if (mark.driven or self.phase == .tows) self.dir.ahead() else home;
    mark.seed = self.next_mark *% 7 +% self.turn;
    mark.dir = self.dir;
    self.next_mark = (self.next_mark + 1) % marks_most;
}

pub fn say(_: *const Wheel, scene: Scene, comptime name: []const u8, nth: usize) void {
    arm_sound.play(scene.sounds, "cyborg_wheel_" ++ name, level_of(scene), nth);
}

// a sound from where it is
pub fn heard(
    _: *const Wheel,
    scene: Scene,
    comptime name: []const u8,
    at: [2]f32,
    nth: usize,
) void {
    arm_sound.heard(scene, arm_sound.id("cyborg_wheel_" ++ name, level_of(scene), nth), at, 0);
}

pub fn level_of(scene: Scene) u2 {
    return @min(scene.player.gain, 2);
}

test {
    _ = @import("test_wheel.zig");
}
