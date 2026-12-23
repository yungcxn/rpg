//! what is heard, drawn: the string and its waves, the pitch the fork keeps, chips by level

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const ease = @import("engine:ease.zig");

const float = cyborg_ink.float;
const since = cyborg_ink.since;
const Color = palette.Color;
const pi = std.math.pi;

/// the ramp a level lays over the brass
pub const Voice = struct { light: Color, rim: Color, low: Color, deep: Color };
pub const voices = [_]Voice{
    .{ .light = .sand, .rim = .orange, .low = .rust, .deep = .wine },
    .{ .light = .snow, .rim = .sky, .low = .blue, .deep = .navy },
    .{ .light = .peach, .rim = .pink, .low = .purple, .deep = .wine },
};

/// the strips' ground line
pub const strip_ground = 56;

/// what is left of a speed that loses 18 of 100 a frame, after `age` frames
pub fn slowed(age: usize) f64 {
    return slowing[@min(age, slowing.len - 1)];
}

const slowing: [32]f64 = blk: {
    @setEvalBranchQuota(50_000);
    var out: [32]f64 = undefined;
    for (&out, 0..) |*left, age| left.* = std.math.pow(f64, 0.82, @floatFromInt(age));
    break :blk out;
};

pub fn wrap(x: f64, round: f64) f64 {
    return x - round * @floor(x / round);
}

/// 0 to 1 over the frames `from` to `to`
pub fn part(t: usize, from: usize, to: usize) f64 {
    return @min(1, float(t -| from) / float(to - from));
}

pub fn torn(x: f64, y: f64, size: f64, gone: f64) bool {
    if (gone <= 0) return false;
    const column: usize = @intFromFloat(@floor((x + 300 + @floor(y / size)) / size));
    const row: usize = @intFromFloat(@floor((y + 300) / size));
    return cyborg_ink.noise(column, row) < gone;
}

/// the pitch of a scene: from the frame `at` on the fork holds `waves`
pub const Step = struct { at: usize, waves: u8 };
pub const Pitch = struct { waves: u8, age: usize, fell: u8, rose: bool };

pub fn pitch(steps: []const Step, t: usize) Pitch {
    var out: Pitch = .{ .waves = 0, .age = t, .fell = 0, .rose = false };
    for (steps) |step| if (since(t, step.at)) |age| {
        const before = out.waves;
        out = .{
            .waves = step.waves,
            .age = age,
            .fell = before -| step.waves,
            .rose = step.waves > before,
        };
    };
    return out;
}

pub const Wave = struct {
    level: usize,
    bellies: f64,
    tall: f64,
    grown: f64 = 1,
    gone: f64 = 0,
    // all white, in the frames the pitch changes
    lit: bool = false,
};

const Strand = struct { colors: [3]Color, phase: f64 };
const gold = [3]Color{ .sand, .snow, .rust };
const strands = [3][]const Strand{
    &.{.{ .colors = gold, .phase = 0 }},
    &.{
        .{ .colors = .{ .sky, .sky, .blue }, .phase = 2.1 },
        .{ .colors = gold, .phase = 0 },
    },
    &.{
        .{ .colors = .{ .purple, .purple, .wine }, .phase = 3.6 },
        .{ .colors = .{ .pink, .pink, .purple }, .phase = 1.8 },
        .{ .colors = .{ .peach, .snow, .rust }, .phase = 0 },
    },
};

fn shape(level: usize, turns: f64) f64 {
    const round = trig.sin(turns * pi);
    if (level < 3) return round;
    const saw = 1 - @abs(wrap(turns, 1) * 2 - 1);
    return std.math.sign(round) * saw * 1.15;
}

