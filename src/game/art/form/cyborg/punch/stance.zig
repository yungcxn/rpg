//! the punch's clock: a move's beats, how far it carries him, where his fist is

// the picture and the hit both ask here, so a blow lands where and when it is seen

const std = @import("std");
const ease = @import("engine:ease.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cyborg_ink = @import("../ink.zig");
const punch_marks = @import("marks.zig");
const sleeve = @import("sleeve.zig");
const flame = @import("flame.zig");

/// ticks a frame of the drawn moves lasts
pub const frame_ticks = 2;

pub const Beat = enum(u8) {
    fall,
    drive,
    in,
    pull,
    in_deep,
    pull_deep,
    breath,
    last,
    push,
    recoil,
    settle,
    tuck,
    up,
    cock,
    dive,
    sink,
    bury,
    wrench,
};

/// a move in frames; `hits`: when each lands
pub const Row = struct {
    hits: []const u8,
    recoil: u8,
    end: u8,
    drive: u8 = 0,
    // px: the way to the first hit, on with every hit, with the last one, back after it
    go: f64,
    dig: f64 = 3,
    through: f64 = 4,
    through_long: u8 = 7,
    back: f64 = 2,

    pub fn last(row: Row) u8 {
        return row.hits[row.hits.len - 1];
    }
};

/// the tap, then the five stages (agent/scratch/cyborg3/fist/cues.txt)
pub const rows = [6]Row{
    .{ .drive = 4, .hits = &.{ 5, 10 }, .recoil = 15, .end = 17, .go = 7 },
    .{ .hits = &.{ 4, 12 }, .recoil = 18, .end = 25, .go = 14, .through = 5 },
    .{ .hits = &.{ 4, 9, 17 }, .recoil = 23, .end = 29, .go = 14, .through = 6 },
    .{ .hits = &.{ 4, 9, 14, 22 }, .recoil = 29, .end = 37, .go = 16, .through = 9 },
    .{ .hits = &.{ 4, 9, 13, 17, 24 }, .recoil = 30, .end = 36, .go = 13, .through = 7 },
    .{
        .hits = &.{ 3, 8, 12, 15, 18, 25 },
        .recoil = 35,
        .end = 42,
        .go = 17,
        .through = 24,
        .through_long = 11,
        .back = 4,
    },
};

/// the gut blow: it winds up, dives, is in, bores on, tears loose, stands
pub const gut = struct {
    pub const dive = 4;
    pub const hit = 7;
    pub const bury = 10;
    pub const wrench = 17;
    pub const settle = 22;
    pub const end = 26;
};

pub const Move = union(enum) { ram: u3, gut };

pub const Moment = struct { beat: Beat, age: usize, before: Beat, hit: usize = 0 };

fn beat_at(move: Move, f: usize) struct { Beat, usize } {
    const stage = switch (move) {
        .gut => return .{ switch (f) {
            0...gut.dive - 1 => .cock,
            gut.dive...gut.hit - 1 => .dive,
            gut.hit...gut.bury - 1 => .sink,
            gut.bury...gut.wrench - 1 => .bury,
            gut.wrench...gut.settle - 1 => .wrench,
            else => .settle,
        }, 0 },
        .ram => |stage| stage,
    };
    const row = rows[stage];
    if (f < row.hits[0]) {
        if (f < row.drive) return .{ .tuck, 0 };
        return .{ if (stage > 0 and f < 2) .fall else .drive, 0 };
    }
    const last_hit = row.hits.len - 1;
    if (f >= row.recoil + 6) return .{ .settle, last_hit };
    if (f >= row.recoil) return .{ .recoil, last_hit };
    // a long way on behind the foe: his feet go on too
    const rides = row.through > 14 and f >= row.last() + 5;
    if (rides and (f - row.last()) / 4 % 2 == 1) return .{ .push, last_hit };
    if (f >= row.last()) return .{ .last, last_hit };
    var hit: usize = 0;
    for (row.hits, 0..) |when, i| {
        if (f >= when) hit = i;
    }
    const struck = f - row.hits[hit] < 3;
    if (!struck and hit + 2 == row.hits.len and stage > 0) return .{ .breath, hit };
    if (hit % 2 == 1) return .{ if (struck) .in_deep else .pull_deep, hit };
    return .{ if (struck) .in else .pull, hit };
}

/// frame f of the move and the beat before it
pub fn moment(move: Move, f: usize) Moment {
    const beat, const hit = beat_at(move, f);
    var first = f;
    var before: Beat = if (move == .ram and move.ram > 0) .up else .settle;
    while (first > 0) : (first -= 1) {
        const earlier, const earlier_hit = beat_at(move, first - 1);
        if (earlier == beat and earlier_hit == hit) continue;
        before = earlier;
        break;
    }
    return .{ .beat = beat, .age = f - first, .before = before, .hit = hit };
}

/// the px he has come from where he let go, no foe or wall in the way
pub fn way(move: Move, f: usize) f64 {
    const stage = switch (move) {
        .gut => {
            const part = flame.part;
            return -3 * part(f, 0, gut.dive) + 15 * part(f, gut.dive, gut.hit - gut.dive) +
                5 * part(f, gut.hit, gut.bury - gut.hit) +
                5 * ease.out(.cubic, part(f, gut.bury, gut.wrench - gut.bury)) -
                7 * ease.out(.cubic, part(f, gut.wrench, 5)) - 5 * part(f, gut.settle, 4);
        },
        .ram => |stage| stage,
    };
    const row = rows[stage];
    const run = flame.part(f, row.drive, row.hits[0] - row.drive + 1);
    // the strips' way there is a power of 1.6
    var out = row.go * run * @sqrt(run);
    for (row.hits[1..row.hits.len -| 1]) |hit| out += row.dig * flame.part(f, hit, 2);
    out += row.through * ease.out(.cubic, flame.part(f, row.last(), row.through_long));
    out -= row.back * ease.out(.cubic, flame.part(f, row.recoil, 8));
    if (beat_at(move, f)[0] == .breath) {
        const from = row.hits[row.hits.len - 2] + 3;
        out -= 4 * ease.out(.cubic, flame.part(f, from, row.last() - from));
    }
    return out;
}

const Reach = struct { elbow: [2]f64, fist: [2]f64 };

// from the shoulder as he faces right
fn reach(beat: Beat) Reach {
    return switch (beat) {
        .fall => .{ .elbow = .{ -10, -4 }, .fist = .{ -16, -9 } },
        .drive => .{ .elbow = .{ -11, 0 }, .fist = .{ -4, 1 } },
        .in => .{ .elbow = .{ 4, 1 }, .fist = .{ 12, 1 } },
        .pull => .{ .elbow = .{ -3, 1 }, .fist = .{ 5, 1 } },
        .in_deep => .{ .elbow = .{ 5, -2 }, .fist = .{ 13, -2 } },
        .pull_deep => .{ .elbow = .{ -4, -1 }, .fist = .{ 4, -1 } },
        .breath => .{ .elbow = .{ -17, -5 }, .fist = .{ -13, -1 } },
        .last, .push => .{ .elbow = .{ 7, 1 }, .fist = .{ 17, 1 } },
        .recoil => .{ .elbow = .{ 2, -3 }, .fist = .{ 9, -7 } },
        .settle => .{ .elbow = .{ 0, 4 }, .fist = .{ 6, 5 } },
        .tuck => .{ .elbow = .{ -7, 0 }, .fist = .{ -1, 2 } },
        .up => .{ .elbow = .{ -8, -7 }, .fist = .{ -10, -17 } },
        .cock => .{ .elbow = .{ -11, -4 }, .fist = .{ -15, 1 } },
        .dive => .{ .elbow = .{ -11, -2 }, .fist = .{ -14, 3 } },
        .sink => .{ .elbow = .{ 4, 3 }, .fist = .{ 12, 0 } },
        .bury => .{ .elbow = .{ 5, 2 }, .fist = .{ 14, -2 } },
        .wrench => .{ .elbow = .{ -7, 2 }, .fist = .{ 1, 0 } },
    };
}

/// from the front and behind ahead is down and up the screen, foreshortened; his arm hangs out
/// at his side
fn seen(dir: SheetStrip.Dir, to: [2]f64) [2]f64 {
    const short = 0.8;
    return switch (dir) {
        .right => to,
        .left => .{ -to[0], to[1] },
        .down => .{ -0.12 * @max(0, -to[0]), to[1] + short * to[0] },
        .up => .{ 0.12 * @max(0, -to[0]), to[1] - short * to[0] },
    };
}

/// the arm from his feet as the body's cell `spot` stands
pub fn joints(now: Moment, spot: usize, dir: SheetStrip.Dir) sleeve.Joints {
    const facing: usize = switch (dir) {
        .right, .left => 0,
        .down => 1,
        .up => 2,
    };
    const mark = punch_marks.shoulder[facing][spot];
    const x: f64 = @floatFromInt(if (dir == .left) -1 - @as(i32, mark[0]) else mark[0]);
    const shoulder = [2]f64{ x, @floatFromInt(mark[1]) };
    const slow: usize = switch (now.beat) {
        .in, .in_deep, .last, .push, .sink, .bury, .dive => 1,
        .pull, .pull_deep, .fall, .drive => 2,
        .tuck, .wrench => 3,
        .up, .breath, .recoil, .settle, .cock => 5,
    };
    const u = ease.out(.cubic, flame.part(now.age, 0, slow));
    const from = reach(now.before);
    const to = reach(now.beat);
    const elbow = seen(dir, cyborg_ink.mix(from.elbow, to.elbow, u));
    const fist = seen(dir, cyborg_ink.mix(from.fist, to.fist, u));
    const side = dir == .right or dir == .left;
    return .{
        .shoulder = shoulder,
        .elbow = .{ shoulder[0] + elbow[0], shoulder[1] + elbow[1] },
        .fist = .{
            shoulder[0] + fist[0],
            if (side) @min(shoulder[1] + fist[1], -4) else shoulder[1] + fist[1],
        },
    };
}

test "stance: every move starts where he stands and never jumps more than its first rush" {
    const t = std.testing;
    for (0..rows.len) |stage| {
        const move: Move = .{ .ram = @intCast(stage) };
        var before: f64 = 0;
        for (0..rows[stage].end) |f| {
            const now = way(move, f);
            try t.expect(@abs(now - before) < 13);
            before = now;
        }
        for (rows[stage].hits, 0..) |hit, i| {
            const struck = moment(move, hit);
            try t.expect(struck.hit == i and struck.age == 0);
        }
    }
}
