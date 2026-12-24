//! a stretch of time that cloth, wood, bone, old iron and earth are written into, one over another

const std = @import("std");
const layered = @import("engine:audio/layered.zig");
const signal = @import("engine:audio/made/signal.zig");
const Rng = @import("engine:Rng.zig");

const Take = @This();

pub const Gpa = std.mem.Allocator;
pub const Samples = signal.Samples;
pub const Error = layered.Made.Error;
/// a sound by its level and take, both from 0
pub const Voice = *const fn (Gpa, usize, usize) Error!Samples;
const Filter = signal.Filter;
// points of (second, value), straight between them, held at both ends
const Curve = []const [2]f32;
/// hz, seconds to ring out, loudness
pub const Modes = []const [3]f32;

out: Samples,
// shared by takes that are one blow: each thing drawn after the other, whichever take it is in
rng: *Rng,

/// another `take`, `number` or `level` of the same `salt` is another draw
pub fn draw(salt: u32, take: usize, number: usize, level: usize) Rng {
    const nth: u32 = @intCast(take * 31 + number * 7 + level);
    return .init(salt *% 977 +% nth);
}

pub fn init(gpa: Gpa, seconds: f32, rng: *Rng) !Take {
    return .{ .out = try signal.silence(gpa, seconds), .rng = rng };
}

pub fn between(self: Take, low: f32, high: f32) f32 {
    return low + (high - low) * signal.chance(self.rng);
}

fn on(curve: Curve, now: f32) f32 {
    if (now <= curve[0][0]) return curve[0][1];
    for (curve[0 .. curve.len - 1], curve[1..]) |from, to| {
        if (now < to[0]) return from[1] + (to[1] - from[1]) * (now - from[0]) / (to[0] - from[0]);
    }
    return curve[curve.len - 1][1];
}

fn from_second(self: Take, at: f32) Samples {
    return self.out[@min(signal.samples_in(@max(at, 0)), self.out.len)..];
}

/// a pressure front, then the hole behind it; `ms` until the hole; ragged: burnt, not clean
pub fn blast(self: Take, at: f32, ms: f32, ragged: f32, gain: f32) void {
    const long = ms * 0.001;
    // a long front is a big far mouth: what is ragged in it is darker
    const burnt = std.math.clamp(5000 / ms, 520, 3400);
    var rough: Filter = .{};
    for (self.from_second(at), 0..) |*out, i| {
        const now = signal.seconds_at(i) / long;
        if (now > 9) break;
        const noise = rough.next(signal.white(self.rng), burnt, 0.7).low;
        const rise = @min(1, signal.seconds_at(i) / 0.0009);
        const front = (1 - now) * @exp(-0.85 * now);
        out.* += gain * rise * (front + ragged * noise * 2.5 * @exp(-0.7 * now));
    }
}

/// earth or packed cloth is hit: no tone, two dull bands of noise that stand still and die
pub fn earth(self: Take, at: f32, hz: f32, seconds: f32, gain: f32) void {
    var deep: Filter = .{};
    var grit: Filter = .{};
    const even_out = @sqrt(signal.rate / hz) * 0.42;
    for (self.from_second(at), 0..) |*out, i| {
        const now = signal.seconds_at(i);
        if (now > seconds) break;
        const left = 1 - now / seconds;
        const turn = now * hz * 1.3;
        const front = if (turn < 1) @sin(turn * std.math.tau) * (1 - turn) else 0;
        const body = deep.next(signal.white(self.rng), hz * 1.15, 1.3).band * even_out;
        const dust = grit.next(signal.white(self.rng), hz * 3.4, 0.9).band * even_out;
        const share = @min(1, now / 0.0015) * left * left * left;
        out.* += gain * (1.1 * front + share * (2.3 * body + 1.1 * dust));
    }
}

const Air = struct {
    loud: Curve,
    hz: Curve,
    q: f32 = 0.8,
    // how torn it is, 0 to 1, and how often a second it tears
    torn: f32 = 0,
    tears: f32 = 40,
};

