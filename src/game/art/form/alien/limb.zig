//! an arm, a leg or an arm's smear of the alien drawn px by px round his feet, facing right

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../base/number.zig");
const AlienShape = @import("Shape.zig");

const mix = number.mix;

/// what an arm is at a frame: a heading that turns along it from its root, or eased by `aimed`
/// onto the way to what it reaches for; heights go up from his ground
pub const Arm = struct {
    root: [2]f64,
    heading: f64,
    bend: f64,
    curl: f64,
    length: f64,
    side: f64,
    wave: f64,
    drag: f64,
    aimed: f64,
    aim: [2]f64,
    bow: f64,
    front: bool,
    smears: bool,

    pub const joints = 10;
    pub const Way = [joints][2]f64;

    pub fn way(arm: *const Arm) Way {
        var out: Way = undefined;
        var at: [2]f64 = .{ 0, 0 };
        for (&out, 0..) |*point, i| {
            const s = float(i) / 9;
            if (i > 0) {
                const turn = arm.bend * s + arm.curl * s * s * s +
                    sway * trig.sin(arm.wave - s * 5) * s;
                const heading = std.math.degreesToRadians(arm.heading + turn);
                at[0] += trig.cos(heading) * arm.length / 9;
                at[1] += trig.sin(heading) * arm.length / 9;
            }
            const dragged = arm.drag * number.power(1.4, s);
            point.* = .{ arm.root[0] + arm.side * at[0] + dragged, arm.root[1] + at[1] };
        }
        if (arm.aimed > least_aim) arm.reach(&out);

        // a blow toward the view goes down the picture, else the ground stops it
        const ground: f64 = if (arm.front) -in_front else 0;
        const toward_view = arm.aimed > least_aim and arm.aim[1] < -in_front;
        const lowest = if (toward_view) -std.math.inf(f64) else ground;
        for (&out) |*point| point[1] = @max(lowest, point[1]);
        return out;
    }

    fn reach(arm: *const Arm, out: *Way) void {
        const over = [2]f64{ arm.aim[0] - arm.root[0], arm.aim[1] - arm.root[1] };
        const far = far_or_one(over);
        var across = [2]f64{ -over[1] / far, over[0] / far };
        if (across[1] < 0) across = .{ -across[0], -across[1] };
        for (out, 0..) |*point, i| {
            const g = float(i) / 9;
            const belly = trig.sin(g * std.math.pi);
            const off = belly * arm.bow + trig.sin(g * 6.3 + arm.wave * 2) * 1.2 * belly;
            for (point, arm.root, over, across) |*to, from, along, aside| {
                to.* = mix(to.*, from + along * g + aside * off, arm.aimed);
            }
        }
    }

    const sway = 24;
    const least_aim = 0.01;
    /// px under his feet an arm before him may hang
    const in_front = 3;
};

pub const Leg = struct {
    hip: [2]f64,
    foot: [2]f64,
    up: f64,
    /// it does what the blow asks of it: drawn down to his own ground
    led: bool,
    near: bool,
};

/// his own ground down the picture from where he stands, and how far his legs are set as a ring
pub const Ground = struct { y: f64, ring: f64 };

const Look = struct {
    root: f64,
    end: f64,
    tones: []const palette.Color,
    tip: ?palette.Color,
    hooks: palette.Color,
    hooks_apart: usize,
    hooks_out: [2]f64,
    ghosts: [3]palette.Color,
    tail: []const palette.Color,
    tail_px: f64,
    tail_edge: palette.Color,
    near_leg: []const palette.Color,
    far_leg: []const palette.Color,
    leg: f64,
    foot: f64,
};

