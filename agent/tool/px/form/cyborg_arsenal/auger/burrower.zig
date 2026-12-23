//! the heavy: down behind the bit, steered below with its light as a fin, out in a leap

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const bit = @import("bit.zig");
const digger = @import("digger.zig");
const earth = @import("earth.zig");
const lance_chain = @import("lance_chain.zig");
const twist = @import("twist.zig");
const whirl = @import("whirl.zig");

const float = kit.float;
const since = kit.since;
const ground = kit.ground;
const frames = cyborg_ideas.frames;
const dive = "dr_dive";

/// one dive: the crouch, the hop, down; below from `under`; out at `out`, `air` frames in the air
pub const Dive = struct { from: usize, under: usize, out: usize, high: f64, air: usize = leap };
pub const leap = 21;
pub const knee = 7;

pub fn dive_keys(
    comptime sunk: usize,
    comptime far: f64,
    comptime air: usize,
    comptime rest: usize,
) [6]kit.Key {
    return .{
        .{ .move = dive, .frame = 0, .hold = 6, .go = -2, .out = .cubic },
        .{ .move = dive, .frame = 1, .hold = 5, .go = 8 },
        .{ .move = dive, .frame = 2, .hold = 4, .go = 6 },
        .{ .move = dive, .frame = 3, .hold = sunk + 5, .go = far },
        .{ .move = dive, .frame = 4, .hold = air - 5 },
        .{ .move = dive, .frame = 5, .hold = rest },
    };
}

/// how he stands in the ground or the air at `t` of a dive
pub fn stand_of(d: Dive, t: usize) ?kit.Stand {
    if (t < d.from + 6 or t >= d.out + d.air) return null;
    if (t < d.under) {
        const now = float(t - d.from - 6);
        const rise = 9 * @sin(now / 5 * std.math.pi * 0.62);
        const lift = if (now < 5) rise else 6 - 7.5 * (now - 4);
        return .{ .lift = lift, .floor = ground };
    }
    if (t < d.out) return .{ .floor = 0 };
    // out like a shot, he hangs, and drops
    const u = float(t - d.out + 1) / float(d.air);
    const fall = @max(0, u - 0.6) / 0.4;
    const up = if (u < 0.6) ease.out(.quart, u / 0.6) else 1 - fall * fall;
    const buried = 12 * (1 - @min(1, u * 5));
    return .{ .lift = d.high * up - buried, .floor = if (u < 0.3) ground else 63 };
}

const tap: Dive = .{ .from = 4, .under = 19, .out = 28, .high = 9, .air = 16 };
const hold: Dive = .{ .from = 45, .under = 60, .out = 91, .high = 13 };
const tap_x = 62;
const below = hold.out - hold.under;

const keys = [_]kit.Key{.{ .move = "idle", .hold = 4 }} ++ dive_keys(9, 28, tap.air, 1) ++
    dive_keys(below, 56, leap, knee) ++ [_]kit.Key{.{ .move = "idle", .hold = 13 }};

// the way he steers: round the pack, before it and behind it, then in under it
fn steered(age: usize) [2]f64 {
    return steered_at(float(age));
}

fn steered_at(age: f64) [2]f64 {
    const u = age / float(below);
    const a = std.math.pi * (1 - 2.05 * @min(1, u / 0.84));
    const round = [2]f64{ middle + 34 * @cos(a), -5 + 9 * @sin(a) };
    if (u < 0.84) return round;
    return kit.mix(round, .{ middle, 0 }, (u - 0.84) / 0.16);
}
const middle = 126;

const rows = [_][2]f64{ .{ 68, 0 }, .{ 115, -2 }, .{ 138, -7 } };

pub fn heavy(comptime level: usize) fn (kit.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: kit.Cast, out: []Canvas) !void {
            var poses = cyborg_ideas.plan(20, &keys);
            for (poses[hold.out..]) |*pose| pose.x = middle;
            const layer = try kit.fresh(cast);
            var hows: [frames]digger.How = undefined;
            for (&hows, 0..) |*how, t| how.* = how_at(&.{ tap, hold }, t, level);
            const n: u8 = @intCast(level);
            const blows = [_]whirl.Blow{
                .{ .at = tap.out + 1, .who = 0, .v = .{ -1.7, -0.3 }, .up = 3.6, .stacks = n },
                .{ .at = hold.out + 1, .who = 1, .v = .{ -1.1, 0 }, .up = 4.5, .stacks = n },
                .{ .at = hold.out + 2, .who = 2, .v = .{ 0.9, 0 }, .up = 4.2, .stacks = n },
            };
            const reel = whirl.run(3, .{ .foes = &rows, .blows = &blows });
            for (out, 0..) |c, t| {
                trail(c, t, hold.under, hold.out, level, steered);
                if (t >= tap.under) trail(c, t, tap.under, tap.out, 0, short);
                try burst(c, layer, tap_x, since(t, tap.out), level, 0.55, .behind);
                if (level == 2) fuse(c, layer, t, .behind);
                try burst(c, layer, middle, since(t, hold.out), level, 1, .behind);
                const at = if (t >= hold.under)
                    steered(@min(below, t - hold.under))
                else
                    short(t -| tap.under);
                const down = t >= tap.under and t < tap.out or t >= hold.under and t < hold.out;
                if (down and at[1] < -4) mound(c, layer, at, t, level);
                try lance_chain.some(c, layer, cast, t, reel.at[t], .behind);
                if (down and at[1] >= -4) mound(c, layer, at, t, level);
                for ([_]Dive{ tap, hold }) |d| {
                    dug(c, poses[d.under - 1].x + 5, since(t, d.under - 3), level);
                }
                digger.him(c, layer, cast, &poses, &hows, t);
                try lance_chain.some(c, layer, cast, t, reel.at[t], .front);
                try burst(c, layer, tap_x, since(t, tap.out), level, 0.55, .front);
                try burst(c, layer, middle, since(t, hold.out), level, 1, .front);
                if (level == 2) fuse(c, layer, t, .front);
                lance_chain.bumps(c, layer, reel.bumps[0..reel.count], t, level);
            }
        }
    }.draw;
}

