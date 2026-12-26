//! his pike, two tined fork and trident at any angle and length, the powers' fires on their points

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const Ray = @import("../gun/piece/Ray.zig");
const tongue = @import("../gun/piece/tongue.zig");
const PoleFires = @import("PoleFires.zig");
const canvas = @import("canvas.zig");
const flakes = @import("flakes.zig");
const letters = @import("letters.zig");
const pens = @import("pens.zig");
const pole_metal = @import("fire_pole/pole_metal.zig");
const creeper = @import("fire_pole/creeper.zig");
const Color = palette.Color;

/// under this length it looks at us: its points in a row under his fist
pub const end_on = 0.4;
const fist_to_points = 3;

const ends = [3][]const []const u8{
    &.{ "..yy..", ".yWWy.", "yWWWWb", ".yWWb.", "..bb.." },
    &.{
        "..s..........o.",
        ".ss...yy....rr.",
        "yWy..yWWb..yWy.",
        "yWb..yWWb..yWb.",
        ".bbybbWWbbybb..",
        "......bb.......",
    },
    &.{
        "..s............o..",
        ".sss...sWs....rrr.",
        "sWWo..sWWWo..sWWo.",
        "sWWo..sWWWo..sWWo.",
        ".sWo...WWo...sWo..",
        "..ossooWWoosooo...",
        ".......oo.........",
    },
};

/// hand, degrees, long and left as player/form/pirate.zig gives them for a frame of his
pub const Grip = struct {
    level: u2,
    /// the hand it is in, world px
    hand: [2]f64,
    /// 0 right, 90 down the screen
    degrees: f64,
    /// how much of its shaft shows: fork and fist stay whole
    long: f64 = 1,
    /// his body is the mirrored one
    left: bool = false,
    /// strip frames, any count
    t: u32 = 0,
    /// how high each power's fire burns, `PoleFires.high`
    fires: [3]f64 = @splat(0),
    /// level 2: how far the wind of his way bends the wet rope's ends, his plaits' px
    sway: f64 = 0,
    /// level 3: its eye is open but for a blink
    awake: bool = true,
    /// the world's line he stands on: level 3's arm goes no deeper; null: it is not cut
    soles: ?f64 = null,

    fn span(pole: Grip) pole_metal.Span {
        const own = pole_metal.spans[pole.level - 1];
        if (pole.long == 1) return own;
        return .{
            .ahead = @max(12, number.half_even(own.ahead * pole.long)),
            .behind = @max(4, number.half_even(own.behind * pole.long)),
        };
    }

    // as if he faced right; mirrored about his hand where he does not
    fn way(pole: Grip) [2]f64 {
        const own = if (pole.left) 180 - pole.degrees else pole.degrees;
        const aim = std.math.degreesToRadians(own);
        return .{ trig.cos(aim), trig.sin(aim) };
    }

    // level 3's arm goes no deeper
    fn floor(pole: Grip) f64 {
        const soles = pole.soles orelse return std.math.inf(f64);
        return number.half_even(soles) + 1;
    }

    fn fist(pole: Grip) [2]f64 {
        return .{ number.half_even(pole.hand[0]), number.half_even(pole.hand[1]) };
    }
};

/// `past` px over the middle point's root, `v` px to its side: where its fires, flakes, spit leave
pub fn point(pole: Grip, past: f64, v: f64) [2]f64 {
    const at = pole.fist();
    if (pole.long < end_on) return .{ at[0] + v, at[1] + fist_to_points * 2 };
    const place = pole_metal.along(pole.way(), .{ 0, 0 }, pole.span().ahead + past, v);
    return .{ at[0] + if (pole.left) -place[0] else place[0], at[1] + place[1] };
}

/// lit by the hour, all but its fires and its eye
pub fn draw(on: anytype, pole: Grip) void {
    const at = pole.fist();
    const pen = pens.mirrored(on, at[0], pole.left);
    const light = pen.in_light(&.{});
    if (pole.long < end_on) return pointed(light, pole.level, at);
    const way = pole.way();
    const span = pole.span();
    // the pike's one fire: its ink lies under the wood, the flame over it
    if (pole.level == 1) burn_one(pen, pole, at, way, span, true);
    var arm: creeper.Px = undefined;
    if (pole.level == 3) {
        arm.wind(at, way, span.ahead, pole.t);
        arm.lay(light, true, pole.floor());
    }
    shaft(light, pole, at, way, span);
    switch (pole.level) {
        1 => burn_one(pen, pole, at, way, span, false),
        2 => burn(pen, pole, at, way, span),
        else => {
            arm.lay(light, false, pole.floor());
            const eye = pole_metal.along(way, at, span.ahead - 8, 0);
            creeper.eye(pen, eye, pole.awake and pole.t % creeper.blinks > 4);
            burn(pen, pole, at, way, span);
        },
    }
}