const looks = [3]Look{
    .{
        .root = 3,
        .end = 1.3,
        .tones = &.{ .red, .red, .wine },
        .tip = .peach,
        .hooks = .peach,
        .hooks_apart = 7,
        .hooks_out = .{ -0.7, 0.1 },
        .ghosts = .{ .red, .wine, .wine },
        .tail = &.{ .peach, .peach, .red, .red, .wine },
        .tail_px = 18,
        .tail_edge = .wine,
        .near_leg = &.{ .red, .red, .wine },
        .far_leg = &.{ .red, .wine, .wine },
        .leg = 3.3,
        .foot = 2,
    },
    .{
        .root = 3.7,
        .end = 1.3,
        .tones = &.{ .red, .red, .wine },
        .tip = null,
        .hooks = .snow,
        .hooks_apart = 11,
        .hooks_out = .{ 0, 0.9 },
        .ghosts = .{ .red, .wine, .navy },
        .tail = &.{ .snow, .sky, .peach, .red, .rust, .wine },
        .tail_px = 22,
        .tail_edge = .wine,
        .near_leg = &.{ .red, .red, .wine },
        .far_leg = &.{ .red, .wine, .wine },
        .leg = 3.5,
        .foot = 2,
    },
    .{
        .root = 4.8,
        .end = 1.6,
        .tones = &.{ .wine, .wine, .ink },
        .tip = null,
        .hooks = .clear,
        .hooks_apart = 0,
        .hooks_out = .{ 0, 0 },
        .ghosts = .{ .wine, .navy, .navy },
        .tail = &.{ .snow, .sand, .sand, .orange, .red, .red, .wine },
        .tail_px = 25,
        .tail_edge = .navy,
        .near_leg = &.{ .red, .wine, .wine },
        .far_leg = &.{ .wine, .wine, .ink },
        .leg = 3.9,
        .foot = 2.2,
    },
};

/// a smooth way through a few points, a place every half px
const Curve = struct {
    at: [most][2]f64 = undefined,
    n: usize = 0,

    const most = 640;

    fn through(curve: *Curve, points: []const [2]f64) void {
        curve.n = 0;
        for (0..points.len - 1) |i| {
            const a = points[i -| 1];
            const b = points[i];
            const c = points[i + 1];
            const d = points[@min(i + 2, points.len - 1)];
            const steps: usize = @max(2, number.count_of(between(b, c) * 2));
            for (0..steps) |step| {
                const t = float(step) / float(steps);
                var at: [2]f64 = undefined;
                for (&at, a, b, c, d) |*to, p, q, r, s| {
                    to.* = 0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t +
                        (3 * q - p - 3 * r + s) * t * t * t);
                }
                curve.add(at);
            }
        }
        curve.add(points[points.len - 1]);
    }

    fn straight(curve: *Curve, a: [2]f64, b: [2]f64) void {
        curve.n = 0;
        const steps: usize = @max(2, number.count_of(between(a, b)));
        for (0..steps + 1) |step| {
            const t = float(step) / float(steps);
            curve.add(.{ mix(a[0], b[0], t), mix(a[1], b[1], t) });
        }
    }

    // a way longer than any limb ends where the room does
    fn add(curve: *Curve, at: [2]f64) void {
        if (curve.n == most) return;
        curve.at[curve.n] = at;
        curve.n += 1;
    }

    fn places(curve: *const Curve) []const [2]f64 {
        return curve.at[0..curve.n];
    }

    // to its lit side at place `i`: up, or left where it stands upright
    fn lit(curve: *const Curve, i: usize) [2]f64 {
        const a = curve.at[i -| 2];
        const b = curve.at[@min(curve.n - 1, i + 2)];
        const over = [2]f64{ b[0] - a[0], b[1] - a[1] };
        const far = far_or_one(over);
        const across = [2]f64{ -over[1] / far, over[0] / far };
        const flips = across[1] + across[0] * 0.6 < 0;
        return if (flips) .{ -across[0], -across[1] } else across;
    }
};

