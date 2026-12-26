//! the streak behind a diving crow: one tapered body along its way, inked, torn at its tail

const std = @import("std");
const palette = @import("palette");
const quick = @import("engine:quick.zig");
const shader_hash = @import("engine:shader/hash.zig");
const DotPen = @import("../../fight/DotPen.zig");

const Color = palette.Color;

/// px of the longest one, its lines counted
pub const most = 400;

// px on the view it can span each way
const span = 128;
const Cells = [span][span]Color;
// px the body and its line lie off the way at most, its bends too
const reach = 8;

const heads = [_]Color{ .blue, .purple, .snow };

/// `way` on the view, newest first; nothing of it lies under the ground at `ground`
pub fn draw(pen: DotPen, way: []const [2]f32, ground: f32, level: u2) void {
    if (way.len < 2) return;
    const middle = way[way.len / 2];
    const origin = [2]f32{ @round(middle[0]) - span / 2, @round(middle[1]) - span / 2 };
    var low: [2]f32 = .{ span, span };
    var high: [2]f32 = .{ 0, 0 };
    for (way) |at| for (&low, &high, at, origin) |*least, *top, spot, from| {
        least.* = @min(least.*, spot - from);
        top.* = @max(top.*, spot - from);
    };
    const first = .{ edge_of(low[0] - reach), edge_of(low[1] - reach) };
    const last = .{ edge_of(high[0] + reach), edge_of(high[1] + reach) };

    // only what is read below, down the columns: along the rows it is a memset
    var cells: Cells = undefined;
    for (first[0] - 1..last[0] + 2) |x| for (first[1] - 1..last[1] + 2) |y| {
        cells[y][x] = .clear;
    };
    fill(&cells, way, origin, ground - origin[1], level);

    var left: usize = most;
    for (first[1]..last[1] + 1) |y| for (first[0]..last[0] + 1) |x| {
        const color = if (cells[y][x] != .clear) cells[y][x] else edge: {
            const beside = [4]Color{
                cells[y][x - 1],
                cells[y][x + 1],
                cells[y - 1][x],
                cells[y + 1][x],
            };
            for (beside) |other| if (other != .clear and other != .ink) break :edge Color.ink;
            continue;
        };
        if (left == 0) return;
        left -= 1;
        pen.put(origin[0] + float(x), origin[1] + float(y), color);
    };
}

// a px inside the rim of the cells
fn edge_of(at: f32) usize {
    return @intFromFloat(std.math.clamp(@round(at), 1, span - 2));
}

// every half px of the way a line across it, widest a little behind its head
fn fill(cells: *Cells, way: []const [2]f32, origin: [2]f32, floor: f32, level: u2) void {
    const wide = 1.8 + 0.5 * @as(f32, @floatFromInt(level));
    const torn = 0.35;
    const steps_a_px = 2;
    var whole: f32 = 0;
    for (way[1..], way[0 .. way.len - 1]) |a, b| whole += apart(a, b);
    if (whole < 3) return;

    var gone: f32 = 0;
    for (1..way.len) |nth| {
        const at = way.len - nth;
        const a = way[at];
        const b = way[at - 1];
        const long = apart(a, b);
        const steps: usize = @intFromFloat(@ceil(long * steps_a_px));
        for (0..steps) |step| {
            const share = (float(step) + 1) / float(steps);
            const along = (gone + long * share) / whole;
            const spot = curved(way, at, share);
            const before = curved(way, at, share - 1 / float(steps));
            const across = square(before, spot);
            const swell = quick.sin(@min(1, along * 1.05) * std.math.pi * 0.78);
            const half = if (along < 1) wide / 2 * quick.pow(swell, 0.8) else wide * 0.3;
            var off = -half;
            while (off <= half) : (off += 0.5) {
                const x = @round(spot[0] + across[0] * off - origin[0]);
                const y = @round(spot[1] + across[1] * off - origin[1]);
                if (x < 1 or y < 1 or x > span - 2 or y > @min(span - 2, floor + 3)) continue;
                const column: usize = @intFromFloat(x);
                const row: usize = @intFromFloat(y);
                if (along <= torn and grain(column, row) >= along / torn) continue;
                const core = along > 0.55 and @abs(off) < half * 0.55;
                const rim: Color = if (along > 0.3) .navy else .ink;
                cells[row][column] = if (core) heads[level - 1] else rim;
            }
        }
        gone += long;
    }
}

// the smooth way from way[at] to the newer way[at - 1] (catmull rom)
fn curved(way: []const [2]f32, at: usize, share: f32) [2]f32 {
    const older = way[@min(at + 1, way.len - 1)];
    const newer = way[at -| 2];
    var out: [2]f32 = undefined;
    for (&out, older, way[at], way[at - 1], newer) |*to, a, b, c, d| {
        const bend = (2 * a - 5 * b + 4 * c - d) * share * share;
        const turn = (3 * b - a - 3 * c + d) * share * share * share;
        to.* = 0.5 * (2 * b + (c - a) * share + bend + turn);
    }
    return out;
}

fn apart(a: [2]f32, b: [2]f32) f32 {
    return std.math.hypot(b[0] - a[0], b[1] - a[1]);
}

// square to the way from `a` to `b`, a px long
fn square(a: [2]f32, b: [2]f32) [2]f32 {
    const long = @max(apart(a, b), 0.001);
    return .{ (a[1] - b[1]) / long, (b[0] - a[0]) / long };
}

// 0 to 1, the same for px that lie together
fn grain(x: usize, y: usize) f32 {
    const spot: u32 = @intCast(y / 2 * span + x / 2);
    return @as(f32, @floatFromInt(shader_hash.scramble(spot) & 1023)) / 1023;
}

fn float(n: usize) f32 {
    return @floatFromInt(n);
}