/// the string between two points: one beating line in its dashed belly, two that cross into
/// a chain, three jagged ones knotted by crystals
pub fn wave(pen: anytype, a: [2]f64, b: [2]f64, t: usize, how: Wave) void {
    const far = trig.hypot(b[0] - a[0], b[1] - a[1]);
    if (far < 3) return;
    const n = [2]f64{ -(b[1] - a[1]) / far, (b[0] - a[0]) / far };
    for (strands[how.level - 1]) |strand| {
        const now = trig.cos(float(t) * 1.25 + strand.phase);
        var d: f64 = 0;
        while (d < far * how.grown) : (d += 0.4) {
            const u = d / far;
            if (torn(d, strand.phase * 9, 5, how.gone * 1.1)) continue;
            const p = cyborg_ink.mix(a, b, u);
            const tall = shape(how.level, u * how.bellies) * how.tall * (1 - how.gone * 0.5);
            if (how.level == 1 and wrap(d, 4) < 2.5) for ([_]f64{ -1, 1 }) |side| {
                const out = side * (tall + std.math.sign(tall));
                pen.put(p[0] + n[0] * side * tall, p[1] + n[1] * side * tall, .orange);
                pen.put(p[0] + n[0] * out, p[1] + n[1] * out, .rust);
            };
            const q = [2]f64{ p[0] + n[0] * tall * now, p[1] + n[1] * tall * now };
            const lit = [3]Color{ .snow, .snow, strand.colors[2] };
            const colors = if (how.lit) lit else strand.colors;
            pen.put(q[0] + n[0], q[1] + n[1], colors[2]);
            pen.put(q[0] - n[0], q[1] - n[1], colors[0]);
            pen.put(q[0], q[1], colors[1]);
        }
    }
    const knots: usize = @intFromFloat(@round(how.bellies));
    for (1..knots) |k| {
        const u = float(k) / how.bellies;
        if (u > how.grown or how.gone > 0.4) continue;
        const p = cyborg_ink.mix(a, b, u);
        switch (how.level) {
            2 => cyborg_ink.disc(pen, p[0], p[1], 1.2, .snow, 1),
            3 => crystal(pen, p, 90, 3.6, .{}),
            else => {},
        }
    }
}

const prongs = 15;
/// how long one wave is on the fork
pub const eyed = 8;

/// where the free string of the fork lies: straight on from the prong ends
const Free = struct {
    at: [2]f64,
    degrees: f64,
    out: f64 = prongs,

    fn spot(free: Free, along: f64, off: f64) [2]f64 {
        const p = cyborg_ink.polar(free.at, free.degrees, free.out + along);
        return cyborg_ink.polar(p, free.degrees + 90, off);
    }
};

/// the pitch he keeps, seen on the fork itself, in the form of the level's own string: a hump of
/// one line a wave; two lines that cross once a wave; a cut diamond a wave
pub fn hum(pen: anytype, free: Free, t: usize, level: usize, now: Pitch) void {
    const new = now.rose and now.age < 5;
    const wide: f64 = if (new) 1.5 - 0.1 * float(now.age) else 1;
    const beat = trig.cos(float(t) * 1.25);
    waves(pen, free, .{
        .level = level,
        .n = float(now.waves),
        .tall = (0.85 + 0.15 * beat) * wide,
        .flips = beat < 0,
        .lit = new and now.age < 2,
    });
}

const Waves = struct {
    level: usize,
    n: f64,
    tall: f64 = 1,
    lit: bool = false,
    // the one line of level 1 beats from side to side, its dashed belly stays
    flips: bool = false,
    // so much of the string has run into the ground
    eaten: f64 = 0,
};

pub fn waves(pen: anytype, free: Free, how: Waves) void {
    const lines: []const Line = switch (how.level) {
        1 => &.{
            .{ .light = .orange, .side = -1 },
            .{ .light = .sand, .dark = .rust, .thick = 1 },
        },
        2 => &.{
            .{ .light = .sky, .dark = .blue, .side = -1 },
            .{ .light = .sand, .dark = .rust },
        },
        else => &.{.{ .light = .peach, .dark = .purple }},
    };
    const end = how.n * eyed;
    for ([_]bool{ true, false }) |edge| for (lines) |line| {
        var d = how.eaten;
        while (d <= end) : (d += 0.3) {
            const flip: f64 = if (how.level == 1 and how.flips) -1 else 1;
            const dashed = how.level == 1 and line.side < 0;
            if (dashed and wrap(d, 3.7) > 2.2) continue;
            const off = flip * line.side * how.tall * off_at(how.level, d / eyed);
            const light = if (how.lit) .snow else line.light;
            if (!edge) {
                put(pen, free.spot(d - how.eaten, off), if (line.thick > 0) .snow else light);
                if (line.thick > 0) put(pen, free.spot(d - how.eaten, off + line.thick), light);
                continue;
            }
            const dark = line.dark orelse continue;
            for ([_]f64{ -1.1, line.thick + 1.1 }) |side| {
                put(pen, free.spot(d - how.eaten, off + side), dark);
            }
        }
    };
    if (how.level == 1) return;
    var k: f64 = 0;
    while (k < how.n) : (k += 1) {
        const knot = (k + 0.5) * eyed - how.eaten;
        if (knot < 0) continue;
        const p = free.spot(knot, 0);
        if (how.level == 2) {
            cyborg_ink.disc(pen, p[0], p[1], 0.8, .snow, 1);
        } else crystal(pen, p, free.degrees, 4 * how.tall, .{ .slim = 0.8 });
    }
}

