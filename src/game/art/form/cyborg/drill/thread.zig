//! the light of the drill: threads round an axis, the turning blow, what flies off by level

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const Scratch = @import("../Scratch.zig");
const cyborg_ink = @import("../ink.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;
const polar = cyborg_ink.polar;

/// how many of the rising `steps` v has passed: the place in a ramp
pub fn tier(v: f64, steps: []const f64) usize {
    var n: usize = 0;
    for (steps) |step| n += @intFromBool(v >= step);
    return n;
}

/// threads of light, the lit side first
pub const amber: [4]Color = .{ .snow, .sand, .orange, .rust };
pub const rose: [4]Color = .{ .snow, .peach, .pink, .purple };
pub const frost: [4]Color = .{ .snow, .sky, .blue, .navy };
/// thread, coil and stack k have the same colour everywhere; a level opens the next
pub const threads = [3][4]Color{ amber, rose, frost };

pub const Side = enum { behind, front };

const Helix = struct {
    a: [2]f64,
    b: [2]f64,
    r0: f64,
    r1: f64,
    turns: f64,
    phase: f64,
    from: f64 = 0,
    to: f64 = 1,
    thick: f64 = 2.4,
    ramp: [4]Color = amber,
    floor: f64,
    // how round the coils are seen: 0 from the side
    open: f64 = 0.28,
};

/// a thread wound round the way from a to b, thick where it passes in front
pub fn helix(on: anytype, how: Helix, side: Side) void {
    const dx = how.b[0] - how.a[0];
    const dy = how.b[1] - how.a[1];
    const long = @max(1, trig.hypot(dx, dy));
    const along = [2]f64{ dx / long, dy / long };
    const steps: usize = @intFromFloat(long + how.turns * (how.r0 + how.r1) * 3 + 8);
    for (0..steps + 1) |k| {
        const u = float(k) / float(steps);
        if (u < how.from or u > how.to) continue;
        const angle = how.phase + how.turns * std.math.tau * u;
        const near = trig.cos(angle);
        if ((near < 0) != (side == .behind)) continue;
        const r = how.r0 + (how.r1 - how.r0) * u;
        const off = trig.sin(angle) * r;
        const lead = near * r * how.open;
        const x = how.a[0] + dx * u + along[0] * lead - along[1] * off;
        const y = how.a[1] + dy * u + along[1] * lead + along[0] * off;
        // it thins out toward its tail
        const live = @min(1, (u - how.from) / @max(0.01, how.to - how.from) * 2.2 + 0.15);
        const thick = how.thick * live * (if (near < 0) @as(f64, 0.55) else 0.6 + 0.4 * near);
        const tone = tier(-near, &.{ -0.55, 0, 0.6 });
        blot(on, x, y, thick, how.ramp[tone], how.floor);
    }
}

pub fn blot(on: anytype, x: f64, y: f64, thick: f64, tone: Color, floor: f64) void {
    const n: usize = @intFromFloat(@max(1, @round(thick)));
    for (0..n) |i| for (0..n) |j| {
        const py = y + float(j) - float(n / 2);
        if (py <= floor) on.put(x + float(i) - float(n / 2), py, tone);
    };
}

/// blots one after the other less than a px apart: of each only what the one before left free
const Stroke = struct {
    on: *Scratch,
    floor: f64,
    // the blot before: its first px, its size, its tone
    last: ?struct { at: [2]f64, n: usize, tone: Color } = null,

    fn goes_to(stroke: *Stroke, x: f64, y: f64, thick: f64, tone: Color) void {
        const n: usize = @intFromFloat(@max(1, @round(thick)));
        const off = float(n / 2);
        // a half rounds to the even px, one here, the next there: such a one is drawn whole
        const halved = x - @floor(x) == 0.5 or y - @floor(y) == 0.5;
        if (halved or y + float(n) > stroke.floor) {
            stroke.last = null;
            return blot(stroke.on, x, y, thick, tone, stroke.floor);
        }
        const at = [2]f64{ @round(x) - off, @round(y) - off };
        for (0..n) |j| {
            const row = at[1] + float(j);
            for (0..n) |i| {
                const column = at[0] + float(i);
                if (!stroke.has(column, row, tone)) stroke.on.put(column, row, tone);
            }
        }
        stroke.last = .{ .at = at, .n = n, .tone = tone };
    }

    fn has(stroke: *const Stroke, column: f64, row: f64, tone: Color) bool {
        const last = stroke.last orelse return false;
        const wide = float(last.n);
        return last.tone == tone and column >= last.at[0] and column < last.at[0] + wide and
            row >= last.at[1] and row < last.at[1] + wide;
    }
};

const Around = struct { at: [2]f64, tip: [2]f64, aim: f64, turn: f64, gone: f64, level: usize };

/// the thread leaves the metal and runs ahead of it: `at` his hand, `gone` 0 to 1
pub fn around(pen: anytype, scratch: *Scratch, how: Around, floor: f64) void {
    for ([_]Side{ .behind, .front }) |side| helix(scratch, .{
        .a = polar(how.at, how.aim, 6),
        .b = polar(how.tip, how.aim, 7),
        .r0 = 8.5,
        .r1 = 2.5,
        .turns = 1.3,
        .phase = -how.turn,
        .from = how.gone * 0.8,
        .thick = 2,
        .ramp = threads[how.level],
        .floor = floor,
    }, side);
    scratch.lay(pen, .ink, floor);
}

pub const Wheel = struct {
    size: f64,
    ramp: [4]Color = amber,
    blades: usize = 6,
    seed: usize = 0,
    way: f64 = 1,
    squash: f64 = 0.86,
    floor: f64,
    // frames it is seen, fewer than all, in no ink but its own dark: torn off its last px are
    // loose black sticks; 0: all, in ink
    glows_out: usize = 0,
};

const wheel_frames = 7;

/// a drill's blow: bent blades of unequal length that turn with the bit and tear off outwards
pub fn pinwheel(pen: anytype, scratch: *Scratch, at: [2]f64, age: usize, how: Wheel) void {
    if (age >= if (how.glows_out > 0) how.glows_out else wheel_frames) return;
    const now = float(age);
    const grown = ([wheel_frames]f64{ 0.72, 1, 1.06, 1.12, 1.18, 1.22, 1.25 })[age];
    // what goes out soon tears off sooner
    const sooner = @intFromBool(how.glows_out > 0 and age > 1);
    const hollow = ([wheel_frames]f64{ 0, 0, 0.26, 0.45, 0.62, 0.76, 0.88 })[age + sooner];
    for (0..how.blades) |k| {
        const own = noise(k * 3 + how.seed, 4);
        const long = how.size * grown * (if (k % 2 == 0) 0.9 + 0.2 * own else 0.5 + 0.2 * own);
        const root = float(k) * 360 / float(how.blades) + 24 * own + how.way * now * 9;
        var stroke: Stroke = .{ .on = scratch, .floor = how.floor };
        var s: f64 = hollow;
        while (s <= 1) : (s += 0.5 / long) {
            const p = polar(.{ 0, 0 }, root + how.way * 62 * s * s, long * s);
            const wide = how.size * 0.36 * (1 - s) * (1 - now / 9) + 0.8;
            const tone = tier(s, &.{ 0.62 - now * 0.12, 0.85 });
            const cooled = how.ramp[@min(3, tone + age / 3)];
            stroke.goes_to(at[0] + p[0], at[1] + p[1] * how.squash, wide, cooled);
        }
    }
    scratch.lay(pen, if (age < 2 or how.glows_out > 0) how.ramp[3] else .ink, how.floor);
}

/// what a bite throws off: 1 chips that burn out, 2 and curled shavings, 3 and forks of light;
/// `ground`: where they lie
pub const Chips = struct { level: usize, aim: f64, seed: usize, ground: f64 };

pub const chip_frames = 18;

pub fn chips(pen: anytype, at: [2]f64, age: usize, how: Chips) void {
    cyborg_ink.sparks(pen, at, age, how.seed, .{
        .ground = how.ground,
        .n = if (how.level == 0) 5 else 3,
        .aim = how.aim,
        .fan = 34,
        .speed = 6,
        .life = 10,
        .colors = &amber,
    });
    if (how.level >= 1) shavings(pen, at, age, 2 + how.level, how);
    if (how.level >= 2) forks(pen, at, age, 2, how.aim, how.seed);
}

/// curls cut off by the thread: small hooks that turn as they fall and lie a while
fn shavings(pen: anytype, at: [2]f64, age: usize, n: usize, how: Chips) void {
    for (0..n) |k| {
        const own = noise(k * 5 + how.seed, 8);
        const go = polar(.{ 0, 0 }, how.aim + (own - 0.5) * 90, 1.4 + 1.2 * own);
        const now = float(age);
        if (now > 11 + 5 * own) continue;
        const y = @min(how.ground, at[1] + (go[1] - 0.8) * now + 0.21 * now * now);
        const x = at[0] + go[0] * @min(now, 14);
        const turn = @floor(now / 2 + float(k)) * 90;
        const tone = tier(now, &.{ 3, 6, 11 });
        for (0..5) |s| {
            const p = polar(.{ x, y - 1 }, turn + float(s) * 48, 1.9);
            pen.put(p[0], @min(how.ground + 1, p[1]), rose[@min(3, tone + s / 3)]);
        }
    }
}

/// light that jumps: a broken line of three strokes, another way each second frame
pub fn forks(pen: anytype, at: [2]f64, age: usize, n: usize, aim: f64, seed: usize) void {
    if (age > 7) return;
    for (0..n) |k| {
        const own = seed * 11 + k * 7 + age / 2;
        var p = polar(at, aim + float(k) * 40 - 20, 3 + float(age));
        var way = aim + float(k) * 50 - 25;
        for (0..3) |s| {
            const turned: f64 = if (s % 2 == 0) 38 else -46;
            way += turned * (0.6 + 0.6 * noise(own, s));
            const q = polar(p, way, 3 + 4 * noise(own + s, 3));
            cyborg_ink.line(pen, p[0], p[1] + 1, q[0], q[1] + 1, &.{.navy});
            const light: Color = if (age < 3 or s == 0) .snow else .sky;
            cyborg_ink.line(pen, p[0], p[1], q[0], q[1], &.{light});
            p = q;
        }
    }
}

pub const Wake = struct {
    // where he left the ground and where he is, px; `aim` the way he flies
    from: [2]f64,
    head: [2]f64,
    level: usize,
    floor: f64,
};

const wake_life = 13;
const wake_long = 44;

/// he is the drill: one thread wound round the way he flew, eaten from its tail
pub fn wake(pen: anytype, scratch: *Scratch, how: Wake, age: usize, side: Side) void {
    if (age > wake_life) return;
    const off = [2]f64{ how.head[0] - how.from[0], how.head[1] - how.from[1] };
    // along the way he flies, whichever of the two it is
    const long = @max(@abs(off[0]), @abs(off[1]));
    const share = float(age) / wake_life;
    const tail = @max(long * share * share, long - wake_long);
    if (long < tail + 5) return;
    helix(scratch, .{
        .a = how.from,
        .b = how.head,
        .r0 = 9,
        .r1 = 6,
        .turns = long / 21,
        .phase = -float(age) * 0.7 - wake_phase,
        .open = 0.55,
        .from = tail / long,
        .thick = 3 - float(age) * 0.08,
        .ramp = threads[how.level],
        .floor = how.floor,
    }, side);
    scratch.lay(pen, .ink, how.floor);
}

// as the picked strip has it, from its frame 61 on
const wake_phase = 61 * 0.7;
