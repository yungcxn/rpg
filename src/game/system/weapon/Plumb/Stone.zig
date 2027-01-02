//! Plumb's stone and splinters as they are seen: his strip's places, eased from where they were

// px round his feet, y down, as if he faced right; the strips hold a spring played alone
const std = @import("std");
const trig = @import("engine:trig.zig");
const alien_plumb_places = @import("../../../art/form/alien/plumb_places.zig");
const plumb_frames = @import("../../../art/form/alien/plumb_frames.zig");

const Stone = @This();

/// of what is off so much is left a tick
const keep = 0.86;
const settled = 0.05;
pub const trail_most = 6;
const streak_most = 4;
const needles_most = alien_plumb_places.most_needles;

pub const Place = struct {
    at: [2]f64 = .{ 0, 0 },
    up: f64 = 0,
    angle: f64 = 90,
    gap: f64 = 1.8,
};
pub const Needle = struct { at: [2]f64 = .{ 0, 0 }, angle: f64 = 0 };

known: bool = false,
first: u32 = 0,
frame: u8 = 0,
flip: bool = false,
now: Place = .{},
off: Place = .{ .angle = 0, .gap = 0 },
needles: [needles_most]Needle = @splat(.{}),
needles_off: [needles_most]Needle = @splat(.{}),
/// its last places, a frame apart, x and height up the picture, in the world; the newest last
trail: [trail_most][2]f64 = @splat(.{ 0, 0 }),
trailing: u8 = 0,
/// those of the splinters round his feet
streaks: [needles_most][streak_most][2]f64 = @splat(@splat(.{ 0, 0 })),

/// `first` the strip shown, `frame` of it; `feet` px in the world; `free` the share of its way
/// out no wall stands in
pub const Given = struct {
    places: plumb_frames.Frame,
    first: u32,
    frame: u8,
    flip: bool,
    feet: [2]f64,
    free: f64 = 1,
    clock: u32,
};

pub fn forget(self: *Stone) void {
    self.known = false;
    self.trailing = 0;
}

pub fn step(self: *Stone, given: *const Given) void {
    const own = given.places.stone();
    const raw = place_of(own);
    const needles = given.places.needles();
    const appears = !self.known;
    if (appears) {
        self.off = .{ .angle = 0, .gap = 0 };
        self.needles_off = @splat(.{});
    } else if (self.begins(given)) {
        if (given.flip != self.flip) self.turns_over();
        self.off = .{
            .at = .{ self.now.at[0] - raw.at[0], self.now.at[1] - raw.at[1] },
            .up = self.now.up - raw.up,
            .angle = turn(raw.angle, self.now.angle),
            .gap = self.now.gap - raw.gap,
        };
        for (needles, self.needles[0..needles.len], self.needles_off[0..needles.len]) |
            *wanted,
            *was,
            *off,
        | {
            const at = alien_plumb_places.tenths(wanted.at);
            off.* = .{
                .at = .{ was.at[0] - at[0], was.at[1] - at[1] },
                .angle = turn(alien_plumb_places.of(wanted.angle, 10), was.angle),
            };
        }
    } else self.eases();
    self.known = true;
    self.first = given.first;
    self.frame = given.frame;
    self.flip = given.flip;
    self.now = .{
        .at = .{ raw.at[0] + self.off.at[0], raw.at[1] + self.off.at[1] },
        .up = @max(2, raw.up + self.off.up),
        .angle = raw.angle + self.off.angle,
        .gap = raw.gap + self.off.gap,
    };
    for (needles, self.needles[0..needles.len], self.needles_off[0..needles.len]) |
        *wanted,
        *shown,
        *off,
    | {
        const at = alien_plumb_places.tenths(wanted.at);
        shown.* = .{
            .at = .{ at[0] + off.at[0], at[1] + off.at[1] },
            .angle = alien_plumb_places.of(wanted.angle, 10) + off.angle,
        };
    }
    if (appears) for (&self.streaks, &self.needles) |*places, *needle| {
        places.* = @splat(needle.at);
    };
    for (&self.now.at) |*px| px.* *= given.free;
    if (given.clock % 2 == 0) self.leaves(given.feet, own.swings);
}