/// one wave of level 3 on its way down the string, a torn tail behind it
pub fn runner(pen: anytype, at: [2]f64, t: usize) void {
    for ([_]f64{ -3, 0, 3 }, 0..) |off, k| {
        const long: f64 = if (k == 1) 9 else 6;
        const y = at[1] + off;
        cyborg_ink.line(pen, at[0] - long, y, at[0] - 3, y, &.{ .purple, .pink });
    }
    const size: f64 = if (t % 2 == 0) 5 else 4.4;
    crystal(pen, at, 0, size, .{ .slim = 0.8 });
}

const Line = struct { light: Color, dark: ?Color = null, side: f64 = 1, thick: f64 = 0 };

fn off_at(level: usize, turns: f64) f64 {
    return switch (level) {
        1 => 4.2 * trig.sin(turns * pi),
        2 => 3.6 * trig.cos(turns * pi),
        else => 0,
    };
}

fn put(pen: anytype, p: [2]f64, color: Color) void {
    pen.put(p[0], p[1], color);
}

/// a fall: the outer waves let go of the string, drop and break
pub fn fallen(pen: anytype, at: [2]f64, degrees: f64, level: usize, now: Pitch, ground: f64) void {
    if (now.age > 19) return;
    const age = float(now.age);
    for (0..now.fell) |k| {
        const end = cyborg_ink.polar(at, degrees, prongs + eyed * (float(now.waves + k) + 0.5));
        const sunk = end[1] + 0.16 * age * age;
        const p = [2]f64{ end[0] + age * 1.8, @min(ground - 1, sunk) };
        if (now.age < 11) waves(pen, .{
            .at = .{ p[0] - eyed / 2.0, p[1] },
            .degrees = 0,
            .out = 0,
        }, .{ .level = level, .n = 1, .tall = 1 - age * 0.05 });
        if (since(now.age, 10)) |broken| {
            chips(pen, p, broken, k + 3, .{
                .n = 3,
                .fan = 80,
                .speed = 1.6,
                .level = level,
                .life = 9,
                .ground = ground,
            });
        }
    }
}

/// a cut stone: two lit faces and a dark edge, `long` from middle to point
const Stone = struct { slim: f64 = 0.46, dying: bool = false, cold: bool = false };

pub fn crystal(pen: anytype, at: [2]f64, degrees: f64, long: f64, how: Stone) void {
    const a = std.math.degreesToRadians(degrees);
    const wide = @max(0.8, long * how.slim);
    const reach = @ceil(long + 1);
    var dy = -reach;
    while (dy <= reach) : (dy += 1) {
        var dx = -reach;
        while (dx <= reach) : (dx += 1) {
            const u = dx * trig.cos(a) + dy * trig.sin(a);
            const v = -dx * trig.sin(a) + dy * trig.cos(a);
            const off = @abs(u) / long + @abs(v) / wide;
            if (off > 1 + 1.1 / long + 0.35) continue;
            const lit = v < -0.2;
            const body: Color = if (how.cold) .sky else .pink;
            const face: Color = if (lit) (if (u < 0 or how.cold) .snow else .peach) else body;
            const rim: Color = if (how.cold) .blue else .purple;
            const inner = if (how.dying) rim else face;
            const edge: Color = if (how.dying) .navy else rim;
            pen.put(at[0] + dx, at[1] + dy, if (off > 1.08) edge else inner);
        }
    }
}

const Chips = struct {
    n: usize,
    aim: f64 = -90,
    fan: f64 = 60,
    speed: f64 = 3,
    life: f64 = 16,
    level: usize,
    ground: f64 = strip_ground,
};

