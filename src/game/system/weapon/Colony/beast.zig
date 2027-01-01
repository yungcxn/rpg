//! the Colony's whole line hooked into one beast: its way once round him, bead behind bead

// python: agent/workfiles/art/alien/game/colonybead_moves.py (place, beast), colony.py (WAY)
const std = @import("std");
const trig = @import("engine:trig.zig");
const form_pack = @import("form_pack");

/// px his first two beads are apart, and how far each goes in a tick
const gap = 17;
const first_gap = 5;
pub const speed = 8.5 / 2.0;
const wider = 1.45;
/// px from where a bead hangs onto the way
pub const joins = 24;

const turns = [_][2]f32{
    .{ 26, 2 },   .{ 46, 5 },   .{ 66, 3 },    .{ 76, -5 },  .{ 62, -14 },
    .{ 32, -18 }, .{ 0, -19 },  .{ -34, -17 }, .{ -60, -9 }, .{ -66, 1 },
    .{ -50, 10 }, .{ -20, 12 }, .{ 14, 12 },   .{ 36, 10 },  .{ 30, 3 },
};
const Point = struct { at: [2]f32, far: f32 };
const way = blk: {
    @setEvalBranchQuota(200_000);
    var out: [1024]Point = undefined;
    var n: usize = 0;
    for (0..turns.len - 1) |i| {
        const before = turns[i -| 1];
        const from = turns[i];
        const to = turns[i + 1];
        const after = turns[@min(i + 2, turns.len - 1)];
        const steps: usize = @intFromFloat(@round(2 * dist(from, to)));
        for (0..steps) |step| {
            const t = @as(f32, @floatFromInt(step)) / @as(f32, @floatFromInt(steps));
            out[n].at = between(before, from, to, after, t);
            n += 1;
        }
    }
    out[n].at = turns[turns.len - 1];
    n += 1;
    out[0].far = 0;
    for (1..n) |i| out[i].far = out[i - 1].far + dist(out[i - 1].at, out[i].at);
    break :blk out[0..n].*;
};
/// px once round
pub const length = way[way.len - 1].far;

fn dist(a: [2]f32, b: [2]f32) f32 {
    const off = [2]f32{ b[0] - a[0], b[1] - a[1] };
    return @sqrt(off[0] * off[0] + off[1] * off[1]);
}

// catmull rom
fn between(a: [2]f32, b: [2]f32, c: [2]f32, d: [2]f32, t: f32) [2]f32 {
    var out: [2]f32 = undefined;
    for (&out, a, b, c, d) |*own, p, q, r, s| {
        const bent = (2 * p - 5 * q + 4 * r - s) * t * t;
        own.* = 0.5 * (2 * q + (r - p) * t + bent + (3 * q - p - 3 * r + s) * t * t * t);
    }
    return out;
}

/// px along the way bead `nth` is `ticks` after the line was let go; under 0: on its way to it
pub fn along(nth: usize, ticks: u32) f32 {
    const behind = gap * @as(f32, @floatFromInt(nth));
    const own: f32 = if (nth > 0) first_gap else 0;
    return speed * @as(f32, @floatFromInt(ticks + 2)) - behind - own;
}

/// where the way is after `far` px, from his feet; he looks right, down or up
pub fn place(far: f32, facing: form_pack.Facing) [2]f32 {
    const wanted = std.math.clamp(far, 0, length);
    var low: usize = 0;
    var high: usize = way.len - 1;
    while (high - low > 1) {
        const middle = (low + high) / 2;
        if (way[middle].far <= wanted) low = middle else high = middle;
    }
    const a = &way[low];
    const b = &way[high];
    const share = (wanted - a.far) / (b.far - a.far);
    const x = a.at[0] + (b.at[0] - a.at[0]) * share;
    const y = a.at[1] + (b.at[1] - a.at[1]) * share;
    return switch (facing) {
        .right => .{ x, y + 1 },
        .down => .{ -wider * y, x + 1 },
        .up => .{ wider * y, 1 - x },
    };
}

/// its height there; the first goes higher
pub fn height(nth: usize, far: f32) f32 {
    return (if (nth == 0) @as(f32, 13) else 10) + 3 * @as(f32, @floatCast(trig.sin(far * 0.07)));
}

/// how a bead is drawn that goes there: the strip's side and its frame
pub const Look = struct { facing: form_pack.Facing, flip: bool, frame: u8 };

pub fn look(nth_far: f32, facing: form_pack.Facing, flip: bool) Look {
    const open = @mod(@floor(nth_far / gap), 2) == 1;
    const to = place(nth_far + 5, facing);
    const from = place(nth_far - 3, facing);
    const off = [2]f32{ to[0] - from[0], to[1] - from[1] };
    if (@abs(off[1]) > 1.2 * @abs(off[0])) return .{
        .facing = if (off[1] > 0) .down else .up,
        .flip = flip,
        .frame = @intFromBool(open),
    };
    const steep = off[1] / (@abs(off[0]) + 1.5);
    // the tangents between turns of 12 degrees
    const bounds = [_]f32{ -0.9, -0.577, -0.325, -0.105, 0.105, 0.325, 0.577, 0.9 };
    var turn: u8 = 0;
    for (bounds) |bound| turn += @intFromBool(steep > bound);
    return .{
        .facing = .right,
        .flip = (off[0] < 0) != flip,
        .frame = if (open) turn + turned else turn,
    };
}
/// turns a side strip has with its jaws shut, then as many open
const turned = 9;

test "colony beast: its way lies as in the picked scene, each way he looks" {
    const t = std.testing;
    // agent/scratch/alien/colony_game/pen.txt beast
    const wanted = [_]struct { form_pack.Facing, f32, [2]f32 }{
        .{ .right, 0, .{ 26.26, 3.04 } },      .{ .right, 33, .{ 59.23, 5.41 } },
        .{ .right, 90, .{ 43.10, -16.04 } },   .{ .right, 171.5, .{ -37.91, -15.27 } },
        .{ .right, 260, .{ -16.11, 13.10 } },  .{ .down, 33, .{ -6.39, 60.23 } },
        .{ .down, 171.5, .{ 23.59, -36.91 } }, .{ .up, 90, .{ -24.71, -42.10 } },
    };
    for (wanted) |own| {
        const at = place(own[1], own[0]);
        // there a bead stands on the half px points of the way, here between them
        for (at, own[2]) |got, want| try t.expectApproxEqAbs(want, got, 0.8);
    }
    try t.expectApproxEqAbs(322.963, length, 0.1);
    const opens: Look = .{ .facing = .right, .flip = false, .frame = 13 };
    try t.expectEqual(opens, look(28, .right, false));
}