// `root` px thick where it begins, `end` where it ends, its tones across it
fn tentacle(
    shape: *AlienShape,
    curve: *const Curve,
    root: f64,
    end: f64,
    tones: []const palette.Color,
    tip: ?palette.Color,
) void {
    const last = float(@max(1, curve.n - 1));
    for (curve.places(), 0..) |at, i| {
        const k = float(i) / last;
        const across = curve.lit(i);
        const thick = mix(root, end, number.power(0.8, k));
        const share = float(tones.len) / @max(0.6, thick);
        var q = -thick / 2;
        while (q <= thick / 2) : (q += 0.5) {
            const thin_tone = if (k < 0.8) 0 else tones.len - 1;
            const across_it = @min(tones.len - 1, whole(usize, (q + thick / 2) * share));
            const tone = if (thick > 1.2) across_it else thin_tone;
            const own = if (k > 0.86) tip orelse tones[tone] else tones[tone];
            const x = @floor(at[0] + across[0] * q + 0.5);
            const y = @floor(at[1] + across[1] * q + 0.5);
            shape.put(whole(i32, x), whole(i32, y), own);
        }
    }
}

/// arm `j` along `way` at `frame` of his clock
pub fn draw_arm(shape: *AlienShape, way: *const Arm.Way, level: u2, frame: u32, j: u8) void {
    const look = &looks[level - 1];
    var down: Arm.Way = undefined;
    var long: f64 = 0;
    for (&down, way, 0..) |*to, from, i| {
        to.* = .{ from[0], -from[1] };
        if (i > 0) long += between(down[i - 1], to.*);
    }
    if (long < 4) return;
    var curve: Curve = undefined;
    curve.through(&down);
    tentacle(shape, &curve, look.root, look.end, look.tones, look.tip);
    switch (level) {
        1, 2 => {
            hooks(shape, &curve, look);
            if (level == 2) claws(shape, &curve);
            coal(shape, &curve, level, frame, j);
        },
        3 => glow(shape, &curve, frame, j),
        0 => unreachable,
    }
    shape.outline(.ink);
}

/// an arm of the change by level: what it is like where it leaves the seam, two kinds in turn
pub const Grip = struct {
    root: f64,
    end: f64,
    tones: [2][]const palette.Color,
    ends: enum { bare, claws, glows },
};
pub const grips = [3]Grip{
    .{
        .root = 3.4,
        .end = 1.3,
        .tones = .{ &.{ .red, .red, .wine }, &.{ .red, .wine, .wine } },
        .ends = .bare,
    },
    .{
        .root = 3.9,
        .end = 1.3,
        .tones = .{ &.{ .red, .red, .wine }, &.{ .red, .wine, .wine } },
        .ends = .claws,
    },
    .{
        .root = 4.6,
        .end = 1.6,
        .tones = .{ &.{ .red, .wine, .wine }, &.{ .wine, .wine, .ink } },
        .ends = .glows,
    },
};

/// arm `j` of the change through its root, its bend and its end; the line round it is the caller's
pub fn draw_grip(shape: *AlienShape, grip: *const Grip, way: [3][2]f64, frame: u32, j: u8) void {
    var curve: Curve = undefined;
    curve.through(&way);
    tentacle(shape, &curve, grip.root, grip.end, grip.tones[j % 2], null);
    switch (grip.ends) {
        .bare => {},
        .claws => claws(shape, &curve),
        .glows => glow(shape, &curve, frame, j),
    }
}

fn hooks(shape: *AlienShape, curve: *const Curve, look: *const Look) void {
    const count = float(curve.n);
    var i = number.count_of(count * 0.3);
    while (i + 3 < curve.n) : (i += look.hooks_apart) {
        const across = curve.lit(i);
        const half = mix(look.root, look.end, number.power(0.8, float(i) / count)) / 2;
        for (look.hooks_out) |out| {
            const at = curve.at[i];
            const far = half + out;
            shape.put_at(at[0] + across[0] * far, at[1] + across[1] * far, look.hooks);
        }
    }
}

// the end is split, two claws of bone
fn claws(shape: *AlienShape, curve: *const Curve) void {
    const end = curve.at[curve.n - 1];
    const before = curve.at[curve.n -| 6];
    const ahead = trig.atan2(end[1] - before[1], end[0] - before[0]);
    for ([_]f64{ -0.75, 0.75 }) |aside| for (0..4) |r| {
        const way = ahead + aside * (1 - float(r) * 0.15);
        const color: palette.Color = if (r < 1) .red else .snow;
        const x = end[0] + trig.cos(way) * float(r);
        shape.put_at(x, end[1] + trig.sin(way) * float(r), color);
    };
}