/// what a blow throws off: brass filings, torn off ripples, crystals that stick in the grass
pub fn chips(pen: anytype, at: [2]f64, age: usize, seed: usize, how: Chips) void {
    for (0..how.n) |k| {
        const own = cyborg_ink.noise(k * 5 + seed, 3);
        const life = how.life * (0.65 + 0.5 * own);
        const now = float(age);
        if (now >= life) continue;
        const lane = if (how.n > 1) float(k) / float(how.n - 1) * 2 - 1 else 0;
        const aim = how.aim + how.fan * lane + 20 * (own - 0.5);
        const speed = how.speed * (0.65 + 0.7 * cyborg_ink.noise(k * 7 + seed, 11));
        const u = now / life;
        switch (how.level) {
            1 => filing(pen, at, aim, speed, now, u, k, how.ground),
            2 => ripple(pen, at, aim, speed, now, u, k, how.ground),
            else => stone(pen, at, aim, speed, now, u, k, how.ground),
        }
    }
}

fn thrown(
    at: [2]f64,
    aim: f64,
    speed: f64,
    now: f64,
    fall: f64,
    ground: f64,
) struct { p: [2]f64, lies: bool } {
    const go = cyborg_ink.polar(.{ 0, 0 }, aim, speed);
    const y = at[1] + go[1] * now + fall * now * now / 2;
    if (y < ground or now < 2) {
        return .{ .p = .{ at[0] + go[0] * now, @min(y, ground) }, .lies = false };
    }
    const land = (-go[1] + @sqrt(@max(0, go[1] * go[1] + 2 * fall * (ground - at[1])))) / fall;
    return .{ .p = .{ at[0] + go[0] * land, ground }, .lies = true };
}

fn filing(
    pen: anytype,
    at: [2]f64,
    aim: f64,
    speed: f64,
    now: f64,
    u: f64,
    k: usize,
    ground: f64,
) void {
    const spot = thrown(at, aim, speed, now, 0.34, ground);
    const turn = if (spot.lies) float(k % 3) * 20 - 20 else aim + now * 35;
    const long: f64 = if (k % 3 == 0) 2.6 else 1.8;
    const a = cyborg_ink.polar(spot.p, turn, -long);
    const b = cyborg_ink.polar(spot.p, turn, long);
    const cooled: Color = if (u < 0.7) .sand else .orange;
    const lit = if (u < 0.35) .snow else cooled;
    cyborg_ink.line(pen, a[0], a[1] + 1, b[0], b[1] + 1, &.{.rust});
    cyborg_ink.line(pen, a[0], a[1], b[0], b[1], &.{lit});
}

fn ripple(
    pen: anytype,
    at: [2]f64,
    aim: f64,
    speed: f64,
    now: f64,
    u: f64,
    k: usize,
    ground: f64,
) void {
    const p = cyborg_ink.polar(at, aim, speed * 5.5 * (1 - slowed(@intFromFloat(now + 1))));
    const r: f64 = 3 + float(k % 3) + u * 1.5;
    const wide = 68 * (1 - u * u);
    const heart = cyborg_ink.polar(p, aim, -r);
    var a = -wide;
    while (a <= wide) : (a += 6) {
        const inner = cyborg_ink.polar(heart, aim + a, r - 1);
        const outer = cyborg_ink.polar(heart, aim + a, r);
        if (outer[1] > ground + 3) continue;
        pen.put(inner[0], inner[1], if (u < 0.6) .blue else .navy);
        const cooled: Color = if (u < 0.75) .sky else .blue;
        pen.put(outer[0], outer[1], if (u < 0.3) .snow else cooled);
    }
}

fn stone(
    pen: anytype,
    at: [2]f64,
    aim: f64,
    speed: f64,
    now: f64,
    u: f64,
    k: usize,
    ground: f64,
) void {
    const spot = thrown(at, aim, speed, now, 0.3, ground);
    const long: f64 = (if (k % 3 == 0) @as(f64, 4.4) else 3) * (1 - @max(0, u - 0.6) * 1.6);
    const turn = if (spot.lies) 90 + float(k % 3) * 24 - 24 else aim + now * 28;
    crystal(pen, .{ spot.p[0], spot.p[1] - @as(f64, if (spot.lies) 1 else 0) }, turn, long, .{
        .dying = u > 0.75,
        .cold = k % 3 == 1,
    });
}

