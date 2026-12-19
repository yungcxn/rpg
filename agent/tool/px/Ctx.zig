//! the context of one px command: io, the sheet and the grid and font files

const std = @import("std");
const png = @import("png");
const px_font = @import("font.zig");
const px_sheet = @import("sheet.zig");
const px_args = @import("args.zig");
const art = @import("art");
const image = @import("image");

const Ctx = @This();

io: std.Io,
arena: std.mem.Allocator,
environ: *const std.process.Environ.Map,
img: ?png.Rgba = null,
sheet_path: []const u8 = px_sheet.sheet_path,

pub fn read_sheet(ctx: *Ctx) !png.Rgba {
    if (ctx.img == null) ctx.img = try image.file.read_png(ctx.io, ctx.arena, ctx.sheet_path);
    return ctx.img.?;
}

pub fn save_sheet(ctx: *Ctx) !void {
    try image.file.write_png(ctx.io, ctx.arena, ctx.sheet_path, try ctx.read_sheet());
}

pub const Argv = struct { sheet_path: ?[]const u8, rest: []const []const u8 };

/// the sheet a command works on: `--sheet <png>` right after px, else RPG_SHEET, else null
/// (the root's assets/px_sheet.png), so a scratch try never writes the real sheet
pub fn split_sheet(argv: []const []const u8, env: ?[]const u8) !Argv {
    if (argv.len > 1 and std.mem.eql(u8, argv[1], "--sheet")) {
        if (argv.len < 3) return error.Usage;
        return .{ .sheet_path = argv[2], .rest = argv[3..] };
    }
    const sheet_path = if (env) |value| if (value.len > 0) value else null else null;
    return .{ .sheet_path = sheet_path, .rest = argv[1..] };
}

test "split_sheet: the flag wins over RPG_SHEET, none keeps the real sheet" {
    const t = std.testing;
    const flag = try split_sheet(&.{ "px", "--sheet", "a.png", "get", "0" }, "env.png");
    try t.expectEqualStrings("a.png", flag.sheet_path.?);
    try t.expectEqual(2, flag.rest.len);
    const env = try split_sheet(&.{ "px", "get" }, "env.png");
    try t.expectEqualStrings("env.png", env.sheet_path.?);
    try t.expectEqual(1, env.rest.len);
    try t.expectEqual(null, (try split_sheet(&.{ "px", "get" }, null)).sheet_path);
    try t.expectEqual(null, (try split_sheet(&.{ "px", "get" }, "")).sheet_path);
    try t.expectError(error.Usage, split_sheet(&.{ "px", "--sheet" }, null));
}

test "save_sheet writes the chosen sheet, the real one is never touched" {
    const io = std.testing.io;
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const gpa = arena.allocator();
    const path = try std.fmt.allocPrint(gpa, ".zig-cache/tmp/{s}/s.png", .{tmp.sub_path});
    const px = try gpa.alloc(u8, 4);
    @memset(px, 7);
    var environ: std.process.Environ.Map = .init(gpa);
    var ctx: Ctx = .{ .io = io, .arena = gpa, .environ = &environ, .sheet_path = path };
    ctx.img = .{ .w = 1, .h = 1, .px = px };
    try ctx.save_sheet();
    const back = try image.file.read_png(io, gpa, path);
    try std.testing.expectEqualSlices(u8, px, back.px);
}

pub fn grid_file(ctx: Ctx, path: []const u8) !art.Grid {
    const text = try std.Io.Dir.cwd().readFileAlloc(ctx.io, path, ctx.arena, .unlimited);
    var line: usize = 0;
    return art.Grid.parse(ctx.arena, text, &line) catch |err| {
        std.log.err("{s} line {d}: {s}", .{ path, line, @errorName(err) });
        return err;
    };
}

pub fn font_file(ctx: Ctx, path: []const u8) !px_font.Font {
    const text = try std.Io.Dir.cwd().readFileAlloc(ctx.io, path, ctx.arena, .unlimited);
    return px_font.parse(ctx.arena, text);
}

pub fn area(ctx: *Ctx, words: []const []const u8, rest: *[]const []const u8) !art.Grid {
    if (words.len == 0) return error.Usage;
    _ = std.fmt.parseInt(usize, words[0], 10) catch {
        rest.* = words[1..];
        return ctx.grid_file(words[0]);
    };
    rest.* = words[@min(4, words.len)..];
    return px_sheet.read(ctx.arena, try ctx.read_sheet(), try px_args.rect(words));
}
