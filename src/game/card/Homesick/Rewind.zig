//! Homesick's rewind: the world held still a beat, then the trail traced home with the player on it

const std = @import("std");
const Homesick = @import("../Homesick.zig");
const fixed = @import("engine:fixed.zig");

const Rewind = @This();

// a hit stop is 3 to 5 ticks and reads as impact; a quarter second reads as a stop
pub const freeze_ticks = 15;
pub const trace_ticks = 24;
pub const fade_ticks = 18;
pub const held_ticks = freeze_ticks + trace_ticks;
const last_tick = held_ticks + fade_ticks;

// subpixels, as the path
pub const Line = [Homesick.back_ticks + 2]@Vector(2, i32);

// where the player stood each tick in subpixels, from where the rewind began back to home
path: [Homesick.back_ticks]@Vector(2, i32) = undefined,
len: u8 = 0,
// the feet's middle off the player's position, where the line lies
feet: @Vector(2, i32) = .{ 0, 0 },
// ticks since it began; null while none runs
age: ?u8 = null,

pub const Beat = enum { none, freeze, trace, fade };

pub fn begin(self: *Rewind, trail: *const Homesick, feet: @Vector(2, i32)) void {
    std.debug.assert(trail.len > 0);
    self.len = @intCast(trail.path(&self.path).len);
    self.feet = feet;
    self.age = 0;
}

pub fn beat(self: *const Rewind) Beat {
    const a = self.age orelse return .none;
    if (a <= freeze_ticks) return .freeze;
    if (a <= held_ticks) return .trace;
    return .fade;
}

pub fn holding(self: *const Rewind) bool {
    return self.beat() == .freeze or self.beat() == .trace;
}

pub fn step(self: *Rewind) void {
    const a = self.age orelse return;
    self.age = if (a == last_tick) null else a + 1;
}

// the trace's ticks done: 0 through the freeze, all of them once home
pub fn traced(self: *const Rewind) u8 {
    const a = self.age orelse return trace_ticks;
    return std.math.clamp(a, freeze_ticks, held_ticks) - freeze_ticks;
}

// the tick the head reaches home, the last the world is held
pub fn landed(self: *const Rewind) bool {
    return self.age == held_ticks;
}

// ticks since the world runs again, 0 before
pub fn faded(self: *const Rewind) u8 {
    const a = self.age orelse return 0;
    return a -| held_ticks;
}

pub fn home(self: *const Rewind) @Vector(2, i32) {
    return self.path[self.len - 1];
}

// how much of the trail's length the head has covered after `k` trace ticks: it sets off at
// half the mean pace and speeds up into home
pub fn share(k: u8) f32 {
    const t = @as(f32, @floatFromInt(@min(k, trace_ticks))) / trace_ticks;
    return t * (1 + t) / 2;
}

// the player's position after `k` trace ticks
pub fn head(self: *const Rewind, k: u8) @Vector(2, i32) {
    return self.along(share(k));
}

pub fn length(self: *const Rewind) i32 {
    const points = self.path[0..self.len];
    var sum: i32 = 0;
    for (points[0 .. points.len - 1], points[1..]) |a, b| sum += fixed.distance(a, b);
    return sum;
}

fn length_part(self: *const Rewind, fraction: f32) i32 {
    return @intFromFloat(@round(fraction * @as(f32, @floatFromInt(self.length()))));
}

// FIXME wpx: float share between i32 points; fix: a + (b - a) * left / segment in i32
//   (under 1536 squared), blend keeps float for draw_t only
// `left` of the `segment` subpixels from a to b
fn partway(a: @Vector(2, i32), b: @Vector(2, i32), left: i32, segment: i32) @Vector(2, i32) {
    return blend(a, b, @as(f32, @floatFromInt(left)) / @as(f32, @floatFromInt(segment)));
}

// the point `fraction` of the trail's length from where the rewind began; home exactly at 1
pub fn along(self: *const Rewind, fraction: f32) @Vector(2, i32) {
    if (fraction >= 1) return self.home();
    const points = self.path[0..self.len];
    var left = self.length_part(fraction);
    for (points[0 .. points.len - 1], points[1..]) |a, b| {
        const segment = fixed.distance(a, b);
        if (left < segment) return partway(a, b, left, segment);
        left -= segment;
    }
    return self.home();
}

