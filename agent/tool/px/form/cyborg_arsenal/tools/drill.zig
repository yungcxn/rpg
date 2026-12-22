//! the drill: his hand folds into it; driven in, torn up, then he dives and the earth runs

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("kit.zig");

const float = kit.float;
const since = kit.since;
const ground = kit.ground;

const move = "tl_drill";
const keys = [_]kit.Key{
    .{ .move = "idle", .hold = 6 },
    .{ .move = move, .frame = 0, .hold = 15 },
    .{ .move = move, .frame = 1, .hold = 5, .go = -3, .out = .cubic },
    .{ .move = move, .frame = 2, .hold = 11, .go = 22, .out = .quart },
    .{ .move = move, .frame = 3, .hold = 6, .go = -4, .out = .cubic },
    .{ .move = move, .frame = 4, .hold = 9, .go = 7, .out = .quart },
    .{ .move = move, .frame = 5, .hold = 8, .go = 7 },
    .{ .move = move, .frame = 7, .hold = 5, .go = 4 },
    .{ .move = move, .frame = 7, .hold = 23, .go = 66 },
    .{ .move = move, .frame = 7, .hold = 13 },
    .{ .move = move, .frame = 5, .hold = 5, .go = 3 },
    .{ .move = move, .frame = 8, .hold = 10, .go = 1 },
} ++ cyborg_ideas.stand("idle", 2);

fn at_key(index: usize) usize {
    return cyborg_ideas.start_of(&keys, index);
}

const shown_at = at_key(1);
const thrust_at = at_key(3);
const low_at = at_key(4);
const rip_at = at_key(5);
const leap_at = at_key(6);
const dive_at = at_key(7);
const under_at = at_key(8);
const out_at = at_key(9);
const fall_at = at_key(10);
const land_at = at_key(11);
const stand_at = at_key(12);
const near = 84;
const far = 138;
const deep = -30;

pub fn draw(cast: kit.Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(38, &keys);
    const layer = try kit.fresh(cast);
    const hole = poses[under_at].x + 2;
    const exit = poses[out_at].x;
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const head = burrow(hole, exit, t);
        const under = t >= under_at and t < out_at;
        const lift = height(t);
        const over = t >= dive_at and t < under_at;
        const how: kit.Stand = .{
            .lift = lift,
            .over = over,
            .floor = if (t >= dive_at and t < fall_at) ground else 63,
        };
        const hand = kit.hand_of(cast, pose, how);
        if (t >= under_at) ridge(c, layer, hole, exit, head, t);
        if (since(t, out_at)) |age| fountain(c, layer, exit, age, true);
        try crabs(c, cast, t, head);
        screw(c, layer, poses, t);
        if (!under) {
            const bit = t >= shown_at and t < stand_at;
            const behind = t >= out_at or (t >= rip_at and t < leap_at + 4);
            if (bit and behind) try bore(c, layer, hand, t, how.floor);
            kit.figure(c, cast, pose, how);
            if (bit and !behind) try bore(c, layer, hand, t, how.floor);
        }
        if (since(t, out_at)) |age| fountain(c, layer, exit, age, false);
        if (since(t, under_at - 2)) |age| {
            const torn: kit.Clods = .{ .n = 11, .up = 3.6, .out = 1.8, .grass = true };
            kit.clods(c, .{ hole, ground }, age, 21, torn);
            if (age < 5) mouth(c, hole, 7);
        }
        effects(c, layer, poses, t);
    }
}

fn height(t: usize) f64 {
    if (t < leap_at or t >= land_at) return 0;
    if (t < dive_at) return @round(17 * ease.out(.cubic, float(t - leap_at + 1) / 7));
    if (t < under_at) {
        const u = float(t - dive_at + 1) / 5;
        return @round(17 - 42 * u * u);
    }
    if (t < out_at) return deep;
    const age = float(t - out_at + 1);
    if (t < fall_at) return @round(deep + (deep * -1 + 15) * ease.out(.quart, age / 9));
    const u = float(t - fall_at + 1) / 5;
    return @round(15 * (1 - u * u));
}

// the head of the furrow: it starts slow, races, creeps up under the second crab
fn burrow(hole: f64, exit: f64, t: usize) f64 {
    const u = std.math.clamp((float(t) - float(under_at)) / 17, 0, 1);
    return hole + (exit - hole) * u * u * (3 - 2 * u);
}

