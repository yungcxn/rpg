//! the reach of a weapon that picks its foe by itself, on the ground round each foe in it

// kb/design/combat.txt reach rings: made of what the ground is strewn with (art/reach_mark.zig),
// whole where it hunts all round him, else the arc he can strike from as he faces; there at once,
// gone at once; the marks of the foe it takes now lean to him
const std = @import("std");
const palette = @import("palette");
const Sorted = @import("engine:Sorted.zig");
const cell = @import("engine:sheet/cell.zig");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const base_run = @import("../../art/base/run.zig");
const reach_mark = @import("../../art/reach_mark.zig");
const Dummy = @import("../../entity/Dummy.zig");
const entity_mob = @import("../../entity/mob.zig");
const game_overworld = @import("../../overworld.zig");
const land_floor = @import("../../overworld/land_floor.zig");
const seek = @import("../../system/weapon/seek.zig");
const FightSeen = @import("Seen.zig");

// px of the rim from one mark to the next
const apart = 9;
// past these the farthest foes' marks are left out: a crowd's outline on the widest view
const most_marks = 320;
pub const max_ground = most_marks * reach_mark.most_runs;
const foes_most = entity_mob.max + 1;
// steps the length of an ellipse is walked in
const steps = 256.0;

const Foe = struct { feet: [2]f32, taken: bool };

const Rings = struct {
    reach: seek.Reach,
    him: [2]f32,
    facing: [2]f32,
    foes: [foes_most]Foe = undefined,
    n: usize = 0,
    // the glove counts on it: every mark in its bright color
    bright: bool = false,

    // the rim of another foe's lies over this px
    fn hidden(rings: *const Rings, own: usize, px: [2]f32) bool {
        for (rings.foes[0..rings.n], 0..) |foe, i| {
            const off = [2]f32{ foe.feet[0] - px[0], foe.feet[1] - px[1] };
            if (i != own and rings.reach.holds(off, rings.facing)) return true;
        }
        return false;
    }
};

pub fn add(sorted: *Sorted, seen: FightSeen) void {
    const reach = seek.reach_of(seen.player, seen.skilltree) orelse return;
    const counting = seen.player.fighter() == .glove and seen.runs.glove.act == .count;
    const taken = seek.taken_by(seen.player, seen.mobs, seen.runs, reach);
    const way = seen.player.dir.way();
    var rings: Rings = .{
        .reach = reach,
        .him = fixed.px_float(seen.player.feet_middle()),
        .facing = .{ @floatFromInt(way[0]), @floatFromInt(way[1]) },
        .bright = counting,
    };
    for (0..seen.mobs.n) |i| {
        const goes = seen.mobs.alive(i) and !seen.mobs.drowned(i) and
            (!counting or taken.mobs.isSet(i));
        if (!goes) continue;
        const spot = seek.spot(seen.player, seen.mobs, @intCast(i));
        gather(&rings, fixed.px_float(spot), taken.mobs.isSet(i));
    }
    if (seek.takes_dummy(seen.player) and (!counting or taken.dummy)) {
        gather(&rings, fixed.px_float(Dummy.feet(game_overworld.built.dummy)), taken.dummy);
    }
    if (rings.n == 0) return;
    // one rim for all of them: only its middle differs
    var room: [rim_most][2]f32 = undefined;
    const rim = rim_of(&room, reach, rings.facing);
    const land: land_floor.View = .of(seen.wet, seen.cam, seen.view);
    var left: usize = most_marks;
    for (0..rings.n) |i| draw(sorted, seen, &land, &rings, rim, i, &left);
}

fn gather(rings: *Rings, feet: [2]f32, taken: bool) void {
    const off = [2]f32{ feet[0] - rings.him[0], feet[1] - rings.him[1] };
    if (!rings.reach.within(off)) return;
    rings.foes[rings.n] = .{ .feet = feet, .taken = taken };
    rings.n += 1;
}

