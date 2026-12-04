const std = @import("std");
const cli = @import("../cli.zig");
const Grid = @import("../Grid.zig");
const Ctx = @import("Ctx.zig");
const Sheet = @import("Sheet.zig");
const args = @import("args.zig");
const rect_arg = args.rect;
const read = Sheet.read;

const radius = 2;

const fix_passes = 3;

fn weight(dx: isize, dy: isize) u32 {
    return if (@max(@abs(dx), @abs(dy)) == 1) 2 else 1;
}

const Candidate = struct { src: usize, x: usize, y: usize };

pub fn synth(gpa: std.mem.Allocator, dst: Grid, srcs: []const Grid, seed: u64) !void {
    var cands: std.ArrayList(Candidate) = .empty;
    defer cands.deinit(gpa);
    for (srcs, 0..) |s, si| {
        if (s.w <= 2 * radius or s.h <= 2 * radius) continue;
        for (radius..s.h - radius) |y| for (radius..s.w - radius) |x| {
            if (s.at(x, y) != 0) try cands.append(gpa, .{ .src = si, .x = x, .y = y });
        };
    }
    if (cands.items.len == 0) return error.NoSourcePixels;

    const fill = try gpa.alloc(bool, dst.px.len);
    defer gpa.free(fill);
    const known = try gpa.alloc(bool, dst.px.len);
    defer gpa.free(known);
    for (dst.px, fill, known) |p, *f, *k| {
        f.* = p == Grid.hole;
        k.* = p != Grid.hole;
    }
    var prng: std.Random.DefaultPrng = .init(seed);
    const rand = prng.random();

    for (0..1 + fix_passes) |pass| {
        for (0..dst.h) |y| for (0..dst.w) |x| {
            const i = y * dst.w + x;
            if (!fill[i]) continue;
            dst.px[i] = best_match(dst, known, x, y, srcs, cands.items, rand);
            if (pass == 0) known[i] = true;
        };
    }
}

fn best_match(
    dst: Grid,
    known: []const bool,
    x: usize,
    y: usize,
    srcs: []const Grid,
    cands: []const Candidate,
    rand: std.Random,
) u8 {
    var best: u32 = std.math.maxInt(u32);
    var ties: u32 = 0;
    var pick: u8 = 0;
    for (cands) |c| {
        const s = srcs[c.src];
        var d: u32 = 0;
        var dy: isize = -radius;
        while (dy <= radius) : (dy += 1) {
            var dx: isize = -radius;
            while (dx <= radius) : (dx += 1) {
                if (dx == 0 and dy == 0) continue;
                const tx: isize = @as(isize, @intCast(x)) + dx;
                const ty: isize = @as(isize, @intCast(y)) + dy;
                const kx: usize = @intCast(@mod(tx, @as(isize, @intCast(dst.w))));
                const ky: usize = @intCast(@mod(ty, @as(isize, @intCast(dst.h))));
                if (!known[ky * dst.w + kx]) continue;
                const sx: usize = @intCast(@as(isize, @intCast(c.x)) + dx);
                const sy: usize = @intCast(@as(isize, @intCast(c.y)) + dy);
                if (dst.wrap(tx, ty) != s.at(sx, sy)) d += weight(dx, dy);
            }
        }
        if (d < best) {
            best = d;
            ties = 1;
            pick = s.at(c.x, c.y);
        } else if (d == best) {
            ties += 1;
            if (rand.uintLessThan(u32, ties) == 0) pick = s.at(c.x, c.y);
        }
    }
    return pick;
}

test "synth continues a stripe pattern seamlessly and keeps fixed pixels" {
    const gpa = std.testing.allocator;
    var src_px: [12 * 12]u8 = undefined;
    for (&src_px, 0..) |*p, i| p.* = if (i % 12 % 4 < 2) 8 else 6;
    const src: Grid = .{ .w = 12, .h = 12, .px = &src_px };
    var dst_px: [8 * 8]u8 = @splat(Grid.hole);
    dst_px[0] = 8;
    dst_px[1] = 8;
    const dst: Grid = .{ .w = 8, .h = 8, .px = &dst_px };
    try synth(gpa, dst, &.{src}, 7);
    for (0..8) |y| for (0..8) |x| {
        const want: u8 = if (x % 4 < 2) 8 else 6;
        try std.testing.expectEqual(want, dst.at(x, y));
    };
}

test "synth fills only holes and is deterministic per seed" {
    const gpa = std.testing.allocator;
    var src_px: [10 * 10]u8 = undefined;
    for (&src_px, 0..) |*p, i| p.* = @intCast(1 + (i * 7 + i / 10 * 3) % 5);
    const src: Grid = .{ .w = 10, .h = 10, .px = &src_px };
    var a: [6 * 6]u8 = @splat(Grid.hole);
    a[7] = 0;
    var b = a;
    try synth(gpa, .{ .w = 6, .h = 6, .px = &a }, &.{src}, 3);
    try synth(gpa, .{ .w = 6, .h = 6, .px = &b }, &.{src}, 3);
    try std.testing.expectEqualSlices(u8, &a, &b);
    try std.testing.expectEqual(@as(u8, 0), a[7]);
    try std.testing.expect(std.mem.indexOfScalar(u8, &a, Grid.hole) == null);
}

pub fn command(c: *Ctx, out: *std.Io.Writer, a: []const []const u8) !void {
    const arena = c.arena;
    if (a.len < 6 or (a.len - 2) % 4 != 0) return args.usage(out);
    const g = try c.grid_file(a[0]);
    var srcs: std.ArrayList(Grid) = .empty;
    var k: usize = 2;
    while (k < a.len) : (k += 4) {
        try srcs.append(arena, try read(arena, try c.sheet(), try rect_arg(a[k..])));
    }
    try synth(arena, g, srcs.items, try cli.number(usize, a[1]));
    try Grid.print(out, g);
}