pub fn air(self: Take, at: f32, seconds: f32, gain: f32, what: Air) void {
    var filter: Filter = .{};
    var gap: f32 = 1;
    var gap_to: f32 = 1;
    var next_gap: f32 = 0;
    for (self.from_second(at), 0..) |*out, i| {
        const now = signal.seconds_at(i);
        if (now > seconds) break;
        const noise = signal.white(self.rng);
        if (now >= next_gap) {
            next_gap = now + signal.wait(self.rng, what.tears);
            gap_to = 1 - what.torn * signal.chance(self.rng);
        }
        gap += (gap_to - gap) * 0.01;
        const band = filter.next(noise, on(what.hz, now), what.q).band;
        out.* += gain * on(what.loud, now) * gap * band * 1.6;
    }
}

const Gust = struct {
    // seconds it swells for, then it dies
    top: f32,
    seconds: f32,
    // as it comes, at its top, as it goes
    hz: [3]f32,
    q: f32,
    torn: f32,
};

/// air that swells and dies: what comes, what is drawn past
pub fn gust(self: Take, at: f32, gain: f32, what: Gust) void {
    const top = what.top;
    const seconds = what.seconds;
    self.air(at, seconds, gain, .{
        .loud = &.{
            .{ 0, 0 },
            .{ top * 0.6, 0.35 },
            .{ top, 1 },
            .{ top + (seconds - top) * 0.3, 0.4 },
            .{ seconds, 0 },
        },
        .hz = &.{ .{ 0, what.hz[0] }, .{ top, what.hz[1] }, .{ seconds, what.hz[2] } },
        .q = what.q,
        .torn = what.torn,
        .tears = 70,
    });
}

const Crumbs = struct {
    // how many a second
    rate: Curve,
    loud: Curve,
    hz: [2]f32,
    ring: f32 = 0.012,
    // 1 all alike, 3 many small and few great ones
    law: f32 = 3,
};

/// many small dry things: each is a speck of noise with a colour of its own, never a tone
pub fn crumbs(self: Take, at: f32, seconds: f32, gain: f32, what: Crumbs) void {
    const rng = self.rng;
    var now = signal.wait(rng, @max(1, on(what.rate, 0)));
    while (now < seconds) : (now += signal.wait(rng, @max(1, on(what.rate, now)))) {
        const loud = std.math.pow(f32, signal.chance(rng), what.law) * on(what.loud, now);
        const place = std.math.pow(f32, what.hz[1] / what.hz[0], signal.chance(rng));
        const ring_seconds = what.ring * self.between(0.6, 1.6);
        self.speck(at + now, what.hz[0] * place, ring_seconds, gain * loud);
    }
}

pub fn speck(self: Take, at: f32, hz: f32, seconds: f32, gain: f32) void {
    var colour: Filter = .{};
    for (self.from_second(at), 0..) |*out, i| {
        const now = signal.seconds_at(i);
        if (now > seconds) break;
        const force = signal.white(self.rng) * signal.decay(now, seconds);
        out.* += gain * 3 * colour.next(force, hz, 2.4).band * @min(1, now / 0.0002);
    }
}

/// earth that was thrown up comes down again, most of it soon, the last lumps late
pub fn clods(self: Take, at: f32, seconds: f32, each_second: f32, gain: f32) void {
    self.crumbs(at, seconds, gain * 1.6, .{
        .rate = &.{ .{ 0, each_second }, .{ seconds, each_second * 0.2 } },
        .loud = &.{ .{ 0, 0.4 }, .{ seconds * 0.3, 1 }, .{ seconds, 0.25 } },
        .hz = .{ 150, 700 },
        .ring = 0.04,
    });
    self.crumbs(at, seconds, gain * 0.5, .{
        .rate = &.{ .{ 0, each_second * 2 }, .{ seconds, each_second * 0.3 } },
        .loud = &.{ .{ 0, 1 }, .{ seconds, 0.2 } },
        .hz = .{ 1000, 3400 },
        .ring = 0.007,
    });
}

/// heavy drops thrown off wet cloth, wet shell
pub fn drops(self: Take, at: f32, seconds: f32, each_second: f32, gain: f32) void {
    self.crumbs(at, seconds, gain, .{
        .rate = &.{ .{ 0, each_second }, .{ seconds, each_second * 0.4 } },
        .loud = &.{ .{ 0, 1 }, .{ seconds, 0.3 } },
        .hz = .{ 700, 1900 },
        .law = 2,
    });
}