// angle off the blow and length of the spikes, none like the next
const sheaf = [_][2]f64{ .{ -58, 0.8 }, .{ -30, 0.55 }, .{ -8, 1 }, .{ 27, 0.7 } };

const Clang = struct {
    level: usize,
    size: f64,
    aim: f64,
    spikes: bool = true,
    chips: bool = true,
    ground: f64 = strip_ground,
};

/// brass on shell. 1: spikes and a double arc along the blow; 2: ripples in turn, brass and blue;
/// 3: a sheaf of crystals that shoots out of the foe and shatters
pub fn clang(pen: anytype, at: [2]f64, age: usize, seed: usize, how: Clang) void {
    if (age > 22) return;
    const now = float(age);
    const size = how.size;
    if (how.level == 2) {
        for (0..2) |k| if (since(age, k * 3)) |own| arc(pen, at, own, k, how);
    } else if (how.level == 1) {
        for (0..2) |k| arc(pen, at, age, k, how);
    } else if (how.spikes and age < 9) for (sheaf, 0..) |spike, k| {
        const grown = if (age == 0) @as(f64, 0.6) else 1 - @max(0, now - 4) * 0.17;
        const long = size * 0.62 * spike[1] * grown;
        const aim = how.aim + spike[0];
        crystal(pen, cyborg_ink.polar(at, aim, size * 0.45 + long * 0.6 + now * 1.6), aim, long, .{
            .slim = 0.24,
            .dying = age > 6,
            .cold = k == 1,
        });
    };
    // the foe is white in the first frame, the star only once it has its colours back
    const core: Color = if (age == 0) .orange else .snow;
    const voice = voices[how.level - 1];
    cyborg_ink.burst(pen, at, age, seed, size * ([3]f64{ 0.66, 0.5, 0.45 })[how.level - 1], &.{
        core, voice.low, voice.rim, voice.low,
    });
    if (how.chips) chips(pen, at, age, seed, .{
        .n = ([3]usize{ 5, 3, 5 })[how.level - 1],
        .aim = how.aim * 0.5 - 45,
        .fan = 62,
        .speed = 2.6 + size * 0.06,
        .level = how.level,
        .life = 18,
        .ground = how.ground,
    });
}

fn arc(pen: anytype, at: [2]f64, age: usize, k: usize, how: Clang) void {
    if (age == 0 or age > 8) return;
    const now = float(age);
    const back: f64 = if (how.level == 1) float(k) * 5 else 0;
    const r = how.size * 0.7 + now * 3.2 - back;
    if (r < 3) return;
    const wide = 46 - now * 3 - float(k) * (if (how.level == 1) @as(f64, 8) else 3);
    const cold = how.level == 2 and k % 2 == 1;
    var a = -wide;
    while (a <= wide) : (a += 1.5) {
        if (torn(a, 0, 7, (now - 4) / 5)) continue;
        const thick = 2.4 * (1 - @abs(a) / wide) * (1 - now / 9);
        const bent = if (how.level == 2) trig.sin(a * 0.35 + float(k) * pi) * 1.3 else 0;
        const p = cyborg_ink.polar(at, how.aim + a, r + bent);
        const q = cyborg_ink.polar(at, how.aim + a, r + bent + thick);
        const light: Color = if (cold) .sky else .sand;
        pen.put(p[0], p[1], if (cold) .blue else .rust);
        pen.put(q[0], q[1], if (age < 3) .snow else light);
    }
}

/// a rise is felt at the fork: two bent lines jump off the prong ends
pub fn rise(pen: anytype, tip: [2]f64, degrees: f64, now: Pitch, level: usize) void {
    if (!now.rose or now.age > 4) return;
    const go = ease.out(.cubic, float(now.age + 1) / 5) * 7;
    for ([_]f64{ -1, 1 }) |side| {
        const p = cyborg_ink.polar(cyborg_ink.polar(tip, degrees + 90 * side, 4 + go), degrees, -2);
        const q = cyborg_ink.polar(p, degrees + 35 * side, 4);
        cyborg_ink.line(
            pen,
            p[0],
            p[1],
            q[0],
            q[1],
            &.{ voices[level - 1].light, voices[level - 1].low },
        );
    }
}
