//! the lamps of the Lure: on his crest, out through the foes, at rest, led by the stick, home again

const Lamps = @This();

pub const most = alien_pack.levels;
all: [most]Lamp = @splat(.{}),
/// the one that left last: the stick has it, the others follow, the beast comes up under it
sent: u2 = 0,

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const Scene = @import("../../Scene.zig");
const entity_mob = @import("../../../entity/mob.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const fight_form_alien_lure = @import("../../../fight/form/alien/lure.zig");
const fight_hit = @import("../../fight/hit.zig");
const player_form_alien = @import("../../../player/form/alien.zig");
const world_grid = @import("../../../world/grid.zig");

pub const Lamp = struct {
    state: State = .home,
    /// ticks in that state
    ticks: u16 = 0,
    /// px on the ground, and over it
    at: [2]f32 = .{ 0, 0 },
    up: f32 = 0,
    /// where it was seen each of the last ticks, newest first; how many of them are its way
    past: [places][2]f32 = @splat(.{ 0, 0 }),
    known: u8 = 0,
    flight: Flight = .{},
    /// px a tick the stick has it at
    goes: [2]f32 = .{ 0, 0 },
    /// it comes home to shut round him
    coats: bool = false,
    /// ticks till it may strike a foe again, the dummy last
    rests: [entity_mob.max + 1]u8 = @splat(0),
    /// ticks since it was torn out of the crest, since it came home
    torn: u8 = std.math.maxInt(u8),
    lit: u8 = std.math.maxInt(u8),

    /// hid: the beast has it
    pub const State = enum { home, out, rest, led, back, hid };
    pub const places = 26;

    /// he does not have it on him
    pub fn is_out(lamp: *const Lamp) bool {
        return lamp.state != .home;
    }

    /// it lies in the land for foes to see
    pub fn lures(lamp: *const Lamp) bool {
        return lamp.state == .rest or lamp.state == .led;
    }

    pub fn flies(lamp: *const Lamp) bool {
        return lamp.state == .out or lamp.state == .back;
    }

    /// it goes fast enough to tear who is in its way
    pub fn strikes(lamp: *const Lamp) bool {
        return switch (lamp.state) {
            .out, .back => lamp.ticks + stings_until < lamp.flight.ticks,
            .led => trig.hypot(lamp.goes[0], lamp.goes[1]) > led_speed[0] * 0.6,
            .home, .rest, .hid => false,
        };
    }

    /// the way it goes as it is seen, px a tick
    pub fn heading(lamp: *const Lamp) [2]f32 {
        if (lamp.known < 2) return .{ lamp.flight.side, 0 };
        const now = lamp.past[0];
        const before = lamp.past[@min(lamp.known - 1, 2)];
        const way = [2]f32{ now[0] - before[0], now[1] - before[1] };
        return if (way[0] == 0 and way[1] == 0) .{ lamp.flight.side, 0 } else way;
    }

    /// the box it strikes with, px
    pub fn box(lamp: *const Lamp) [4]i32 {
        const x: i32 = @intFromFloat(@round(lamp.at[0]));
        const y: i32 = @intFromFloat(@round(lamp.at[1] - lamp.up));
        return .{ x - 10, y - 9, 20, 18 };
    }

    fn turns(lamp: *Lamp, state: State) void {
        lamp.state = state;
        lamp.ticks = 0;
    }

    fn remembers(lamp: *Lamp) void {
        std.mem.copyBackwards([2]f32, lamp.past[1..], lamp.past[0 .. places - 1]);
        lamp.past[0] = .{ lamp.at[0], lamp.at[1] - lamp.up };
        lamp.known = @min(lamp.known + 1, places);
    }
};

const Flight = struct {
    from: [2]f32 = .{ 0, 0 },
    from_up: f32 = 0,
    to: [2]f32 = .{ 0, 0 },
    ticks: u16 = 1,
    /// px its way bends up or down the field
    bow: f32 = 0,
    /// 1: it flew to the right
    side: f32 = 1,
};

const out_speed = 4.5;
const back_speed = 3.5;
/// px over the ground it hangs at rest, and as the stick drives it into who stands there
pub const hangs = 14;
const stoops = 9;
/// ticks before the end of its way it hurts nobody any more
const stings_until = 4;
const led_speed = [most]f32{ 1.1, 1.4, 1.6 };
const again_ticks = 32;
/// px from him it comes home by itself, and the stick takes it no further
const leash = 210;
const led_most = 150;
const bows = [most]f32{ 0, -6, 6 };
// px beside the straight way each of so many lies at
const spreads = [most][most]i32{ .{ 0, 0, 0 }, .{ -14, 14, 0 }, .{ 0, -20, 20 } };

pub fn out(self: *const Lamps) u2 {
    var n: u2 = 0;
    for (&self.all) |*lamp| n += @intFromBool(lamp.is_out());
    return n;
}

/// px round his feet, x to the right: where lamp `j` sits on him as he is drawn now
pub fn crest(scene: Scene, j: usize) struct { at: [2]f32, up: f32 } {
    const player = scene.player;
    const Strips = fight_form_alien_lure.Strips;
    const marks = [most]Strips.Mark{ .lamp1, .lamp2, .lamp3 };
    const frame = player_form_alien.shown(player).frame();
    const own = Strips.mark(frame, marks[j]) orelse [2]i8{ 0, -24 };
    const feet = fixed.to_float(player.feet_middle());
    const x: f32 = @floatFromInt(own[0]);
    const lift: f32 = @floatFromInt(frame.lift);
    return .{
        .at = .{ feet[0] + if (player.dir == .left) -x else x, feet[1] },
        .up = lift - @as(f32, @floatFromInt(own[1])),
    };
}

/// the next one that is still home, null: none
pub fn at_home(self: *const Lamps, level: u2) ?usize {
    for (self.all[0..level], 0..) |*lamp, j| if (lamp.state == .home) return j;
    return null;
}

/// lamp `j` off to its place ahead of him
pub fn send(self: *Lamps, scene: Scene, j: usize) void {
    const player = scene.player;
    const way = player.dir.way();
    const aside = spreads[player.gain][j];
    const far = fight_form_alien_lure.sent_px[@intFromBool(way[0] == 0)];
    const along = fixed.from_px(.{ way[0] * far, way[1] * far });
    const across: @Vector(2, i32) = if (way[0] == 0) .{ aside, 0 } else .{ 0, aside };
    self.sends(scene, j, free_before(scene, along + fixed.from_px(across)), bows[j]);
}

pub fn sends(self: *Lamps, scene: Scene, j: usize, to: [2]f32, bow: f32) void {
    const from = crest(scene, j);
    const lamp = &self.all[j];
    lamp.known = 0;
    lamp.flight = .{
        .from = from.at,
        .from_up = from.up,
        .to = to,
        .ticks = flight_ticks(from.at, from.up, to, hangs, out_speed, 12),
        .bow = bow,
        .side = if (to[0] < from.at[0]) -1 else 1,
    };
    lamp.turns(.out);
    self.sent = @intCast(j);
}

/// the last free place on the way from his feet by `off`
pub fn free_before(scene: Scene, off: @Vector(2, i32)) [2]f32 {
    const feet = scene.player.feet_middle();
    const steps = 12;
    var at = feet;
    for (1..steps + 1) |n| {
        const share: i32 = @intCast(n);
        const next = feet + @divTrunc(off * @as(@Vector(2, i32), @splat(share)), @as(
            @Vector(2, i32),
            @splat(steps),
        ));
        if (is_shut(scene, next)) break;
        at = next;
    }
    return fixed.to_float(at);
}

fn is_shut(scene: Scene, at: @Vector(2, i32)) bool {
    const spot = fixed.px(at);
    const foot: [4]i32 = .{ spot[0] - 3, spot[1] - 3, 6, 6 };
    const walled = world_grid.Tiles.first_solid_in(scene.solid, foot) != null;
    return walled and !fight_hit.gives_way(scene, foot);
}

fn flight_ticks(
    from: [2]f32,
    from_up: f32,
    to: [2]f32,
    to_up: f32,
    speed: f32,
    least: u16,
) u16 {
    const far = trig.hypot(to[0] - from[0], to[1] - to_up - from[1] + from_up);
    return @max(least, @as(u16, @intFromFloat(@round(far / speed))));
}

/// lamp `j` home to him, wherever he goes meanwhile; at most `most_ticks` long
pub fn call(self: *Lamps, scene: Scene, j: usize, most_ticks: u16) void {
    const lamp = &self.all[j];
    const goal = crest(scene, j);
    lamp.flight = .{
        .from = lamp.at,
        .from_up = lamp.up,
        .to = goal.at,
        .ticks = @min(
            most_ticks,
            flight_ticks(lamp.at, lamp.up, goal.at, goal.up, back_speed, 16),
        ),
        .bow = bows[j],
        .side = if (goal.at[0] < lamp.at[0]) -1 else 1,
    };
    lamp.known = 0;
    lamp.turns(.back);
}

/// the one out in the land farthest from him, null: none is there to call
pub fn farthest(self: *const Lamps, scene: Scene) ?usize {
    const feet = fixed.to_float(scene.player.feet_middle());
    var best: ?usize = null;
    var most_px: f64 = -1;
    for (&self.all, 0..) |*lamp, j| {
        if (!lamp.lures()) continue;
        const px = trig.hypot(lamp.at[0] - feet[0], lamp.at[1] - feet[1]);
        if (px <= most_px) continue;
        most_px = px;
        best = j;
    }
    return best;
}

/// a tick of them all; `stick` what the held light has the last one do and the others follow, null:
/// it is not held
pub fn step(self: *Lamps, scene: Scene, stick: ?[2]f32) void {
    for (&self.all, 0..) |*lamp, j| {
        lamp.ticks +|= 1;
        lamp.torn +|= 1;
        lamp.lit +|= 1;
        for (&lamp.rests) |*left| left.* -|= 1;
        switch (lamp.state) {
            .home, .hid => continue,
            .out => goes_out(lamp),
            .rest, .led => self.hangs_there(scene, j, stick),
            .back => comes_home(lamp, scene, j),
        }
        lamp.remembers();
    }
}

fn goes_out(lamp: *Lamp) void {
    const flight = &lamp.flight;
    const share = gone(lamp);
    const arc = @as(f32, @floatCast(trig.sin(share * std.math.pi)));
    for (&lamp.at, flight.from, flight.to) |*px, from, to| px.* = std.math.lerp(from, to, share);
    lamp.at[1] += flight.bow * arc;
    lamp.up = std.math.lerp(flight.from_up, hangs, share) - 5 * arc;
    if (lamp.ticks >= flight.ticks) lamp.turns(.rest);
}

fn gone(lamp: *const Lamp) f32 {
    const whole: f32 = @floatFromInt(lamp.flight.ticks);
    return @min(1, @as(f32, @floatFromInt(lamp.ticks)) / whole);
}

fn comes_home(lamp: *Lamp, scene: Scene, j: usize) void {
    const goal = crest(scene, j);
    const flight = &lamp.flight;
    const share = ease.smoothstep(gone(lamp));
    const arc = @as(f32, @floatCast(trig.sin(share * std.math.pi)));
    for (&lamp.at, flight.from, goal.at) |*px, from, to| px.* = std.math.lerp(from, to, share);
    lamp.at[1] += flight.bow * arc;
    lamp.up = std.math.lerp(flight.from_up, goal.up, share) + 6 * arc;
    if (lamp.ticks < flight.ticks) return;
    lamp.turns(.home);
    lamp.lit = 0;
}

fn hangs_there(self: *Lamps, scene: Scene, j: usize, stick: ?[2]f32) void {
    const lamp = &self.all[j];
    const wants = if (stick) |way|
        if (j == self.sent) led_by(way, scene.player.gain) else self.follows(j)
    else
        [2]f32{ 0, 0 };
    for (&lamp.goes, wants) |*goes, speed| {
        goes.* += (speed - goes.*) * 0.2;
        if (@abs(goes.*) < 0.02) goes.* = 0;
    }
    const state: Lamp.State = if (stick != null) .led else .rest;
    if (lamp.state != state) lamp.turns(state);
    const feet = fixed.to_float(scene.player.feet_middle());
    // it glides along a wall and along the end of his reach
    for ([_][2]f32{ .{ lamp.goes[0], 0 }, .{ 0, lamp.goes[1] } }) |step_px| {
        if (step_px[0] == 0 and step_px[1] == 0) continue;
        const next = [2]f32{ lamp.at[0] + step_px[0], lamp.at[1] + step_px[1] };
        const before = trig.hypot(lamp.at[0] - feet[0], lamp.at[1] - feet[1]);
        const after = trig.hypot(next[0] - feet[0], next[1] - feet[1]);
        if (after > led_most and after > before) continue;
        if (is_shut(scene, fixed.from_floats(next))) continue;
        lamp.at = next;
    }
    if (lamp.goes[0] != 0) lamp.flight.side = std.math.sign(lamp.goes[0]);
    const drives = lamp.strikes();
    lamp.up += ((if (drives) @as(f32, stoops) else hangs) - lamp.up) * 0.15;
    const far = trig.hypot(lamp.at[0] - feet[0], lamp.at[1] - feet[1]);
    if (far > leash) self.call(scene, j, std.math.maxInt(u16));
}

fn led_by(way: [2]f32, gain: usize) [2]f32 {
    const long: f32 = @floatCast(@max(1, trig.hypot(way[0], way[1])));
    return .{ way[0] / long * led_speed[gain], way[1] / long * led_speed[gain] };
}

// the others gather beside the one that is led, as in the picked preview
fn follows(self: *const Lamps, j: usize) [2]f32 {
    const first = &self.all[self.sent];
    if (!first.lures()) return .{ 0, 0 };
    const beside = gathers[(j + most - self.sent) % most];
    const lamp = &self.all[j];
    const off = [2]f32{
        first.at[0] + beside[0] - lamp.at[0],
        first.at[1] + beside[1] - lamp.at[1],
    };
    const far: f32 = @floatCast(trig.hypot(off[0], off[1]));
    if (far < 1) return first.goes;
    const speed = @min(gathers_speed, far * 0.16);
    return .{ off[0] / far * speed, off[1] / far * speed };
}
const gathers = [most][2]f32{ .{ 0, 0 }, .{ -17, 3 }, .{ 17, -3 } };
const gathers_speed = 3;

/// foe `i`, or the dummy past the last one, was struck by lamp `j` just now
pub fn struck(self: *Lamps, j: usize, i: usize) void {
    self.all[j].rests[i] = again_ticks;
}

/// another of them struck foe `i` a moment ago: he bleeds light already
pub fn is_torn(self: *const Lamps, i: usize) bool {
    for (&self.all) |*lamp| if (lamp.rests[i] > 0) return true;
    return false;
}

/// more than one is in the air
pub fn are_many(self: *const Lamps) bool {
    var n: usize = 0;
    for (&self.all) |*lamp| n += @intFromBool(lamp.flies());
    return n > 1;
}