/// what glows spits and goes out
pub fn embers(self: Take, at: f32, seconds: f32, rate: [2]f32, last: f32, gain: f32) void {
    self.crumbs(at, seconds, gain, .{
        .rate = &.{ .{ 0, rate[0] }, .{ seconds, rate[1] } },
        .loud = &.{ .{ 0, 1 }, .{ seconds, last } },
        .hz = .{ 2200, 4300 },
        .ring = 0.005,
    });
}

/// turf is broken from below: roots snap, the sod tears, it is dark and dry
pub fn turf(self: Take, at: f32, seconds: f32, gain: f32, roots: f32) void {
    self.rip(at, seconds, gain * 0.8, .{
        .threads = &.{ .{ 0, roots * 2 }, .{ seconds * 0.4, roots * 5 }, .{ seconds, roots } },
        .loud = &.{ .{ 0, 1 }, .{ seconds * 0.4, 0.7 }, .{ seconds, 0.1 } },
        .hz = &.{ .{ 0, 1300 }, .{ seconds, 600 } },
        .thread = 2.6,
        .body = 1.3,
    });
    self.crumbs(at, seconds, gain * 1.3, .{
        .rate = &.{.{ 0, roots }},
        .loud = &.{ .{ 0, 1 }, .{ seconds, 0.3 } },
        .hz = .{ 380, 1700 },
        .ring = 0.022,
        .law = 2,
    });
}

const Rip = struct {
    // how many threads let go a second
    threads: Curve,
    loud: Curve,
    hz: Curve,
    // ms one thread takes; the deep half of the cloth
    thread: f32,
    body: f32 = 0.6,
};

/// cloth is torn: thread after thread lets go, never in step
pub fn rip(self: Take, at: f32, seconds: f32, gain: f32, what: Rip) void {
    var edge: Filter = .{};
    var cloth: Filter = .{};
    var next: f32 = 0;
    var force: f32 = 0;
    const keep = @exp(-1 / (what.thread * 0.001 * signal.rate));
    for (self.from_second(at), 0..) |*out, i| {
        const now = signal.seconds_at(i);
        if (now > seconds + 0.03) break;
        force *= keep;
        if (now >= next and now < seconds) {
            next = now + self.between(0.25, 1.9) / @max(5, on(what.threads, now));
            force += on(what.loud, now) *
                (0.25 + std.math.pow(f32, signal.chance(self.rng), 2));
        }
        const noise = signal.white(self.rng) * force;
        const hz = on(what.hz, now);
        const bright = edge.next(noise, hz, 0.9).band * 1.8;
        out.* += gain * (bright + what.body * cloth.next(noise, hz * 0.28, 0.9).band * 2.4);
    }
}

/// something struck: a contact of `ms`, long for wood and flesh, short for iron; `size` 1 as the
/// modes say, over it smaller and higher
pub fn ring(self: Take, at: f32, ms: f32, gain: f32, modes: Modes, size: f32) void {
    const contact: f32 = @max(2, ms * 0.001 * signal.rate);
    const rings = self.from_second(at);
    for (modes) |mode| {
        const hz = mode[0] * size * self.between(0.97, 1.03);
        var state: signal.Mode = .{};
        const reach = @min(rings.len, signal.samples_in(mode[1] * 1.1 + 0.01));
        for (rings[0..reach], 0..) |*out, i| {
            const now = @as(f32, @floatFromInt(i)) / contact;
            const force =
                if (now < 1) @sin(std.math.pi * now) * std.math.pi / 2 / contact else 0;
            out.* += gain * mode[2] * state.next(force, hz, mode[1]);
        }
    }
}

/// something hard breaks: many cracks close together, the first the hardest, each its own size
pub fn crunch(self: Take, at: f32, seconds: f32, count: usize, gain: f32, modes: Modes) void {
    for (0..count) |nth| {
        const part = real(nth) / real(count);
        const when = at + seconds * part * self.between(0.6, 1.4);
        const loud =
            gain * if (nth == 0) 1 else self.between(0.25, 0.85) * (1 - 0.6 * part);
        self.speck(when, self.between(1500, 3400), 0.012, loud * 0.8);
        self.ring(when, 0.35, loud, modes, self.between(0.8, 1.3));
    }
}

