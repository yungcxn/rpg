//! the moves every slot of the fangs shares: ready, bite, throw, pull, and the turn it ends in

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const twin_grip = @import("twin_grip.zig");
const duel = @import("duel.zig");

const Key = duel.Key;
const View = duel.View;
const Pose = duel.Pose;
const float = duel.float;
const since = duel.since;
const ground = duel.ground;

pub const ready = [_]Key{ .{ .move = "idle", .hold = 5 }, .{ .move = "fg_set", .hold = 5 } };
pub const calm = [_]Key{
    .{ .move = "fg_set", .frame = 5, .hold = 8 },
    .{ .move = "idle", .hold = 110 },
};

/// jaws wide, shut with a lunge that ends at `to`
pub fn bite(
    comptime from: f64,
    comptime to: f64,
    comptime hold: u8,
    comptime left: twin_grip.Bare,
) [4]Key {
    return .{
        .{ .move = "fg_hunt", .hold = 1, .x = from },
        .{ .move = "fg_hunt", .frame = 1, .hold = 3, .x = from - 1 },
        .{ .move = "fg_hunt", .frame = 2, .hold = 3, .x = from - 2 },
        .{ .move = "fg_bite", .frame = 1, .hold = hold, .x = to, .out = .cubic, .bare = left },
    };
}

/// a fang thrown from the hip: his arm goes back low, further back as he leans away, and lets go
pub fn cast_out(
    comptime from: f64,
    comptime to: f64,
    comptime hold: u8,
    comptime left: twin_grip.Bare,
) [3]Key {
    return .{
        .{ .move = "fg_hunt", .frame = 3, .hold = 4, .x = from + 1 },
        .{ .move = "fg_hunt", .frame = 4, .hold = 5, .x = from - 3 },
        .{ .move = "fg_hunt", .frame = 5, .hold = hold, .x = to, .out = .cubic, .bare = left },
    };
}

/// pulled off his feet to the stuck fang, six frames, still in the air at `to`
pub fn pull(comptime from: f64, comptime to: f64, comptime bare: twin_grip.Bare) [4]Key {
    // the hand without a fang reaches for the one that sticks
    const reach: u8 = if (bare == .right) 2 else 0;
    return .{
        .{ .move = "fg_hunt", .hold = 1, .bare = bare },
        .{ .move = "fg_hunt", .frame = 1, .hold = 2, .bare = bare },
        .{
            .move = "fg_fly",
            .frame = reach,
            .hold = 2,
            .x = from + (to - from) * 0.5,
            .lift = 2,
            .bare = bare,
        },
        .{ .move = "fg_fly", .frame = reach + 1, .hold = 2, .x = to, .lift = 1, .bare = bare },
    };
}

/// he goes past foes on a line of the field nearer to us, they stand on one further up
pub const lane = ground + 4;
pub const far = ground - 5;
pub fn past(comptime keys: anytype) @TypeOf(keys) {
    var out = keys;
    for (&out) |*key| key.y = lane;
    return out;
}

pub fn seen(comptime view: usize) []const u8 {
    return "arm_fg_view" ++ &[_]u8{'0' + @as(u8, view % 8)};
}
pub const views = [8][]const u8{
    seen(0), seen(1), seen(2), seen(3), seen(4), seen(5), seen(6), seen(7),
};

/// the turns he makes on his way, each `turns` frames long; what is left of the pull carries him
pub const Turning = struct {
    at: usize,
    turns: []const u8,
    // how many of the turns at the end are the slowing ones
    slows: usize = 2,
    from: f64,
    // px a frame as he comes out of the pull, and walking
    rush: f64 = 9,
    walks: f64 = 1.2,
    r: f64 = 21,

    pub fn long(s: Turning) usize {
        var n: usize = 0;
        for (s.turns) |turn| n += turn;
        return n;
    }

    pub fn end(s: Turning) usize {
        return s.at + s.long();
    }

    pub fn grinds(s: Turning) usize {
        var n: usize = 0;
        for (s.turns[0 .. s.turns.len - s.slows]) |turn| n += turn;
        return n;
    }

    pub fn x(s: Turning, age: usize) f64 {
        var at = s.from;
        var speed = s.rush;
        for (0..age + 1) |_| {
            at += speed;
            speed = s.walks + (speed - s.walks) * 0.6;
        }
        return at;
    }

    const Now = struct { turn: usize, age: usize, degrees: f64 };
    /// how far round he is, against the clock
    pub fn now(s: Turning, age: usize) Now {
        var left = age;
        for (s.turns, 0..) |turn, k| {
            if (left < turn) return .{
                .turn = k,
                .age = left,
                .degrees = 360 * (float(k) + float(left + 1) / float(turn)),
            };
            left -= turn;
        }
        return .{ .turn = s.turns.len, .age = left, .degrees = 360 * float(s.turns.len) };
    }
};

