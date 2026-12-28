//! what the drill does to the ground: holes, walls of earth, the mound over him, the way he took

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const Scratch = @import("../Scratch.zig");
const cyborg_ink = @import("../ink.zig");
const fang_blade = @import("../fangs/fang_blade.zig");
const drill_bit = @import("bit.zig");
const thread = @import("thread.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;
const polar = cyborg_ink.polar;
const bar = cyborg_ink.bar;
const since = cyborg_ink.since;
const Side = thread.Side;

// under the grass line a px of edge is still seen
const below = 2;

/// a hole seen from above: a crumbled rim, a lit far wall, the dark
pub fn mouth(on: anytype, x: f64, ground: f64, wide: f64) void {
    if (wide < 1) return;
    const pen = cyborg_ink.in_light(on, &.{});
    cyborg_ink.oval(pen, x, ground + 1, wide + 2, wide * 0.28 + 1.6, .wine, 1);
    cyborg_ink.oval(pen, x, ground + 0.4, wide + 1, wide * 0.28 + 1, .orange, 1);
    cyborg_ink.oval(pen, x, ground + 1, wide, wide * 0.28 + 0.4, .rust, 1);
    cyborg_ink.oval(pen, x, ground + 1.6, wide - 0.6, wide * 0.26, .ink, 1);
}

/// a layer torn open: cells of about 3 px go, more with `torn` 0 to 1
const Torn = struct {
    on: *Scratch,
    torn: f64,

    pub fn put(self: Torn, x: f64, y: f64, color: Color) void {
        if (self.torn <= 0) return self.on.put(x, y, color);
        const column: usize = @intFromFloat(@max(0, half_even(x)));
        const row: usize = @intFromFloat(@max(0, half_even(y)));
        const seed = 5;
        if (noise((column + row / 2) / 3 + seed * 7, (row + column / 3) / 2 + seed) < self.torn)
            return;
        self.on.put(x, y, color);
    }
};

fn half_even(value: f64) f64 {
    const down = @floor(value);
    if (value - down != 0.5) return @round(value);
    return 2 * @round(down / 2 + 0.25);
}

const soil_frames = 13;

/// `whole`: all its spikes, and it falls apart into cells as it drops (each a sprite of its own)
const Soil = struct { age: usize, size: f64, whole: bool, grass: bool };

const strip_tones: [2][]const Color = .{ &cyborg_ink.soil, &.{ .rust, .wine } };

// a tone a spike but on the walls before him: a second one costs a sprite a row
fn tones_of(side: Side) [2][]const Color {
    if (side == .front) return .{ &.{ .orange, .rust }, &.{ .rust, .wine } };
    return .{ &.{.rust}, &.{.wine} };
}

/// loose soil: unequal walls of earth that hang and drop
fn soil(pen: anytype, scratch: *Scratch, at: [2]f64, how: Soil, side: Side) void {
    const age = how.age;
    const size = how.size;
    if (age < soil_frames) {
        const columns: []const [3]f64 = switch (side) {
            .behind => &.{ .{ -8, -24, 34 }, .{ 7, 16, 40 }, .{ 0, -3, 46 } },
            .front => &.{ .{ -9, -30, 20 }, .{ 9, 32, 23 }, .{ -3, -12, 13 } },
        };
        const now = float(age);
        const rise = ease.out(.quart, (now + 1) / 5);
        const sink = @max(0, now - 5) / 8;
        const torn = if (how.whole and age > 4) float(age - 4) * 0.1 else -1;
        const on: Torn = .{ .on = scratch, .torn = torn };
        const fewer: usize = if (size < 0.5 or side == .behind) 1 else 2;
        const spikes = if (how.whole) 3 else fewer;
        for (columns, 0..) |column, k| {
            const root = [2]f64{ at[0] + column[0] * size, at[1] + 1 };
            const long = size * column[2] * rise * (1 - sink * sink);
            const end = polar(root, -90 + column[1], long);
            const wide = 10 * size * (1 - sink * 0.6);
            const tones = if (how.whole) strip_tones[k % 2] else tones_of(side)[k % 2];
            bar(on, root, end, wide, 0.8, tones);
            for ([3]f64{ 0.45, 0.62, 0.8 }, 0..) |part, n| {
                // the tallest one behind him is all but hidden
                if (n >= spikes or !how.whole and side == .behind and k == 2) break;
                const way: f64 = if (n % 2 == 0) 1 else -1;
                const from = cyborg_ink.mix(root, end, part - 0.25);
                const aim = -90 + column[1] + way * 38;
                const point = polar(cyborg_ink.mix(root, end, part), aim, 6 * size);
                const own = if (how.whole) tones else tones[0..1];
                bar(on, from, point, wide * 0.45, 0.8, own);
            }
        }
        if (!how.whole) clumps(scratch);
        // a small one is all edge: in ink it would be a black stump
        const edge: Color = if (how.whole or size >= 0.5) .ink else .wine;
        scratch.lay(cyborg_ink.in_light(pen, &.{}), edge, at[1] + below);
    }
    if (side == .behind) return;
    const count: usize = @intFromFloat(4 + @as(f64, if (how.whole) 12 else 6) * size);
    cyborg_ink.clods(pen, .{ at[0], at[1] - 4 }, age, 50, .{
        .ground = at[1],
        .n = count,
        .up = 2.6 + 2.4 * size,
        .out = 2.6 * size,
        .grass = how.grass,
        .rest = 16,
    });
    clouds(pen, at, age, 3.4 * @sqrt(size), if (how.whole) 4 else 3);
}

/// grain runs together into lumps, the shape stays: each px takes the tone most of those round it
/// have, then no tone stands alone in its row
fn clumps(scratch: *Scratch) void {
    const w, const h = scratch.size;
    for (0..h) |y| {
        const span = scratch.spans[y];
        if (span.from > span.to) continue;
        const line = &scratch.px[y];
        for (span.from..span.to + 1) |x| {
            const own = line[x];
            if (own == 0) continue;
            var counts: [16]u8 = @splat(0);
            counts[own] = 1;
            var most = own;
            for (y -| 1..@min(y + 2, h)) |near| {
                if (scratch.spans[near].from > scratch.spans[near].to) continue;
                for (scratch.px[near][x -| 1..@min(x + 2, w)]) |tone| {
                    counts[tone] += 2;
                    if (tone != 0 and counts[tone] > counts[most]) most = tone;
                }
            }
            line[x] = most;
        }
        for (span.from + 1..@max(span.from + 1, span.to)) |x| {
            if (line[x] == 0 or line[x - 1] == 0 or line[x + 1] == 0) continue;
            if (line[x] != line[x - 1] and line[x] != line[x + 1]) line[x] = line[x - 1];
        }
    }
}

pub fn dust(pen: anytype, at: [2]f64, age: usize, r: f64) void {
    clouds(pen, at, age, r, 4);
}

fn clouds(pen: anytype, at: [2]f64, age: usize, r: f64, n: usize) void {
    if (age <= 2) return;
    for (0..n) |k| {
        const way: f64 = if (k % 2 == 0) 1 else -1;
        const far = 9 + 13 * ease.out(.cubic, float(age) / 18) + 4 * float(k / 2);
        const x = at[0] + way * far * r / 3.4;
        cyborg_ink.puff(pen, x, at[1] - 2, r, age - 2 + k, 22, k, at[1] + 1);
    }
}

pub const dug_frames = 41;

/// the hole he went in by, then it falls shut
pub fn hole(pen: anytype, at: [2]f64, age: usize) void {
    const shuts = @max(0, float(age) - 26) / 14;
    mouth(pen, at[0], at[1], 8 * @min(1, float(age + 1) / 4) * (1 - shuts));
}

/// `back`: where to, degrees
pub const Thrown = struct { age: usize, level: usize, back: f64, grass: bool = true };

/// the earth and the chips the bit throws back out of it
pub fn thrown_back(pen: anytype, at: [2]f64, how: Thrown) void {
    const back = how.back;
    for (0..3) |k| if (since(how.age, k * 3)) |born| {
        cyborg_ink.clods(pen, .{ at[0] + 3 * lean(back), at[1] }, born, k * 7, .{
            .ground = at[1],
            .n = 6,
            .up = 3.4,
            .out = 1.2,
            .lean = 1.2 * lean(back),
            .grass = how.grass,
        });
        thread.chips(pen, .{ at[0], at[1] - 3 }, born, .{
            .level = how.level,
            .aim = back,
            .seed = k * 11,
            .ground = at[1],
        });
    };
}

// the strips throw to the left at -120
fn lean(aim: f64) f64 {
    if (aim == -90) return 0;
    return if (aim < -90) -1 else 1;
}

const sod_frames = 40;

/// a spot of the way he took below, drawn in this order: the shade under its earth, the earth
/// thrown up to both sides, its side in the light, the dark groove between, the light in it
pub const Bed = enum { shade, rim, lit, groove, light };

// px to each side in the rows from two over a spot to two under it
const rim_halves = [5]f64{ 2, 3, 4, 4, 3 };
const lit_halves = [4]f64{ 2, 3, 3, 2 };
const groove_halves = [3]f64{ 2, 2, 2 };

/// what grows or lies on the ground he breaks open: the crest of what he throws up is of it
pub const Turf = struct {
    crest: [2]Color,
    // a blade or a grain on the thrown earth
    tuft: ?Color,

    pub const grass: Turf = .{ .crest = .{ .lime, .orange }, .tuft = .lime };
    pub const sand: Turf = .{ .crest = .{ .peach, .sand }, .tuft = null };
    pub const path: Turf = .{ .crest = .{ .peach, .orange }, .tuft = null };
};

const Sod = struct { age: f64, nth: usize, level: usize, turf: Turf = .grass };

/// it heals after a while, lump by lump; `nth` its place on the way
pub fn sod(pen: anytype, at: [2]f64, how: Sod, part: Bed) void {
    const age = how.age;
    const nth = how.nth;
    if (age > sod_frames) return;
    if (noise(nth / lump, 5) * 26 < age - 14) return;
    const x = @round(at[0]);
    const y = @round(at[1]) - 1;
    const own = noise(nth, 7);
    const earth = cyborg_ink.in_light(pen, &.{});
    switch (part) {
        .shade => across(earth, x, y + 3, rim_halves[4], .wine),
        .rim => {
            for (rim_halves, 0..) |half, down|
                crumbled(earth, x, y - 2 + float(down), half, .rust);
            if (own > 0.86) across(earth, x + 6, y, 0, .rust);
        },
        .lit => {
            for (lit_halves, 0..) |half, down|
                crumbled(earth, x - 1, y - 2 + float(down), half, .orange);
            if (how.turf.tuft) |tuft| if (own < 0.12) across(earth, x - 5, y + 1, 0, tuft);
        },
        .groove => for (groove_halves, 0..) |half, down|
            crumbled(earth, x, y + float(down), half, .wine),
        .light => {
            const lasts = 3 + 2 * float(how.level);
            if (age >= lasts) return;
            const ramp = thread.threads[how.level];
            const tone = ramp[thread.tier(age, &.{ 2, lasts - 2 })];
            for (0..3) |down| across(pen, x + 0.5, y + float(down), 0.5, tone);
        },
    }
}

// spots that heal together
const lump = 5;

fn across(pen: anytype, x: f64, y: f64, half: f64, tone: Color) void {
    var dx = -half;
    while (dx <= half) : (dx += 1) pen.put(x + dx, y, tone);
}

// the same with ends as the ground lies there: along the screen the furrow is no pole
fn crumbled(pen: anytype, x: f64, y: f64, half: f64, tone: Color) void {
    var dx = -half - crumb(y, 11);
    const to = half + crumb(y, 12);
    while (dx <= to) : (dx += 1) pen.put(x + dx, y, tone);
}

// px a row of ground is wider by, or slid in
fn crumb(y: f64, seed: usize) f64 {
    const row: usize = @intFromFloat(@max(0, y) / crumb_rows);
    const share = noise(row, seed);
    if (share < 0.35) return -1;
    return if (share > 0.65) 1 else 0;
}

const crumb_rows = 4;

const Mound = struct {
    // frames he is below
    t: usize,
    level: usize,
    // degrees the bit is off upright toward where he goes
    leans: f64 = 0,
    // where the earth it throws lies down
    ground: f64,
    turf: Turf = .grass,
};

/// the earth over him, and the lit bit that cuts through it like a fin
pub fn mound(pen: anytype, scratch: *Scratch, middle: [2]f64, how: Mound) void {
    const t = how.t;
    // whole columns, or every second one stays empty
    const at = [2]f64{ @round(middle[0]), @round(middle[1]) };
    const y = at[1] + 1;
    const floor = at[1] + 7;
    var dx: f64 = -11;
    while (dx <= 11) : (dx += 1) {
        const n: usize = @intFromFloat(@max(0, at[0] + dx));
        const high = @round(7.5 * (1 - dx * dx / 122) + 1.6 * (noise(n / 3, t / 3) - 0.5));
        var h: f64 = -1;
        while (h <= high) : (h += 1) {
            const crest = h > high - 1.5;
            const grass = how.turf.crest[@intFromBool(noise(n / 2, 9) <= 0.4)];
            const earthen: Color = if (h > 2) .rust else .wine;
            scratch.put(at[0] + dx, y - h, if (crest) grass else earthen);
        }
    }
    scratch.lay(cyborg_ink.in_light(pen, &.{}), .ink, floor);
    const ramp = thread.threads[how.level];
    const swing = 1.5 * trig.sin(float(t) * 1.3);
    // of the light in its foot the crest leaves the tops
    for ([_]f64{ -5, 0, 5 }) |crack| {
        const top = [2]f64{ at[0] + crack * 0.5, y - 7 };
        const foot = [2]f64{ at[0] + crack + swing, y - 1 };
        bar(scratch, top, foot, 1, 1, &.{ramp[t / 2 % 2]});
    }
    drill_bit.draw(pen, scratch, .{ at[0], y - 4 }, .{
        .level = how.level,
        .aim = -90 + swing * 5 + how.leans,
        .turn = float(t) * 1.1,
        .out = 0.62,
        .heat = 1,
        .floor = y - 7,
    });
    thread.chips(pen, .{ at[0] - 2, y - 8 }, t % 6, .{
        .level = how.level,
        .aim = -110,
        .seed = t / 6,
        .ground = how.ground,
    });
    cyborg_ink.clods(pen, .{ at[0], @min(how.ground, y - 4) }, t % 7, t / 7, .{
        .ground = how.ground,
        .n = 5,
        .up = 2.4,
        .out = 1.6,
        .rest = 2,
    });
}

pub const Burst = struct {
    age: usize,
    level: usize,
    // 1 the leap's, less a hop's
    size: f64,
    // the frame he is down again in
    lands: usize,
    // all of the strip; else what a frame of the game has the sprites for
    whole: bool = false,
    // it stands in grass: blades fly with the earth
    grass: bool = true,
};

pub const burst_frames = 60;

/// how far it reaches to each side
pub fn burst_px(level: usize, size: f64) f64 {
    return (26 + 7 * float(level)) * size;
}

/// the hole he comes out of, the turning light round it, at level 2 and 3 the ground beside it
pub fn opened(pen: anytype, scratch: *Scratch, at: [2]f64, how: Burst) void {
    const now = float(how.age);
    mouth(pen, at[0], at[1], 11 * how.size * (1 - @max(0, now - 18) / 12));
    thread.pinwheel(pen, scratch, .{ at[0], at[1] - 4 }, how.age, .{
        .size = burst_px(how.level, how.size),
        .ramp = thread.threads[how.level],
        .blades = if (how.whole) 9 else 7,
        .squash = 0.5,
        // the strip ends there, the game's grass does not
        .floor = at[1] + @as(f64, if (how.whole) 7 else 24),
        .glows_out = if (how.whole) 0 else 4,
    });
    if (how.level == 0 or how.size != 1) return;
    const born = since(how.age, 2) orelse return;
    for ([_]f64{ -27, 27 }) |off|
        soil(pen, scratch, .{ at[0] + off, at[1] }, .{
            .age = born,
            .size = 0.42,
            .whole = how.whole,
            .grass = how.grass,
        }, .behind);
}

/// walls of earth, and the thread that carries him up stands in them
pub fn burst(pen: anytype, scratch: *Scratch, at: [2]f64, how: Burst, side: Side) void {
    const now = float(how.age);
    const size = how.size;
    soil(pen, scratch, at, .{
        .age = how.age,
        .size = 0.8 * size,
        .whole = how.whole,
        .grass = how.grass,
    }, side);
    // before him one thread: he has to be seen
    const most: usize = if (how.whole) 3 else 2;
    const seen = if (side == .front) 1 else @min(how.level + 1, most);
    if (how.age < 16) for (0..seen) |k| thread.helix(scratch, .{
        .a = at,
        .b = .{ at[0], at[1] - 52 * size - 4 },
        .r0 = (15 + 2 * float(how.level)) * size,
        .r1 = 7 * size,
        .turns = 2.2 * size + 0.6,
        .phase = -now * 0.75 + float(k) * std.math.tau / float(how.level + 1),
        .from = std.math.clamp((now - 1) / 7, 0, 1),
        .to = @min(1, (now + 1) / 3),
        .thick = 2.4,
        .ramp = thread.threads[how.level - k],
        .floor = at[1] + 1,
    }, side);
    scratch.lay(pen, .ink, at[1] + 7);
    if (side == .behind) return;
    for (0..3) |k| if (how.whole or k != 1) thread.chips(pen, .{ at[0], at[1] - 12 }, how.age, .{
        // light jumps and curls fly to one side of him, else they only hide him
        .level = if (how.whole or k == 0) how.level else 0,
        .aim = -150 + 60 * float(k),
        .seed = k * 31,
        .ground = at[1],
    });
    if (since(how.age, how.lands)) |land|
        cyborg_ink.clods(pen, .{ at[0] + 5, at[1] }, land, 90, .{
            .ground = at[1],
            .n = 6,
            .up = 1.8,
        });
}

const scorched = 44;

/// a px of the grass he flew over, `far` px from where he left it: pressed, scorched, it cools;
/// `along` the px of the world there
pub fn furrow(pen: anytype, at: [2]f64, far: f64, along: usize, age: usize, how: Furrow) void {
    if (age > scorched) return;
    const own = noise(along / 3, 6);
    if (own * 44 < float(age) - 14) return;
    const cool = float(age) - far / 8;
    const ramp = thread.threads[how.level];
    const grass = cyborg_ink.in_light(pen, &.{});
    // beside a line that runs up the screen lies the px to its right
    const beside: [2]f64 = if (how.upright) .{ at[0] + 1, at[1] } else .{ at[0], at[1] + 1 };
    const over: [2]f64 = if (how.upright) .{ at[0] - 1, at[1] } else .{ at[0], at[1] - 1 };
    if (cool < 9) {
        pen.put(at[0], at[1], ramp[thread.tier(cool, &.{5})]);
    } else grass.put(at[0], at[1], if (own > 0.75 and cool > 9) .rust else .wine);
    if (own > 0.4) grass.put(beside[0], beside[1], .wine);
    if (how.grass and own > 0.8) grass.put(over[0], over[1], .lime);
}

pub const Furrow = struct { level: usize, upright: bool = false, grass: bool = true };

const blade_high = fang_blade.powers(0.8);
const blade_px = 16;
// steps from its tail on it is no less than this broad: it stands in the ground, no line
const blade_least = 8;
const least_after = 5;

/// how far it opens off the way for each px of its breadth: it stands up where the way lies
/// across, up or down the screen it leans over to the side
pub fn leans_out(way: [2]f64) [2]f64 {
    return .{ 0.85 * way[1], -(1 - 0.5 * @abs(way[1])) };
}

/// a line across the blade of light that runs the way he drew: `behind` steps after its head of
/// the `long` it is, `out` as leans_out says
pub fn blade(on: anytype, at: [2]f64, behind: f64, long: f64, out: [2]f64) void {
    const part = behind / long;
    const grown = @min(1, behind / 2.4 + 0.15);
    const least = blade_least * @min(1, (long - behind) / least_after);
    const high = grown * @max(least, blade_px * fang_blade.powered(&blade_high, 1 - part));
    var h: f64 = 0;
    while (h <= high) : (h += 0.5) {
        const up = h / @max(1, high);
        const tone = if (behind < 0.5) 0 else 2 - thread.tier(up, &.{ 0.35, 0.82 });
        on.put(at[0] + out[0] * h, at[1] + out[1] * h, thread.frost[tone]);
    }
}

test "blade: whatever way it runs it is no less than 8 px broad across it, but at its two ends" {
    const t = std.testing;
    const Tally = struct {
        low: [2]f64 = .{ 1000, 1000 },
        high: [2]f64 = .{ -1000, -1000 },
        pub fn put(tally: *@This(), x: f64, y: f64, _: Color) void {
            tally.low = .{ @min(tally.low[0], x), @min(tally.low[1], y) };
            tally.high = .{ @max(tally.high[0], x), @max(tally.high[1], y) };
        }
    };
    const long = 20;
    const ways = [_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 }, .{ 0.7, 0.7 } };
    for (ways) |way| {
        for (0..long) |k| {
            var tally: Tally = .{};
            blade(&tally, .{ 0, 0 }, float(k), long, leans_out(way));
            const size = [2]f64{ tally.high[0] - tally.low[0], tally.high[1] - tally.low[1] };
            const broad = @abs(size[0] * way[1]) + @abs(size[1] * way[0]);
            if (k >= 3 and k <= long - least_after) try t.expect(broad >= 6.5);
            // a crescent: broadest behind its head, thin where it ends
            if (k == 3) try t.expect(broad > 9);
            if (k == long - 1) try t.expect(broad < 4);
        }
    }
}

test "sod: a furrow up the screen has no straight side and no gap" {
    const t = @import("std").testing;
    const Sides = struct {
        left: [64]f64 = @splat(1000),
        pub fn put(sides: *@This(), x: f64, y: f64, _: Color) void {
            const row: usize = @intFromFloat(y);
            sides.left[row] = @min(sides.left[row], x);
        }
    };
    var sides: Sides = .{};
    for (4..28) |k| for ([_]Bed{ .rim, .lit, .groove }) |bed|
        sod(&sides, .{ 20, float(k * 2) }, .{ .age = 0, .nth = k, .level = 1 }, bed);
    var turns: usize = 0;
    for (sides.left[10..50], sides.left[11..51]) |here, next| {
        try t.expect(here < 20);
        turns += @intFromBool(here != next);
    }
    try t.expect(turns > 8);
}
