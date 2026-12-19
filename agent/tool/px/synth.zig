//! px synth: fills the grid's question marks in the style of the source tiles

const std = @import("std");
const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const px_sheet = @import("sheet.zig");
const px_args = @import("args.zig");
const art = @import("art");

const radius = 2;

const fix_passes = 3;

const group_words = 4;

fn weight(dx: isize, dy: isize) u32 {
    return if (@max(@abs(dx), @abs(dy)) == 1) 2 else 1;
}

const Candidate = struct { src: usize, x: usize, y: usize };

pub fn fill(gpa: std.mem.Allocator, target: art.Grid, sources: []const art.Grid, seed: u64) !void {
    var candidates: std.ArrayList(Candidate) = .empty;
    defer candidates.deinit(gpa);
    for (sources, 0..) |source, source_index| {
        if (source.w <= 2 * radius or source.h <= 2 * radius) continue;
        for (radius..source.h - radius) |y| for (radius..source.w - radius) |x| {
            if (source.at(x, y) == 0) continue;
            try candidates.append(gpa, .{ .src = source_index, .x = x, .y = y });
        };
    }
    if (candidates.items.len == 0) return error.NoSourcePixels;

    const to_fill = try gpa.alloc(bool, target.px.len);
    defer gpa.free(to_fill);
    const known = try gpa.alloc(bool, target.px.len);
    defer gpa.free(known);
    for (target.px, to_fill, known) |color, *is_fill, *is_known| {
        is_fill.* = color == art.Grid.hole;
        is_known.* = color != art.Grid.hole;
    }
    var prng: std.Random.DefaultPrng = .init(seed);
    const random = prng.random();

    for (0..1 + fix_passes) |pass| {
        for (0..target.h) |y| for (0..target.w) |x| {
            const i = y * target.w + x;
            if (!to_fill[i]) continue;
            target.px[i] = best_match(target, known, x, y, sources, candidates.items, random);
            if (pass == 0) known[i] = true;
        };
    }
}

fn best_match(
    target: art.Grid,
    known: []const bool,
    x: usize,
    y: usize,
    sources: []const art.Grid,
    candidates: []const Candidate,
    random: std.Random,
) u8 {
    var best: u32 = std.math.maxInt(u32);
    var ties: u32 = 0;
    var pick: u8 = 0;
    for (candidates) |candidate| {
        const source = sources[candidate.src];
        var mismatch: u32 = 0;
        var dy: isize = -radius;
        while (dy <= radius) : (dy += 1) {
            var dx: isize = -radius;
            while (dx <= radius) : (dx += 1) {
                if (dx == 0 and dy == 0) continue;
                const tx: isize = @as(isize, @intCast(x)) + dx;
                const ty: isize = @as(isize, @intCast(y)) + dy;
                const kx: usize = @intCast(@mod(tx, @as(isize, @intCast(target.w))));
                const ky: usize = @intCast(@mod(ty, @as(isize, @intCast(target.h))));
                if (!known[ky * target.w + kx]) continue;
                const sx: usize = @intCast(@as(isize, @intCast(candidate.x)) + dx);
                const sy: usize = @intCast(@as(isize, @intCast(candidate.y)) + dy);
                if (target.wrap(tx, ty) != source.at(sx, sy)) mismatch += weight(dx, dy);
            }
        }
        if (mismatch < best) {
            best = mismatch;
            ties = 1;
            pick = source.at(candidate.x, candidate.y);
        } else if (mismatch == best) {
            ties += 1;
            if (random.uintLessThan(u32, ties) == 0) pick = source.at(candidate.x, candidate.y);
        }
    }
    return pick;
}

test "synth continues a stripe pattern seamlessly and keeps fixed pixels" {
    const gpa = std.testing.allocator;
    var src_px: [12 * 12]u8 = undefined;
    for (&src_px, 0..) |*p, i| p.* = if (i % 12 % 4 < 2) 8 else 6;
    const src: art.Grid = .{ .w = 12, .h = 12, .px = &src_px };
    var dst_px: [8 * 8]u8 = @splat(art.Grid.hole);
    dst_px[0] = 8;
    dst_px[1] = 8;
    const target: art.Grid = .{ .w = 8, .h = 8, .px = &dst_px };
    try fill(gpa, target, &.{src}, 7);
    for (0..8) |y| for (0..8) |x| {
        const want: u8 = if (x % 4 < 2) 8 else 6;
        try std.testing.expectEqual(want, target.at(x, y));
    };
}

test "synth fills only holes and is deterministic per seed" {
    const gpa = std.testing.allocator;
    var src_px: [10 * 10]u8 = undefined;
    for (&src_px, 0..) |*p, i| p.* = @intCast(1 + (i * 7 + i / 10 * 3) % 5);
    const src: art.Grid = .{ .w = 10, .h = 10, .px = &src_px };
    var a: [6 * 6]u8 = @splat(art.Grid.hole);
    a[7] = 0;
    var b = a;
    try fill(gpa, .{ .w = 6, .h = 6, .px = &a }, &.{src}, 3);
    try fill(gpa, .{ .w = 6, .h = 6, .px = &b }, &.{src}, 3);
    try std.testing.expectEqualSlices(u8, &a, &b);
    try std.testing.expectEqual(@as(u8, 0), a[7]);
    try std.testing.expect(std.mem.indexOfScalar(u8, &a, art.Grid.hole) == null);
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    if (words.len < 6 or (words.len - 2) % group_words != 0) return error.Usage;
    const grid = try ctx.grid_file(words[0]);
    var sources: std.ArrayList(art.Grid) = .empty;
    var at: usize = 2;
    while (at < words.len) : (at += group_words) {
        try sources.append(
            arena,
            try px_sheet.read(arena, try ctx.read_sheet(), try px_args.rect(words[at..])),
        );
    }
    try fill(arena, grid, sources.items, try art.cli.number(usize, words[1]));
    try art.Grid.print(out, grid);
}

pub const commands = [_]PxCommand{
    .{
        .name = "synth",
        .args = "<grid> <seed> <src tx ty w h>...",
        .help =
        \\print the grid with every `?` filled in the style of the source tiles: neighborhood
        \\matching (outlines and clear pixels steer it), wraps, so full tiles tile
        ,
        .run = command,
    },
};
