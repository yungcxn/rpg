//! tests: the collie's drive curve and the herd's night bedding

const std = @import("std");
const Mobs = @import("../Mobs.zig");
const world_grid = @import("../../world/grid.zig");
const Herd = @import("Herd.zig");
const collie_drive = @import("collie_drive.zig");
const types = @import("types.zig");
const kinds = @import("kinds.zig");

const t = std.testing;
const open_field: world_grid.Tiles.Solid = @splat(false);
const far = @Vector(2, f32){ 2000, 2000 };
const drive = kinds.table.get(.collie).attacks[1];
const home = @Vector(2, f32){ 300, 300 };

fn cross(first: @Vector(2, f32), second: @Vector(2, f32)) f32 {
    return first[0] * second[1] - first[1] * second[0];
}

const Run = struct { end: @Vector(2, f32), bulge: f32, length: f32, ticks: usize };

fn drive_run(chord: @Vector(2, f32), drift: @Vector(2, f32)) !Run {
    var mobs = Mobs.init(&.{home}, &.{.collie});
    mobs.state[0] = .windup;
    mobs.timer[0] = 1;
    mobs.pick[0] = 1;
    mobs.aim[0] = chord;
    mobs.drift = drift;
    const from = mobs.pos[0];
    try t.expectEqual(types.Event.lunge, mobs.update(0, far, 0, &open_field, &open_field).?);
    var run: Run = .{ .end = from, .bulge = 0, .length = 0, .ticks = 0 };
    while (mobs.state[0] == .lunge) : (run.ticks += 1) {
        const was = mobs.pos[0];
        _ = mobs.update(0, far, 0, &open_field, &open_field);
        const off = cross(chord, mobs.pos[0] - from);
        if (@abs(off) > @abs(run.bulge)) run.bulge = off;
        run.length += std.math.hypot(mobs.pos[0][0] - was[0], mobs.pos[0][1] - was[1]);
    }
    run.end = mobs.pos[0] - from;
    return run;
}

test "the drive curves out to the side the player heads for and ends on its locked line" {
    const steps = 16;
    for (0..steps) |aim_step| for (0..steps) |drift_step| {
        const angle = 2 * std.math.pi * @as(f32, @floatFromInt(aim_step)) / steps;
        const chord = @Vector(2, f32){ @cos(angle), @sin(angle) };
        const heads = collie_drive.turn(
            chord,
            2 * std.math.pi * @as(f32, @floatFromInt(drift_step)) / steps,
        );
        const drift = @Vector(2, f32){ heads[0] * 1.2, heads[1] * 1.2 };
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
    const chord = @Vector(2, f32){ 1, 0 };
    try t.expectEqual(@as(f32, 1), collie_drive.side(chord, .{ 0, 0 }, 0));
    try t.expectEqual(@as(f32, -1), collie_drive.side(chord, .{ 0, 0 }, 1));
    try t.expectEqual(@as(f32, 1), collie_drive.side(chord, .{ 3, 0 }, 0));
    for (std.enums.values(types.Kind)) |kind| {
        for (kinds.table.get(kind).attacks, 0..) |attack, k| {
            const bends = kind == .collie and k == 1;
            try t.expectEqual(bends, attack.curve != 0);
        }
    }
}

fn herd_of(size: usize) Mobs {
    var homes: [types.max][2]f32 = undefined;
    var herd_kinds: [types.max]types.Kind = undefined;
    homes[0] = home;
    herd_kinds[0] = .collie;
    for (1..size + 1) |k| {
        const dx: f32 = @floatFromInt(k % 4 * 24);
        const dy: f32 = @floatFromInt(k / 4 * 20);
        homes[k] = .{ home[0] - 36 + dx, home[1] + 40 + dy };
        herd_kinds[k] = .grazer;
    }
    return Mobs.init(homes[0 .. size + 1], herd_kinds[0 .. size + 1]);
}

test "every herd size gets its own beds on a ring behind the collie, clear of its body" {
    for (1..types.max) |size| {
        var mobs = herd_of(size);
        mobs.quiet = true;
        try t.expectEqual(home, mobs.herd.bed(&mobs, 0).?);
        const body = mobs.body_of(0);
        for (1..size + 1) |i| {
            const bed = mobs.herd.bed(&mobs, i).?;
            const half = mobs.row(i).size / 2;
            const ring = @Vector(2, f32){ home[0] + 16, home[1] + 16 - Herd.bed_behind_px };
            const distance = std.math.hypot(bed[0] + half - ring[0], bed[1] + half - ring[1]);
            try t.expectApproxEqAbs(Herd.bed_ring_px, distance, 0.01);
            try t.expect(bed[1] + mobs.row(i).body[1] + mobs.row(i).body[3] < body[1] + body[3]);
            for (1..i) |j| {
                const other_bed = mobs.herd.bed(&mobs, j).?;
                try t.expect(std.math.hypot(bed[0] - other_bed[0], bed[1] - other_bed[1]) > 8);
            }
        }
    }
}

test "at night the herd beds down, the collie lies at home watching; day wakes them" {
    var mobs = herd_of(4);
    mobs.quiet = true;
    for (0..600) |k| for (0..mobs.n) |i| {
        _ = mobs.update(i, far, @intCast(k), &open_field, &open_field);
    };
    try t.expectEqual(home, mobs.pos[0]);
    try t.expectEqual(Herd.watch, mobs.face[0]);
    for (0..mobs.n) |i| {
        const bed = mobs.herd.bed(&mobs, i).?;
        try t.expect(std.math.hypot(mobs.pos[i][0] - bed[0], mobs.pos[i][1] - bed[1]) < 0.5);
        try t.expectEqual(types.State.patrol, mobs.state[i]);
        try t.expect(!mobs.walked[i]);
    }
    const near = @Vector(2, f32){ mobs.middle(0)[0], mobs.middle(0)[1] + 60 };
    try t.expectEqual(types.Event.alert, mobs.update(0, near, 600, &open_field, &open_field).?);
    try t.expectEqual(@as(?@Vector(2, f32), null), mobs.herd.bed(&mobs, 1));
    mobs = herd_of(4);
    mobs.quiet = true;
    for (0..600) |k| for (0..mobs.n) |i| {
        _ = mobs.update(i, far, @intCast(k), &open_field, &open_field);
    };
    mobs.quiet = false;
    var moved = false;
    for (600..900) |k| for (1..mobs.n) |i| {
        _ = mobs.update(i, far, @intCast(k), &open_field, &open_field);
        moved = moved or mobs.walked[i];
    };
    try t.expect(moved);
}

test "a grazer with no leader never beds; a lone one or a scattered herd wanders on" {
    var mobs = Mobs.init(&.{home}, &.{.grazer});
    mobs.quiet = true;
    try t.expectEqual(@as(?@Vector(2, f32), null), mobs.herd.bed(&mobs, 0));
    var herd_mobs = herd_of(2);
    herd_mobs.quiet = true;
    herd_mobs.state[0] = .down;
    try t.expectEqual(@as(?@Vector(2, f32), null), herd_mobs.herd.bed(&herd_mobs, 1));
}
