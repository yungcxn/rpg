//! px spots: the user's named spots of an asset (agent/taste.txt), cropped before | after at 6x

const std = @import("std");
const pair = @import("pair.zig");
const png = @import("png");
const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const px_args = @import("args.zig");
const shell = @import("../shell.zig");
const image = @import("image");
const art = @import("art");

// a spot is cut small, so it shows at a fixed 6x on pair's ground and gap
const zoom = 6;
const taste_path = "agent/taste.txt";

pub const Entry = struct {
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

/// an asset's spots: `spot <asset> <name> <strip> <cw>x<ch> <frame> <x>,<y>,<w>,<h> <date>
/// <the user's words>`, the words going on over lines indented by two spaces; rect in cell px;
/// every other line is for people
pub fn parse(gpa: std.mem.Allocator, text: []const u8, asset: []const u8) ![]Entry {
    var list: std.ArrayList(Entry) = .empty;
    var lines = std.mem.splitScalar(u8, text, '\n');
    var words: std.ArrayList(u8) = .empty;
    while (lines.next()) |raw| {
        const line = std.mem.trimEnd(u8, raw, " \r");
        if (list.items.len > 0 and words.items.len > 0 and std.mem.startsWith(u8, line, "  ")) {
            try words.append(gpa, ' ');
            try words.appendSlice(gpa, std.mem.trim(u8, line, " "));
            list.items[list.items.len - 1].words = words.items;
            continue;
        }
        words = .empty;
        if (!std.mem.startsWith(u8, line, "spot ")) continue;
        var tokens = std.mem.tokenizeScalar(u8, line["spot ".len..], ' ');
        if (!std.mem.eql(u8, tokens.next() orelse return error.Spot, asset)) continue;
        const name = tokens.next() orelse return error.Spot;
        const strip = tokens.next() orelse return error.Spot;
        const cw, const ch = try shell.size(usize, tokens.next() orelse return error.Spot);
        const frame = try art.cli.number(usize, tokens.next() orelse return error.Spot);
        const v = try px_args.comma_rect(usize, tokens.next() orelse return error.Spot);
        const date = tokens.next() orelse return error.Spot;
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
            .words = std.mem.trim(u8, tokens.rest(), " "),
        });
        try words.appendSlice(gpa, list.items[list.items.len - 1].words);
    }
    return list.items;
}

fn blit(out: png.Rgba, strip: png.Rgba, s: Entry, at: usize) !void {
    if (s.x + s.w > s.cw or s.y + s.h > s.ch) return error.SpotOutsideCell;
    const left = s.frame * s.cw + s.x;
    if (left + s.w > strip.w or s.y + s.h > strip.h) return error.SpotOutsideStrip;
    for (0..s.h * zoom) |y| for (0..s.w * zoom) |x| {
        out.at(at + x, y).* = strip.at(left + x / zoom, s.y + y / zoom).*;
    };
}

/// one picture: the spot before, a gap, the spot after, both at 6x
pub fn side_by_side(gpa: std.mem.Allocator, before: png.Rgba, after: png.Rgba, s: Entry) !png.Rgba {
    const w = s.w * zoom * 2 + pair.gap;
    const h = s.h * zoom;
    const px = try gpa.alloc(u8, w * h * 4);
    var i: usize = 0;
    while (i < px.len) : (i += 4) @memcpy(px[i..][0..4], &pair.bg);
    const out: png.Rgba = .{ .w = @intCast(w), .h = @intCast(h), .px = px };
    try blit(out, before, s, 0);
    try blit(out, after, s, s.w * zoom + pair.gap);
    return out;
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len != 4) return error.Usage;
    const text = try std.Io.Dir.cwd().readFileAlloc(ctx.io, taste_path, ctx.arena, .unlimited);
    const spots = try parse(ctx.arena, text, words[0]);
    if (spots.len == 0) return error.NoSpots;
    try std.Io.Dir.cwd().createDirPath(ctx.io, words[3]);
    for (spots) |s| {
        const before = try strip_png(ctx, words[1], s.strip);
        const after = try strip_png(ctx, words[2], s.strip);
        const img = try side_by_side(ctx.arena, before, after, s);
        const file = try std.fmt.allocPrint(ctx.arena, "{s}/{s}.png", .{ words[3], s.name });
        try image.file.write_png(ctx.io, ctx.arena, file, img);
        try out.print("{s} ({s}) {s}: \"{s}\"\n", .{ file, s.strip, s.date, s.words });
    }
}

fn strip_png(ctx: *Ctx, dir: []const u8, name: []const u8) !png.Rgba {
    const path = try std.fmt.allocPrint(ctx.arena, "{s}/{s}.png", .{ dir, name });
    return image.file.read_png(ctx.io, ctx.arena, path);
}

test "a spot line is parsed with the user's words, a crop outside the cell fails" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const text =
        \\spot leo head idle_right 64x41 2 10,4,20,16 2026-12-06 it is screwed
        \\  up
        \\spot wolf tail idle_right 64x41 2 10,4,20,16 2026-12-06 not this one
        \\
    ;
    const list = try parse(gpa, text, "leo");
    try std.testing.expectEqual(@as(usize, 1), list.len);
    try std.testing.expectEqualStrings("it is screwed up", list[0].words);
    try std.testing.expectEqual(@as(usize, 20), list[0].w);
    const px = try gpa.alloc(u8, 192 * 41 * 4);
    @memset(px, 7);
    const strip: png.Rgba = .{ .w = 192, .h = 41, .px = px };
    const img = try side_by_side(gpa, strip, strip, list[0]);
    try std.testing.expectEqual(@as(u32, 20 * zoom * 2 + pair.gap), img.w);
    var far = list[0];
    far.frame = 5;
    try std.testing.expectError(error.SpotOutsideStrip, side_by_side(gpa, strip, strip, far));
}

pub const commands = [_]PxCommand{
    .{
        .name = "spots",
        .args = "<asset> <before dir> <after dir> <out dir>",
        .help =
        \\crop every spot the user named for the asset (spot lines in agent/taste.txt) of strips
        \\before | after at 6x into out dir, one png per spot; prints the user's words and date
        ,
        .run = command,
    },
};