fn shaft(light: anytype, pole: Grip, at: [2]f64, way: [2]f64, span: pole_metal.Span) void {
    var own: canvas.Of(128, 84) = undefined;
    own.begin_round(at);
    const pen = own.pen(at);
    var ray: Ray = .init(way, -span.behind, span.ahead + 8, 12);
    while (ray.next()) |px| {
        const color = pole_metal.at(pole.level, span, px.along, px.across) orelse continue;
        pen.put(px.x, px.y, color);
    }
    own.lay(light, .{ .ink = true });
    if (pole.level == 2) rope(light, pole, at, way);
}

// wet, two ends of it, they swing and drip
fn rope(light: anytype, pole: Grip, at: [2]f64, way: [2]f64) void {
    for ([2]f64{ 6, 11 }, [2]usize{ 7, 5 }, 0..) |u, length, j| {
        const tied = pole_metal.along(way, at, u, 1.5);
        const swing = cyborg_ink.float(pole.t) * 0.13 + cyborg_ink.float(j) * 2;
        for (0..length) |row| {
            const i = cyborg_ink.float(row);
            const x = tied[0] + trig.sin(swing - i * 0.3) * i * 0.3 - pole.sway * i * 0.16;
            const color: Color = if (row % 2 == 1) .sand else .rust;
            light.put(number.half_even(x), number.half_even(tied[1] + 1 + i), color);
        }
    }
}

// a fire a point; the outer two smoulder without a blow, the trident's middle one too
fn burn(pen: anytype, pole: Grip, at: [2]f64, way: [2]f64, span: pole_metal.Span) void {
    const level = cyborg_ink.float(pole.level);
    const aside: f64 = if (pole.level == 3) 7.4 else 5.2;
    const past = if (pole.level == 3) [2]f64{ 3, 8 } else [2]f64{ 2, 5 };
    const roots = [3][2]f64{ .{ past[0], -aside }, .{ past[0], aside }, .{ past[1], 0 } };
    for (roots, pole.fires, &PoleFires.colors, 0..) |root, lit, *colors, k| {
        const outer: f64 = if (k < 2) 3 else 0;
        const low = if (pole.level == 3) 3.6 else outer;
        const high = lit * (5 + 2.4 * level) + low;
        if (high <= 1) continue;
        const place = pole_metal.along(way, at, span.ahead + root[0], root[1]);
        const beat = cyborg_ink.float(pole.t) * 0.6 + cyborg_ink.float(k) * 2;
        tongue.draw(pen, .{ place[0], number.half_even(place[1]) + 1 }, .{
            .high = high + 1.2 * trig.sin(beat),
            .wide = 1.2 + lit * (0.3 + 0.22 * level),
            .seed = @intCast(k * 7),
            .colors = colors,
        }, @intCast(pole.t / 2));
    }
}

// the pike's: the powers' fires on top of each other, higher with each
fn burn_one(
    pen: anytype,
    pole: Grip,
    at: [2]f64,
    way: [2]f64,
    span: pole_metal.Span,
    under: bool,
) void {
    const all = pole.fires[0] + pole.fires[1] + pole.fires[2];
    const high = 3.6 + 3.2 * all;
    const place = pole_metal.along(way, at, span.ahead - 10, 7);
    const root = [2]f64{ number.half_even(place[0]), number.half_even(place[1]) };
    var stack: Stack(@TypeOf(pen)) = .{ .pen = pen, .root = root[1], .per_px = 1 / high };
    for ([3]PoleFires.Power{ .arm, .ship, .ball }) |power| {
        if (pole.fires[@backingInt(power)] <= 0.3) continue;
        stack.powers[stack.count] = power;
        stack.count += 1;
    }
    const flame: tongue.Flame = .{
        .high = high + trig.sin(cyborg_ink.float(pole.t) * 0.7),
        .wide = 1.4 + 0.3 * all,
        .seed = 3,
        .colors = &PoleFires.plain,
    };
    const time: i32 = @intCast(pole.t / 2);
    if (under) return tongue.draw(stack, root, flame, time);
    tongue.draw(pens.inkless(stack), root, flame, time);
}