// the trail from where the rewind began to the point `fraction` of its length, corners kept
fn upto(self: *const Rewind, fraction: f32, out: *Line) []const @Vector(2, i32) {
    const points = self.path[0..self.len];
    out[0] = points[0];
    if (fraction >= 1) {
        @memcpy(out[0..points.len], points);
        return out[0..points.len];
    }

    var left = self.length_part(fraction);
    var n: usize = 1;
    for (points[0 .. points.len - 1], points[1..]) |a, b| {
        if (left <= 0) break;
        const segment = fixed.distance(a, b);
        if (left < segment) {
            out[n] = partway(a, b, left, segment);
            return out[0 .. n + 1];
        }
        left -= segment;
        out[n] = b;
        n += 1;
    }
    return out[0..n];
}

// the line as drawn between ticks, at the player's own blend: the trail to the last tick's
// head, then straight to where the player is drawn (the feet are added by the caller)
pub fn line(self: *const Rewind, out: *Line, draw_t: f32) []const @Vector(2, i32) {
    switch (self.beat()) {
        .none, .freeze => return out[0..0],
        .fade => return self.upto(1, out),
        .trace => {},
    }
    const k = self.traced();
    const drawn = self.upto(share(k - 1), out);
    out[drawn.len] = blend(self.head(k - 1), self.head(k), draw_t);
    return out[0 .. drawn.len + 1];
}

fn blend(a: @Vector(2, i32), b: @Vector(2, i32), t: f32) @Vector(2, i32) {
    const way: @Vector(2, f32) = @floatFromInt(b - a);
    return a + @as(@Vector(2, i32), @intFromFloat(@round(way * @as(@Vector(2, f32), @splat(t)))));
}

// trail points in subpixels
fn begun(trail: []const @Vector(2, i32)) Rewind {
    var homesick: Homesick = .{};
    for (trail) |point| homesick.step(point, false);
    var rewind: Rewind = .{};
    rewind.begin(&homesick, .{ 0, 0 });
    return rewind;
}

test "the beats walked whole: held exactly freeze then trace, home once on the last held tick" {
    const t = std.testing;
    var r = begun(&.{ .{ 0, 0 }, fixed.from_px(.{ 9, 0 }) });
    try t.expectEqual(Beat.freeze, r.beat());
    var counts = std.EnumArray(Beat, u32).initFill(0);
    var held: u32 = 0;
    var landings: u32 = 0;
    var last_traced: u8 = 0;
    // every age the rewind can reach, one step each, until it is none again
    while (r.beat() != .none) {
        r.step();
        counts.getPtr(r.beat()).* += 1;
        if (r.holding()) held += 1;
        if (r.landed()) {
            landings += 1;
            var after = r;
            after.step();
            try t.expect(r.holding() and r.traced() == trace_ticks and !after.holding());
        }
        try t.expect(r.traced() >= last_traced);
        last_traced = r.traced();
        try t.expect(r.beat() != .trace or r.traced() >= 1);
        try t.expect(r.beat() == .fade or r.faded() == 0);
    }
    try t.expectEqual(@as(u32, freeze_ticks), counts.get(.freeze));
    try t.expectEqual(@as(u32, trace_ticks), counts.get(.trace));
    try t.expectEqual(@as(u32, fade_ticks), counts.get(.fade));
    try t.expectEqual(@as(u32, held_ticks), held);
    try t.expectEqual(@as(u32, 1), landings);
    r.step();
    try t.expectEqual(Beat.none, r.beat());
}