fn crabs(c: Canvas, cast: kit.Cast, t: usize, head: f64) !void {
    var x: f64 = near;
    var mob: kit.Mob = .{};
    if (since(t, thrust_at + 2)) |age| {
        x += 5 * ease.out(.cubic, float(age) / 9);
        if (t < low_at) {
            mob = .{ .hurt = age / 2 % 2, .flash = age % 4 < 1 };
            x += float(age % 2);
        }
    }
    if (since(t, rip_at + 1)) |age| {
        const up = kit.toss(float(age), 4, 0.42);
        x += 5 * @min(1, float(age) / 19);
        mob = .{
            .lift = up,
            .hurt = if (up > 0) 1 else null,
            .flash = age < 2,
            .flip = age / 5 % 2 == 0 or up <= 0,
        };
    }
    // the furrow shoves it up and aside as it passes
    if (t >= under_at and t < out_at) {
        const off = @abs(head - x);
        if (off < 12) mob = .{ .lift = @round(6 * (1 - off / 12)), .hurt = 1 };
    }
    try kit.crab(c, cast, t, x, mob);
    var second: kit.Mob = .{};
    var at: f64 = far;
    if (t < out_at and head > far - 14) second = .{ .lift = float(t / 2 % 2) * 2, .hurt = 0 };
    if (since(t, out_at)) |age| {
        const up = kit.toss(float(age) + 1, 5.2, 0.42);
        at += 2 * float(@min(age, 25));
        second = .{
            .lift = up,
            .hurt = if (up > 0) 1 else null,
            .flash = age < 3,
            .flip = up <= 0 or age / 4 % 2 == 0,
        };
    }
    try kit.crab(c, cast, t, at, second);
}

fn aim_of(t: usize) f64 {
    if (t < thrust_at - 5) return -38;
    if (t < thrust_at) return 12;
    if (t < low_at) return 0;
    if (t < rip_at) return 174;
    if (t < leap_at) return -56;
    if (t < dive_at) return -56 + 100 * @max(0, float(t - leap_at) - 4) / 4;
    if (t < under_at) return 90;
    if (t < fall_at) return -90;
    return if (t < land_at) -20 else 8;
}

fn bore(c: Canvas, layer: Canvas, hand: [2]f64, t: usize, floor: f64) !void {
    const age = float(t - shown_at);
    const back = if (t > land_at + 5) 1 - float(t - land_at - 5) / 5 else 1;
    const shut = ease.out(.cubic, @min(back, (age - 3) / 7));
    const spin = if (age < 9) 0 else (age - 8) * 0.55;
    const pushed: f64 = if (t >= thrust_at + 2 and t < low_at) float(t % 2) else 0;
    const at = [2]f64{ hand[0] - pushed, hand[1] };
    if (shut < 0.95) {
        // three fingers of steel close round each other
        const aim = aim_of(t);
        for ([3]f64{ -1, 0, 1 }) |side| {
            const wide = side * 62 * (1 - shut);
            const knee = kit.polar(at, aim + wide, 4);
            const tip = kit.polar(knee, aim - wide * 0.4, 3 + 5 * shut);
            kit.bar(layer, at, knee, 2, 3, &.{ .sky, .purple });
            kit.bar(layer, knee, tip, 3, 0.8, &.{ .snow, .sky, .purple });
        }
    } else cone(layer, at, aim_of(t), spin, t >= thrust_at);
    kit.lay(c, layer, .ink, floor);
}

// the bit: a collar of brass, a cone of steel with its flutes running to the point
fn cone(c: Canvas, at: [2]f64, aim: f64, spin: f64, fast: bool) void {
    const long = 15;
    const a = std.math.degreesToRadians(aim);
    var u: f64 = -1;
    while (u < long) : (u += 0.5) {
        const half = if (u < 2) 4.6 else 4.9 * (1 - (u - 2) / (long - 1));
        var v = -half;
        while (v <= half) : (v += 0.5) {
            const round = std.math.asin(std.math.clamp(v / 5, -1, 1));
            const flute = @mod(u * 0.24 + round * 0.3 - spin, 1);
            const lit = v * std.math.sign(@cos(a) + 0.01) < 0;
            const steel: kit.Color = pick: {
                if (flute < 0.3) break :pick .navy;
                if (flute < 0.55 or lit) break :pick (if (fast and flute > 0.75) .snow else .sky);
                break :pick .purple;
            };
            const tone: kit.Color = if (u < 2) (if (lit) .sand else .rust) else steel;
            c.put(at[0] + @cos(a) * u - @sin(a) * v, at[1] + @sin(a) * u + @cos(a) * v, tone);
        }
    }
    const tip = kit.polar(at, aim, long);
    c.put(tip[0], tip[1], .snow);
}