// a flame in the colors of the powers that are lit, by its height
fn Stack(comptime Pen: type) type {
    return struct {
        pen: Pen,
        root: f64,
        per_px: f64,
        powers: [3]PoleFires.Power = undefined,
        count: usize = 0,

        pub fn put(self: @This(), x: f64, y: f64, color: Color) void {
            if (self.count == 0 or color == .ink) return self.pen.put(x, y, color);
            const up = (self.root - y) * self.per_px * cyborg_ink.float(self.count);
            const story: usize = @min(self.count - 1, @as(usize, @intFromFloat(@max(0, up))));
            const lane = std.mem.findScalar(Color, &PoleFires.plain, color).?;
            self.pen.put(x, y, PoleFires.colors[@backingInt(self.powers[story])][lane]);
        }
    };
}

fn pointed(light: anytype, level: u2, at: [2]f64) void {
    const rows = ends[level - 1];
    const left = at[0] - cyborg_ink.float(rows[0].len / 2);
    const top = at[1] + fist_to_points;
    var own: canvas.Of(64, 12) = undefined;
    own.begin(.{ -2, -2 });
    letters.stamp(own.pen(.{ 0, 0 }), rows, .{ 0, 0 });
    own.lay(light, .{ .at = .{ left, top }, .ink = true });
}

/// strip frames between two flakes off its points, and how long one flies, by level - 1
pub const flake_every = [3]u32{ 12, 9, 7 };
pub const flake_life = [3]u32{ 25, 30, 35 };

/// a flake: the power it is of, its place on the field and its height as it leaves
pub const Flake = struct { level: u2, power: PoleFires.Power, at: [2]f64, up: f64, drift: f64 = 0 };

/// what leaves the points at strip frame `t`; `head` is point(pole, -2, 0), `speed` his px a frame
pub fn flake_at(level: u2, t: u32, head: [2]f64, soles: f64, speed: f64) Flake {
    const turn = t / 7 % 3;
    const power: PoleFires.Power = switch (level) {
        1 => .ship,
        2 => if (turn == 1) .ship else .ball,
        else => @fromBackingInt(@as(u2, @intCast(turn))),
    };
    return .{
        .level = level,
        .power = power,
        .at = .{ head[0], soles + 1 },
        .up = soles - head[1] + 3,
        .drift = -speed * 0.3,
    };
}

/// one flake, it rises, sways, cools
pub fn flake(pen: anytype, how: Flake, age: u32, seed: u32) void {
    if (age >= flake_life[how.level - 1]) return;
    var rolls: number.Rolls = .init(seed);
    const wide = (1.5 * (cyborg_ink.float(how.level) - 1) + 1) * 1.4;
    const at: [2]f64 = .{ how.at[0] + rolls.between(-wide, wide), how.at[1] };
    const drift = how.drift + rolls.between(-0.3, 0.1);
    flakes.draw(pen, .{
        .at = at,
        .up = how.up,
        .drift = drift,
        .rise = rolls.between(0.35, 0.75),
        .phase = rolls.unit() * 6,
        .sway = 0.4,
        .life = flake_life[how.level - 1],
        .colors = if (how.level == 1)
            &PoleFires.plain
        else
            &PoleFires.colors[@backingInt(how.power)],
    }, 0.98, age);
}

test "pole: every level keeps the px compared with the picked strips' own drawing" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (1..4) |level| for (0..60) |i| {
        const own = cyborg_ink.float(i);
        var pole: Grip = .{
            .level = @intCast(level),
            .hand = .{ 9, -14 },
            .degrees = own * 11 - 250,
            .left = i % 3 == 0,
            .t = @intCast(i * 5),
            .fires = .{ own * 0.022, 1 - own * 0.016, if (i % 4 == 0) 1 else 0.2 },
            .sway = own * 0.05 - 1.5,
            .soles = if (i % 2 == 0) 0 else null,
        };
        draw(pen, pole);
        pole.long = 0.3 + own * 0.012;
        draw(pen, pole);
        flake(pen, flake_at(pole.level, pole.t, point(pole, -2, 0), 0, 1), @intCast(i % 40), 5);
    };
    try t.expectEqual(@as(u64, 8442096742968463816), sum);
}

test "pole: left is right mirrored, looking at us its point is under the fist" {
    const t = std.testing;
    for (1..4) |level| {
        var pole: Grip = .{ .level = @intCast(level), .hand = .{ 10, 50 }, .degrees = 20 };
        const right = point(pole, 0, 0);
        pole.hand[0] = -10;
        pole.degrees = 160;
        pole.left = true;
        const left = point(pole, 0, 0);
        try t.expectApproxEqAbs(-right[0], left[0], 1e-9);
        try t.expectApproxEqAbs(right[1], left[1], 1e-9);
        pole.long = 0.3;
        try t.expectEqual([2]f64{ -10, 56 }, point(pole, 0, 0));
    }
}
