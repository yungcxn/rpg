//! tests: the collie's drive curve and the herd's night bedding

const std = @import("std");
const robots = @import("../robots.zig");
const grid = @import("../../land/world/grid.zig");
const Herd = @import("Herd.zig");
const bend = @import("bend.zig");

const Robots = robots.Robots;
const t = std.testing;
const open_field: grid.Solid = @splat(false);
const far = [2]f32{ 2000, 2000 };
const drive = robots.creatures.get(.collie).attacks[1];
const home = [2]f32{ 300, 300 };

fn cross(a: [2]f32, b: [2]f32) f32 {
    return a[0] * b[1] - a[1] * b[0];
}

const Run = struct { end: [2]f32, bulge: f32, length: f32, ticks: usize };

fn drive_run(chord: [2]f32, drift: [2]f32) !Run {
    var r = Robots.init(&.{home}, &.{.collie});
    r.state[0] = .windup;
    r.timer[0] = 1;
    r.pick[0] = 1;
    r.aim[0] = chord;
    r.drift = drift;
    const from = r.pos[0];
    try t.expectEqual(robots.Event.lunge, r.update(0, far, 0, &open_field).?);
    var run: Run = .{ .end = from, .bulge = 0, .length = 0, .ticks = 0 };
    while (r.state[0] == .lunge) : (run.ticks += 1) {
        const was = r.pos[0];
        _ = r.update(0, far, 0, &open_field);
        const off = cross(chord, .{ r.pos[0][0] - from[0], r.pos[0][1] - from[1] });
        if (@abs(off) > @abs(run.bulge)) run.bulge = off;
        run.length += std.math.hypot(r.pos[0][0] - was[0], r.pos[0][1] - was[1]);
    }
    run.end = .{ r.pos[0][0] - from[0], r.pos[0][1] - from[1] };
    return run;
}

test "the drive curves out to the side the player heads for and ends on its locked line" {
    const steps = 16;
    for (0..steps) |a| for (0..steps) |d| {
        const ang = 2 * std.math.pi * @as(f32, @floatFromInt(a)) / steps;
        const chord = [2]f32{ @cos(ang), @sin(ang) };
        const heads = bend.turn(chord, 2 * std.math.pi * @as(f32, @floatFromInt(d)) / steps);
        const drift = [2]f32{ heads[0] * 1.2, heads[1] * 1.2 };
        const run = try drive_run(chord, drift);
        try t.expectEqual(@as(usize, drive.active), run.ticks);
        try t.expectApproxEqAbs(drive.speed * drive.active, run.length, 0.01);
        try t.expect(@abs(cross(chord, run.end)) < 0.05);
        const radius = drive.speed * drive.active / (2 * drive.curve);
        try t.expect(@abs(@abs(run.bulge) - radius * (1 - @cos(drive.curve))) < 1);
        const way = cross(chord, drift);
        if (@abs(way) > 0.01) try t.expect(std.math.sign(run.bulge) == std.math.sign(way));
    };
}

test "a still player gets a fixed side per collie; a straight attack never bends" {
    const chord = [2]f32{ 1, 0 };
    try t.expectEqual(@as(f32, 1), bend.side(chord, .{ 0, 0 }, 0));
    try t.expectEqual(@as(f32, -1), bend.side(chord, .{ 0, 0 }, 1));
    try t.expectEqual(@as(f32, 1), bend.side(chord, .{ 3, 0 }, 0));
    for (std.enums.values(robots.Kind)) |kind| {
        for (robots.creatures.get(kind).attacks, 0..) |a, k| {
            const bends = kind == .collie and k == 1;
            try t.expectEqual(bends, a.curve != 0);
        }
    }
}

fn herd_of(n: usize) Robots {
    var homes: [robots.max][2]f32 = undefined;
    var kinds: [robots.max]robots.Kind = undefined;
    homes[0] = home;
    kinds[0] = .collie;
    for (1..n + 1) |k| {
        const dx: f32 = @floatFromInt(k % 4 * 24);
        const dy: f32 = @floatFromInt(k / 4 * 20);
        homes[k] = .{ home[0] - 36 + dx, home[1] + 40 + dy };
        kinds[k] = .grazer;
    }
    return Robots.init(homes[0 .. n + 1], kinds[0 .. n + 1]);
}

test "every herd size gets its own beds on a ring behind the collie, clear of its body" {
    for (1..robots.max) |n| {
        var r = herd_of(n);
        r.quiet = true;
        try t.expectEqual(home, r.herd.bed(&r, 0).?);
        const body = r.body_of(0);
        for (1..n + 1) |i| {
            const b = r.herd.bed(&r, i).?;
            const half = r.row(i).size / 2;
            const ring = [2]f32{ home[0] + 16, home[1] + 16 - Herd.bed_behind_px };
            const d = std.math.hypot(b[0] + half - ring[0], b[1] + half - ring[1]);
            try t.expectApproxEqAbs(Herd.bed_ring_px, d, 0.01);
            try t.expect(b[1] + r.row(i).body[1] + r.row(i).body[3] < body[1] + body[3]);
            for (1..i) |j| {
                const o = r.herd.bed(&r, j).?;
                try t.expect(std.math.hypot(b[0] - o[0], b[1] - o[1]) > 8);
            }
        }
    }
}

test "at night the herd beds down, the collie lies at home watching; day wakes them" {
    var r = herd_of(4);
    r.quiet = true;
    for (0..600) |k| for (0..r.n) |i| {
        _ = r.update(i, far, @intCast(k), &open_field);
    };
    try t.expectEqual(home, r.pos[0]);
    try t.expectEqual(Herd.watch, r.face[0]);
    for (0..r.n) |i| {
        const b = r.herd.bed(&r, i).?;
        try t.expect(std.math.hypot(r.pos[i][0] - b[0], r.pos[i][1] - b[1]) < 0.5);
        try t.expectEqual(robots.State.patrol, r.state[i]);
        try t.expect(!r.walked[i]);
    }
    const near = [2]f32{ r.middle(0)[0], r.middle(0)[1] + 60 };
    try t.expectEqual(robots.Event.alert, r.update(0, near, 600, &open_field).?);
    try t.expectEqual(@as(?[2]f32, null), r.herd.bed(&r, 1));
    r = herd_of(4);
    r.quiet = true;
    for (0..600) |k| for (0..r.n) |i| {
        _ = r.update(i, far, @intCast(k), &open_field);
    };
    r.quiet = false;
    var moved = false;
    for (600..900) |k| for (1..r.n) |i| {
        _ = r.update(i, far, @intCast(k), &open_field);
        moved = moved or r.walked[i];
    };
    try t.expect(moved);
}

test "a grazer with no leader never beds; a lone one or a scattered herd wanders on" {
    var r = Robots.init(&.{home}, &.{.grazer});
    r.quiet = true;
    try t.expectEqual(@as(?[2]f32, null), r.herd.bed(&r, 0));
    var h = herd_of(2);
    h.quiet = true;
    h.state[0] = .down;
    try t.expectEqual(@as(?[2]f32, null), h.herd.bed(&h, 1));
}