fn short(age: usize) [2]f64 {
    return .{ 38 + 24 * @min(1, float(age) / 9), 0 };
}

pub fn how_at(dives: []const Dive, t: usize, level: usize) digger.How {
    var how: digger.How = .{ .free = true, .drill = .{
        .level = level,
        .turn = float(t) * 0.9,
        .heat = 1,
        .out = 0,
    } };
    for (dives) |d| {
        if (t < d.from or t > d.out + d.air + 10) continue;
        const folded = @max(0, float(t) - float(d.out + d.air + 2)) / 8;
        // straight out of the ground, then it tips forward and his face is free
        if (since(t, d.out)) |age| if (age < d.air) {
            how.aim = -86 + 40 * ease.out(.cubic, @min(1, float(age -| 1) / 7));
        };
        how.drill.out = if (t < d.out) bit.grown(t - d.from) else 1 - folded;
        // crouched he holds it half in the sleeve
        if (t < d.from + 6) how.drill.out *= 0.75;
        if (stand_of(d, t)) |stand| how.stand = stand;
        how.gone = t >= d.under and t < d.out;
    }
    return how;
}

/// the hole he went in by: earth thrown back, then it falls shut
pub fn dug(c: Canvas, x: f64, age_or: ?usize, level: usize) void {
    const age = age_or orelse return;
    if (age > 40) return;
    earth.mouth(c, x, 8 * @min(1, float(age + 1) / 4) * (1 - @max(0, float(age) - 26) / 14));
    for (0..3) |k| if (since(age, k * 3)) |born| {
        kit.clods(c, .{ x - 3, ground }, born, k * 7, .{
            .n = 6,
            .up = 3.4,
            .out = 1.2,
            .lean = -1.2,
            .grass = true,
        });
        twist.chips(c, .{ x, ground - 3 }, born, level, -120, k * 11);
    };
}

/// the way he took below: broken sods, a groove that glows by level, and it heals from its end
pub fn trail(
    c: Canvas,
    t: usize,
    from: usize,
    out: usize,
    level: usize,
    way: *const fn (usize) [2]f64,
) void {
    if (t < from) return;
    for (from..@min(t, out)) |born| for (0..3) |part| {
        const age = float(t - born);
        if (age > 40) continue;
        const p = kit.mix(way(born - from), way(born - from + 1), float(part) / 3);
        const own = kit.noise(born * 3 + part, 5);
        const y = ground + 1 + p[1];
        if (own * 26 < age - 14) continue;
        const wide = 2.6 + 2 * own;
        form_fx.oval(c, p[0], y, wide + 1, 2, .wine, 1);
        form_fx.oval(c, p[0], y - 1, wide, 1.4, if (own > 0.5) .orange else .rust, 1);
        if (own > 0.6) c.put(p[0] + 2, y - 2, .lime);
        if (level > 0 or age < 5) {
            const ramp = twist.threads[level];
            const tone = twist.tier(age, &.{ 5, 12 + 9 * float(level) });
            c.put(p[0], y - 1, ramp[tone]);
            c.put(p[0] + 1, y - 1, ramp[tone]);
        }
    };
}

