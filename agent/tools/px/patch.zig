//! hand fix patches: the px a hand changed over a render, laid back on after every rasterize

const std = @import("std");
const art = @import("art");

pub fn apply(grid: art.Grid, fix: art.Grid) !usize {
    if (fix.w != grid.w or fix.h != grid.h) return error.PatchSize;
    var n: usize = 0;
    for (grid.px, fix.px) |*px, want| {
        if (want == art.Grid.hole) continue;
        px.* = want;
        n += 1;
    }
    return n;
}

/// `owned` false marks px a later spec line paints over: their difference is not this line's.
pub fn diff(gpa: std.mem.Allocator, raw: art.Grid, sheet: art.Grid, owned: []const bool) !struct {
    fix: art.Grid,
    n: usize,
} {
    if (raw.w != sheet.w or raw.h != sheet.h or owned.len != raw.px.len) return error.PatchSize;
    const px = try gpa.alloc(u8, raw.px.len);
    var n: usize = 0;
    for (px, raw.px, sheet.px, owned) |*out, r, s, mine| {
        out.* = if (mine and r != s) s else art.Grid.hole;
        if (out.* != art.Grid.hole) n += 1;
    }
    return .{ .fix = .{ .w = raw.w, .h = raw.h, .px = px }, .n = n };
}

const t = std.testing;

test "a patch recorded from a hand edit lays exactly that edit back on a fresh render" {
    var raw_px = [_]u8{ 0, 1, 1, 0, 2, 2 };
    var hand_px = [_]u8{ 0, 3, 1, 0, 4, 2 };
    const raw: art.Grid = .{ .w = 3, .h = 2, .px = &raw_px };
    const hand: art.Grid = .{ .w = 3, .h = 2, .px = &hand_px };
    const owned: [6]bool = @splat(true);
    const rec = try diff(t.allocator, raw, hand, &owned);
    defer t.allocator.free(rec.fix.px);
    try t.expectEqual(@as(usize, 2), rec.n);
    var again_px = [_]u8{ 5, 1, 1, 0, 2, 5 };
    const again: art.Grid = .{ .w = 3, .h = 2, .px = &again_px };
    try t.expectEqual(@as(usize, 2), try apply(again, rec.fix));
    try t.expectEqualSlices(u8, &.{ 5, 3, 1, 0, 4, 5 }, &again_px);
}

test "px a later line owns are left out; a patch of another size is refused" {
    var raw_px = [_]u8{ 0, 1 };
    var hand_px = [_]u8{ 2, 3 };
    const raw: art.Grid = .{ .w = 2, .h = 1, .px = &raw_px };
    const rec = try diff(t.allocator, raw, .{ .w = 2, .h = 1, .px = &hand_px }, &.{ true, false });
    defer t.allocator.free(rec.fix.px);
    try t.expectEqualSlices(u8, &.{ 2, art.Grid.hole }, rec.fix.px);
    try t.expectError(error.PatchSize, apply(.{ .w = 1, .h = 2, .px = &raw_px }, rec.fix));
}
