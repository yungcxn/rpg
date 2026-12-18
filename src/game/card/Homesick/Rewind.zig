//! Homesick's rewind: the world held still a beat, then the trail traced home with the player on it

const std = @import("std");
const Homesick = @import("../Homesick.zig");
const engine_vecmath = @import("engine:vecmath.zig");

const Rewind = @This();

// a hit stop is 3 to 5 ticks and reads as impact; a quarter second reads as a stop
pub const freeze_ticks = 15;
pub const trace_ticks = 24;
pub const fade_ticks = 18;
pub const held_ticks = freeze_ticks + trace_ticks;
const last_tick = held_ticks + fade_ticks;

pub const Line = [Homesick.back_ticks + 2]@Vector(2, f32);

// where the player stood each tick, from where the rewind began back to home
path: [Homesick.back_ticks]@Vector(2, f32) = undefined,
len: u8 = 0,
// the feet's middle off the player's position, where the line lies
feet: @Vector(2, f32) = .{ 0, 0 },
// ticks since it began; null while none runs
age: ?u8 = null,

pub const Beat = enum { none, freeze, trace, fade };

pub fn begin(self: *Rewind, trail: *const Homesick, feet: @Vector(2, f32)) void {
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

pub fn home(self: *const Rewind) @Vector(2, f32) {
    return self.path[self.len - 1];
}

// how much of the trail's length the head has covered after `k` trace ticks: it sets off at
// half the mean pace and speeds up into home
pub fn share(k: u8) f32 {
    const t = @as(f32, @floatFromInt(@min(k, trace_ticks))) / trace_ticks;
    return t * (1 + t) / 2;
}

// the player's position after `k` trace ticks
pub fn head(self: *const Rewind, k: u8) @Vector(2, f32) {
    return self.along(share(k));
}

pub fn length(self: *const Rewind) f32 {
    const points = self.path[0..self.len];
    var sum: f32 = 0;
    for (points[0 .. points.len - 1], points[1..]) |a, b| sum += engine_vecmath.distance(a, b);
    return sum;
}

// the point `fraction` of the trail's length from where the rewind began; home exactly at 1
pub fn along(self: *const Rewind, fraction: f32) @Vector(2, f32) {
    if (fraction >= 1) return self.home();
    const points = self.path[0..self.len];
    var left = fraction * self.length();
    for (points[0 .. points.len - 1], points[1..]) |a, b| {
        const segment = engine_vecmath.distance(a, b);
        if (left < segment) return engine_vecmath.lerp(a, b, left / segment);
        left -= segment;
    }
    return self.home();
}

// the trail from where the rewind began to the point `fraction` of its length, corners kept
fn upto(self: *const Rewind, fraction: f32, out: *Line) []const @Vector(2, f32) {
    const points = self.path[0..self.len];
    out[0] = points[0];
    if (fraction >= 1) {
        @memcpy(out[0..points.len], points);
        return out[0..points.len];
    }

    var left = fraction * self.length();
    var n: usize = 1;
    for (points[0 .. points.len - 1], points[1..]) |a, b| {
        if (left <= 0) break;
        const segment = engine_vecmath.distance(a, b);
        if (left < segment) {
            out[n] = engine_vecmath.lerp(a, b, left / segment);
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
pub fn line(self: *const Rewind, out: *Line, draw_t: f32) []const @Vector(2, f32) {
    switch (self.beat()) {
        .none, .freeze => return out[0..0],
        .fade => return self.upto(1, out),
        .trace => {},
    }
    const k = self.traced();
    const drawn = self.upto(share(k - 1), out);
    out[drawn.len] = engine_vecmath.lerp(self.head(k - 1), self.head(k), draw_t);
    return out[0 .. drawn.len + 1];
}

fn begun(trail: []const @Vector(2, f32)) Rewind {
    var homesick: Homesick = .{};
    for (trail) |point| homesick.step(point, false);
    var rewind: Rewind = .{};
    rewind.begin(&homesick, .{ 0, 0 });
    return rewind;
}

test "the beats walked whole: held exactly freeze then trace, home once on the last held tick" {
    const t = std.testing;
    var r = begun(&.{ .{ 0, 0 }, .{ 9, 0 } });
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
    const r = begun(&.{ .{ 4, 4 }, .{ 4, 4 }, .{ 10, 4 }, .{ 10, 12 }, .{ 10, 12 } });
    try t.expectEqual(@Vector(2, f32){ 10, 12 }, r.head(0));
    try t.expectEqual(@Vector(2, f32){ 4, 4 }, r.head(trace_ticks));
    try t.expectEqual(r.home(), r.head(trace_ticks));
    try t.expect(engine_vecmath.distance(.{ 10, 8 }, r.along(4.0 / 14.0)) < 1e-5);
    const still = begun(&.{.{ 3, 3 }});
    for (0..trace_ticks + 1) |k| {
        try t.expectEqual(@Vector(2, f32){ 3, 3 }, still.head(@intCast(k)));
    }
}

fn on_trail(r: *const Rewind, p: @Vector(2, f32)) bool {
    for (r.path[0 .. r.len - 1], r.path[1..r.len]) |a, b| {
        const ab = b - a;
        const ap = p - a;
        const length_sq = @reduce(.Add, ab * ab);
        const dot = @reduce(.Add, ap * ab);
        const projected = if (length_sq == 0) 0 else std.math.clamp(dot / length_sq, 0, 1);
        if (engine_vecmath.distance(engine_vecmath.lerp(a, b, projected), p) < 1e-3) return true;
    }
    return engine_vecmath.distance(r.path[0], p) < 1e-3;
}

test "random trails: every head lies on the trail, the line ends where the player is drawn" {
    const t = std.testing;
    var prng: std.Random.DefaultPrng = .init(0x5e7ba11);
    const rand = prng.random();
    for (0..300) |_| {
        var trail: [Homesick.back_ticks]@Vector(2, f32) = undefined;
        const n = rand.intRangeAtMost(usize, 1, Homesick.back_ticks);
        var at = @Vector(2, f32){ 200, 200 };
        for (trail[0..n]) |*p| {
            // stands, walks, runs, rolls or is knocked: 0 to 6 px a tick, a still tick often
            if (rand.boolean()) {
                at[0] += (rand.float(f32) - 0.5) * 12;
                at[1] += (rand.float(f32) - 0.5) * 12;
            }
            p.* = at;
        }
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
                const want = engine_vecmath.lerp(r.head(k - 1), r.head(k), draw_t);
                try t.expect(engine_vecmath.distance(want, drawn[drawn.len - 1]) < 1e-4);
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
        var trail: [Homesick.back_ticks]@Vector(2, f32) = undefined;
        const n = rand.intRangeAtMost(usize, 1, Homesick.back_ticks);
        var at = @Vector(2, f32){ 200, 200 };
        for (trail[0..n]) |*p| {
            if (rand.boolean()) {
                at += .{ (rand.float(f32) - 0.5) * 12, (rand.float(f32) - 0.5) * 12 };
            }
            p.* = at;
        }
        const r = begun(trail[0..n]);
        var out: Line = undefined;
        for (0..trace_ticks + 1) |k| {
            const fraction = share(@intCast(k));
            const drawn = r.upto(fraction, &out);
            try std.testing.expectEqual(drawn[drawn.len - 1], r.along(fraction));
        }
    }
}