/// the earth over him, and the lit bit that cuts through it like a fin
pub fn mound(c: Canvas, layer: Canvas, way: [2]f64, t: usize, level: usize) void {
    // whole columns, or every second one stays empty
    const at = [2]f64{ @round(way[0]), @round(way[1]) };
    const y = ground + 1 + at[1];
    var dx: f64 = -11;
    while (dx <= 11) : (dx += 1) {
        const n: usize = @intFromFloat(@max(0, at[0] + dx));
        const high = @round(7.5 * (1 - dx * dx / 122) + 1.6 * (kit.noise(n / 3, t / 3) - 0.5));
        var h: f64 = -1;
        while (h <= high) : (h += 1) {
            const crest = h > high - 1.5;
            const sod: kit.Color = if (kit.noise(n / 2, 9) > 0.4) .lime else .orange;
            const earthen: kit.Color = if (h > 2) .rust else .wine;
            layer.put(at[0] + dx, y - h, if (crest) sod else earthen);
        }
    }
    kit.lay(c, layer, .ink, 63);
    const ramp = twist.threads[level];
    const swing = 1.5 * @sin(float(t) * 1.3);
    for ([_]f64{ -5, 0, 5 }) |crack| {
        const top = [2]f64{ at[0] + crack * 0.5, y - 7 };
        const foot = [2]f64{ at[0] + crack + swing, y - 1 };
        kit.bar(layer, top, foot, 1, 1, &.{ramp[t / 2 % 2]});
    }
    bit.draw(c, layer, .{ at[0], y - 4 }, .{
        .level = level,
        .aim = -90 + swing * 5,
        .turn = float(t) * 1.1,
        .out = 0.62,
        .heat = 1,
        .floor = y - 7,
    });
    twist.chips(c, .{ at[0] - 2, y - 8 }, t % 6, level, -110, t / 6);
    kit.clods(c, .{ at[0], @min(ground, y - 4) }, t % 7, t / 7, .{
        .n = 5,
        .up = 2.4,
        .out = 1.6,
        .rest = 2,
    });
}

/// out of the ground: walls of earth, and the thread that carries him up stands in them
pub fn burst(
    c: Canvas,
    layer: Canvas,
    x: f64,
    age_or: ?usize,
    level: usize,
    size: f64,
    side: earth.Side,
) !void {
    const age = age_or orelse return;
    const now = float(age);
    if (side == .behind) {
        kit.glow(c, x, (30 + 12 * float(level)) * size * (1 - now / 14), .sand);
        earth.mouth(c, x, 11 * size * (1 - @max(0, now - 18) / 12));
        twist.pinwheel(c, layer, .{ x, ground - 4 }, age, .{
            .size = (26 + 7 * float(level)) * size,
            .ramp = twist.threads[level],
            .blades = 9,
            .squash = 0.5,
        });
        if (level > 0 and size == 1) for ([_]f64{ -27, 27 }) |off| if (since(age, 2)) |born| {
            earth.soil(c, layer, x + off, born, 0.42, .behind);
        };
    }
    earth.soil(c, layer, x, age, 0.8 * size, side);
    // before him one thread: he has to be seen
    const seen = if (side == .front) 1 else level + 1;
    if (age < 16) for (0..seen) |k| twist.helix(layer, .{
        .a = .{ x, ground },
        .b = .{ x, ground - 52 * size - 4 },
        .r0 = (15 + 2 * float(level)) * size,
        .r1 = 7 * size,
        .turns = 2.2 * size + 0.6,
        .phase = -now * 0.75 + float(k) * kit.tau / float(level + 1),
        .from = std.math.clamp((now - 1) / 7, 0, 1),
        .to = @min(1, (now + 1) / 3),
        .thick = 2.4,
        .ramp = twist.threads[level - k],
    }, if (side == .behind) .behind else .front);
    kit.lay(c, layer, .ink, 63);
    if (side == .behind) return;
    for (0..3) |k| twist.chips(c, .{ x, ground - 12 }, age, level, -150 + 60 * float(k), k * 31);
    if (since(age, leap)) |land| kit.clods(c, .{ x + 5, ground }, land, 90, .{ .n = 6, .up = 1.8 });
}

// level 3: one blade of light stands up in the way he drew and runs it round once
fn fuse(c: Canvas, layer: Canvas, t: usize, side: twist.Side) void {
    const age = float(since(t, hold.out + 5) orelse return);
    const lap = 15;
    const life = 20;
    if (age > life) return;
    const ring = 0.84 * float(below);
    const head = ring * @min(1, (age + 1) / lap);
    const long = ring * 0.46 * @min(1, (life - age) / (life - lap));
    var s: f64 = 0;
    while (s < long) : (s += 0.12) {
        const at = head - s;
        if (at < 0) break;
        const p = steered_at(at);
        if ((p[1] < -5) != (side == .behind)) continue;
        const part = s / long;
        const high = 16 * std.math.pow(f64, 1 - part, 0.8) * @min(1, s / 2.4 + 0.15);
        var h: f64 = 0;
        while (h <= high) : (h += 1) {
            const up = h / @max(1, high);
            const tone = if (s < 0.5) 0 else 2 - twist.tier(up, &.{ 0.35, 0.82 });
            layer.put(p[0], ground + p[1] - h, twist.frost[tone]);
        }
    }
    kit.lay(c, layer, .navy, 63);
    if (age > lap) return;
    const tip = steered_at(head);
    if ((tip[1] < -5) != (side == .behind)) return;
    twist.forks(c, .{ tip[0], ground + tip[1] - 15 }, t % 3, 2, -90, t);
    kit.clods(c, .{ tip[0], @min(ground, ground + tip[1]) }, t % 4, t / 4, .{ .n = 4, .up = 2.4 });
}