// a hole seen from above: dark, a crumbled rim
fn mouth(c: Canvas, x: f64, wide: f64) void {
    form_fx.oval(c, x, ground + 1, wide + 2, 3.4, .rust, 1);
    form_fx.oval(c, x, ground + 1, wide, 2.2, .ink, 1);
}

// the earth heaved up over him: a bulge that races, the split crust it leaves behind
fn ridge(c: Canvas, layer: Canvas, hole: f64, exit: f64, head: f64, t: usize) void {
    const gone = since(t, out_at + 14);
    const sunk = if (gone) |age| float(age) / 10 else 0;
    if (sunk < 1) {
        var x = hole;
        while (x <= head + 9) : (x += 1) {
            const lead = head - x;
            const n: usize = @intFromFloat(@max(0, x));
            const crumb = kit.noise(n / 3, 4);
            const swell = if (t >= out_at) 0 else 8.5 * @exp(-(lead * lead) / 58);
            const rough = (1.4 + 2.2 * crumb) * @min(1, (x - hole + 2) / 6);
            const trail: f64 = if (lead > 0) rough else 0;
            const high = @round(@max(swell, trail * (1 - sunk)));
            if (high < 1) continue;
            var y: f64 = 0;
            while (y <= high) : (y += 1) {
                const top = y > high - 1.5;
                const tuft = top and kit.noise(n / 2, 9) > 0.35;
                const earth: kit.Color = if (y > high * 0.4) .rust else .wine;
                const tone: kit.Color = pick: {
                    if (tuft) break :pick .lime;
                    if (top) break :pick .orange;
                    break :pick earth;
                };
                layer.put(x, ground + 1 - y, tone);
            }
            if (crumb > 0.55) layer.put(x, ground - high * 0.3, .ink);
        }
        kit.lay(c, layer, .ink, 63);
        // the crust splits over him
        if (t < out_at) for (0..3) |k| {
            const from = [2]f64{ head - 3 + float(k) * 3, ground - 7 };
            const kink = [2]f64{ from[0] + (float(k) - 1) * 2, ground - 4 };
            c.line(from[0], from[1], kink[0], kink[1], &.{if (t / 2 % 2 == 0) .sand else .ink});
            c.line(kink[0], kink[1], kink[0] + (float(k) - 1), ground - 1, &.{.ink});
        };
    }
    if (t >= out_at) if (since(t, out_at + 26) == null) mouth(c, exit, 7);
    for (0..13) |back| {
        const born = t -| back;
        if (born < under_at + 2 or born >= out_at or born % 2 == 1) continue;
        kit.clods(c, .{ burrow(hole, exit, born), ground - 6 }, back, born, .{
            .n = 3,
            .up = 2.6,
            .out = 0.9,
            .lean = -0.7,
            .rest = 3,
            .grass = true,
        });
    }
}

// where he comes out: walls of earth behind him and before him, unequal, that hang and drop
fn fountain(c: Canvas, layer: Canvas, x: f64, age: usize, behind: bool) void {
    if (age < 13) {
        const columns: []const [3]f64 = if (behind) &.{
            .{ -8, -24, 34 }, .{ 7, 16, 40 }, .{ 0, -3, 46 },
        } else &.{ .{ -9, -30, 20 }, .{ 9, 32, 23 }, .{ -3, -12, 13 } };
        const now = float(age);
        const rise = ease.out(.quart, (now + 1) / 5);
        const sink = @max(0, now - 5) / 8;
        for (columns, 0..) |column, k| {
            const root = [2]f64{ x + column[0], ground + 1 };
            const long = column[2] * rise * (1 - sink * sink * 0.7);
            const end = kit.polar(root, -90 + column[1], long);
            const wide = 10 * (1 - sink * 0.6);
            const dark = [_]kit.Color{ .rust, .wine };
            const tones: []const kit.Color = if (k % 2 == 0) kit.soil[0..] else dark[0..];
            kit.bar(layer, root, end, wide, 0.8, tones);
            for ([3]f64{ 0.45, 0.62, 0.8 }, 0..) |part, n| {
                const way: f64 = if (n % 2 == 0) 1 else -1;
                const from = kit.mix(root, end, part - 0.25);
                const tip = kit.polar(kit.mix(root, end, part), -90 + column[1] + way * 38, 6);
                kit.bar(layer, from, tip, wide * 0.45, 0.8, tones);
            }
        }
        if (age > 4) kit.tear(layer, float(age - 4) * 0.1, 5);
        kit.lay(c, layer, .ink, ground + 2);
    }
    if (behind) return;
    kit.clods(c, .{ x, ground - 4 }, age, 50, .{
        .n = 16,
        .up = 5,
        .out = 2.6,
        .grass = true,
        .rest = 16,
    });
    for (0..4) |k| {
        const way: f64 = if (k % 2 == 0) 1 else -1;
        const slide = way * (9 + 13 * ease.out(.cubic, float(age) / 18) + 4 * float(k / 2));
        if (age > 2) kit.puff(c, x + slide, ground - 2, 3.4, age - 2 + k, 22, k);
    }
}

