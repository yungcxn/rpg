//! tests: the collie's drive curve and the herd's night bedding

const std = @import("std");
const Mobs = @import("../Mobs.zig");
const world_grid = @import("../../world/grid.zig");
const Herd = @import("Herd.zig");
const collie_drive = @import("collie_drive.zig");
const entity_mob = @import("../mob.zig");
const mob_kind = @import("kind.zig");
const fixed = @import("engine:fixed.zig");

const t = std.testing;
const open_field: world_grid.Tiles.Solid = .empty;
const far = fixed.from_px(.{ 2000, 2000 });
const drive = mob_kind.table.get(.collie).attacks[1];
const home = [2]i32{ 300, 300 };

// in px floats: the drive's run measured against the float circle it rounds
fn cross(first: @Vector(2, f32), second: @Vector(2, f32)) f32 {
    return first[0] * second[1] - first[1] * second[0];
}

const Run = struct { end: @Vector(2, f32), bulge: f32, length: f32, ticks: usize };

fn drive_run(chord: @Vector(2, i32), drift: @Vector(2, i32)) !Run {
    var mobs = Mobs.init(&.{home}, &.{.collie});
    mobs.state[0] = .windup;
    mobs.timer[0] = 1;
    mobs.pick[0] = 1;
    mobs.aim[0] = chord;
    mobs.target_drift = drift;
    const way = fixed.to_float(chord);
    const from = fixed.to_float(mobs.pos[0]);
    try t.expectEqual(entity_mob.Event.lunge, mobs.update(0, far, 0, &open_field, &open_field).?);
    var run: Run = .{ .end = from, .bulge = 0, .length = 0, .ticks = 0 };
    while (mobs.state[0] == .lunge) : (run.ticks += 1) {
        const was = fixed.to_float(mobs.pos[0]);
        _ = mobs.update(0, far, 0, &open_field, &open_field);
        const now = fixed.to_float(mobs.pos[0]);
        const off = cross(way, now - from);
        if (@abs(off) > @abs(run.bulge)) run.bulge = off;
        run.length += std.math.hypot(now[0] - was[0], now[1] - was[1]);
    }
    run.end = fixed.to_float(mobs.pos[0]) - from;
    return run;
}

test "the drive curves out to the side the player heads for and ends on its locked line" {
    const steps = 16;
    const speed = fixed.float_of(drive.speed);
    for (0..steps) |aim_step| for (0..steps) |drift_step| {
        const angle = 2 * std.math.pi * @as(f32, @floatFromInt(aim_step)) / steps;
        const chord = fixed.turn_of(angle);
        const drift_angle = 2 * std.math.pi * @as(f32, @floatFromInt(drift_step)) / steps;
        const heads = fixed.rotate(chord, fixed.turn_of(drift_angle));
        const drift = fixed.scale(heads, fixed.sub(1.2));
        const run = try drive_run(chord, drift);
        const way = fixed.to_float(chord);
        try t.expectEqual(@as(usize, drive.active), run.ticks);
        try t.expectApproxEqAbs(speed * drive.active, run.length, 0.1);
        try t.expect(@abs(cross(way, run.end)) < 1);
        const radius = speed * drive.active / (2 * drive.curve);
        try t.expect(@abs(@abs(run.bulge) - radius * (1 - @cos(drive.curve))) < 1);
        const side = cross(way, fixed.to_float(drift));
        if (@abs(side) > 0.01) try t.expect(std.math.sign(run.bulge) == std.math.sign(side));
    };
}

test "a still player gets a fixed side per collie; a straight attack never bends" {
    const chord = @Vector(2, i32){ fixed.one, 0 };
    try t.expectEqual(1, collie_drive.side(chord, .{ 0, 0 }, 0));
    try t.expectEqual(-1, collie_drive.side(chord, .{ 0, 0 }, 1));
    try t.expectEqual(1, collie_drive.side(chord, .{ 3 * fixed.one, 0 }, 0));
    for (std.enums.values(entity_mob.Kind)) |kind_of_mob| {
        for (mob_kind.table.get(kind_of_mob).attacks, 0..) |attack, k| {
            const bends = kind_of_mob == .collie and k == 1;
            try t.expectEqual(bends, attack.curve != 0);
        }
    }
}