test "the head: where the player stands at 0, home exactly at the end, faster each tick" {
    const t = std.testing;
    try t.expectEqual(@as(f32, 0), share(0));
    try t.expectEqual(@as(f32, 1), share(trace_ticks));
    var pace: f32 = 0;
    for (1..trace_ticks + 1) |k| {
        const d = share(@intCast(k)) - share(@intCast(k - 1));
        try t.expect(d > pace);
        pace = d;
    }
    const corner = fixed.from_px(.{ 4, 4 });
    const side = fixed.from_px(.{ 10, 4 });
    const end = fixed.from_px(.{ 10, 12 });
    const r = begun(&.{ corner, corner, side, end, end });
    try t.expectEqual(end, r.head(0));
    try t.expectEqual(corner, r.head(trace_ticks));
    try t.expectEqual(r.home(), r.head(trace_ticks));
    try t.expectEqual(fixed.from_px(.{ 10, 8 }), r.along(4.0 / 14.0));
    const still = begun(&.{fixed.from_px(.{ 3, 3 })});
    for (0..trace_ticks + 1) |k| {
        try t.expectEqual(fixed.from_px(.{ 3, 3 }), still.head(@intCast(k)));
    }
}

// p within 2 subpixels of a segment of the trail (a point partway is rounded)
fn on_trail(r: *const Rewind, p: @Vector(2, i32)) bool {
    for (r.path[0 .. r.len - 1], r.path[1..r.len]) |a, b| {
        const length_sq = fixed.squared(b - a);
        if (length_sq == 0) continue;
        const projected = std.math.clamp(fixed.dot(p - a, b - a), 0, length_sq);
        const wide: @Vector(2, i64) = b - a;
        const foot: @Vector(2, i32) = @intCast(@divTrunc(
            wide * @as(@Vector(2, i64), @splat(projected)),
            @as(@Vector(2, i64), @splat(length_sq)),
        ));
        if (fixed.within(a + foot, p, 2)) return true;
    }
    return r.path[0][0] == p[0] and r.path[0][1] == p[1];
}

// a random walk of `n` ticks in subpixels: stands, walks, runs, rolls or is knocked, 0 to 6 px
// a tick, a still tick often
fn wander(rand: std.Random, trail: []@Vector(2, i32)) void {
    var at = fixed.from_px(.{ 200, 200 });
    for (trail) |*p| {
        if (rand.boolean()) at += .{
            rand.intRangeAtMost(i32, -6 * fixed.one, 6 * fixed.one),
            rand.intRangeAtMost(i32, -6 * fixed.one, 6 * fixed.one),
        };
        p.* = at;
    }
}

test "random trails: every head lies on the trail, the line ends where the player is drawn" {
    const t = std.testing;
    var prng: std.Random.DefaultPrng = .init(0x5e7ba11);
    const rand = prng.random();
    for (0..300) |_| {
        var trail: [Homesick.back_ticks]@Vector(2, i32) = undefined;
        const n = rand.intRangeAtMost(usize, 1, Homesick.back_ticks);
        wander(rand, trail[0..n]);
        var r = begun(trail[0..n]);
        try t.expectEqual(trail[n - 1], r.head(0));
        try t.expectEqual(trail[0], r.head(trace_ticks));
        var out: Line = undefined;
        while (r.holding()) : (r.step()) {
            const k = r.traced();
            try t.expect(on_trail(&r, r.head(k)));
            for ([_]f32{ 0, 0.3, 1 }) |draw_t| {
                const drawn = r.line(&out, draw_t);
                if (r.beat() == .freeze) {
                    try t.expectEqual(@as(usize, 0), drawn.len);
                    continue;
                }
                try t.expectEqual(blend(r.head(k - 1), r.head(k), draw_t), drawn[drawn.len - 1]);
                try t.expectEqual(trail[n - 1], drawn[0]);
                for (drawn[0 .. drawn.len - 1]) |p| try t.expect(on_trail(&r, p));
            }
        }
        try t.expectEqual(@as(usize, n), r.line(&out, 0.5).len);
    }
}

test "along is the last point of the trail drawn up to the same fraction, still ticks too" {
    var prng: std.Random.DefaultPrng = .init(0xa10e6);
    const rand = prng.random();
    for (0..200) |_| {
        var trail: [Homesick.back_ticks]@Vector(2, i32) = undefined;
        const n = rand.intRangeAtMost(usize, 1, Homesick.back_ticks);
        wander(rand, trail[0..n]);
        const r = begun(trail[0..n]);
        var out: Line = undefined;
        for (0..trace_ticks + 1) |k| {
            const fraction = share(@intCast(k));
            const drawn = r.upto(fraction, &out);
            try std.testing.expectEqual(drawn[drawn.len - 1], r.along(fraction));
        }
    }
}