// a coal sits in the end
fn coal(shape: *AlienShape, curve: *const Curve, level: u2, frame: u32, j: u8) void {
    if (curve.n <= 6) return;
    const under = curve.at[curve.n - 4];
    shape.put_at(under[0], under[1], .red);
    const x = px(curve.at[curve.n - 1][0]);
    const y = px(curve.at[curve.n - 1][1]);
    shape.put(x, y, if ((frame / 6 + j) % 3 != 0) .sand else .snow);
    shape.put(x + @intFromBool(level > 1), y + 1, .orange);
    shape.put(x - 1, y, .orange);
}

// it glows from inside: beads run out to the end, the end is a coal
fn glow(shape: *AlienShape, curve: *const Curve, frame: u32, j: u8) void {
    const count = float(curve.n);
    for (0..2) |bead| {
        const turns = float(frame) / 38 + float(bead) / 2 + float(j) * 0.29;
        const from = whole(usize, (turns - @floor(turns)) * count * 0.8);
        for (from..@min(curve.n, from + 5)) |v| {
            const at = curve.at[v];
            shape.put_at(at[0], at[1], if (v - from < 3) .orange else .red);
        }
    }
    for (whole(usize, count * 0.8)..curve.n) |v| {
        const k = (float(v) - count * 0.8) / (count * 0.2);
        const hottest: palette.Color = if (k < 0.62) .orange else .sand;
        const hot: palette.Color = if (k < 0.3) .red else hottest;
        const x = px(curve.at[v][0]);
        const y = px(curve.at[v][1]);
        shape.put(x, y, hot);
        shape.put(x, y + 1, if (k > 0.3) .orange else .wine);
        shape.put(x + 1, y, hot);
    }
    if ((frame / 5 + j) % 4 != 0) {
        const end = curve.at[curve.n - 1];
        shape.put_at(end[0], end[1], .snow);
    }
}

pub fn draw_leg(shape: *AlienShape, of: *const Leg, level: u2, ground: Ground) void {
    const look = &looks[level - 1];
    const ring = ground.ring;
    const in_ring = ring > 0;
    const foot_y = of.foot[1] - ground.y;
    const hip = [2]f64{ of.hip[0], of.hip[1] - ground.y };
    const end = [2]f64{ of.foot[0], foot_y - of.up };
    const over = [2]f64{ end[0] - hip[0], end[1] - hip[1] };
    const far = between(hip, end);
    const out: f64 = if (over[0] >= 0) 1 else -1;
    const slack = @max(0, 24 + 2 * float(level) - far) * 0.3;
    const high = of.up * 0.5 + slack * 0.25 + @as(f64, if (far > 30) 5 else 0);
    var knee = [2]f64{
        hip[0] + over[0] * 0.52 + out * (1.5 + slack),
        hip[1] + over[1] * 0.42 - high,
    };
    var ankle = [2]f64{ end[0] - out * 0.6, end[1] - 4.5 };
    // the outer posts of the ring bow up and come down steep: they stand
    if (in_ring and level < 3 and @abs(end[0]) > 20 and of.up < 3) {
        knee = .{ mix(knee[0], hip[0] + over[0] * 0.7, ring), mix(knee[1], hip[1] - 5, ring) };
        ankle = .{ end[0] - out * 0.3, end[1] - 5.5 };
    }
    const thin = in_ring and (foot_y < 0 or !of.near);
    const thick = if (thin) look.leg * 0.8 else look.leg;
    var curve: Curve = undefined;
    curve.through(&.{ hip, knee, ankle, .{ end[0] + out * 1.8, end[1] } });
    const tones = if (of.near) look.near_leg else look.far_leg;
    tentacle(shape, &curve, thick, look.foot, tones, null);
    curve.through(&.{ hip, knee, ankle, end });
    if (level == 2) thorn(shape, &curve, whole(i32, out));
    if (level == 3 or in_ring) heat(shape, &curve, if (in_ring) 0.55 else 0.8);

    shape.cut_below((if (of.led) @max(foot_y, 0) else foot_y) + 1);
    shape.outline(.ink);
    shape.lower(px(ground.y));
}