/// bones fall on each other: most at once, a few late, every one another length
pub fn heap(self: Take, at: f32, seconds: f32, count: usize, gain: f32, modes: Modes) void {
    for (0..count) |nth| {
        const part = real(nth) / real(count);
        const when = at + seconds * part * part * self.between(0.7, 1.3);
        const loud = gain * self.between(0.35, 1) * (1 - 0.6 * part);
        self.ring(when, 0.4, loud, modes, self.between(0.42, 1.15));
    }
}

const most_modes = 4;

const Scrape = struct {
    loud: Curve,
    modes: Modes,
    // how often a second it catches
    bites: Curve,
    // how fine the rough thing is, hz
    grit: f32,
    dry: f32 = 0.4,
};

/// iron or bone drawn over something rough: it sticks and jumps, and its body answers
pub fn scrape(self: Take, at: f32, seconds: f32, gain: f32, what: Scrape) void {
    var states: [most_modes]signal.Mode = @splat(.{});
    var grit: Filter = .{};
    var bite: f32 = 0;
    var bite_to: f32 = 0;
    var next: f32 = 0;
    for (self.from_second(at), 0..) |*out, i| {
        const now = signal.seconds_at(i);
        if (now > seconds + 0.12) break;
        if (now >= next) {
            next = now + signal.wait(self.rng, on(what.bites, now));
            bite_to = std.math.pow(f32, signal.chance(self.rng), 2);
        }
        bite += (bite_to - bite) * 0.02;
        const loud = if (now < seconds) on(what.loud, now) else 0;
        const force = grit.next(signal.white(self.rng), what.grit, 0.7).low * bite * loud;
        var sum: f32 = what.dry * force;
        for (what.modes, states[0..what.modes.len]) |mode, *state| {
            sum += 0.12 * mode[2] * state.next(force, mode[0], mode[1]);
        }
        out.* += gain * sum;
    }
}

const Creak = struct {
    // slips a second
    speed: Curve,
    loud: Curve,
    modes: Modes,
    uneven: f32 = 0.35,
};

/// it sticks and slips: every slip strikes what it sits in, a long wait strikes harder
pub fn creak(self: Take, at: f32, seconds: f32, gain: f32, what: Creak) void {
    var states: [most_modes]signal.Mode = @splat(.{});
    var next: f32 = 0;
    var force: f32 = 0;
    for (self.from_second(at), 0..) |*out, i| {
        const now = signal.seconds_at(i);
        if (now > seconds + 0.08) break;
        force *= 0.9;
        if (now >= next and now < seconds) {
            const even = 1 / @max(2, on(what.speed, now));
            const gap = even * self.between(1 - what.uneven, 1 + 2 * what.uneven);
            next = now + gap;
            force += 0.35 * std.math.pow(f32, gap / even, 1.2) * on(what.loud, now);
        }
        for (what.modes, states[0..what.modes.len]) |mode, *state| {
            out.* += gain * mode[2] * state.next(force, mode[0], mode[1]);
        }
    }
}

/// the end of a cloth cracks: a thin hard front, a pocket of air shut, the slack after it
pub fn snap(self: Take, at: f32, heavy: f32, gain: f32) void {
    const last = 0.09 * heavy;
    self.blast(at, 0.7 + 0.9 * heavy, 0.9, gain * 0.8);
    self.air(at, last + 0.05, gain * 1.1, .{
        .loud = &.{ .{ 0, 0 }, .{ 0.002, 1 }, .{ 0.02 * heavy, 0.35 }, .{ last, 0 } },
        .hz = &.{ .{ 0, 2300 / (0.5 + 0.5 * heavy) }, .{ 0.05 * heavy, 700 / heavy } },
        .q = 0.6,
        .torn = 0.6,
        .tears = 220,
    });
    self.earth(at, 190 / @sqrt(heavy), 0.1 * heavy, gain * 0.45);
}

/// what rings is held fast: all of it dies in 30 ms
pub fn choke(self: Take, at: f32) void {
    for (self.from_second(at), 0..) |*out, i| out.* *= @exp(-signal.seconds_at(i) / 0.012);
}

/// pushed into a soft clip `much` past full scale
pub fn drive(self: Take, much: f32) void {
    signal.level(self.out, 1);
    for (self.out) |*out| out.* = std.math.tanh(out.* * much);
}