fn draw(
    sorted: *Sorted,
    seen: FightSeen,
    land: *const land_floor.View,
    rings: *const Rings,
    rim: []const [2]f32,
    own: usize,
    left: *usize,
) void {
    const foe = rings.foes[own];
    for (rim) |off| {
        const px = [2]f32{ foe.feet[0] + @round(off[0]), foe.feet[1] + @round(off[1]) };
        if (!in_view(px, seen.cam, seen.view) or rings.hidden(own, px)) continue;
        const whole = @Vector(2, i32){ @trunc(px[0]), @trunc(px[1]) };
        const shown = land_floor.at(land, whole) orelse continue;
        if (left.* == 0) return;
        left.* -= 1;
        const mark = reach_mark.marks.get(shown.floor);
        const plain = if (rings.bright or mark.color == shown.color) mark.tip else mark.color;
        if (foe.taken) lean(sorted, px, rings.him, mark, plain) else {
            for (mark.rest) |run| put(sorted, px, run, plain);
        }
    }
}

const view_margin = 6;

fn in_view(px: [2]f32, cam: [2]f32, view: [2]f32) bool {
    for (px, cam, view) |at, from, size| {
        if (at < from - view_margin or at > from + size + view_margin) return false;
    }
    return true;
}

// half round the widest reach, the bow's drawn at the top level
const rim_most = 96;

/// the places of the marks along the rim, px from the foe: evenly round all of it, or over the arc
/// from one end to the other, both ends kept whatever its width
fn rim_of(room: *[rim_most][2]f32, reach: seek.Reach, facing: [2]f32) []const [2]f32 {
    const half = reach.half() orelse return round_all(room, reach.far);
    const far = reach.far[0];
    const gaps = @min(@max(1, @as(usize, @round(2 * half * far / apart))), rim_most - 1);
    const turn = way_of(2 * half / @as(f32, @floatFromInt(gaps)));
    const open = way_of(half);
    // he strikes from the side he turns his back to
    var way = turned(.{ -facing[0], -facing[1] }, .{ open[0], -open[1] });
    for (room[0 .. gaps + 1]) |*place| {
        place.* = .{ far * way[0], far * way[1] };
        way = turned(way, turn);
    }
    return room[0 .. gaps + 1];
}

// round an ellipse even angles are no even steps: its length is walked
fn round_all(room: *[rim_most][2]f32, far: [2]f32) []const [2]f32 {
    const marks = @min(@as(usize, @round(perimeter(far) / apart)), rim_most);
    const gap = perimeter(far) / @as(f32, @floatFromInt(marks));
    const turn = comptime [2]f32{ @cos(std.math.tau / steps), @sin(std.math.tau / steps) };
    var way = [2]f32{ 1, 0 };
    var place = [2]f32{ far[0], 0 };
    var gone: f32 = 0;
    for (room[0..marks], 0..) |*mark, nth| {
        while (gone < gap * @as(f32, @floatFromInt(nth))) {
            way = turned(way, turn);
            const now = [2]f32{ far[0] * way[0], far[1] * way[1] };
            const by = [2]f32{ now[0] - place[0], now[1] - place[1] };
            gone += @sqrt(by[0] * by[0] + by[1] * by[1]);
            place = now;
        }
        mark.* = place;
    }
    return room[0..marks];
}

fn way_of(angle: f32) [2]f32 {
    return .{ @floatCast(trig.cos(angle)), @floatCast(trig.sin(angle)) };
}

fn turned(way: [2]f32, by: [2]f32) [2]f32 {
    return .{ way[0] * by[0] - way[1] * by[1], way[0] * by[1] + way[1] * by[0] };
}

// ramanujan's
fn perimeter(far: [2]f32) f32 {
    const a, const b = far;
    return std.math.pi * (3 * (a + b) - @sqrt((3 * a + b) * (a + 3 * b)));
}

fn lean(
    sorted: *Sorted,
    px: [2]f32,
    him: [2]f32,
    mark: reach_mark.Mark,
    plain: palette.Color,
) void {
    const to = [2]f32{ him[0] - px[0], him[1] - px[1] };
    const long = @max(std.math.hypot(to[0], to[1]), 1);
    const way = [2]f32{ to[0] / long, to[1] / long };
    for (mark.roots) |root| for (0..mark.long) |k| {
        const is_tip = k + 1 == mark.long;
        const off = stroke(root, way, k);
        put(sorted, px, .{ .x = off[0], .y = off[1], .len = 1 }, if (is_tip) mark.tip else plain);
    };
}

