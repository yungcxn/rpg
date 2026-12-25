//! the heavy: down behind the bit, steered below with its light as a fin, out in a leap

const std = @import("std");
const cyborg_drawn = @import("cyborg_drawn");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const auger_bit = @import("bit.zig");
const digger = @import("digger.zig");
const lance_chain = @import("lance_chain.zig");
const twist = @import("twist.zig");
const whirl = @import("whirl.zig");

const drawn = cyborg_drawn.loose_earth;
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
                burst(c, tap_x, since(t, tap.out), level, 0.55, .behind);
                if (level == 2) fuse(c, t, .behind);
                burst(c, middle, since(t, hold.out), level, 1, .behind);
                const at = if (t >= hold.under)
                    steered(@min(below, t - hold.under))
                else
                    short(t -| tap.under);
                const down = t >= tap.under and t < tap.out or t >= hold.under and t < hold.out;
                if (down and at[1] < -4) mound(c, at, t, level);
                try lance_chain.some(c, layer, cast, t, reel.at[t], .behind);
                if (down and at[1] >= -4) mound(c, at, t, level);
                for ([_]Dive{ tap, hold }) |d| {
                    dug(c, poses[d.under - 1].x + 5, since(t, d.under - 3), level);
                }
                digger.him(c, cast, &poses, &hows, t);
                try lance_chain.some(c, layer, cast, t, reel.at[t], .front);
                burst(c, tap_x, since(t, tap.out), level, 0.55, .front);
                burst(c, middle, since(t, hold.out), level, 1, .front);
                if (level == 2) fuse(c, t, .front);
                lance_chain.bumps(c, reel.bumps[0..reel.count], t, level);
            }
        }
    }.draw;
}

fn short(age: usize) [2]f64 {
    return .{ 38 + 24 * @min(1, float(age) / 9), 0 };
}

pub fn how_at(dives: []const Dive, t: usize, level: usize) digger.How {
    var how: digger.How = .{ .free = true, .drill = .{
        .floor = 63,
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
        how.drill.out = if (t < d.out) auger_bit.grown(t - d.from) else 1 - folded;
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
    drawn.hole(c, .{ x, ground }, age);
    drawn.thrown_back(c, .{ x, ground }, .{ .age = age, .level = level, .back = -120 });
}

/// the way he took below
pub fn trail(
    c: Canvas,
    t: usize,
    from: usize,
    out: usize,
    level: usize,
    way: *const fn (usize) [2]f64,
) void {
    if (t < from) return;
    for ([_]drawn.Bed{ .shade, .rim, .lit, .groove, .light }) |bed| {
        for (from..@min(t, out)) |born| for (0..3) |part| {
            const p = kit.mix(way(born - from), way(born - from + 1), float(part) / 3);
            const at = [2]f64{ p[0], ground + p[1] };
            const nth = born * 3 + part;
            drawn.sod(c, at, .{ .age = float(t - born), .nth = nth, .level = level }, bed);
        };
    }
}

/// the earth over him, and the lit bit that cuts through it
pub fn mound(c: Canvas, way: [2]f64, t: usize, level: usize) void {
    drawn.mound(c, twist.apart(c), .{ way[0], ground + way[1] }, .{
        .t = t,
        .level = level,
        .ground = ground,
    });
}

/// out of the ground: walls of earth, and the thread that carries him up stands in them
pub fn burst(c: Canvas, x: f64, age_or: ?usize, level: usize, size: f64, side: twist.Side) void {
    const age = age_or orelse return;
    const how: drawn.Burst = .{
        .age = age,
        .level = level,
        .size = size,
        .lands = leap,
        .whole = true,
    };
    if (side == .behind) {
        kit.glow(c, x, (30 + 12 * float(level)) * size * (1 - float(age) / 14), .sand);
        drawn.opened(c, twist.apart(c), .{ x, ground }, how);
    }
    drawn.burst(c, twist.apart(c), .{ x, ground }, how, side);
}

// level 3: one blade of light stands up in the way he drew and runs it round once
fn fuse(c: Canvas, t: usize, side: twist.Side) void {
    const age = float(since(t, hold.out + 5) orelse return);
    const lap = 15;
    const life = 20;
    if (age > life) return;
    const ring = 0.84 * float(below);
    const head = ring * @min(1, (age + 1) / lap);
    const long = ring * 0.46 * @min(1, (life - age) / (life - lap));
    const on = twist.apart(c);
    var s: f64 = 0;
    while (s < long) : (s += 0.12) {
        const at = head - s;
        if (at < 0) break;
        const p = steered_at(at);
        if ((p[1] < -5) != (side == .behind)) continue;
        const q = steered_at(at + 0.05);
        const far = @max(0.001, std.math.hypot(q[0] - p[0], q[1] - p[1]));
        const out = drawn.leans_out(.{ (q[0] - p[0]) / far, (q[1] - p[1]) / far });
        drawn.blade(on, .{ p[0], ground + p[1] }, s, long, out);
    }
    on.lay(c, .navy, 63);
    if (age > lap) return;
    const tip = steered_at(head);
    if ((tip[1] < -5) != (side == .behind)) return;
    twist.forks(c, .{ tip[0], ground + tip[1] - 15 }, t % 3, 2, -90, t);
    kit.clods(c, .{ tip[0], @min(ground, ground + tip[1]) }, t % 4, t / 4, .{ .n = 4, .up = 2.4 });
}