/// ready to be played: nothing the codec breaks on, no step at its ends
pub fn done(self: Take) Samples {
    self.rounded();
    signal.level(self.out, peak);
    self.faded();
    return self.out;
}

const peak = 0.94;

fn faded(self: Take) void {
    signal.ends(self.out, 0.0006, 0.16 * signal.seconds_at(self.out.len));
}

// little over 9 khz, and what lies under 190 hz stands back a fifth: the matter over it is heard
fn rounded(self: Take) void {
    var top: Filter = .{};
    var dark: f32 = 0;
    const tune = 1 - @exp(-std.math.tau * 190.0 / @as(f32, signal.rate));
    for (self.out) |*out| {
        const open = top.next(out.*, 9000, 0.7).low;
        dark += (open - dark) * tune;
        out.* = open - dark * 0.2;
    }
    signal.no_offset(self.out);
}

/// one blow in two sounds: `whole` keeps what is only its own, `on_foe` becomes the rest; played
/// together they are driven as one
pub fn done_apart(whole: Take, on_foe: Take, much: f32) void {
    var most: f32 = 1e-9;
    for (whole.out, on_foe.out) |one, other| most = @max(most, @abs(one + other));
    for (whole.out, on_foe.out) |*one, *other| {
        const both = std.math.tanh((one.* + other.*) / most * much);
        one.* = std.math.tanh(one.* / most * much);
        other.* = both - one.*;
    }
    most = 1e-9;
    whole.rounded();
    on_foe.rounded();
    for (whole.out, on_foe.out) |one, other| most = @max(most, @abs(one + other));
    for ([_]Take{ whole, on_foe }) |take| {
        for (take.out) |*out| out.* *= peak / most;
        take.faded();
    }
}

/// a hold: a head that strikes, once, and a loop that comes up under the head's end
pub const Hold = struct {
    head: Samples,
    loop: Samples,

    pub fn part(comptime voice: fn (Gpa, usize) Error!Hold, comptime which: []const u8) Voice {
        return &struct {
            fn make(gpa: Gpa, level: usize, _: usize) Error!Samples {
                return @field(try voice(gpa, level), which);
            }
        }.make;
    }

    /// what `body` has past `seconds` is laid over its start, so what rings there rings on; the
    /// loop stands at `low` of the head
    pub fn of(head: Take, body: Take, seconds: f32, low: f32) Hold {
        const long = signal.samples_in(seconds);
        const loop = body.out[0..long];
        for (body.out[long..], loop[0 .. body.out.len - long]) |tail, *out| out.* += tail;
        round_and_round(loop);
        signal.level(loop, peak * low);

        head.rounded();
        signal.level(head.out, peak);
        const count = head.out.len;
        for (head.out, 0..) |*out, i| {
            const share = real(i) / real(count);
            const under = @sin(share * std.math.pi / 2);
            const back = (count - i) % loop.len;
            const beneath = loop[(loop.len - back) % loop.len];
            out.* = out.* * @min(1, (1 - share) * 12) + beneath * under * under;
        }
        signal.ends(head.out, 0.0006, 0);
        return .{ .head = head.out, .loop = loop };
    }

    // twice over the same loop: the filter ends in the state it began with
    fn round_and_round(loop: Samples) void {
        var top: Filter = .{};
        for (loop) |value| _ = top.next(value, 9000, 0.7);
        for (loop) |*value| value.* = top.next(value.*, 9000, 0.7).low;
    }
};

/// so that second `at` of it is its first sample: over 0 what lies before is cut off, under 0 it
/// waits
pub fn starting(gpa: Gpa, samples: Samples, at: f32) !Samples {
    const count = signal.samples_in(@abs(at));
    if (at < 0) {
        const out = try gpa.alloc(f32, samples.len + count);
        @memset(out[0..count], 0);
        @memcpy(out[count..], samples);
        return out;
    }
    signal.ends(samples[count..], 0.0006, 0);
    return samples[count..];
}

/// the seconds of so many ticks of the game
pub fn ticks(count: f32) f32 {
    return count / 60;
}

pub fn real(count: usize) f32 {
    return @floatFromInt(count);
}