// the px `k` steps along a stroke from its root, at any angle
fn stroke(root: [2]i8, way: [2]f32, k: usize) [2]i8 {
    // a step along the longer axis each: no gap, no px twice
    const major = @max(@abs(way[0]), @abs(way[1]));
    const out = @as(f32, @floatFromInt(k)) / major;
    return .{
        root[0] + @as(i8, @round(way[0] * out)),
        root[1] + @as(i8, @round(way[1] * out)),
    };
}

fn put(sorted: *Sorted, px: [2]f32, run: reach_mark.Run, color: palette.Color) void {
    const x = px[0] + @as(f32, @floatFromInt(run.x));
    const y = px[1] + @as(f32, @floatFromInt(run.y)) - base_run.row;
    const long = cell.at(base_run.tx + run.len - 1, base_run.ty);
    sorted.add_ground(cell.flat(cell.tinted(cell.sprite(x, y, long, 1, 1), @backingInt(color))));
}

const testing = std.testing;

test "any arc: from 1 to 179 degrees a side both its ends stand on the edge of what he can take" {
    for ([_][2]f32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |facing| {
        for (1..180) |degrees| {
            const half = std.math.degreesToRadians(@as(f32, @floatFromInt(degrees)));
            const reach: seek.Reach = .{ .far = .{ 96, 96 }, .way = .{ .cone = @cos(half) } };
            var room: [rim_most][2]f32 = undefined;
            const rim = rim_of(&room, reach, facing);
            var before: ?[2]f32 = null;
            for (rim, 0..) |off, n| {
                const along = -(off[0] * facing[0] + off[1] * facing[1]) / 96;
                const angle = std.math.acos(std.math.clamp(along, -1, 1));
                try testing.expect(angle <= half + 0.001);
                if (n == 0 or n + 1 == rim.len) {
                    try testing.expectApproxEqAbs(half, angle, 0.001);
                }
                if (before) |last| {
                    const gap = std.math.hypot(off[0] - last[0], off[1] - last[1]);
                    try testing.expect(gap < 1.5 * apart);
                }
                before = off;
            }
            try testing.expect(rim.len >= 2);
        }
    }
}

test "a leaning stroke points at him at every degree, whole and no px twice" {
    for (0..360) |degree| {
        const angle = std.math.degreesToRadians(@as(f32, @floatFromInt(degree)));
        const way = [2]f32{ @cos(angle), @sin(angle) };
        for (std.enums.values(reach_mark.Floor)) |floor| {
            const mark = reach_mark.marks.get(floor);
            var before = stroke(.{ 0, 0 }, way, 0);
            for (1..mark.long) |k| {
                const now = stroke(.{ 0, 0 }, way, k);
                const step = [2]i8{ now[0] - before[0], now[1] - before[1] };
                try testing.expectEqual(1, @max(@abs(step[0]), @abs(step[1])));
                before = now;
            }
            // its tip lies within half a px of the way to him
            const tip = [2]f32{ @floatFromInt(before[0]), @floatFromInt(before[1]) };
            try testing.expect(@abs(tip[0] * way[1] - tip[1] * way[0]) <= 0.51);
        }
    }
}

test "the whole rim: marks about the same way apart, on the ellipse" {
    const reach: seek.Reach = .{ .far = .{ 96, 56 }, .way = .around };
    var room: [rim_most][2]f32 = undefined;
    var before: ?[2]f32 = null;
    for (rim_of(&room, reach, .{ 1, 0 })) |off| {
        defer before = off;
        const x = off[0] / 96;
        const y = off[1] / 56;
        try testing.expectApproxEqAbs(1, x * x + y * y, 0.001);
        const last = before orelse continue;
        const gap = std.math.hypot(off[0] - last[0], off[1] - last[1]);
        try testing.expect(gap > apart - 3 and gap < apart + 3);
    }
}