/// he faces us and away in eighths, leaning out more the faster he goes
pub fn turned(poses: *[132]Pose, s: Turning) void {
    for (poses[s.at..s.end()], 0..) |*pose, age| {
        const now = s.now(age);
        const quick = s.turns[now.turn] < 7;
        pose.move = views[@intFromFloat(@mod(@trunc(now.degrees / 45 + 0.01), 8))];
        pose.frame = if (quick) 4 else 1;
        pose.x = @round(s.x(age));
        pose.lift = 0;
        pose.bare = .none;
    }
    for (poses[s.end()..]) |*pose| pose.x += @round(s.x(s.long() - 1)) - s.from;
}

/// the light the two blades drag round him: it grows out of the end of the pull's streak, each
/// tap throws it wider, and it is eaten as he stops
pub fn dragged(v: View, s: Turning, side: twin_grip.Side) void {
    const age = since(v.t, s.at) orelse return;
    const over = age -| (s.long() - 1);
    if (over > 3) return;
    const now = s.now(@min(age, s.long() - 1));
    const at: [2]f64 = .{ @round(s.x(@min(age, s.long() - 1))), ground - 9 };
    const look = v.look();
    const pace = s.turns[@min(now.turn, s.turns.len - 1)];
    const slowing = now.turn + s.slows >= s.turns.len;
    // a tap: wider at once, then back
    const tapped = 5 * std.math.pow(f64, 0.72, float(now.age));
    const r = s.r + (if (slowing) 0 else tapped) + @min(3, float(now.turn));
    const span = @min(now.degrees + 50, if (pace < 5) @as(f64, 172) else 150);
    const eat = 0.3 * float(over) + if (now.turn + 1 >= s.turns.len) 0.05 * float(now.age) else 0;
    const closed = v.act.level == 3 and pace < 5;
    // level 2: the two blades go round on two planes, a cross of rings
    const tilts: []const f64 = if (v.act.level == 2 and now.turn > 0) &.{ 15, -15 } else &.{5};
    for (0..2) |k| {
        // the second blade's light opens half a turn after the first
        if (k == 1 and now.degrees < 200) continue;
        const head = 90 - now.degrees + 180 * float(k);
        const tilt = tilts[k % tilts.len];
        twin_grip.sweep(v.c, .{
            .at = at,
            .rx = r,
            .ry = r * 0.4,
            .tilt = tilt,
            .a0 = head + span,
            .a1 = head,
            .thick = if (slowing) 6 else 10 - 3 * @min(1, float(now.age) / float(pace)),
            .eat = eat,
            .bands = look.bands,
            .side = side,
            .seed = k,
        });
        if (!closed) continue;
        for (0..4) |n| {
            const a = (head + 20 + 42 * float(n)) * std.math.pi / 180.0;
            if ((@sin(a) >= 0) != (side == .front)) continue;
            const root: [2]f64 = .{ @cos(a) * r, @sin(a) * r * 0.4 };
            const lean = std.math.atan2(root[1] * 1.6, root[0]) * 180 / std.math.pi + 40;
            twin_grip.blade(v.c, .{ at[0] + root[0], at[1] + root[1] }, lean, .{
                .len = 9 - float(n),
                .half = &.{ 2.8, 1.7, 0.5 },
                .ramp = &.{ .sand, .snow },
            });
        }
    }
}

/// what a turn throws off: grass, and the level's own pieces off the ring's edge
pub fn shed(v: View, s: Turning) void {
    const look = v.look();
    var start = s.at;
    for (s.turns, 0..) |turn, k| {
        if (k + s.slows < s.turns.len) for (0..2) |half| {
            const at = start + turn * half / 2;
            const x = s.x(at - s.at);
            duel.mown(v, at + 1, x + @as(f64, if (half == 0) 12 else -12));
            if (since(v.t, at)) |age| twin_grip.bits(v.c, age, .{
                .at = .{ x + @as(f64, if (half == 0) s.r else -s.r), ground - 9 },
                .n = 1 + v.act.level,
                .seed = at * 3,
                .life = 11 + 3 * float(v.act.level),
                .dir = if (half == 0) -55 else -125,
                .spread = 40,
                .far = 14 + 4 * float(v.act.level),
                .fall = if (v.act.level == 3) 0.34 else 0.14,
                .ramp = look.embers,
                .shape = look.shape,
            });
        };
        start += turn;
    }
    const stop = s.end();
    const x = s.x(s.long() - 1);
    duel.dust(v, x + 6, stop, 8);
    if (since(v.t, stop)) |age| {
        twin_grip.furrow(v.c, x - 16, x + 4, ground + 1, age, 20);
    }
}

pub const Streak = struct { at: usize, from: [2]f64, to: [2]f64, wide: f64 = 5 };

/// the light he leaves on a pull, the earth his start throws back
pub fn streaked(v: View, way: Streak) void {
    const age = since(v.t, way.at) orelse return;
    duel.streak(v.c, way.from, way.to, age, way.wide, v.look());
    duel.dust(v, way.from[0], way.at, if (way.to[0] > way.from[0]) -9 else 9);
}