fn begins(self: *const Stone, given: *const Given) bool {
    return given.first != self.first or given.frame < self.frame or given.flip != self.flip;
}

fn place_of(own: *const alien_plumb_places.Stone) Place {
    return .{
        .at = alien_plumb_places.tenths(own.at),
        .up = alien_plumb_places.of(own.up, 10),
        .angle = alien_plumb_places.of(own.angle, 10),
        .gap = alien_plumb_places.of(own.gap, 100),
    };
}

// the shorter way round from one angle to another
fn turn(from: f64, to: f64) f64 {
    const way = to - from + 180;
    return way - 360 * @floor(way / 360) - 180;
}

fn turns_over(self: *Stone) void {
    self.now.at[0] = -self.now.at[0];
    self.now.angle = 180 - self.now.angle;
    for (&self.needles) |*needle| {
        needle.at[0] = -needle.at[0];
        needle.angle = 180 - needle.angle;
    }
}

fn eases(self: *Stone) void {
    const off = &self.off;
    for ([_]*f64{ &off.at[0], &off.at[1], &off.up, &off.angle, &off.gap }) |px| eased(px);
    for (&self.needles_off) |*needle| {
        for ([_]*f64{ &needle.at[0], &needle.at[1], &needle.angle }) |px| eased(px);
    }
}

fn eased(px: *f64) void {
    px.* = if (@abs(px.*) < settled) 0 else px.* * keep;
}

fn leaves(self: *Stone, feet: [2]f64, swings: bool) void {
    for (&self.streaks, &self.needles) |*places, *needle| {
        std.mem.copyForwards([2]f64, places[0 .. streak_most - 1], places[1..]);
        places[streak_most - 1] = needle.at;
    }
    std.mem.copyForwards([2]f64, self.trail[0 .. trail_most - 1], self.trail[1..]);
    self.trail[trail_most - 1] = self.in_world(feet);
    self.trailing = if (swings) @min(trail_most, self.trailing + 1) else 0;
}

/// its middle in the world, as high up the picture as it is seen
fn in_world(self: *const Stone, feet: [2]f64) [2]f64 {
    const under = self.ground(feet);
    return .{ under[0], under[1] - self.now.up };
}

/// the ground it hangs over
pub fn ground(self: *const Stone, feet: [2]f64) [2]f64 {
    const across = if (self.flip) -self.now.at[0] else self.now.at[0];
    return .{ feet[0] + across, feet[1] + self.now.at[1] };
}

test "plumb: between two moves his stone goes on from where it was and settles in its strip" {
    const t = std.testing;
    var stone: Stone = .{};
    var given: Given = .{
        .places = plumb_frames.frame(.idle, 1, .right, 0),
        .first = 1,
        .frame = 0,
        .flip = false,
        .feet = .{ 0, 0 },
        .clock = 0,
    };
    stone.step(&given);
    try t.expectEqual(place_of(given.places.stone()), stone.now);
    given.places = plumb_frames.frame(.heavy_on, 1, .right, 0);
    given.first = 2;
    for (0..90) |clock| {
        const was = stone.now;
        given.clock = @intCast(clock);
        stone.step(&given);
        const gone = trig.hypot(stone.now.at[0] - was.at[0], stone.now.up - was.up);
        try t.expect(gone < 12);
    }
    const out = place_of(given.places.stone()).at[0];
    try t.expectApproxEqAbs(out, stone.now.at[0], 0.5);
    given.free = 0.5;
    stone.step(&given);
    try t.expectApproxEqAbs(out / 2, stone.now.at[0], 0.5);
    const before = stone.in_world(given.feet);
    given.flip = true;
    given.free = 1;
    stone.step(&given);
    try t.expect(@abs(stone.in_world(given.feet)[0] - before[0]) < 1);
}