// bone at the knee, as his arms have
fn thorn(shape: *AlienShape, curve: *const Curve, out: i32) void {
    const at = curve.at[whole(usize, float(curve.n) * 0.42)];
    for ([_][2]i32{ .{ 2, 1 }, .{ 3, 1 }, .{ 4, 2 } }) |bone| {
        shape.put(px(at[0]) + out * bone[0], px(at[1]) - bone[1], .snow);
    }
}

fn heat(shape: *AlienShape, curve: *const Curve, from: f64) void {
    const count = float(curve.n);
    for (curve.places(), 0..) |at, i| {
        const k = float(i);
        if (k <= count * from) continue;
        const past_red = k >= count * (from + 0.12);
        const hottest: palette.Color = if (k < count * 0.93) .orange else .sand;
        const hot: palette.Color = if (past_red) hottest else .red;
        shape.put_at(at[0], at[1], hot);
    }
}

/// an arm as it was at a frame; `flies`: on its way out
pub const Seen = struct { way: Arm.Way, flies: bool };

/// frames an arm is still seen where it was, and those it is asked of
const smear_frames = 2;
pub const seen_frames = smear_frames + 2;

/// the arm smears itself: seen again where it was, thinner and darker each time, and its end
/// leaves a tail; `seen` its last frames, the newest last
pub fn draw_smear(shape: *AlienShape, seen: []const Seen, level: u2) void {
    const look = &looks[level - 1];
    const last = seen.len - 1;
    // the steps on its way out, by the frame they end on
    var steps: [smear_frames + 1]usize = undefined;
    var n: usize = 0;
    for (@max(1, last -| smear_frames)..last + 1) |i| if (seen[i].flies) {
        steps[n] = i;
        n += 1;
    };
    if (last == 0 or n == 0) return;
    const age = last - steps[n - 1];
    if (age == 0) {
        if (n > 1) ghost(shape, &halfway(seen, steps[n - 2]), look, 2);
        ghost(shape, &seen[last - 1].way, look, 1);
        ghost(shape, &halfway(seen, last), look, 0);
    }
    var tail: AlienShape = undefined;
    tail.clear();
    var curve: Curve = undefined;
    var ends: [smear_frames + 2][2]f64 = undefined;
    ends[0] = end_of(&seen[steps[0] - 1]);
    for (steps[0..n], ends[1..][0..n]) |step, *end| end.* = end_of(&seen[step]);
    if (n > 1) curve.through(ends[0 .. n + 1]) else curve.straight(ends[0], ends[1]);
    streak(&tail, &curve, look, level, look.tail_px * ([_]f64{ 1, 0.55, 0.25 })[age]);
    tail.edge(look.tail_edge);
    shape.lay(&tail);
}

fn end_of(seen: *const Seen) [2]f64 {
    const end = seen.way[Arm.joints - 1];
    return .{ end[0], -end[1] };
}

// between the frame `at` and the one before it
fn halfway(seen: []const Seen, at: usize) Arm.Way {
    var out: Arm.Way = undefined;
    for (&out, &seen[at - 1].way, &seen[at].way) |*to, a, b| {
        to.* = .{ mix(a[0], b[0], 0.45), mix(a[1], b[1], 0.45) };
    }
    return out;
}

