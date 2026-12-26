//! the middle line of a bent blade: straight at the hilt, then a true arc away from its edge

const std = @import("std");
const Spine = @This();

/// px from the hand to the point, by level - 1
pub const lengths = [3]f64{ 21, 30, 43 };

const max_samples = 95;
// what a blade fills, a column a px along it from the hand
const columns = 48;
const none: [2]f64 = .{ std.math.inf(f64), -std.math.inf(f64) };

/// a place on the line, every half px: its `share` of the way to the point, the half widths there
pub const Sample = struct {
    at: [2]f64,
    // across the blade there, a unit vector, the edge's side is plus
    across: [2]f64,
    share: f64,
    back: f64,
    edge: f64,
    // how deep its back is notched there
    notch: f64,
};

samples: [max_samples]Sample,
count: usize,
// how far across a column can hold any of it
spans: [columns][2]f64,
over: f64,
under: f64,

pub const of = [3]Spine{ bent(1), bent(2), bent(3) };

const Curve = struct { starts: f64, degrees: f64, tapers: f64 };

fn bent(comptime level: u2) Spine {
    @setEvalBranchQuota(1_000_000);
    const curve = ([3]Curve{
        .{ .starts = 0.30, .degrees = 46, .tapers = 0.74 },
        .{ .starts = 0.30, .degrees = 64, .tapers = 0.72 },
        .{ .starts = 0.26, .degrees = 82, .tapers = 0.70 },
    })[level - 1];
    const long = lengths[level - 1] * 1.09;
    const steps: usize = @intFromFloat(@round(long * 2));
    const step = long / @as(f64, @floatFromInt(steps));
    var out: Spine = .{
        .samples = undefined,
        .count = steps + 1,
        .spans = @splat(none),
        .over = 0,
        .under = 0,
    };
    var place: [2]f64 = .{ 0, 0 };
    for (out.samples[0..out.count], 0..) |*sample, i| {
        const k = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(steps));
        const past = @max(0, (k - curve.starts) / (1 - curve.starts));
        const heading = std.math.degreesToRadians(6) * @min(1, k / curve.starts) -
            std.math.degreesToRadians(curve.degrees) * std.math.pow(f64, past, 1.15);
        sample.* = widths(level, k, curve.tapers);
        sample.at = place;
        sample.across = .{ -@sin(heading), @cos(heading) };
        place[0] += @cos(heading) * step;
        place[1] += @sin(heading) * step;
        if (i < steps) out.fill(sample);
    }
    for (out.spans) |span| {
        out.over = @min(out.over, span[0]);
        out.under = @max(out.under, span[1]);
    }
    return out;
}

fn widths(comptime level: u2, k: f64, comptime tapers: f64) Sample {
    const pow = std.math.pow;
    var edge: f64, var back: f64 = switch (level) {
        1 => .{ 1.7 + k, 1.5 + 0.2 * k },
        2 => .{ 1.8 + 2 * pow(f64, k, 1.2), 1.7 + 1.5 * pow(f64, k, 1.4) },
        else => .{ 1.9 + 3.6 * pow(f64, k, 1.3), 1.8 + 4 * pow(f64, k, 1.5) },
    };
    // clipped from its back to a point on the edge's side
    if (k > tapers) {
        const gone = (k - tapers) / (1 - tapers);
        back += (-edge * 0.7 - back) * pow(f64, gone, 1.1);
        edge *= 1 - 0.55 * pow(f64, gone, 2.4);
    }
    // a hook on its back
    if (level == 3 and k > 0.58 and k < 0.7) back += (k - 0.58) * 24;
    const other_blades = level == 2 and k > 0.3 and k < 0.72 and @mod(@trunc(k * 30), 4) == 0;
    return .{
        .at = undefined,
        .across = undefined,
        .share = k,
        .back = back,
        .edge = edge,
        .notch = if (other_blades) 1.7 else 0,
    };
}

fn fill(spine: *Spine, sample: *const Sample) void {
    const room = 1.2;
    var low: [2]f64 = @splat(std.math.inf(f64));
    var high: [2]f64 = @splat(-std.math.inf(f64));
    for ([2]f64{ -sample.back, sample.edge }) |w| for (0..2) |i| {
        low[i] = @min(low[i], sample.at[i] + sample.across[i] * w - room);
        high[i] = @max(high[i], sample.at[i] + sample.across[i] * w + room);
    };
    const first: usize = @intFromFloat(@max(0, @floor(low[0])));
    const last: usize = @intFromFloat(@max(0, @floor(high[0])));
    for (first..@min(last + 1, columns)) |column| {
        const span = &spine.spans[column];
        span.* = .{ @min(span[0], low[1]), @max(span[1], high[1]) };
    }
}

pub const Near = struct { sample: *const Sample, across: f64 };

/// where on the blade a place is, `u` along and `v` across; null: beside it
pub fn at(spine: *const Spine, u: f64, v: f64) ?Near {
    const column: usize = @intFromFloat(u);
    if (column >= columns) return null;
    const span = spine.spans[column];
    if (v < span[0] or v > span[1]) return null;
    var i: usize = @min(spine.count - 1, column * 2);
    var far = spine.away(i, u, v);
    while (i + 1 < spine.count) : (i += 1) {
        const next = spine.away(i + 1, u, v);
        if (next >= far) break;
        far = next;
    }
    while (i > 0) : (i -= 1) {
        const next = spine.away(i - 1, u, v);
        if (next > far) break;
        far = next;
    }
    if (i + 1 == spine.count) return null;
    const sample = &spine.samples[i];
    const across = (u - sample.at[0]) * sample.across[0] + (v - sample.at[1]) * sample.across[1];
    const back = sample.back - if (across < 0) sample.notch else 0;
    if (across < -back or across > sample.edge) return null;
    return .{ .sample = sample, .across = across };
}

fn away(spine: *const Spine, i: usize, u: f64, v: f64) f64 {
    const on = spine.samples[i].at;
    return (on[0] - u) * (on[0] - u) + (on[1] - v) * (on[1] - v);
}
