//! small things thrown from one place: sparks, steel, earth, water, weed, each out of its age

const std = @import("std");
const palette = @import("palette");
const Rng = @import("engine:Rng.zig");
const trig = @import("engine:trig.zig");
const number = @import("../../../../base/number.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const scraps_shape = @import("../../flag/Scraps/shape.zig");
const Color = palette.Color;

/// water flies as long drops, spray as specks; weed is the sea's own green, turf the ground's
pub const Kind = enum {
    spark,
    ember,
    goo,
    steel,
    dirt,
    turf,
    rust,
    water,
    spray,
    weed,
    silk,

    fn is_of_earth(kind: Kind) bool {
        return switch (kind) {
            .dirt, .turf => true,
            .spark, .ember, .goo, .steel, .rust, .water, .spray, .weed, .silk => false,
        };
    }
};

/// `count` of them round `look`, all from `up` over the place
pub const Throw = struct {
    kind: Kind,
    count: u32,
    power: f64,
    // the way they go, a unit vector; how many degrees wide they spread round it
    look: [2]f64 = .{ 1, 0 },
    fan: f64 = 360,
    up: f64 = 1,
    lift: f64,
    life: f64,
    // frames it lies where it fell, 0: gone as it lands
    rest: u32 = 0,
    // px what flies long is long at most
    long: f64 = 5,
};

/// which of them: what lies on the ground, what flies, or of that only what is up or down the field
/// of a line, a man's feet
pub const Which = union(enum) { lying, flying, behind: f64, before: f64 };

/// what flies is drawn over what stands this far down the field of it
pub const nearer = 5;

const gravity = 0.22;
const bounces_from = -1.2;
const chip = [_][2]i8{ .{ 0, 0 }, .{ 1, 0 }, .{ 0, 1 }, .{ 1, 1 } };
const leaf = [_][2]i8{ .{ 0, 0 }, .{ 1, 0 }, .{ 1, 1 }, .{ 2, 1 } };
const splinter = [_][2]i8{ .{ 0, 0 }, .{ 1, 0 }, .{ 2, 0 }, .{ 1, 1 } };
const quill = [_][2]i8{ .{ 0, 0 }, .{ 1, 0 }, .{ 2, -1 }, .{ 3, -1 }, .{ 1, 1 } };

const Make = struct {
    // from its throw to its end
    colors: []const Color,
    shape: []const [2]i8 = &chip,
    burns: bool = false,
    // drawn back along its flight, not in its shape, till it lies
    long: bool = false,
};

const makes: std.enums.EnumArray(Kind, Make) = .init(.{
    .spark = .{ .colors = &.{ .snow, .snow, .sand, .sand, .orange }, .burns = true, .long = true },
    .ember = .{
        .colors = &.{ .snow, .sand, .sand, .orange, .orange, .orange, .red },
        .burns = true,
        .long = true,
    },
    .goo = .{ .colors = &.{ .sand, .sand, .orange, .orange }, .burns = true, .long = true },
    .steel = .{ .colors = &.{ .snow, .snow, .sky, .blue }, .shape = &splinter },
    .dirt = .{ .colors = &.{ .rust, .rust, .rust, .wine } },
    .turf = .{ .colors = &.{ .lime, .green, .green, .green }, .shape = &leaf },
    .rust = .{ .colors = &.{ .orange, .rust, .rust, .wine } },
    .water = .{ .colors = &.{ .snow, .snow, .sky, .blue }, .long = true },
    .spray = .{ .colors = &.{ .snow, .snow, .sky, .blue } },
    .weed = .{ .colors = &.{ .green, .green, .navy, .navy }, .shape = &quill },
    .silk = .{ .colors = &.{ .red, .red, .red, .red, .wine }, .shape = &quill },
});

const Bit = struct {
    at: [2]f64,
    up: f64,
    speed: [2]f64,
    rise: f64,
    life: u32,
    phase: f64,
    lies: bool = false,

    /// where it is after `steps` frames, bounce by bounce; null: gone
    fn after(thrown: Bit, steps: u32, rest: u32) ?Bit {
        var bit = thrown;
        var past: u32 = 0;
        while (true) {
            const lands = bit.air();
            if (past + lands > steps) {
                if (steps >= bit.life) return null;
                bit.fly(steps - past);
                return bit;
            }
            past += lands;
            if (past > bit.life) return null;
            bit.fly(lands);
            bit.up = 0;
            if (bit.rise >= bounces_from) {
                bit.lies = true;
                bit.life = past + rest;
                return if (steps < bit.life) bit else null;
            }
            if (past == bit.life) return null;
            bit.rise *= -0.35;
            for (&bit.speed) |*speed| speed.* *= 0.6;
        }
    }

    // the frames till it is down
    fn air(bit: *const Bit) u32 {
        const half = bit.rise + gravity / 2.0;
        const root = @sqrt(half * half + 2 * gravity * bit.up);
        return @intFromFloat(@max(1, @ceil((half + root) * (1.0 / gravity))));
    }

    fn fly(bit: *Bit, steps: u32) void {
        const n: f64 = @floatFromInt(steps);
        for (&bit.at, bit.speed) |*at, speed| at.* += speed * n;
        bit.up += n * (bit.rise - gravity * 0.5 * (n - 1));
        bit.rise -= gravity * n;
    }
};

/// a seed of its own for part `index` of what is drawn off `seed`
pub fn part_seed(seed: u32, index: u32) u32 {
    return Rng.hash(seed, index);
}

/// `steps`: frames since the throw, 1 on the frame it is thrown in
pub fn draw(on: anytype, at: [2]f64, how: Throw, which: Which, steps: u32, seed: u32) void {
    // more than its life in the air and then its rest none is there
    if (@as(f64, @floatFromInt(steps -| how.rest)) > how.life * 1.2 + 1) return;
    if (how.kind.is_of_earth() and !cyborg_ink.has_earth(on, at)) return;
    const pen = if (makes.getPtrConst(how.kind).burns) on else cyborg_ink.in_light(on, &.{});
    var rolls: number.Rolls = .init(seed);
    const part = how.fan / @as(f64, @floatFromInt(how.count));
    for (0..how.count) |i| {
        const round = @as(f64, @floatFromInt(i)) * part - how.fan * 0.5;
        const aim = std.math.degreesToRadians(round + rolls.between(-9, 9));
        const speed = how.power * rolls.between(0.45, 1.15);
        const out: [2]f64 = .{ trig.cos(aim) * speed, trig.sin(aim) * speed };
        const thrown: Bit = .{
            .at = at,
            .speed = .{
                out[0] * how.look[0] - out[1] * how.look[1],
                (out[0] * how.look[1] + out[1] * how.look[0]) * 0.55,
            },
            .up = @max(0, how.up + rolls.between(-2, 2)),
            .rise = how.lift * rolls.between(0.5, 1.6),
            .life = @intCast(number.count_of(how.life * rolls.between(0.6, 1.2))),
            .phase = rolls.unit() * 6,
        };
        const bit = thrown.after(steps, how.rest) orelse continue;
        const shown = switch (which) {
            .lying => bit.lies,
            .flying => !bit.lies,
            .behind => |line| !bit.lies and bit.at[1] + nearer < line,
            .before => |line| !bit.lies and bit.at[1] + nearer >= line,
        };
        if (shown) show(pen, &bit, how, steps);
    }
}

fn show(pen: anytype, bit: *const Bit, how: Throw, steps: u32) void {
    const make = makes.getPtrConst(how.kind);
    const colors = make.colors;
    const last = colors.len - 1;
    // by its share of its life: not one of them is dead yet, so it is under 1
    const share = @as(f64, @floatFromInt(steps)) / @as(f64, @floatFromInt(@max(1, bit.life)));
    const cooled: usize = @intFromFloat(share * @as(f64, @floatFromInt(colors.len)));
    const color = colors[if (bit.lies) last else @min(last, cooled)];
    const place: [2]f64 = .{ bit.at[0], number.half_even(bit.at[1]) - number.half_even(bit.up) };
    if (make.long and !bit.lies) {
        const flight: [2]f64 = .{ bit.speed[0], bit.speed[1] - bit.rise };
        return streak(pen, place, flight, how.long, .{ color, colors[last] });
    }
    const quarter: u32 = if (bit.lies)
        @as(u32, @intFromFloat(bit.phase)) % 2
    else
        (steps / 3 + @as(u32, @intFromFloat(bit.phase * 2))) % 4;
    const own: scraps_shape.Spot(@TypeOf(pen)) = .{
        .pen = pen,
        .at = .{ number.half_even(place[0]), place[1] },
    };
    for (make.shape) |cell| {
        const x: f64 = @floatFromInt(cell[0]);
        const y: f64 = @floatFromInt(cell[1]);
        switch (quarter) {
            0 => own.put(x, y, color),
            1 => own.put(-y, x, color),
            2 => own.put(-x, -y, color),
            else => own.put(y, -x, color),
        }
    }
}

/// a spark drawn long, back the way it came: its color, then its end's
pub fn streak(pen: anytype, at: [2]f64, flight: [2]f64, most: f64, colors: [2]Color) void {
    const speed = trig.hypot(flight[0], flight[1]);
    const back = if (speed > 0) -1 / speed else 0;
    const long = @min(most, @max(2, number.half_even(speed * 1.6)));
    const x = number.half_even(at[0]);
    const y = number.half_even(at[1]);
    var i: f64 = 0;
    while (i < long) : (i += 1) pen.put(
        x + number.half_even(flight[0] * back * i),
        y + number.half_even(flight[1] * back * i),
        if (i < long * 0.6) colors[0] else colors[1],
    );
}

test "bits: a place worked out from its age is the one it is stepped to" {
    const t = std.testing;
    var rolls: number.Rolls = .init(5);
    for (0..300) |_| {
        const thrown: Bit = .{
            .at = .{ 40, 60 },
            .up = rolls.between(0, 3),
            .speed = .{ rolls.between(-2, 2), 0.5 },
            .rise = rolls.between(0.4, 7),
            .life = @intCast(rolls.whole(6, 36)),
            .phase = 0,
        };
        const rest = 20;
        var bit = thrown;
        for (1..70) |n| {
            const steps: u32 = @intCast(n);
            if (!bit.lies) {
                bit.at[0] += bit.speed[0];
                bit.up += bit.rise;
                bit.rise -= gravity;
                if (bit.up <= 0) {
                    bit.up = 0;
                    if (bit.rise < bounces_from) {
                        bit.rise *= -0.35;
                        for (&bit.speed) |*speed| speed.* *= 0.6;
                    } else {
                        bit.lies = true;
                        bit.life = steps + rest;
                    }
                }
            }
            const own = thrown.after(steps, rest);
            if (steps >= bit.life) {
                try t.expectEqual(null, own);
                break;
            }
            try t.expectApproxEqAbs(bit.at[0], own.?.at[0], 1e-9);
            try t.expectApproxEqAbs(bit.up, own.?.up, 1e-9);
            try t.expectEqual(bit.lies, own.?.lies);
        }
    }
}