// torn from the root on it would be loose px under his body: it begins a third of its way out
fn ghost(shape: *AlienShape, way: *const Arm.Way, look: *const Look, comptime k: u2) void {
    const root = 3 + @as(usize, k);
    var down: [Arm.joints - root][2]f64 = undefined;
    for (&down, way[root..]) |*to, from| to.* = .{ from[0], -from[1] };
    var curve: Curve = undefined;
    curve.through(&down);
    const thick = look.root * ([_]f64{ 0.62, 0.46, 0.32 })[k];
    for (curve.places(), 0..) |at, i| {
        const g = float(i) / float(curve.n);
        if (g <= 0.3) continue;
        const half = mix(thick, 0.8, g) / 2;
        var v: f64 = -2;
        while (v <= 2) : (v += 1) {
            if (@abs(v) > half + 0.3) continue;
            if (soft(at[0], at[1] + v, 5 + @as(u32, k)) <= 0.55 - g * 1.1) continue;
            shape.put_at(at[0], at[1] + v, look.ghosts[k]);
        }
    }
}

fn streak(shape: *AlienShape, curve: *const Curve, look: *const Look, level: u2, long: f64) void {
    const all = curve.places();
    const tail = all[all.len -| number.count_of(long)..];
    const count = float(tail.len);
    const tones = float(look.tail.len);
    for (tail, 0..) |at, i| {
        const g = (count - float(i)) / count;
        const half = number.power(0.6, 1 - g) * (1.1 + 0.35 * float(level));
        for (0..5) |column| for (0..5) |row| {
            const u = float(column) - 2;
            const v = float(row) - 2;
            const off = trig.hypot(u, v);
            if (off > half) continue;
            if (g >= 0.5 and soft(at[0] + u, at[1] + v, 3) <= g - 0.35) continue;
            const tone = @min(look.tail.len - 1, whole(usize, (g + off * 0.1) * tones));
            shape.put(px(at[0]) + whole(i32, u), px(at[1]) + whole(i32, v), look.tail[tone]);
        };
    }
}

/// the end of a leg on a hard way, `past` its places, the newest last: white ahead, torn behind
pub fn draw_lash(shape: *AlienShape, past: []const [2]f64, level: u2) void {
    if (between(past[0], past[past.len - 1]) < 6) return;
    var curve: Curve = undefined;
    curve.through(past);
    const wide = 5 + float(level);
    const count = float(curve.n);
    for (curve.places(), 0..) |at, i| {
        const share = float(i) / count;
        const across = curve.lit(i);
        const half = wide / 2 * number.power(0.7, share);
        var off = -half;
        while (off <= half) : (off += 0.5) {
            const x = number.half_even(at[0] + across[0] * off);
            const y = number.half_even(at[1] + across[1] * off);
            if (soft(x, y, 3) >= share * 2.2) continue;
            shape.put_at(x, y, cooled(1 - share + @abs(off) / wide * 0.7));
        }
    }
    shape.edge(.wine);
}

fn cooled(cold: f64) palette.Color {
    if (cold < 0.3) return .snow;
    if (cold < 0.5) return .sand;
    return if (cold < 0.78) .orange else .red;
}

// noise without steps, its cells 3 px, at any point
fn soft(x: f64, y: f64, seed: u32) f64 {
    const i: i32 = whole(i32, @floor(x / 3));
    const j: i32 = whole(i32, @floor(y / 3));
    const u = x / 3 - @floor(x / 3);
    const over = mix(number.noise(i, j, seed), number.noise(i + 1, j, seed), u);
    const under = mix(number.noise(i, j + 1, seed), number.noise(i + 1, j + 1, seed), u);
    return mix(over, under, y / 3 - @floor(y / 3));
}

fn between(a: [2]f64, b: [2]f64) f64 {
    return @sqrt((b[0] - a[0]) * (b[0] - a[0]) + (b[1] - a[1]) * (b[1] - a[1]));
}

fn far_or_one(over: [2]f64) f64 {
    const far = @sqrt(over[0] * over[0] + over[1] * over[1]);
    return if (far == 0) 1 else far;
}

fn px(value: f64) i32 {
    return whole(i32, number.half_even(value));
}

fn whole(comptime T: type, value: f64) T {
    return @intFromFloat(value);
}

fn float(value: anytype) f64 {
    return @floatFromInt(value);
}
