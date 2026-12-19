//! px diff: changed px per frame of a candidate strip against its base, outside named parts

const std = @import("std");
const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const PxStrip = @import("Strip.zig");
const px_args = @import("args.zig");
const art = @import("art");

pub const Change = struct { changed: u32 = 0, outside: u32 = 0, box: ?art.Rect = null };

pub fn changes(
    gpa: std.mem.Allocator,
    base: PxStrip,
    cand: PxStrip,
    allow: []const art.Rect,
) ![]Change {
    if (base.cw != cand.cw or base.ch != cand.ch) return error.Cell;
    const out = try gpa.alloc(Change, @min(base.frames(), cand.frames()));
    for (out, 0..) |*change, i| {
        change.* = .{};
        var x0: u32 = base.cw;
        var y0: u32 = base.ch;
        var x1: u32 = 0;
        var y1: u32 = 0;
        const k: u32 = @intCast(i);
        for (0..base.ch) |yi| for (0..base.cw) |xi| {
            const x: u32 = @intCast(xi);
            const y: u32 = @intCast(yi);
            if (std.mem.eql(u8, &base.px(k, x, y), &cand.px(k, x, y))) continue;
            change.changed += 1;
            var inside = false;
            for (allow) |allowed| {
                const in_columns = x >= allowed.x and x < allowed.x + allowed.w;
                inside = inside or (in_columns and y >= allowed.y and y < allowed.y + allowed.h);
            }
            if (!inside) change.outside += 1;
            x0 = @min(x0, x);
            y0 = @min(y0, y);
            x1 = @max(x1, x);
            y1 = @max(y1, y);
        };
        if (change.changed > 0) {
            change.box = .{ .x = x0, .y = y0, .w = x1 - x0 + 1, .h = y1 - y0 + 1 };
        }
    }
    return out;
}

fn run_diff(
    io: std.Io,
    gpa: std.mem.Allocator,
    out: *std.Io.Writer,
    a: []const []const u8,
) !bool {
    if (a.len < 3) return error.Usage;
    const base = try PxStrip.load(io, gpa, a[0], a[2]);
    const cand = try PxStrip.load(io, gpa, a[1], a[2]);
    var allow: std.ArrayList(art.Rect) = .empty;
    for (a[3..]) |r| {
        const v = try px_args.comma_rect(u32, r);
        try allow.append(gpa, .{ .x = v[0], .y = v[1], .w = v[2], .h = v[3] });
    }
    const found = try changes(gpa, base, cand, allow.items);
    var total: u32 = 0;
    var outside: u32 = 0;
    for (found, 0..) |change, k| {
        total += change.changed;
        outside += change.outside;
        if (change.box) |box| try out.print(
            "frame {d}: {d} px changed, {d} outside, box {d},{d} {d}x{d}\n",
            .{ k, change.changed, change.outside, box.x, box.y, box.w, box.h },
        ) else try out.print("frame {d}: same\n", .{k});
    }
    const area = base.cw * base.ch * @as(u32, @intCast(found.len));
    try out.print("changed {d} px ({d}% of the cells), outside the named parts {d}\n", .{
        total, total * 100 / @max(area, 1), outside,
    });
    return outside == 0;
}

test "changes: counted per frame, outside the allowed rects flagged, box around them" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const base = try PxStrip.gray(gpa, &.{ &.{ 0, 0, 0, 0 }, &.{ 0, 0, 0, 0 } }, 2, 2);
    const cand = try PxStrip.gray(gpa, &.{ &.{ 0, 5, 0, 0 }, &.{ 5, 0, 0, 5 } }, 2, 2);
    const c = try changes(gpa, base, cand, &.{.{ .x = 1, .y = 0, .w = 1, .h = 2 }});
    try std.testing.expectEqual(@as(u32, 1), c[0].changed);
    try std.testing.expectEqual(@as(u32, 0), c[0].outside);
    try std.testing.expectEqual(@as(u32, 2), c[1].changed);
    try std.testing.expectEqual(@as(u32, 1), c[1].outside);
    try std.testing.expectEqual(art.Rect{ .x = 0, .y = 0, .w = 2, .h = 2 }, c[1].box.?);
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (!try run_diff(ctx.io, ctx.arena, out, words)) {
        return error.Failed;
    }
}

pub const commands = [_]PxCommand{
    .{
        .name = "diff",
        .args = "<base.png> <cand.png> <cw>x<ch> [x,y,w,h ...]",
        .help =
        \\changed px per frame against the approved base; exit 1 when any lies outside the named
        \\rects (cell px)
        ,
        .run = command,
    },
};