fn herd_of(size: usize) Mobs {
    var homes: [entity_mob.max][2]i32 = undefined;
    var herd_kinds: [entity_mob.max]entity_mob.Kind = undefined;
    homes[0] = home;
    herd_kinds[0] = .collie;
    for (1..size + 1) |k| {
        const dx: i32 = @intCast(k % 4 * 24);
        const dy: i32 = @intCast(k / 4 * 20);
        homes[k] = .{ home[0] - 36 + dx, home[1] + 40 + dy };
        herd_kinds[k] = .grazer;
    }
    return Mobs.init(homes[0 .. size + 1], herd_kinds[0 .. size + 1]);
}

test "every herd size gets its own beds on a ring behind the collie, clear of its body" {
    for (1..Herd.most + 1) |size| {
        var mobs = herd_of(size);
        mobs.quiet = true;
        try t.expectEqual(fixed.from_px(home), mobs.herd.bed(&mobs, 0).?);
        const body = mobs.body_of(0);
        const ring = mobs.home_middle(0) - @Vector(2, i32){ 0, Herd.bed_behind };
        for (1..size + 1) |i| {
            const bed = mobs.herd.bed(&mobs, i).?;
            const bed_middle = bed + mobs.home_middle(i) - mobs.home[i];
            const off_ring = fixed.distance(bed_middle, ring) - Herd.bed_ring;
            try t.expect(@abs(off_ring) <= 1);
            const own_body = mobs.row(i).body;
            try t.expect(fixed.px(bed)[1] + own_body[1] + own_body[3] < body[1] + body[3]);
            for (1..i) |j| {
                const other_bed = mobs.herd.bed(&mobs, j).?;
                try t.expect(!fixed.within(bed, other_bed, 8 * fixed.one));
            }
        }
    }
}

test "a full herd takes no grazer more: it stays alone" {
    const mobs = herd_of(Herd.most + 1);
    for (1..Herd.most + 1) |i| try t.expectEqual(0, mobs.herd.leader(&mobs, i));
    try t.expectEqual(null, mobs.herd.leader(&mobs, Herd.most + 1));
}

test "at night the herd beds down, the collie lies at home watching; day wakes them" {
    var mobs = herd_of(4);
    mobs.quiet = true;
    for (0..600) |k| for (0..mobs.n) |i| {
        _ = mobs.update(i, far, @intCast(k), &open_field, &open_field);
    };
    try t.expectEqual(fixed.from_px(home), mobs.pos[0]);
    try t.expectEqual(Herd.watch, mobs.face[0]);
    for (0..mobs.n) |i| {
        const bed = mobs.herd.bed(&mobs, i).?;
        try t.expect(fixed.within(mobs.pos[i], bed, fixed.sub(0.5)));
        try t.expectEqual(entity_mob.State.patrol, mobs.state[i]);
        try t.expect(!mobs.walked[i]);
    }
    const near = mobs.middle(0) + fixed.from_px(.{ 0, 60 });
    try t.expectEqual(
        entity_mob.Event.alert,
        mobs.update(0, near, 600, &open_field, &open_field).?,
    );
    try t.expectEqual(@as(?@Vector(2, i32), null), mobs.herd.bed(&mobs, 1));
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
    try t.expectEqual(@as(?@Vector(2, i32), null), mobs.herd.bed(&mobs, 0));
    var herd_mobs = herd_of(2);
    herd_mobs.quiet = true;
    herd_mobs.state[0] = .down;
    try t.expectEqual(@as(?@Vector(2, i32), null), herd_mobs.herd.bed(&herd_mobs, 1));
}