fn effects(
    c: Canvas,
    layer: Canvas,
    poses: [cyborg_ideas.frames]kit.Pose,
    t: usize,
) void {
    if (since(t, shown_at + 9)) |age| kit.click(c, .{ poses[t].x + 12, ground - 15 }, age, .snow);
    // it bites: chips in three jolts
    for ([3]usize{ 2, 5, 8 }, 0..) |beat, k| if (since(t, thrust_at + beat)) |age| {
        const spot = [2]f64{ near - 6 + float(k) * 2, ground - 10 };
        kit.burst(layer, spot, age, k, 6 + 2.5 * float(k), &.{ .snow, .sand, .orange, .rust });
        kit.lay(c, layer, .rust, 63);
        const chips: kit.Clods = .{ .n = 4, .up = 2.8, .out = 0.7, .lean = -1.3, .rest = 5 };
        kit.clods(c, spot, age, k * 9, chips);
        kit.sparks(c, spot, age, k * 5, .{ .n = 5, .aim = -150, .fan = 34, .speed = 6 });
    };
    if (since(t, rip_at)) |age| rip(c, layer, poses[rip_at + 2].x + 6, age);
    if (since(t, land_at)) |age| for (0..2) |k| {
        const way: f64 = if (k == 0) 1 else -1;
        const slide = way * (7 + 8 * ease.out(.cubic, float(age) / 12));
        kit.puff(c, poses[land_at].x + slide, ground - 1, 2.6, age, 15, k);
    };
}

// the second blow: a ribbon of torn earth and steel light screws up from the ground
fn rip(c: Canvas, layer: Canvas, x: f64, age: usize) void {
    const torn: kit.Clods = .{ .n = 10, .up = 4.4, .out = 1.2, .lean = 0.7, .grass = true };
    kit.clods(c, .{ x, ground }, age, 70, torn);
    if (age > 7) return;
    const eaten = @max(0, float(age) - 1.5) / 6;
    var u: f64 = eaten;
    while (u < @min(1, float(age + 2) / 3)) : (u += 0.006) {
        const turn = u * 11 - 1.6;
        const wide = 6 + 7 * u;
        const px = x + 3 + @cos(turn) * wide + u * 5;
        const py = ground - u * 40 + @sin(turn) * 3;
        const front = @sin(turn) > -0.2;
        const fat = (1.2 + 3.4 * @sin(u * std.math.pi)) * (if (front) @as(f64, 1) else 0.5);
        var d: f64 = 0;
        while (d < fat) : (d += 0.5) {
            const tone: kit.Color = pick: {
                if (!front) break :pick .purple;
                if (d < fat * 0.45) break :pick .snow;
                break :pick .sky;
            };
            layer.put(px, py + d, tone);
        }
    }
    if (age > 3) kit.tear(layer, 0.12 * float(age - 3), 8);
    kit.lay(c, layer, .navy, ground + 1);
}

// a corkscrew of air round the thrust, behind him
fn screw(c: Canvas, layer: Canvas, poses: [cyborg_ideas.frames]kit.Pose, t: usize) void {
    const age = since(t, thrust_at + 1) orelse return;
    if (age > 4) return;
    const x = poses[thrust_at + 9].x + 14;
    const long = 40 - 6 * float(age);
    var d: f64 = 0;
    while (d < long) : (d += 0.5) {
        const wide = 2 + 7 * (d / 40);
        const turn = d * 0.55 + float(age) * 1.4;
        const front = @cos(turn) > 0;
        if (age > 1 and @mod(d, 9) < 2.5 * float(age - 1)) continue;
        const tone: kit.Color = if (front) .snow else .blue;
        layer.put(x - d, ground - 11 + @sin(turn) * wide, tone);
        if (front) layer.put(x - d + 1, ground - 11 + @sin(turn) * wide, .sky);
    }
    kit.lay(c, layer, .navy, ground + 1);
}
