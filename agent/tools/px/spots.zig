//! px spots: the user's named complaint spots of an asset, cropped before | after at 6x

const std = @import("std");
const png = @import("png");
const image_file = @import("art").image_file;
const cli = @import("art").cli;
const Ctx = @import("Ctx.zig");

// FIXME: a second before | after picture maker beside ../pair.zig (same bg colour, its own zoom
// and gap): spots become a pair layout, or both share the picture code
const zoom = 6;
const gap = 12;
const bg = [4]u8{ 40, 40, 46, 255 };

pub const Spot = struct {
    name: []const u8,
    strip: []const u8,
    cw: usize,
    ch: usize,
    frame: usize,
    x: usize,
    y: usize,
    w: usize,
    h: usize,
    date: []const u8,
    words: []const u8,
};

/// Spots from a complaints file: `spot <name> <strip> <cw>x<ch> <frame> <x>,<y>,<w>,<h> <date>
/// <the user's words>`; rect in cell px; other lines (asset, notes) are for people.
pub fn parse(gpa: std.mem.Allocator, text: []const u8) ![]Spot {
    var list: std.ArrayList(Spot) = .empty;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |raw| {
        const line = std.mem.trim(u8, raw, " \r");
        if (!std.mem.startsWith(u8, line, "spot ")) continue;
        var it = std.mem.tokenizeScalar(u8, line["spot ".len..], ' ');
        const name = it.next() orelse return error.Spot;
        const strip = it.next() orelse return error.Spot;
        var size = std.mem.splitScalar(u8, it.next() orelse return error.Spot, 'x');
        const cw = try cli.number(usize, size.next() orelse return error.Spot);
        const ch = try cli.number(usize, size.next() orelse return error.Spot);
        const frame = try cli.number(usize, it.next() orelse return error.Spot);
        var r = std.mem.splitScalar(u8, it.next() orelse return error.Spot, ',');
        var v: [4]usize = undefined;
        for (&v) |*n| n.* = try cli.number(usize, r.next() orelse return error.Spot);
        const date = it.next() orelse return error.Spot;
        try list.append(gpa, .{
            .name = name,
            .strip = strip,
            .cw = cw,
            .ch = ch,
            .frame = frame,
            .x = v[0],
            .y = v[1],
            .w = v[2],
            .h = v[3],
            .date = date,
            .words = std.mem.trim(u8, it.rest(), " "),
        });
    }
    return list.items;
}

fn blit(out: png.Rgba, strip: png.Rgba, s: Spot, at: usize) !void {
    if (s.x + s.w > s.cw or s.y + s.h > s.ch) return error.SpotOutsideCell;
    const left = s.frame * s.cw + s.x;
    if (left + s.w > strip.w or s.y + s.h > strip.h) return error.SpotOutsideStrip;
    for (0..s.h * zoom) |y| for (0..s.w * zoom) |x| {
        out.at(at + x, y).* = strip.at(left + x / zoom, s.y + y / zoom).*;
    };
}

/// One picture: the spot before, a gap, the spot after, both at 6x.
pub fn side_by_side(gpa: std.mem.Allocator, before: png.Rgba, after: png.Rgba, s: Spot) !png.Rgba {
    const w = s.w * zoom * 2 + gap;
    const h = s.h * zoom;
    const px = try gpa.alloc(u8, w * h * 4);
    var i: usize = 0;
    while (i < px.len) : (i += 4) @memcpy(px[i..][0..4], &bg);
    const out: png.Rgba = .{ .w = @intCast(w), .h = @intCast(h), .px = px };
    try blit(out, before, s, 0);
    try blit(out, after, s, s.w * zoom + gap);
    return out;
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len != 4) return error.Usage;
    const text = try std.Io.Dir.cwd().readFileAlloc(ctx.io, words[0], ctx.arena, .unlimited);
    const spots = try parse(ctx.arena, text);
    try std.Io.Dir.cwd().createDirPath(ctx.io, words[3]);
    for (spots) |s| {
        const before = try strip_png(ctx, words[1], s.strip);
        const after = try strip_png(ctx, words[2], s.strip);
        const img = try side_by_side(ctx.arena, before, after, s);
        const file = try std.fmt.allocPrint(ctx.arena, "{s}/{s}.png", .{ words[3], s.name });
        try image_file.write_png(ctx.io, ctx.arena, file, img);
        try out.print("{s} ({s}) {s}: \"{s}\"\n", .{ file, s.strip, s.date, s.words });
    }
}

fn strip_png(ctx: *Ctx, dir: []const u8, name: []const u8) !png.Rgba {
    const path = try std.fmt.allocPrint(ctx.arena, "{s}/{s}.png", .{ dir, name });
    return image_file.read_png(ctx.io, ctx.arena, path);
}

test "a spot line is parsed with the user's words, a crop outside the cell fails" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const line = "spot head idle_right 64x41 2 10,4,20,16 2026-12-06 it is screwed up\n";
    const list = try parse(gpa, line);
    try std.testing.expectEqual(@as(usize, 1), list.len);
    try std.testing.expectEqualStrings("it is screwed up", list[0].words);
    try std.testing.expectEqual(@as(usize, 20), list[0].w);
    const px = try gpa.alloc(u8, 192 * 41 * 4);
    @memset(px, 7);
    const strip: png.Rgba = .{ .w = 192, .h = 41, .px = px };
    const img = try side_by_side(gpa, strip, strip, list[0]);
    try std.testing.expectEqual(@as(u32, 20 * zoom * 2 + gap), img.w);
    var far = list[0];
    far.frame = 5;
    try std.testing.expectError(error.SpotOutsideStrip, side_by_side(gpa, strip, strip, far));
}
